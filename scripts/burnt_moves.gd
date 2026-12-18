extends RefCounted
## Атаки Сгоревшего квартала. Поля те же, что у MOVES в enemy_moves.gd; row — ряд позы на листе нового вида.
## Огонь Поджигателя живёт сам: пятна лежат, жгут и расползаются по двору, вода из бочек их гасит.

const Quarter := preload("res://scripts/burnt_quarter.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
const MOVES := {
	"looter_ash": {"who": "looter", "range": [0, 62], "cast": 0.55, "rec": 0.15, "cd": 7.0, "mult": 1.7, "row": 1},
	"looter_steal": {"who": "looter", "range": [0, 54], "cast": 0.6, "rec": 0.1, "cd": 16.0, "mult": 1.8, "row": 2},
	"dog_trail": {"who": "ember_dog", "range": [0, 130], "cast": 0.55, "rec": 0.15, "cd": 7.0, "mult": 1.7, "row": 1},
	"fire_swing": {"who": "arsonist", "range": [0, 62], "cast": 0.6, "rec": 0.35, "cd": 4.0, "mult": 1.3, "row": 0},
	"fire_bottle": {"who": "arsonist", "range": [40, 200], "pose": 0.45, "cast": 0.95, "rec": 0.2, "cd": 6.0, "mult": 1.1, "row": 2},
	"fire_path": {"who": "arsonist", "range": [30, 190], "cast": 0.7, "rec": 0.3, "cd": 8.0, "mult": 1.0, "row": 1},
	"fire_breath": {"who": "arsonist", "range": [0, 105], "cast": 0.8, "rec": 0.4, "cd": 7.0, "mult": 1.4, "row": 0},
	"fire_dogs": {"who": "arsonist", "hp": 0.7, "range": [0, 260], "cast": 1.0, "rec": 0.2, "cd": 26.0, "mult": 0.0, "row": 3},
	"fire_smoke": {"who": "arsonist", "hp": 0.7, "range": [0, 170], "cast": 1.15, "rec": 0.35, "cd": 11.0, "mult": 1.5, "row": 3},
	"fire_beam": {"who": "arsonist", "hp": 0.7, "range": [0, 220], "pose": 0.5, "cast": 1.1, "rec": 0.2, "cd": 9.0, "mult": 1.6, "row": 1},
	"fire_ring": {"who": "arsonist", "hp": 0.35, "range": [0, 200], "pose": 0.6, "cast": 0.9, "rec": 0.2, "cd": 13.0, "mult": 1.5, "row": 3},
	"fire_fan": {"who": "arsonist", "hp": 0.35, "range": [20, 180], "cast": 0.85, "rec": 0.4, "cd": 8.0, "mult": 1.2, "row": 2},
	"fire_run": {"who": "arsonist", "hp": 0.35, "range": [30, 220], "cast": 1.0, "rec": 1.2, "cd": 12.0, "mult": 1.7, "row": 1}}
const BURN := 0.3                # доля удара врага за каждые 0,4 с в огне
const CRAWL := [0, 3400, 2300]   # мс между новыми пятнами огня по ступеням боя
const PATCHES := [0, 7, 11]
const PATCH_R := 17.0
const STEAL_TIME := 6000         # потом вор возвращается в драку; крадёт один раз за жизнь


static func burn(e: Dictionary) -> int:
	return maxi(1, roundi(float(Items.ENEMIES[e.kind].dmg) * BURN * 1.5 * (1.0 + 0.2 * (int(e.get("level", 1)) - 1))))


static func scorch(host, pid: int, dmg: int, eid: int) -> void:
	var p: Dictionary = host.players[pid]
	var t := Time.get_ticks_msec()
	if t - int(p.get("burn_at", -999)) >= 350:
		p.burn_at = t
		host._hurt_player(pid, dmg, eid, "ranged")


static func pool(m, e: Dictionary, at: Vector2, warn: float, r: float, stay: float, extra := {}) -> void:
	if World.region_at(at) != World.region_at(e.pos) or World.blocked(at, 3.0):
		return
	var args := {"r": r, "stay": stay, "look": "fire", "fx": {"burn": burn(e)}}
	args.merge(extra, true)
	m._zone(e, "circle", at, warn, args)


static func can(m, id: String, e: Dictionary) -> bool:
	match id:
		"looter_steal": return not e.has("thief") and not e.get("mini", false)
		"fire_dogs": return m.host.enemies.values().filter(func(o): return o.kind == "ember_dog" and o.get("mini", false) and o.pos.distance_to(e.pos) < 320.0).size() < 2
	return true


static func build(m, id: String, e: Dictionary, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"looter_ash":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 70.0, "half": 0.5, "look": "ash", "melee": true, "fx": {"blind": 2.2}})
		"looter_steal":
			m._zone(e, "line", o, cast, {"dir": dir, "r": 58.0, "width": 10.0, "look": "hit", "melee": true, "fx": {"steal": 1.0}})
		"dog_trail":
			var to: Vector2 = m.path(e, o + dir * 120.0)
			m._zone(e, "line", o, cast, {"dir": dir, "r": maxf(40.0, o.distance_to(to)), "width": 11.0, "look": "fire", "melee": true})
			for i in 4:
				pool(m, e, o.lerp(to, (i + 0.5) / 4.0), cast + 0.06 * i, 12.0, 2.8, {"dmg": 0})
			m._dash(e, to, 0.3, cast - 0.3)
		"fire_swing":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 72.0, "half": 1.0, "look": "fire", "melee": true})
		"fire_bottle":
			pool(m, e, aim, cast, 32.0, 5.0)
		"fire_path":
			for i in 7:
				pool(m, e, o + dir * (26.0 + 25.0 * i), cast + 0.09 * i, 15.0, 3.0)
		"fire_breath":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 118.0, "half": 0.42, "look": "fire"})
		"fire_smoke":                                        # ушёл в дым и вышел за спиной
			m._zone(e, "circle", o, 0.35, {"r": 46.0, "stay": 1.6, "look": "ash", "dmg": 0, "fx": {"blind": 1.2}})
			var behind: Vector2 = m.path(e, hero + o.direction_to(hero) * 30.0)
			m._dash(e, behind, 0.16, 0.45)
			m._zone(e, "circle", behind, cast, {"r": 52.0, "look": "fire", "melee": true})
		"fire_beam":                                         # балка падает поперёк пути героя и горит
			var side := dir.orthogonal().rotated(randf_range(-0.35, 0.35))
			m._zone(e, "line", aim - side * 85.0, cast, {"dir": side, "r": 170.0, "width": 13.0, "look": "hit"})
			for i in 5:
				pool(m, e, aim + side * (i - 2) * 34.0, cast + 0.15, 13.0, 3.5, {"dmg": 0})
		"fire_ring":                                         # кольцо с одной щелью, потом вспышка внутри
			var gap := randi() % 12
			for i in 12:
				if posmod(i - gap, 12) > 2:
					pool(m, e, hero + Vector2.from_angle(TAU * i / 12.0) * 62.0, cast, 17.0, 2.6)
			m._zone(e, "circle", hero, cast + 1.5, {"r": 50.0, "look": "fire"})
		"fire_fan":
			for i in 5:
				var d := dir.rotated(0.36 * (i - 2))
				m._zone(e, "line", o, cast + 0.08 * absi(i - 2), {"dir": d, "r": 165.0, "width": 7.0, "look": "fire"})
				pool(m, e, o + d * 150.0, cast + 0.2, 14.0, 2.5, {"dmg": 0})
		"fire_run":
			var to: Vector2 = m.path(e, o + dir * 200.0)
			m._zone(e, "line", o, cast, {"dir": dir, "r": maxf(50.0, o.distance_to(to) + 12.0), "width": 17.0, "look": "fire", "melee": true, "fx": {"push": 36.0}})
			for i in 6:
				pool(m, e, o.lerp(to, (i + 0.5) / 6.0), cast + 0.28, 14.0, 3.2, {"dmg": 0})
			m._dash(e, to, 0.36, cast)
			e.move.until += 360


