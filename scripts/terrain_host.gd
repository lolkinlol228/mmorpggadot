extends RefCounted
## Хост: чем рельеф помогает в бою. Прыжок с уступа бьёт тех, кто внизу; валун катится по врагам;
## в зарослях враги теряют героя, а первый удар оттуда сильнее; в конце лаза лежит тайник.

const Land := preload("res://scripts/terrain.gd")
const Progress := preload("res://scripts/progress.gd")
const AIR := 260                 # мс полёта
const LAND_R := 40.0
const LAND_CD := 4000
const LAND_HIT := 0.6            # доля обычного удара
const ROLL_SPEED := 250.0
const ROLL_HIT := 2.2
const ROLL_R := 17.0
const ROLL_BACK := 90000
const STUN := 900
const QUIET := 3000              # мс после удара или раны, прежде чем заросли снова спрячут
const SETTLE := 700
const SENSE := 46.0              # так близко враг находит и в зарослях
const AMBUSH := 1.5
const AMBUSH_CD := 8000
const REACH := 60.0

var host:
	set(v):
		host = v
		secrets.host = v
		riddles.host = v
		lake.host = v
var lake = preload("res://scripts/lake_host.gd").new()        # лодки, зеркала и маяк Тихого озера
var secrets = preload("res://scripts/secrets_host.gd").new()   # пугала, тень башни, ямы, следы
var riddles = preload("res://scripts/riddles_host.gd").new()   # паучьи нити и следы без зверя
var leaps: Array = []            # {"pid", "to", "at"}
var rolling := {}                # номер валуна -> {"pid", "at": Vector2, "hit": []}
var back_at := {}                # номер валуна -> когда вернётся


func now() -> int:
	return host.gifts.now()


func tick(delta: float) -> void:
	var t := now()
	for leap in leaps.duplicate():
		if t >= int(leap.at):
			leaps.erase(leap)
			_landed(leap)
	for i in rolling.keys():
		_roll(i, delta)
	for i in back_at.keys():
		if t >= int(back_at[i]):
			back_at.erase(i)
			host._all("c_land", ["back", i, Vector2.ZERO, 0.0])
	for pid in host.players:
		_hide(pid, t)
	secrets.tick(t)
	riddles.tick(Time.get_ticks_msec())
	lake.tick()
	preload("res://scripts/grove_rules.gd").tick(host)


# ---------- прыжок ----------

## Рывок с кромки. Возвращает точку приземления или INF — тогда это обычный рывок.
func leap(pid: int, from: Vector2, dir: Vector2) -> Vector2:
	var to: Vector2 = Land.jump(World, from, dir)
	if to == Vector2.INF:
		return to
	leaps.append({"pid": pid, "to": to, "at": now() + AIR})
	return to


func _landed(leap: Dictionary) -> void:
	var p: Dictionary = host.players.get(leap.pid, {})
	if p.is_empty() or int(p.get("hp", 0)) <= 0 or p.pos.distance_to(leap.to) > 110.0 or now() < int(p.get("land_at", 0)):
		return
	var hit: Array = host.gifts.nearby(leap.to, LAND_R).filter(func(id): return Land.level(host.enemies[id].pos) <= Land.level(leap.to))
	if hit.is_empty():
		return
	p.land_at = now() + LAND_CD
	host._all("c_world_pulse", [leap.to, LAND_R + 6.0, Color(0.8, 0.7, 0.5)])
	for eid in hit:
		if host.enemies.has(eid):
			host.skills.hit_enemy(leap.pid, eid, LAND_HIT, 0.0, {"slow": 1.5})


# ---------- валун ----------

func handle(pid: int, arg: String) -> void:
	var p: Dictionary = host.players[pid]
	var i := int(arg.get_slice(":", 1))
	if arg.begins_with("grove:"):
		preload("res://scripts/grove_rules.gd").act(host, pid, arg)
	elif arg.begins_with("road:"):
		if host.can_act(p):
			host.events.Road.act(host.events, pid, arg.get_slice(":", 1))
	elif arg.begins_with("boulder:"):
		if i < 0 or i >= Land.boulders.size() or rolling.has(i) or back_at.has(i) or p.pos.distance_to(Land.boulders[i].pos) > REACH:
			return
		rolling[i] = {"pid": pid, "at": Land.boulders[i].pos, "hit": []}
		host._all("c_land", ["roll", i, Land.boulders[i].end, Land.boulders[i].pos.distance_to(Land.boulders[i].end) / ROLL_SPEED])
	elif arg.begins_with("riddle:"):
		riddles.handle(pid, arg.get_slice(":", 1), int(arg.get_slice(":", 2)) if arg.count(":") > 1 else -1)
	elif arg.begins_with("lake:"):
		lake.handle(pid, arg.get_slice(":", 1), int(arg.get_slice(":", 2)) if arg.count(":") > 1 else -1)
	elif arg.begins_with("secret:"):
		secrets.handle(pid, arg.get_slice(":", 1), int(arg.get_slice(":", 2)) if arg.count(":") > 1 else -1)
	elif arg.begins_with("cache:"):
		_cache(pid, p, i)


