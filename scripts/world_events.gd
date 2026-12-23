extends RefCounted
## Хост: события, которые случаются сами, по одному за раз, там, где сейчас есть герои.
##   gold — золотой слизень: не дерётся, убегает и роняет монеты;
##   star — падающая звезда: стоять рядом, пока она остывает, а на свет сбегаются звери;
##   fire — пожар в Сгоревшем квартале: воду из колодца на очаги, пока не разрослись (burnt_host.gd);
##   rift — разлом: Тень повторяет удары героя, правила боя меняются трижды (rift_host.gd);
##   pier — набег на Пристань: три волны и вожак, нельзя подпустить врагов к причалу.
## Проиграть можно, потерять от этого нельзя ничего.

const Sites := preload("res://scripts/adventure_sites.gd")
const Road := preload("res://scripts/road_events.gd")
var hunt_at := 0
const FIRST := 240.0                 # секунд до первого события после входа в мир
const GAP := [420.0, 660.0]
const XP := {"caravan": 12, "hunt": 9, "trader": 0, "fog": 12, "packs": 9, "gold": 5, "star": 10, "pier": 15, "fire": 13, "rift": 18}        # награда в «врагах» уровня места
const COINS := {"caravan": 16, "hunt": 10, "trader": 0, "fog": 12, "packs": 10, "gold": 14, "star": 9, "pier": 14, "fire": 14, "rift": 16}     # медяков за уровень места
const FIELDS := ["meadow", "forest", "highlands", "burnt", "grove", "lake", "swamp", "tract", "sands"]
const NAMES := {"caravan": "Караван", "hunt": "Охота по следам", "fog": "Чужаки в тумане", "packs": "Спор вожаков", "trader": "Бродячий торговец", "gold": "Золотой слизень", "star": "Падающая звезда", "pier": "Набег на Пристань", "fire": "Пожар", "rift": "Разлом"}
const GOLD_TIME := 55.0
const GOLD_SPEED := 108.0            # шагом почти не догнать, бегом можно
const STAR_FALL := 22.0              # столько летит: успеть добежать
const STAR_R := 72.0
const STAR_COOL := 40.0              # столько секунд рядом должен быть хоть один герой
const STAR_TIME := 150.0
const STAR_WAVE := 10.0
const PIER_LEVEL := 5
const RIFT_LEVEL := 3                # новичку Тень не по силам
const PIER_TIME := 260.0
const PIER_WAVES := [["wolf", "wolf", "spider"], ["spider", "wolf", "spider", "wolf"], ["bear", "wolf", "spider"]]
const PIER_BREAK := 3.0              # прочность, которую один враг ломает за секунду, пока его никто не отвлёк
const PIER_R := 52.0

var host:
	set(value):
		host = value
		rift.host = value
var rift = preload("res://scripts/rift_host.gd").new()
var event := {}
var last := ""
var wait := FIRST
var foes := []                       # враги, которых привело событие
var leftovers := 0.0
var send_in := 0.0


func tick(delta: float) -> void:
	_tidy(delta)
	if event.is_empty():
		wait -= delta
		if wait <= 0.0:
			wait = 20.0                                  # никого нет в поле — спросим позже
			begin()
		return
	event.left = float(event.left) - delta
	match str(event.kind):
		"gold": _gold()
		"hunt", "caravan", "trader", "packs", "fog": Road.tick(self, delta)
		"star": _star(delta)
		"pier": _pier(delta)
		"fire": host.burnt.fire_tick(event, delta)
		"rift": rift.tick(event, delta)
	send_in -= delta
	if send_in <= 0.0 and not event.is_empty():
		send_in = 0.5
		_send()