## Псы выскакивают с края двора, со стороны ближнего дома.
static func finish(m, id: String, e: Dictionary, mv: Dictionary) -> void:
	if id == "fire_bottle":
		# Лужа уже размечена. Бутыль отделяется от руки в конце замаха.
		m.host._all("c_shot", [e.pos, mv.aim, "fire_bottle", 0.0])
		return
	if id != "fire_dogs":
		return
	var door: Vector2 = Quarter.HOUSES[0]
	for h in Quarter.HOUSES:
		if h.distance_to(e.pos) < door.distance_to(e.pos):
			door = h
	for side in [-1, 1]:
		var at: Vector2 = Sites.open_point(World, e.pos + e.pos.direction_to(door).rotated(0.5 * side) * 78.0)
		m.host._all("c_world_pulse", [at, 30.0, Color(1.0, 0.55, 0.25)])
		m.spawn_mini("ember_dog", at, e, "warrior", int(mv.pid))


## Угли мёртвого пса вспыхивают через секунду.
static func died(m, e: Dictionary) -> void:
	if e.kind == "ember_dog":
		m._zone(e, "circle", e.pos, 1.0, {"r": 36.0, "look": "fire", "dmg": burn(e) * 4, "keep": true})


## Огонь переползает с пятна на соседнее место двора. Чем меньше у Поджигателя сил, тем быстрее.
static func crawl(host, e: Dictionary) -> void:
	var stage: int = int(e.fight.stage)
	var t := Time.get_ticks_msec()
	if stage == 0 or t < int(e.get("crawl_at", 0)):
		return
	e.crawl_at = t + int(CRAWL[stage])
	var mine: Array = host.moves.zones.values().filter(func(z): return z.get("crawl", false) and int(z.eid) == int(e.id))
	if mine.size() >= int(PATCHES[stage]):
		return
	var center: Vector2 = e.get("home", e.pos)
	for attempt in 12:
		var at := center + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 130.0)
		if not mine.is_empty():
			at = Vector2(mine.pick_random().pos) + Vector2.from_angle(randf() * TAU) * PATCH_R * 1.7
		if at.distance_to(center) > 142.0 or mine.any(func(z): return at.distance_to(z.pos) < PATCH_R * 1.3):
			continue
		pool(host.moves, e, at, 1.2, PATCH_R, 14.0, {"crawl": true, "dmg": 0})
		return


