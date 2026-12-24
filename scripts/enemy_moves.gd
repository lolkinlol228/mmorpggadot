extends RefCounted
## Хост: особые атаки врагов. Обычный удар остаётся в enemy_combat.gd, здесь — всё сверх него.
## Атака — это поза врага плюс набор зон (zone_shape.gd). Зона видна заранее и бьёт в свой момент.
##
## Как добавить атаку: строка в MOVES (кто, когда, как долго замах) и ветка в _build (какие зоны).

const Shape := preload("res://scripts/zone_shape.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
const Leaders := preload("res://scripts/leader_moves.gd")
const Burnt := preload("res://scripts/burnt_moves.gd")
const AREAS := [Burnt, preload("res://scripts/grove_moves.gd"), preload("res://scripts/bog_moves.gd"), preload("res://scripts/tract_moves.gd"), preload("res://scripts/sands_moves.gd"), preload("res://scripts/lake_moves.gd"), preload("res://scripts/sunken_moves.gd"), preload("res://scripts/sky_moves.gd"), preload("res://scripts/foundry_moves.gd")]   # атаки локаций: MOVES, can, build, finish, died, tick
const BOSSES := preload("res://scripts/boss_kinds.gd").STAGED   # бьют чаще и связками
# hp — доля здоровья, ниже которой атака открывается; range — расстояние до цели; cast, rec, cd — секунды; pose — сколько враг стоит, если зоны падают уже без него; mult — доля урона вида
const MOVES := {
	"slime_spit": {"who": "slime", "range": [25, 150], "pose": 0.25, "cast": 0.5, "rec": 0.15, "cd": 7.0, "mult": 0.8},
	"wasp_triple": {"who": "wasp", "range": [0, 62], "cast": 1.05, "rec": 0.25, "cd": 6.0, "mult": 0.7},
	"wasp_call": {"who": "wasp", "range": [0, 150], "cast": 0.9, "rec": 0.1, "cd": 60.0, "mult": 0.0},
	"boar_clods": {"who": "boar", "range": [15, 150], "cast": 0.45, "rec": 0.2, "cd": 6.0, "mult": 1.3},
	"wolf_grab": {"who": "wolf", "range": [0, 48], "cast": 0.4, "rec": 0.25, "cd": 8.0, "mult": 1.15},
	"wolf_howl": {"who": "wolf", "range": [0, 170], "pose": 0.4, "cast": 0.8, "rec": 0.05, "cd": 18.0, "mult": 0.0},
	"spider_pull": {"who": "spider", "range": [50, 125], "cast": 0.6, "rec": 0.2, "cd": 7.0, "mult": 0.4},
	"spider_drop": {"who": "spider", "range": [25, 120], "cast": 0.85, "rec": 0.3, "cd": 9.0, "mult": 1.2},
	"bear_smash": {"who": "bear", "range": [0, 72], "cast": 1.0, "rec": 0.35, "cd": 7.0, "mult": 1.6},
	"bear_roar": {"who": "bear", "hp": 0.6, "range": [0, 68], "cast": 0.8, "rec": 0.2, "cd": 11.0, "mult": 0.5},
	"bat_dive": {"who": "bat", "range": [30, 120], "cast": 0.55, "rec": 0.25, "cd": 6.0, "mult": 1.2},
	"bat_drain": {"who": "bat", "hp": 0.6, "range": [0, 38], "cast": 0.5, "rec": 0.2, "cd": 7.0, "mult": 1.1},
	"dead_shield": {"who": "undead", "role": "warrior", "range": [30, 150], "cast": 0.6, "rec": 0.25, "cd": 8.0, "mult": 0.8},
	"dead_fan": {"who": "undead", "role": "archer", "range": [0, 120], "cast": 0.75, "rec": 0.25, "cd": 7.0, "mult": 0.7},
	"dead_sky": {"who": "undead", "role": "archer", "range": [0, 170], "pose": 0.35, "cast": 0.7, "rec": 0.1, "cd": 8.0, "mult": 1.2},
	"dead_bones": {"who": "undead", "role": "necromancer", "range": [0, 150], "pose": 0.4, "cast": 0.8, "rec": 0.2, "cd": 8.0, "mult": 0.9},
	"dead_raise": {"who": "undead", "role": "necromancer", "range": [0, 170], "cast": 1.2, "rec": 0.15, "cd": 16.0, "mult": 0.0},
	"shell_hide": {"who": "shell", "hp": 0.75, "range": [0, 80], "cast": 1.4, "rec": 1.3, "cd": 12.0, "mult": 0.0},
	"shell_roll": {"who": "shell", "range": [45, 135], "cast": 0.75, "rec": 1.4, "cd": 8.0, "mult": 1.4},
	"ringer_deaf": {"who": "ringer", "range": [0, 80], "cast": 0.85, "rec": 0.25, "cd": 9.0, "mult": 1.4},
	"golem_clap": {"who": "golem", "range": [0, 92], "cast": 0.7, "rec": 0.15, "cd": 6.0, "mult": 1.8},
	"golem_charge": {"who": "golem", "hp": 0.7, "range": [60, 230], "cast": 0.95, "rec": 0.7, "cd": 9.0, "mult": 1.8},
	"golem_cracks": {"who": "golem", "hp": 0.7, "range": [0, 190], "pose": 0.45, "cast": 0.9, "rec": 0.18, "cd": 8.0, "mult": 1.5},
	"golem_rain": {"who": "golem", "hp": 0.7, "range": [0, 220], "pose": 0.4, "cast": 1.0, "rec": 0.15, "cd": 11.0, "mult": 1.2},
	"golem_wall": {"who": "golem", "hp": 0.35, "range": [30, 160], "pose": 0.35, "cast": 0.9, "rec": 0.06, "cd": 13.0, "mult": 1.1},
	"golem_core": {"who": "golem", "hp": 0.35, "range": [0, 120], "cast": 2.4, "rec": 0.12, "cd": 18.0, "mult": 1.6},
	"golem_fall": {"who": "golem", "hp": 0.35, "range": [0, 120], "cast": 1.3, "rec": 2.4, "cd": 12.0, "mult": 2.3},
	"warden_clapper": {"who": "warden", "range": [40, 150], "cast": 0.7, "rec": 0.3, "cd": 7.0, "mult": 1.6},
	"warden_shove": {"who": "warden", "range": [0, 66], "cast": 0.5, "rec": 0.24, "cd": 8.0, "mult": 1.1},
	"warden_waves": {"who": "warden", "hp": 0.7, "range": [0, 130], "pose": 0.45, "cast": 0.9, "rec": 0.45, "cd": 11.0, "mult": 1.25},
	"warden_chain": {"who": "warden", "hp": 0.7, "range": [85, 210], "cast": 0.85, "rec": 0.15, "cd": 10.0, "mult": 0.9},
	"warden_drips": {"who": "warden", "hp": 0.7, "range": [0, 220], "pose": 0.4, "cast": 0.9, "rec": 0.18, "cd": 12.0, "mult": 0.95},
	"warden_post": {"who": "warden", "hp": 0.35, "range": [0, 150], "cast": 0.8, "rec": 0.03, "cd": 22.0, "mult": 0.0},
	"warden_triple": {"who": "warden", "hp": 0.35, "range": [0, 62], "cast": 2.0, "rec": 2.0, "cd": 11.0, "mult": 1.4}}
const MINI_HP := 0.3             # малыши, призванные и поднятые: доля здоровья вида
const MINI_LIFE := 45000         # мс: забытый малыш исчезает сам
const SPLIT := 0.35              # как часто обычный слизень делится после смерти (вожак — всегда)
const RISE := 0.3                # как часто мертвец-воин встаёт снова
const BOULDER_LIFE := 9.0
const POST_R := 70.0             # Страж крепок, пока не отошёл от своего места

var host
var zones := {}                  # id -> зона, ещё не отзвучавшая
var _next := 0


func now() -> int:
	return Time.get_ticks_msec()


func list_for(e: Dictionary) -> Array:
	var own: Array = MOVES.keys().filter(func(id): return MOVES[id].who == e.kind and MOVES[id].get("role", e.get("role", "")) == e.get("role", ""))
	for a in AREAS:
		own += a.MOVES.keys().filter(func(id): return a.MOVES[id].who == e.kind)
	return own + Leaders.MOVES.keys().filter(func(id): return Leaders.MOVES[id].leader == e.get("leader", ""))


## Описание атаки: общей или коронной у вожака.
func info(id: String) -> Dictionary:
	var a = area(id)
	return MOVES[id] if MOVES.has(id) else (a.MOVES[id] if a != null else Leaders.MOVES.get(id, {}))


## Файл локации, в котором описана атака, или null.
func area(id: String):
	for a in AREAS:
		if a.MOVES.has(id):
			return a
	return null


# ---------- ход врага ----------

## Начать особую атаку, если пришло время. Вызывается, когда враг готов бить.
func try_start(e: Dictionary, pid: int, stats: Dictionary, distance: float, power: float) -> bool:
	var t := now()
	var boss: bool = e.kind in BOSSES
	if not e.has("move_at"):
		e.move_at = t + randi_range(1200, 3600)          # первые удары — обычные
		return false
	if t < int(e.move_at):
		return false
	var ready: Array = list_for(e).filter(func(id): return _can(id, e, distance, t))
	if ready.is_empty():
		return false
	if ready.size() > 1:
		ready.erase(e.get("last_move", ""))              # одну атаку дважды подряд не повторяет
	var part := float(e.hp) / float(e.max_hp)
	e.move_at = t + int((randi_range(2400, 3800) if boss else randi_range(3000, 5000)) * (0.75 if boss and part <= 0.35 else 1.0))
	if boss and part <= 0.7 and randf() < (0.6 if part <= 0.35 else 0.4):
		e.move_at = t + 1500                             # связка: вторая атака сразу за первой
	var crown: Array = ready.filter(func(id): return Leaders.MOVES.has(id))   # коронная атака вожака идёт первой
	start(ready.pick_random() if crown.is_empty() else crown[0], e, pid, stats, power)
	return true


func _can(id: String, e: Dictionary, distance: float, t: int) -> bool:
	var m: Dictionary = info(id)
	if t < int(e.get("move_cd", {}).get(id, 0)) or distance < float(m.range[0]) or distance > float(m.range[1]):
		return false
	if float(e.hp) > float(e.max_hp) * float(m.get("hp", 1.0)):
		return false
	if area(id) != null:
		return area(id).can(self, id, e)
	match id:
		"wasp_call":
			return not e.get("mini", false) and not e.get("called", false) and _mates(e, 220.0).is_empty()
		"wolf_howl":
			return not _mates(e, 220.0).is_empty()
		"dead_raise":
			return _mates(e, 260.0).filter(func(o): return o.get("mini", false)).size() < 2
		"warden_post":
			return e.pos.distance_to(e.home) <= POST_R
	return true


func _mates(e: Dictionary, radius: float) -> Array:
	return host.enemies.values().filter(func(o): return o != e and o.kind == e.kind and o.pos.distance_to(e.pos) <= radius and World.region_at(o.pos) == World.region_at(e.pos))


func start(id: String, e: Dictionary, pid: int, stats: Dictionary, power: float) -> void:
	var m: Dictionary = info(id)
	var t := now()
	var cast := float(m.cast)
	var aim: Vector2 = host.combat.predict(host.players[pid], cast)   # бьёт туда, где герой окажется: кружить бесполезно
	e.get_or_add("move_cd", {})[id] = t + int(float(m.cd) * 1000.0)
	e.last_move = id
	var dir: Vector2 = e.pos.direction_to(aim)
	if dir.is_zero_approx():
		dir = Vector2.LEFT
	e.facing = dir
	var pose := float(m.get("pose", cast))
	e.move = {"id": id, "until": t + int(pose * 1000.0), "stats": stats, "pid": pid, "aim": aim, "dir": dir,
		"dmg": maxi(1, roundi(float(stats.dmg) * power * float(m.mult)))}
	host._all("c_enemy_windup", [e.id, pose, aim, "cast:%d" % m.row if m.has("row") else "cast"])
	if MOVES.has(id):
		_build(id, e, aim, dir)
	elif area(id) != null:
		area(id).build(self, id, e, aim, dir, host.players[pid].pos)
	else:
		Leaders.build(self, id, e, aim, dir, host.players[pid].pos)


## Враг занят особой атакой (true — обычное поведение пропустить).
func tick(e: Dictionary) -> bool:
	if not e.has("move"):
		return false
	var mv: Dictionary = e.move
	var t := now()
	if mv.has("dash") and t >= int(e.get("held_until", 0)):
		var d: Dictionary = mv.dash
		e.pos = Vector2(d.from).lerp(d.to, clampf(float(t - int(d.at)) / maxf(1.0, float(d.ms)), 0.0, 1.0))
	if t < int(mv.until):
		return true
	var m: Dictionary = info(mv.id)
	e.erase("move")
	_finish(mv.id, e, mv)
	var rest := t + int(float(m.rec) * 1000.0)
	if e.kind in ["shell", "warden", "ringer"]:
		e.open_until = rest                              # после сильной атаки броня раскрыта
	else:
		e.recover_until = rest
	e.cd = float(mv.stats.cooldown) * (0.1 if e.kind in BOSSES else 0.35)   # особая атака идёт сверх обычных ударов, а не вместо них
	return true


## Атаку сбили или враг потерял цель: ещё не упавшие зоны исчезают.
func cancel(e: Dictionary) -> void:
	if not e.has("move"):
		return
	e.erase("move")
	e.erase("guard")
	host._all("c_enemy_windup", [e.id, 0.0, e.pos, "cancel"])
	drop_zones(e.id)


func drop_zones(eid: int) -> void:
	var gone := []
	for id in zones.keys():
		if int(zones[id].eid) == eid and not zones[id].get("landed", false):
			gone.append(id)
			zones.erase(id)
	if not gone.is_empty():
		host._all("c_zone_end", [gone])


# ---------- атаки ----------

func _zone(e: Dictionary, shape: String, at: Vector2, warn: float, args: Dictionary) -> Dictionary:
	_next += 1
	var z := {"id": _next, "eid": e.id, "shape": shape, "pos": at, "warn": warn, "r": 30.0, "dir": Vector2.RIGHT}
	z.merge(args, true)
	host._all("c_zone", [z.duplicate()])
	z.at = now() + int(warn * 1000.0)
	z.end = int(z.at) + int(float(z.get("stay", 0.0)) * 1000.0)
	z.dmg = int(z.get("dmg", e.move.dmg if e.has("move") else 0))
	zones[_next] = z
	return z


func _build(id: String, e: Dictionary, aim: Vector2, dir: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"slime_spit":
			host._all("c_shot", [o, aim, "goo", 0.0])
			_zone(e, "circle", aim, 0.7, {"r": 24.0, "stay": 3.2, "look": "goo", "fx": {"slow": 1.0}})
		"wasp_triple":
			for i in 3:
				_zone(e, "line", o, 0.45 + 0.28 * i, {"dir": dir.rotated([-0.42, 0.42, 0.0][i]), "r": 68.0, "width": 7.0, "look": "arrow", "melee": true})
		"wolf_grab":
			_zone(e, "line", o, cast, {"dir": dir, "r": 54.0, "width": 11.0, "look": "blood", "melee": true, "fx": {"root": 0.9}})
		"spider_pull":
			_zone(e, "line", o, cast, {"dir": dir, "r": 132.0, "width": 7.0, "look": "web", "fx": {"pull": 62.0}})
		"spider_drop":
			var to := path(e, aim)
			_dash(e, to, 0.35, cast - 0.35)
			_zone(e, "circle", to, cast, {"r": 30.0, "look": "web", "melee": true})
		"bear_smash":
			_zone(e, "circle", o + dir * 38.0, cast, {"r": 44.0, "look": "rock", "melee": true})
		"bear_roar":
			_zone(e, "circle", o, cast, {"r": 74.0, "look": "sound", "fx": {"push": 52.0}})
		"bat_dive":
			var to := path(e, o + dir * 130.0)
			_zone(e, "line", o, cast, {"dir": dir, "r": maxf(40.0, o.distance_to(to)), "width": 11.0, "look": "sound", "melee": true})
			_dash(e, to, 0.2, cast - 0.2)
		"bat_drain":
			_zone(e, "circle", o + dir * 16.0, cast, {"r": 27.0, "look": "blood", "melee": true, "fx": {"drain": 0.15}})
		"dead_sky":
			_zone(e, "circle", aim, 1.15, {"r": 30.0, "look": "arrow"})
		"dead_bones":
			_zone(e, "ring", aim, 1.05, {"r": 60.0, "inner": 24.0, "look": "bone"})
		"shell_hide":
			e.guard = {"until": now() + int(cast * 1000.0), "front": 0.12, "back": 0.12, "dir": dir}
			_guard_view(e, cast, PI)
		"shell_roll", "golem_charge":
			var boss := id == "golem_charge"
			var to := path(e, o + dir * (230.0 if boss else 145.0))
			var stone := _boulder_on(o, to) if boss else {}
			if not stone.is_empty():
				to = o + dir * maxf(8.0, (Vector2(stone.pos) - o).dot(dir) - 20.0)
			e.move.wall = boss and (not stone.is_empty() or o.distance_to(to) < 190.0)
			_zone(e, "line", o, cast, {"dir": dir, "r": maxf(40.0, o.distance_to(to) + 14.0), "width": 26.0 if boss else 15.0, "look": "rock", "melee": true,
				"fx": {"push": 40.0}})
			_dash(e, to, 0.28, cast)
			e.move.until += 280
		"ringer_deaf":
			_zone(e, "circle", o, cast, {"r": 80.0, "look": "sound", "fx": {"silence": 2.0}})
		"golem_clap":
			_zone(e, "cone", o, cast, {"dir": dir, "r": 98.0, "half": 0.62, "look": "rock", "melee": true})
		"golem_cracks":
			var heroes := targets(e, 240.0)
			for i in 3:
				var to: Vector2 = host.players[heroes[i % heroes.size()]].pos if not heroes.is_empty() else aim
				var d: Vector2 = o.direction_to(to).rotated(0.0 if i < heroes.size() else [0.0, 0.4, -0.4][i])
				var stone := _boulder_on(o, o + d * 180.0)          # трещину останавливает валун: за ним безопасно
				_zone(e, "line", o, cast + 0.25 * i, {"dir": d, "r": 180.0 if stone.is_empty() else maxf(20.0, o.distance_to(stone.pos)), "width": 10.0, "look": "hit"})
		"golem_rain", "warden_drips":
			var heroes := targets(e, 260.0)
			var boss := id == "golem_rain"
			for i in 7:
				var at: Vector2 = host.players[heroes[i % heroes.size()]].pos if not heroes.is_empty() else aim
				if i >= heroes.size():
					at += Vector2.from_angle(randf() * TAU) * randf_range(30.0, 85.0)
					if World.region_at(at) != World.region_at(o) or World.blocked(at, 4.0) or Sites.is_safe(World, at):
						continue
				_zone(e, "circle", at, cast + 0.18 * i, {"r": 24.0 if boss else 20.0, "look": "rock" if boss else "spark"})
		"golem_wall":
			var side := dir.orthogonal()
			for i in 5:
				var at := aim + dir * 34.0 + side * 24.0 * (i - 2)
				if World.region_at(at) == World.region_at(o) and not World.blocked(at, 4.0):
					_zone(e, "circle", at, cast, {"r": 14.0, "stay": 3.4, "look": "rock", "fx": {"push": 18.0}})
		"golem_core":
			e.guard = {"until": now() + int(cast * 1000.0), "front": 0.1, "back": 1.6, "dir": dir}
			_guard_view(e, cast, 2.2)
			_zone(e, "circle", o, cast, {"r": 66.0, "look": "sound", "fx": {"push": 40.0}})
		"golem_fall":
			_zone(e, "line", o, cast, {"dir": dir, "r": 132.0, "width": 34.0, "look": "rock"})
		"warden_clapper":
			_zone(e, "line", o, cast, {"dir": dir, "r": 152.0, "width": 13.0, "look": "sound", "melee": true})
		"warden_shove":
			_zone(e, "cone", o, cast, {"dir": dir, "r": 74.0, "half": 0.8, "look": "chain", "melee": true, "fx": {"push": 70.0}})
		"warden_waves":
			for i in 3:
				_zone(e, "ring" if i > 0 else "circle", o, cast + 0.42 * i, {"r": 48.0 + 42.0 * i, "inner": 6.0 + 42.0 * i, "look": "sound"})
		"warden_chain":
			_zone(e, "line", o, cast, {"dir": dir, "r": 215.0, "width": 9.0, "look": "chain", "fx": {"pull": 130.0}})
		"warden_triple":
			for i in 3:
				_zone(e, "cone", o, [0.6, 1.1, 2.0][i], {"dir": dir.rotated([-0.5, 0.5, 0.0][i]), "r": 66.0 if i < 2 else 84.0, "half": 1.0, "look": "hit", "melee": true})


## Замах окончен: выстрелы, призывы, усиления.
func _finish(id: String, e: Dictionary, mv: Dictionary) -> void:
	var dir: Vector2 = mv.dir
	for a in AREAS:
		a.finish(self, id, e, mv)
	match id:
		"wasp_call":
			e.called = true
			for side in [-1, 1]:
				spawn_mini("wasp", e.pos + Vector2(18 * side, -6), e, "warrior", int(mv.pid))
		"boar_clods", "dead_fan":
			for a in [-0.3, 0.0, 0.3]:
				host.shots.enemy_shot(e.id, e.pos, e.pos + dir.rotated(a) * 110.0, int(mv.dmg), "clod" if id == "boar_clods" else "arrow")
		"dead_shield":
			host.shots.enemy_shot(e.id, e.pos, e.pos + dir * 120.0, int(mv.dmg), "shield")
		"wolf_howl":
			for o in _mates(e, 220.0) + [e]:
				o.haste_until = now() + 5000
				host.combat.provoked(o, int(mv.pid))
			host._all("c_world_pulse", [e.pos, 60.0, Color(0.7, 0.8, 1.0)])
		"dead_raise":
			spawn_mini("undead", Sites.open_point(World, e.pos + dir.orthogonal() * 26.0), e, "warrior", int(mv.pid))
		"golem_charge":
			if mv.get("wall", false):                        # врезался в валун или край круга
				e.stun_until = now() + 1800
				host._all("c_world_pulse", [e.pos + dir * 24.0, 44.0, Color(0.75, 0.66, 0.5)])
				for z in _boulders():
					if e.pos.distance_to(z.pos) < 60.0:
						zones.erase(z.id)
						host._all("c_zone_end", [[z.id]])
		"golem_fall":
			e.guard = {"until": now() + 2400, "front": 1.5, "back": 1.5, "dir": dir}
		"warden_post":
			e.guard = {"until": now() + 8000, "front": 0.35, "back": 0.6, "dir": dir, "post": e.home}
			_guard_view(e, 8.0, PI)


func _dash(e: Dictionary, to: Vector2, seconds: float, after: float) -> void:
	e.move.dash = {"from": e.pos, "to": to, "at": now() + int(after * 1000.0), "ms": int(seconds * 1000.0)}


## Последняя точка на прямой, куда враг может дойти, не застряв и не покинув свою локацию.
func path(e: Dictionary, to: Vector2) -> Vector2:
	var out: Vector2 = e.pos
	if now() < int(e.get("held_until", 0)):
		return out                                          # из каменного кольца не выпрыгнуть
	var fly: bool = e.get("fly", false)
	var r := float(Items.ENEMIES[e.kind].radius) * 0.5
	var steps := ceili(out.distance_to(to) / 5.0)
	var step := (to - out) / maxf(1.0, steps)
	for i in steps:
		var p := out + step
		if World.region_at(p) != World.region_at(e.home) or Sites.is_safe(World, p, 24.0) or (not fly and World.blocked(p, r)):
			break
		if Sites.MINE.has_point(out) and Sites.mine_wall_between(out, p):
			break
		out = p
	return out


func targets(e: Dictionary, radius: float) -> Array:
	return host.players.keys().filter(func(pid):
		var p: Dictionary = host.players[pid]
		return p.has("hp") and int(p.hp) > 0 and p.pos.distance_to(e.pos) <= radius and World.region_at(p.pos) == World.region_at(e.pos))


# ---------- валуны Голема ----------

## Брошенный камень остаётся лежать. В него Голем врезается, за ним не достают трещины.
func boulder(e: Dictionary, at: Vector2, life := BOULDER_LIFE) -> void:
	_zone(e, "circle", at, 0.0, {"r": 11.0, "stay": life, "look": "rock", "stone": true, "dmg": 0})


func _boulders() -> Array:
	return zones.values().filter(func(z): return z.get("stone", false))


func _boulder_on(from: Vector2, to: Vector2) -> Dictionary:
	var best := {}
	for z in _boulders():
		if Geometry2D.get_closest_point_to_segment(z.pos, from, to).distance_to(z.pos) <= 20.0 and (best.is_empty() or from.distance_to(z.pos) < from.distance_to(best.pos)):
			best = z
	return best


# ---------- защита ----------

func _guard_view(e: Dictionary, seconds: float, half: float) -> void:
	_next += 1
	host._all("c_zone", [{"id": _next, "eid": e.id, "shape": "circle", "pos": e.pos, "warn": seconds, "r": float(Items.ENEMIES[e.kind].radius) + 8.0,
		"half": half, "dir": e.facing, "look": "guard"}])


## Множитель урона по врагу: закрытое ядро, панцирь, упавший Голем.
func guard(e: Dictionary, from: Vector2) -> float:
	if e.kind == "boss_severin" and not preload("res://scripts/foundry.gd").in_pit(from):
		return 0.0                                       # сверху, через решётку, его закрывает колокол
	if not e.has("guard"):
		return 1.0
	var g: Dictionary = e.guard
	if now() >= int(g.until) or (g.has("post") and e.pos.distance_to(g.post) > POST_R):
		e.erase("guard")
		return 1.0
	return float(g.front) if Vector2(g.dir).dot(e.pos.direction_to(from)) >= cos(float(g.get("half", 2.2))) else float(g.back)


# ---------- малыши, призывы, вторая жизнь ----------

func spawn_mini(kind: String, at: Vector2, from: Dictionary, role := "warrior", target := -1) -> Dictionary:
	var eid: int = host.host_enemies.spawn_at(kind, at, maxi(1, int(from.get("level", 1)) - int(role != "image")), role, true)   # отражение не выдаёт себя уровнем
	var e: Dictionary = host.enemies[eid]
	e.home = from.get("home", at)
	e.roam = float(from.get("roam", 150.0))
	e.expires = now() + MINI_LIFE
	if target != -1:
		host.combat.provoked(e, target)
	return e


func died(e: Dictionary) -> void:
	drop_zones(e.id)
	if e.get("role", "") == "image":
		preload("res://scripts/sands_moves.gd").burst(self, e)
	if e.get("mini", false):
		return
	for a in AREAS:
		a.died(self, e)
	if e.kind == "slime" and (e.has("leader") or randf() < SPLIT):
		for side in [-1, 1]:
			spawn_mini("slime", Sites.open_point(World, e.pos + Vector2(14 * side, 4)), e, "warrior", int(e.get("target", -1)))
	elif e.kind == "undead" and e.get("role", "") == "warrior" and randf() < RISE:
		_zone(e, "circle", e.pos, 1.8, {"r": 15.0, "look": "rise", "dmg": 0, "rise": e.duplicate()})


# ---------- зоны ----------

func update() -> void:
	host.combat.track()
	var t := now()
	for id in zones.keys():
		if not zones.has(id):
			continue
		var z: Dictionary = zones[id]
		if t < int(z.at):
			continue
		if not z.get("landed", false):
			z.landed = true
			z.next = t + 400
			_land(z, int(z.dmg), z.get("fx", {}))
			host.fights.landed(z)
			if z.has("rise"):
				spawn_mini("undead", z.pos, z.rise)
		elif t >= int(z.get("next", 0)) and (z.has("fx") or z.get("pulse", false)):
			z.next = t + 400
			_land(z, int(z.dmg) / 3 if z.get("pulse", false) else 0, z.get("fx", {}))                                  # лужа вяжет, стена выталкивает
		if t >= int(z.end):
			zones.erase(id)
	for e in host.enemies.values():
		if float(e.get("nap", 0.0)) > 0.0:                      # спит вдали от героев (host_enemies.gd)
			continue
		for a in AREAS:
			a.tick(host, e)
		if e.has("expires") and t >= int(e.expires) and int(e.get("alert_until", 0)) < t:
			host.host_enemies.despawn(int(e.id))


func _land(z: Dictionary, dmg: int, fx: Dictionary) -> void:
	if dmg <= 0 and fx.is_empty():
		return
	var region := World.region_at(z.pos)
	for pid in host.players.keys():
		var p: Dictionary = host.players.get(pid, {})
		if int(p.get("hp", 0)) <= 0 or not Shape.hits(z, p.pos) or World.region_at(p.pos) != region or Sites.is_safe(World, p.pos):
			continue
		if Sites.MINE.has_point(p.pos) and Sites.mine_wall_between(z.pos, p.pos):
			continue
		if (z.has("hall") or z.has("wet")) and preload("res://scripts/sunken_moves.gd").spares(host, z, p.pos):
			continue
		if z.get("flash", false) and Vector2(p.get("facing", Vector2.ZERO)).dot(p.pos.direction_to(z.pos)) < 0:
			continue
		var landed := dmg <= 0 and now() >= int(p.get("invuln_until", 0))
		if dmg > 0:
			var before := int(p.hp)
			host._hurt_player(pid, dmg, int(z.eid), "melee" if z.get("melee", false) else "ranged")
			landed = int(p.hp) < before                        # рывок, уклонение и парирование спасают и от последствий
		if landed and int(p.hp) > 0:
			_effects(pid, p, z, fx, int(z.eid))


func _effects(pid: int, p: Dictionary, z: Dictionary, fx: Dictionary, eid: int) -> void:
	if fx.is_empty():
		return
	var resist := clampf(1.0 - float(host.gifts.mod(pid, "cc_resist")), 0.0, 1.0)
	var from: Vector2 = host.enemies[eid].pos if host.enemies.has(eid) and float(z.get("stay", 0.0)) <= 0.0 else z.pos
	for key in fx:
		var value := float(fx[key])
		match key:
			"burn":                                          # пятна рядом жгут один раз, а не каждое
				Burnt.scorch(host, pid, int(value), eid)
			"blow":                                          # ветер несёт, за краем страховка
				host.land.riddles.sky.blow(pid, z.dir, value)
			"air":
				host.land.riddles.sunken.drain(pid, value)
			"bubble":                                        # висит в пузыре утопца, зато дышит
				host.land.riddles.sunken.hold(pid, value * resist)
				host._to(pid, "c_hero_effect", ["root", value * resist, Vector2.ZERO])
			"steal":
				Burnt.steal(host, pid, host.enemies.get(eid, {}))
			"drain":
				var e: Dictionary = host.enemies.get(eid, {})
				if not e.is_empty():
					e.hp = mini(int(e.max_hp), int(e.hp) + roundi(float(e.max_hp) * value))
					host._all("c_enemy_hit", [eid, e.hp, 0, false])
			"push", "pull":
				var away := from.direction_to(p.pos) if from.distance_to(p.pos) > 1.0 else Vector2.DOWN
				var length := value * resist if key == "push" else minf(value, maxf(0.0, from.distance_to(p.pos) - 26.0)) * resist
				if length > 1.0:
					host._to(pid, "c_hero_effect", ["shove", 0.2, away * (length if key == "push" else -length)])
			_:
				if key == "disarm":
					p.disarmed_until = now() + int(value * resist * 1000.0)
				if key == "silence":
					p.silenced_until = now() + int(value * resist * 1000.0)
				if value * resist > 0.05:
					host._to(pid, "c_hero_effect", [key, value * resist, Vector2.ZERO])