## Случайное событие рядом со случайным героем; дважды подряд одно и то же не идёт.
func begin(kind := "", pid := -1) -> bool:
	if not event.is_empty():
		return false
	var heroes: Array = host.players.keys().filter(func(id): return int(host.players[id].hp) > 0 and World.region_at(host.players[id].pos) in FIELDS)
	if pid < 0:
		if heroes.is_empty():
			return false
		pid = heroes.pick_random()
	var p: Dictionary = host.players[pid]
	var region: String = World.region_at(p.pos)
	var pool := ["gold", "star"]
	if heroes.any(func(id): return World.region_at(host.players[id].pos) == "forest" and int(host.players[id].level) >= PIER_LEVEL):
		pool.append("pier")
	if heroes.any(func(id): return World.region_at(host.players[id].pos) == "burnt"):
		pool.append("fire")
	if region in FIELDS and int(p.level) >= RIFT_LEVEL:
		pool.append("rift")
	if int(p.level) >= 3:
		pool.append_array(Road.KINDS)
	pool.erase(last)
	if kind == "":
		kind = pool.pick_random()
	if not NAMES.has(kind):
		return false
	if kind in ["pier", "fire"]:
		region = "forest" if kind == "pier" else "burnt"
	elif region not in FIELDS:
		return false
	var at: Vector2 = Sites.CAMPS.east if kind == "pier" else host.burnt.Quarter.WELL if kind == "fire" else spot(p.pos, region, 150.0, 450.0, rift.R + 60.0) if kind == "rift" else spot(p.pos, region, 150.0, 300.0)
	if at == Vector2.INF:
		return false
	last = kind
	_clear_foes()
	event = {"kind": kind, "region": region, "pos": at, "level": level_of(region), "phase": 0, "progress": 0.0, "left": 0.0, "t": 0.0, "eid": -1}
	if kind in Road.KINDS and not Road.begin(self):
		event = {}
		return false
	match kind:
		"gold":
			event.left = GOLD_TIME
			event.eid = host.host_enemies.spawn_at("slime", at, int(event.level))
			var e: Dictionary = host.enemies[event.eid]
			e.gold = true
			e.max_hp = int(e.max_hp) * 3
			e.hp = e.max_hp
			host._all("c_enemy_elite", [e.id, e.hp, e.max_hp, false])
		"star":
			event.left = STAR_FALL
		"fire":
			host.burnt.fire_begin(event)
		"rift":
			rift.begin(event, int(p.level))
		"pier":
			event.left = PIER_TIME
			event.progress = 1.0
			event.t = 6.0
			Sites.siege = true
	host._all("c_announce", ["⚡ %s! %s." % [NAMES[kind], World.regions[region].name], Color(1.0, 0.85, 0.4)])
	_send()
	return true


## Открытая точка неподалёку, не в поселении и не в воде.
## clear — сколько места нужно до перехода в другую местность: из боя нельзя вывалиться случайно.
func spot(near_to: Vector2, region: String, from: float, to: float, clear := 0.0) -> Vector2:
	for i in 144:
		var at := near_to + Vector2.from_angle(randf() * TAU) * randf_range(from, to)
		if World.region_at(at) == region and World.region_rect(at).grow(-130.0).has_point(at) and at.distance_to(Sites.CAMPS.east) > 170.0 \
				and not World.in_town(at, 60.0) and not (clear > 0.0 and World.exits.any(func(x): return x.rect.grow(clear).has_point(at))) \
				and _open(at, region) and _reachable(near_to, at, region):
			return at
	return Vector2.INF


## Поляна: вокруг почти нет деревьев, скал и воды — событие видно, и есть где драться.
func _open(at: Vector2, region: String) -> bool:
	if World.blocked(at, 14.0) or Sites.water(at):
		return false
	var free := 0
	for i in 16:
		var p := at + Vector2.from_angle(TAU * i / 16.0) * (32.0 if i % 2 else 64.0)
		free += int(World.region_at(p) == region and not World.blocked(p, 8.0) and not Sites.water(p))
	return free >= 12


## Дойти можно: путь по сетке врагов есть. Если сам герой стоит в тесноте, верим поляне.
func _reachable(from: Vector2, at: Vector2, region: String) -> bool:
	var g: AStarGrid2D = host.nav.grid(region)
	var a := Vector2i((from - g.offset).round() / g.cell_size)
	var b := Vector2i((at - g.offset).round() / g.cell_size)
	if not g.is_in_boundsv(a) or not g.is_in_boundsv(b) or g.is_point_solid(b):
		return false
	return g.is_point_solid(a) or not g.get_id_path(a, b).is_empty()


## Уровень места: средний у его лагерей.
func level_of(region: String) -> int:
	var sum := 0.0
	var count := 0
	for c in World.zones.get("camps", []):
		if World.region_at(Vector2(c.x, c.y)) == region:
			sum += float(c.get("level", host.combat.level_of(str(c.kind))))
			count += 1
	return maxi(1, roundi(sum / count)) if count > 0 else 1


func _kinds(region: String) -> Array:
	var out := []
	for c in World.zones.get("camps", []):
		if World.region_at(Vector2(c.x, c.y)) == region and c.kind not in out and c.kind not in ["undead", "arsonist", "boss_pike", "boss_mushroom", "boss_bog_mother", "boss_ataman", "boss_mirror", "boss_choir", "jellyfish", "boss_stormbird", "boss_severin"]:
			out.append(str(c.kind))
	return out if not out.is_empty() else ["slime"]


