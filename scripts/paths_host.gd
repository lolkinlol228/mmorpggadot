extends RefCounted
## Хост: приёмы прозвищ. Слушает те же события, что и дары (host_gifts.gd). Описания — paths.gd.

const Paths := preload("res://scripts/paths.gd")
const Forms := preload("res://scripts/skill_forms.gd")
const Worn := preload("res://scripts/relic_worn.gd")
const GUARD_MAX := 5
const GUARD_HIT := 0.6
const FIRE_R := 50.0
const FIRE_HIT := 0.8
const ICE_STACK := 3
const ICE_KEEP := 6000               # мс: столько держатся попадания, и столько же враг потом не мёрзнет
const ICE_STUN := 1.5
const JUDGE := 0.08
const OVERHEAL := 0.20
const AIM_WAIT := 1000
const AIM_CD := 3000
const AIM_POWER := 1.8
const DASH_CD := 6000
const TRAP_LIFE := 12000
const TRAP_R := 22.0
const TRAP_HIT := 1.5
const TRAP_HOLD := 2.0
const SHADE := 1.5
const DUEL_STEP := 0.03
const DUEL_MAX := 8
const WARD := 0.08
const WARD_CD := 6000
const HAMMER_R := 70.0
const HAMMER_HIT := 0.6

var host
var traps: Array = []                # {id, pid, pos, until}


func event(pid: int, what: String, ctx: Dictionary) -> void:
	var p: Dictionary = host.players[pid]
	var path := Paths.of(p)
	if path == "":
		return
	var now: int = Time.get_ticks_msec()
	match [path, what]:
		["guard", "hurt"]:
			if Worn.ready(p, "_guard_at", now, 300):
				_count(pid, p, mini(GUARD_MAX, int(p.get("_path_n", 0)) + 1))
		["guard", "skill"]:
			var n := int(p.get("_path_n", 0))
			if n > 0:
				_count(pid, p, 0)
				_wave(pid, "quake", p.pos, 56.0, GUARD_HIT * n)
		["fire", "hit"]:
			if ctx.get("skill", false):
				_fire(pid, ctx)
		["ice", "hit"]:
			if ctx.get("skill", false):
				_ice(pid, ctx.enemy, now)
		["judge", "hit"]:
			if ctx.get("skill", false):
				_judge(pid, int(ctx.damage))
		["trap", "dash"]:
			if Worn.ready(p, "_dash_at", now, DASH_CD):
				_trap(pid, ctx.from, now)
		["shade", "dash"]:
			if Worn.ready(p, "_dash_at", now, DASH_CD):
				p._shade = true
				host.gifts.effect(pid, "decoy", SHADE, ctx)
		["duel", "hit"]:
			var same := int(ctx.eid) == int(p.get("_duel", -1))
			p._duel = int(ctx.eid)
			p._duel_n = mini(DUEL_MAX, int(p.get("_duel_n", 0)) + 1) if same else 1
		["ward", "skill"]:
			if Worn.ready(p, "_ward_at", now, WARD_CD):
				for other in host.skills._allies_near(p.pos, 120.0):
					Forms.top_up(host.skills, other, float(host.players[other].max_hp) * WARD, WARD)
				host._all("c_skill_fx", [pid, "consecration", p.pos, "wave"])
		["hammer", "hit"]:
			if not ctx.get("skill", false) and Worn.ready(p, "_hammer_at", now, 120):    # один взмах — один счёт, скольких бы ни задел
				var n := int(p.get("_path_n", 0)) + 1
				if n >= 3:
					_wave(pid, "consecration", p.pos, HAMMER_R, HAMMER_HIT)
				_count(pid, p, n % 3)


## Множитель исходного удара.
func power(pid: int, eid: int) -> float:
	var p: Dictionary = host.players[pid]
	match Paths.of(p):
		"shot":
			if p.get("_aimed", false):
				p._aimed = false
				p._aim_at = Time.get_ticks_msec() + AIM_CD
				return AIM_POWER
		"duel":
			if eid == int(p.get("_duel", -1)):
				return 1.0 + DUEL_STEP * int(p.get("_duel_n", 0))
		"ice":
			if Time.get_ticks_msec() < int(host.enemies[eid].get("ice_until", 0)):
				return 1.3
	return 1.0


## Первый удар Тени после рывка — крит ×3.
func sure(p: Dictionary) -> bool:
	if p.get("_shade", false) and Paths.of(p) == "shade":
		p._shade = false
		return true
	return false