func _roll(i: int, delta: float) -> void:
	var b: Dictionary = Land.boulders[i]
	var r: Dictionary = rolling[i]
	r.at = Vector2(r.at).move_toward(b.end, ROLL_SPEED * delta)
	for eid in host.gifts.nearby(r.at, ROLL_R + 12.0):
		var e: Dictionary = host.enemies.get(eid, {})
		if e.is_empty() or eid in r.hit or not host.players.has(r.pid) or e.pos.distance_to(r.at) > ROLL_R + float(Items.ENEMIES[e.kind].radius):
			continue
		r.hit.append(eid)
		host.skills.hit_enemy(r.pid, eid, ROLL_HIT, 0.0, {})
		if host.enemies.has(eid) and not host.fights.is_boss(e):
			e.stun_until = maxi(int(e.get("stun_until", 0)), Time.get_ticks_msec() + STUN)
	if Vector2(r.at).distance_to(b.end) < 1.0:
		rolling.erase(i)
		back_at[i] = now() + ROLL_BACK


## Новому игроку — какие валуны уже скатились.
func welcome(pid: int) -> void:
	secrets.welcome(pid)
	riddles.welcome(pid)
	lake.welcome(pid)
	for i in back_at:
		host._to(pid, "c_land", ["gone", i, Vector2.ZERO, 0.0])


# ---------- заросли ----------

func _hide(pid: int, t: int) -> void:
	var p: Dictionary = host.players[pid]
	var deep: bool = int(p.get("hp", 0)) > 0 and not Land.thicket(p.pos).is_empty()
	if deep and not p.has("grass_at"):
		p.grass_at = t
	elif not deep:
		p.erase("grass_at")
	var still: bool = deep and t - int(p.grass_at) >= SETTLE and t - maxi(int(p.get("loud_at", -QUIET)), int(p.get("hurt_at", -QUIET))) >= QUIET
	if still and not p.get("hidden", false):                  # вплотную к врагу не спрячешься
		still = not host.enemies.values().any(func(e): return int(e.hp) > 0 and e.pos.distance_to(p.pos) < SENSE)
	if still != bool(p.get("hidden", false)):
		p.hidden = still
		host._to(pid, "c_hero_effect", ["hidden" if still else "seen", 0.0, Vector2.ZERO])


## Враг не видит героя в зарослях, пока не подойдёт вплотную.
static func unseen(p: Dictionary, distance: float) -> bool:
	return p.get("hidden", false) and distance > SENSE


## Множитель первого удара из зарослей; любой удар выдаёт героя.
func ambush(pid: int) -> float:
	var p: Dictionary = host.players[pid]
	var t := now()
	p.loud_at = t
	if not p.get("hidden", false) or t < int(p.get("ambush_at", 0)):
		return 1.0
	p.ambush_at = t + AMBUSH_CD
	host._to(pid, "c_hero_effect", ["ambush", 0.0, Vector2.ZERO])
	return AMBUSH


# ---------- тайник в конце лаза ----------

func _cache(pid: int, p: Dictionary, i: int) -> void:
	if i < 0 or i >= Land.glades.size() or p.pos.distance_to(Land.glades[i].pos) > REACH:
		return
	var key := "glade:" + str(Land.glades[i].id)
	if key in p.get("firsts", []):
		host._to(pid, "c_announce", ["Этот тайник ты уже забрал.", Color.WHEAT])
		return
	var level := int(p.level)
	Progress.first(host, pid, key, "Тайная поляна", roundi(Rules.typical_xp(level) * 8.0))
	var coins := 40 + level * 6
	p.coins += coins
	var gear: Dictionary = Items.apply_level(Items.roll_drop(false, {"rare_find": 1.5}, 1, str(p.cls)), level)
	host.rewards.reserve(gear, p.pos + Vector2(0, 16), pid, 120, false)
	host._to(pid, "c_announce", ["Тайник: +%s и вещь рядом с тобой." % Items.format_coins(coins), Color(1, 0.85, 0.4)])
	host._all("c_world_pulse", [Land.glades[i].pos, 46.0, Color(1, 0.85, 0.4)])
	host._send_self(pid)