## Живые герои у места события.
func near(radius: float) -> Array:
	return host.players.keys().filter(func(id): return int(host.players[id].hp) > 0 and World.region_at(host.players[id].pos) == event.region and host.players[id].pos.distance_to(event.pos) <= radius)


func _foe(kind: String, at: Vector2, level := 0) -> Dictionary:
	var e: Dictionary = host.enemies[host.host_enemies.spawn_at(kind, at, level if level > 0 else int(event.level))]
	e.home = event.pos
	e.roam = 30.0
	e.leash = 300.0                                      # рождаются вдали от места: иначе сочли бы, что убежали
	foes.append(e.id)
	return e


func alive() -> int:
	return foes.filter(func(id): return host.enemies.has(id)).size()


# ---------- золотой слизень ----------

func _gold() -> void:
	if not host.enemies.has(event.eid):
		finish(false, "Золотой слизень пропал.")
		return
	event.pos = host.enemies[event.eid].pos
	event.progress = clampf(event.left / GOLD_TIME, 0.0, 1.0)
	if event.left <= 0.0:
		host._all("c_world_pulse", [event.pos, 60.0, Color(1.0, 0.85, 0.3)])
		var eid: int = event.eid
		finish(false, "Золотой слизень ушёл под землю.")
		host.host_enemies.despawn(eid)


## Бежит от ближайшего героя туда, где просторнее, и теряет монеты.
func run(e: Dictionary, k: Dictionary, delta: float) -> void:
	var scare := Vector2.INF
	var close := 210.0
	for p in host.players.values():
		var d: float = p.pos.distance_to(e.pos)
		if int(p.hp) > 0 and World.region_at(p.pos) == World.region_at(e.pos) and d < close:
			close = d
			scare = p.pos
	if scare == Vector2.INF or int(e.get("stun_until", 0)) > Time.get_ticks_msec():
		return
	e.turn = float(e.get("turn", 0.0)) - delta
	if e.turn <= 0.0:
		e.turn = 0.35
		e.run = _escape(e, scare)
	var slow: float = float(e.get("slow_factor", 0.5)) if int(e.get("slow_until", 0)) > Time.get_ticks_msec() else 1.0
	host._step(e, e.run * GOLD_SPEED * slow * delta, k)
	e.leak = float(e.get("leak", 0.0)) + delta
	if e.leak >= 1.6:
		e.leak = 0.0
		host.drop(Items.make_coins(maxi(1, int(e.level))), e.pos)


func _escape(e: Dictionary, scare: Vector2) -> Vector2:
	var best := -INF
	var out := Vector2.RIGHT
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		var score: float = d.dot(scare.direction_to(e.pos)) * 1.2 + d.dot(e.get("run", Vector2.ZERO)) * 0.5
		for step in [20.0, 45.0, 80.0]:
			var at: Vector2 = e.pos + d * step
			if World.region_at(at) != World.region_at(e.pos) or World.blocked(at, 7.0) or Sites.is_safe(World, at, 24.0):
				score -= 2.0 - step / 80.0
				break
		if score > best:
			best = score
			out = d
	return out


## Враг убит: поимка слизня считается сразу.
func killed(e: Dictionary, party: Array) -> void:
	if e.get("gold", false) and not event.is_empty() and event.eid == e.id:
		finish(true, "Золотой слизень пойман!", party)
	Road.killed(self, e, party)
	rift.killed(e, party)


# ---------- падающая звезда ----------

func _star(delta: float) -> void:
	if int(event.phase) == 0:
		event.progress = 1.0 - clampf(event.left / STAR_FALL, 0.0, 1.0)
		if event.left <= 0.0:
			event.phase = 1
			event.left = STAR_TIME
			event.progress = 0.0
			host._all("c_world_pulse", [event.pos, 110.0, Color(0.7, 0.9, 1.0)])
			_send()
		return
	if not near(STAR_R).is_empty():
		event.progress = minf(1.0, float(event.progress) + delta / STAR_COOL)
	event.t = float(event.t) - delta
	var heroes := near(260.0).size()
	if event.t <= 0.0 and heroes > 0 and alive() < 4 + 2 * heroes:
		event.t = STAR_WAVE
		for i in 1 + heroes:
			var at := spot(event.pos, event.region, 120.0, 175.0)
			if at != Vector2.INF:
				_foe(_kinds(event.region).pick_random(), at)
	if float(event.progress) >= 1.0:
		finish(true, "Звезда остыла. В ней нашлось звёздное железо!", near(200.0))
	elif event.left <= 0.0:
		finish(false, "Звезда рассыпалась: рядом никого не было.")


# ---------- набег на Пристань ----------