## Лишнее лечение Лекаря превращается в щит у того, кого он лечил.
func overheal(caster: int, pid: int, excess: int) -> void:
	if host.players.has(caster) and Paths.of(host.players[caster]) == "heal":
		Forms.top_up(host.skills, pid, excess, OVERHEAL)


func tick(now: int) -> void:
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if not p.has("gift_state") or not p.has("hp"):
			continue
		var path := Paths.of(p)
		if path == "shot" and not p.get("_aimed", false) and now >= int(p.get("_aim_at", 0)) and now - int(p.get("moved_at", 0)) >= AIM_WAIT:
			p._aimed = true
		if Paths.PIPS.has(path):
			_show(pid, p, path, now)
	for trap in traps.duplicate():
		if now > int(trap.until) or not host.players.has(trap.pid):
			_close(trap)
			continue
		var caught: Array = Worn.near(host, trap.pos, TRAP_R)
		if not caught.is_empty():
			_close(trap)
			var e: Dictionary = host.enemies[caught[0]]
			host.gifts.effect(trap.pid, "stun", TRAP_HOLD, {"eid": caught[0], "enemy": e})
			host.gifts.deal(trap.pid, caught[0], int(Rules.damage(host.players[trap.pid]) * TRAP_HIT))


## Что сейчас горит над героем. Отправляется, только когда число поменялось.
func _show(pid: int, p: Dictionary, path: String, now: int) -> void:
	var n := int(p.get("_path_n", 0))
	match path:
		"shot": n = int(p.get("_aimed", false))
		"trap": n = int(now >= int(p.get("_dash_at", 0)))
		"shade": n = int(p.get("_shade", false) or now >= int(p.get("_dash_at", 0)))
		"ward": n = int(now >= int(p.get("_ward_at", 0)))
		"duel":
			if int(p.get("_duel", -1)) not in host.enemies:
				p._duel = -1
				p._duel_n = 0
			n = int(p.get("_duel_n", 0)) / 2
	if [path, n] != p.get("_path_sent", []):
		p._path_sent = [path, n]
		host._all("c_path", [pid, path, n, Vector2.ZERO])


func _count(_pid: int, p: Dictionary, n: int) -> void:
	p._path_n = n


func _wave(pid: int, look: String, at: Vector2, radius: float, mult: float) -> void:
	host._all("c_skill_fx", [pid, look, at, "wave"])
	var damage := int(Rules.damage(host.players[pid]) * mult)
	for eid in Worn.near(host, at, radius):
		host.gifts.deal(pid, eid, damage)


func _fire(pid: int, ctx: Dictionary) -> void:
	var e: Dictionary = ctx.enemy
	var dots: Array = e.get("gift_dots", [])
	var burning := dots.filter(func(d): return d.key == "burn")
	if burning.is_empty():
		host.gifts.add_dot(pid, e, "burn", 0.25, ctx)
		return
	for d in burning:
		dots.erase(d)
	_wave(pid, "fire_ring", e.pos, FIRE_R, FIRE_HIT)


func _ice(pid: int, e: Dictionary, now: int) -> void:
	if int(e.hp) <= 0 or now < int(e.get("ice_next", 0)):
		return
	var cold: Array = e.get("ice", [0, 0])
	var n := int(cold[0]) + 1 if now < int(cold[1]) else 1
	e.ice = [n % ICE_STACK, now + ICE_KEEP]
	if n < ICE_STACK:
		return
	e.ice_next = now + ICE_KEEP
	host.gifts.effect(pid, "stun", ICE_STUN, {"eid": int(e.get("id", -1)), "enemy": e})
	e.ice_until = int(e.get("stun_until", now))
	host._all("c_path", [pid, "frozen", maxi(200, e.ice_until - now), e.pos])


func _judge(pid: int, damage: int) -> void:
	var p: Dictionary = host.players[pid]
	var best := pid
	for other in host.skills._allies_near(p.pos, 160.0):
		if host.gifts.ratio(host.players[other]) < host.gifts.ratio(host.players[best]):
			best = other
	host.skills._heal(best, int(damage * JUDGE))


func _trap(pid: int, at: Vector2, now: int) -> void:
	for old in traps.duplicate():
		if old.pid == pid:
			_close(old)
	var trap := {"id": host._nid(), "pid": pid, "pos": at, "until": now + TRAP_LIFE}
	traps.append(trap)
	host._all("c_path", [pid, "set", trap.id, at])


func _close(trap: Dictionary) -> void:
	traps.erase(trap)
	host._all("c_path", [trap.pid, "snap", trap.id, trap.pos])