## Вода гасит пятна огня, которые уже лежат.
static func quench(host, at: Vector2, r: float) -> void:
	_drop(host, func(z): return float(z.get("stay", 0.0)) > 0.0 and z.get("look", "") == "fire" and Vector2(z.pos).distance_to(at) <= r)


## Бой кончился: его огонь гаснет весь.
static func clear(host, eid: int) -> void:
	_drop(host, func(z): return int(z.eid) == eid)


static func _drop(host, test: Callable) -> void:
	var gone := []
	for id in host.moves.zones.keys():
		if test.call(host.moves.zones[id]):
			gone.append(id)
			host.moves.zones.erase(id)
	if not gone.is_empty():
		host._all("c_zone_end", [gone])


# ---------- кража ----------

static func steal(host, pid: int, e: Dictionary) -> void:
	if e.is_empty() or e.has("thief"):
		return
	var p: Dictionary = host.players[pid]
	var sum := mini(int(p.coins), 4 + 3 * int(e.get("level", 1)))
	if sum <= 0:
		return
	p.coins -= sum
	e.thief = true
	e.stolen = {"pid": pid, "sum": sum, "until": Time.get_ticks_msec() + STEAL_TIME}
	e.flee_until = e.stolen.until
	e.leash = 900.0
	host._to(pid, "c_announce", ["Мародёр стащил %s! Догони, пока не ушёл." % Items.format_coins(sum), Color(1.0, 0.6, 0.4)])
	host._send_self(pid)


## Вор не уносит деньги насовсем: догнали — они на земле с прибавкой, ушёл — половину бросил по дороге.
static func robbed(host, e: Dictionary, killed: bool) -> void:
	if not e.has("stolen"):
		return
	var s: Dictionary = e.stolen
	e.erase("stolen")
	e.erase("leash")
	var half := maxi(1, int(s.sum) / 2)
	if killed:
		host.drop(Items.make_coins(int(s.sum) + half), e.pos)
	elif host.players.has(s.pid):
		host.players[s.pid].coins += half
		host._to(s.pid, "c_announce", ["Мародёр ушёл, но половину обронил: +%s." % Items.format_coins(half), Color.WHEAT])
		host._send_self(s.pid)


static func tick(host, e: Dictionary) -> void:
	if e.has("stolen") and Time.get_ticks_msec() >= int(e.stolen.until):
		robbed(host, e, false)