func _pier(delta: float) -> void:
	var here := near(320.0)
	if alive() == 0:
		event.t = float(event.t) - delta
		if event.t <= 0.0:
			if int(event.phase) >= PIER_WAVES.size():
				finish(true, "Пристань устояла!", here)
				return
			_wave(int(event.phase), maxi(1, here.size()))
			event.phase = int(event.phase) + 1
			event.t = 4.0
			_send()
	for id in foes:
		var e: Dictionary = host.enemies.get(id, {})
		if e.is_empty() or e.pos.distance_to(event.pos) > PIER_R + 30.0:
			continue
		if host.enemy_gift_ai.target(e, Items.ENEMIES[e.kind]) == -1:     # занят боем с героем — причал не ломает
			event.progress = float(event.progress) - PIER_BREAK * 0.01 * delta
	if float(event.progress) <= 0.0:
		finish(false, "Пристань разграблена. Рыбаки починят её и позовут снова.")
	elif event.left <= 0.0:
		finish(false, "Стая ушла с добычей.")


func _wave(index: int, heroes: int) -> void:
	var kinds: Array = PIER_WAVES[index].duplicate()
	for i in (heroes - 1) * 2:
		kinds.append(["wolf", "spider"][i % 2])
	for i in kinds.size():
		var at: Vector2 = event.pos
		for attempt in 200:
			at = event.pos + Vector2.from_angle(randf() * TAU) * randf_range(190.0, 250.0)
			if World.region_at(at) == event.region and not World.blocked(at, 14.0) and not Sites.water(at):
				break
		var e := _foe(kinds[i], at)
		e.roam = PIER_R
		if index == PIER_WAVES.size() - 1 and i == 0:
			e.leader = "Вожак набега"
			e.elite = true
			host.combat.leader(e)
			host._all("c_enemy_elite", [e.id, e.hp, e.max_hp])
			host._all("c_enemy_level", [e.id, int(e.level)])
	host._all("c_announce", ["Пристань: волна %d из %d" % [index + 1, PIER_WAVES.size()], Color(1.0, 0.7, 0.4)])


# ---------- итог ----------

func finish(won: bool, text: String, party: Array = []) -> void:
	var done := event
	if done.kind == "rift":
		rift.close(done)
	event = {}
	wait = randf_range(GAP[0], GAP[1])
	Sites.siege = false
	if done.kind in Road.KINDS:
		_clear_foes()
	leftovers = 0.0 if done.kind == "pier" else 40.0      # у причала снова безопасно: остатки стаи уходят сразу
	host._all("c_event", [{}])
	host._all("c_announce", [text, Color(1.0, 0.85, 0.4) if won else Color(0.75, 0.75, 0.8)])
	if won:
		for pid in party:
			if host.players.has(pid):
				_reward(done, pid)


func _reward(done: Dictionary, pid: int) -> void:
	var p: Dictionary = host.players[pid]
	var lvl := mini(int(p.level), int(done.level) + 5)     # лёгкое место сильному герою даёт немного
	var xp := roundi(Rules.typical_xp(lvl) * int(XP[done.kind]))
	var coins := int(COINS[done.kind]) * int(done.level)
	p.coins = int(p.coins) + coins
	var item := Items.apply_level(Items.roll_drop(false, {"rare_find": 1.0}, 1, str(p.cls)), int(done.level))
	host.rewards.reserve(item, p.pos + Vector2(randf_range(-18, 18), 14), pid, 60, false)
	if done.kind == "star":
		var iron: Dictionary = Items.make("star_iron", 0, p.name, false)
		if not host.eco.add_item(p, iron):
			host.rewards.reserve(iron, p.pos, pid, 60, false)
	host._to(pid, "c_announce", ["%s: +%d опыта, +%s" % [NAMES[done.kind], xp, Items.format_coins(coins)], Color(0.75, 0.7, 1.0)])
	host.skills.give_xp(pid, xp)


## Звери, сбежавшиеся на событие, потом расходятся сами.
func _tidy(delta: float) -> void:
	if not event.is_empty() or foes.is_empty():
		return
	leftovers -= delta
	if leftovers <= 0.0:
		_clear_foes()


func _clear_foes() -> void:
	for id in foes:
		if host.enemies.has(id):
			host.host_enemies.despawn(id)
	foes = []


func state() -> Dictionary:
	var out := {}
	for key in ["kind", "region", "pos", "phase", "progress", "left", "eid"]:
		out[key] = event[key]
	if event.has("fires"):
		out.fires = event.fires.duplicate()
	if event.kind == "rift":
		rift.state(event, out)
	return out


func _send() -> void:
	host._all("c_event", [state()])
