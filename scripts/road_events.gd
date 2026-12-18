extends RefCounted
## Одна общая цель на мир. Все координаты и награды выбирает хост.
const KINDS := ["caravan", "hunt", "fog", "packs", "trader"]
const CAMP := Vector2(2150, 2360)
const ACTIONS := {"short": "Срезать через засаду", "long": "Обойти лесом", "bait": "Оставить приманку", "trade": "Самоцвет за рецепт реликвии"}


static func begin(m) -> bool:
	var e: Dictionary = m.event
	e.left = 300.0
	e.route = []
	e.wave = 0
	e.t = 0.0
	e.count = clampi(m.near(520).size(), 1, 8)
	if e.kind in ["caravan", "hunt"]:
		var dest: Vector2 = m.spot(e.pos, e.region, 260, 380)
		if dest == Vector2.INF:
			return false
		var route: PackedVector2Array = m.host.nav.path(e.pos, dest)
		if route.size() < 4:
			return false
		e.route = Array(route)
		e.goal = route[-1]
		e.total = route.size()
	if e.kind == "packs":
		for side in [-1, 1]:
			var beast: Dictionary = m._foe("wolf" if side < 0 else "boar", m.host.Sites.open_point(World, e.pos + Vector2(side * 36, 0)))
			beast.pack = side
			beast.elite = true
			beast.max_hp = roundi(beast.max_hp * (1.5 + 0.6 * (int(e.count)-1)))
			beast.hp = beast.max_hp
			m.host._all("c_enemy_elite", [beast.id, beast.hp, beast.max_hp])
			e.get_or_add("chiefs", []).append(beast.id)
			for j in int(e.count):
				var point: Vector2 = m.host.Sites.open_point(World, beast.pos + Vector2(side * 18, (j+1) * (12 if j%2 else -12)))
				var guard: Dictionary = m._foe(beast.kind, point)
				guard.pack = side
	return true


static func act(m, pid: int, cmd: String) -> void:
	var e: Dictionary = m.event
	var p: Dictionary = m.host.players[pid]
	if p.hp <= 0:
		return
	if cmd == "hunt":
		if p.pos.distance_to(CAMP) < 65 and e.is_empty() and Time.get_ticks_msec() >= m.hunt_at:
			if m.begin("hunt", pid):
				m.hunt_at = Time.get_ticks_msec() + 300000
		else:
			m.host._to(pid, "c_announce", ["Охота доступна у Пристани между событиями раз в пять минут.", Color.WHEAT])
		return
	if e.is_empty() or pid not in m.near(54.0):
		return
	if e.kind == "trader" and cmd == "trade":
		if int(p.materials.get("gem", 0)) < 1:
			m.host._to(pid, "c_announce", ["Торговец просит один самоцвет.", Color.WHEAT])
			return
		var it: Dictionary = Items.make("recipe_" + str(load("res://scripts/relics.gd").RELICS.keys().pick_random()), 3, p.name, false)
		if not m.host.eco.add_item(p, it):
			m.host._to(pid, "c_announce", ["Освободи место в сумке.", Color.WHEAT])
			return
		p.materials.gem -= 1
		m.host._send_self(pid)
		m.finish(true, "Торговец отдал последний свиток и ушёл.")
	elif e.kind == "caravan" and e.phase == 0 and cmd in ["short", "long"]:
		if cmd == "long":
			var detour := _detour(m,e)
			if detour.is_empty():
				m.host._to(pid,"c_announce",["Обход перекрыт. Выбери другой путь.",Color.WHEAT])
				return
			e.route = detour
			e.total = detour.size()
		e.phase = 1
		e.short = cmd == "short"
	elif e.kind == "hunt" and e.phase == 1 and cmd == "bait":
		var beast: Dictionary = m._foe("bear", e.pos, int(e.level) + 1)
		beast.elite = true
		beast.max_hp = roundi(beast.max_hp * (1.5 + 0.6 * (int(e.count)-1)))
		beast.hp = beast.max_hp
		m.host._all("c_enemy_elite", [beast.id, beast.hp, beast.max_hp])
		e.eid = beast.id
		e.phase = 2
		m.host.combat.provoked(beast, pid)


## Два отрезка по проходимым клеткам. Обход должен быть заметно длиннее прямой дороги.
static func _detour(m, e: Dictionary) -> Array:
	for attempt in 10:
		var via: Vector2 = m.spot(e.pos,e.region,210,320)
		if via == Vector2.INF:
			break
		var a: PackedVector2Array = m.host.nav.path(e.pos,via)
		var b: PackedVector2Array = m.host.nav.path(via,e.goal)
		if a.is_empty() or b.is_empty() or a.size()+b.size() < 1.35*e.total:
			continue
		if a[-1].distance_to(b[0]) <= 16 and b[-1].distance_to(e.goal) <= 16:
			return Array(a)+Array(b)
	return []


static func tick(m, dt: float) -> void:
	var e: Dictionary = m.event
	if e.left <= 0:
		m.finish(false, "Время вышло. Следы затерялись.")
		return
	var heroes: Array = m.near(110)
	e.t -= dt
	match e.kind:
		"caravan":
			if heroes.is_empty() or e.phase == 0 or m.alive() > 0 or e.t > 0:
				return
			if e.route.is_empty():
				m.finish(true, "Караван добрался до стоянки.", heroes)
				return
			if e.short and e.wave < 2 and e.progress >= 0.28 + e.wave * 0.4:
				e.wave += 1
				for j in 1 + int(e.count):
					m._foe("wolf", m.host.Sites.open_point(World, e.pos + Vector2.from_angle(j * 2.4) * 42))
				return
			e.pos = Vector2(e.pos).move_toward(e.route[0], 42.0 * dt)
			if e.pos == e.route[0]:
				e.route.pop_front()
			e.progress = 1.0 - float(e.route.size()) / e.total
		"hunt":
			if e.phase == 2:
				if not m.host.enemies.has(e.eid):
					m.finish(false, "Зверь ушёл.")
				else:
					e.pos = m.host.enemies[e.eid].pos
				return
			if e.phase == 0 and not m.near(32).is_empty() and e.t <= 0:
				e.t = 0.7
				for j in mini(5, e.route.size()):
					e.pos = e.route.pop_front()
				e.progress = 0.7 * (1.0 - float(e.route.size()) / e.total)
				if e.route.is_empty():
					e.phase = 1
		"fog":
			if not heroes.is_empty() and e.t <= 0 and m.alive() == 0:
				if e.wave >= 3:
					m.finish(true, "Туман рассеялся.", heroes)
					return
				e.t = 12.0
				e.wave += 1
				for j in 1 + int(e.count):
					m._foe("bat" if j % 2 == 0 else "bear", m.host.Sites.open_point(World, e.pos + Vector2.from_angle(j * 2.4) * 48), int(e.level) + 1)
				e.progress = e.wave / 4.0
		"packs":
			if e.t <= 0:
				e.t = 1.0
				var beasts: Array = e.chiefs.filter(func(id): return m.host.enemies.has(id))
				if beasts.size() < 2:
					m.finish(false, "Стаи разошлись.")
					return
				for id in beasts:
					var foe: Dictionary = m.host.enemies[id]
					e.progress = maxf(e.progress,1.0-float(foe.hp)/foe.max_hp)


## В отсутствие угрозы со стороны игрока каждая стая защищает своего вожака.
## Закончить спор и получить добычу можно только ударом героя.
static func duel(m, e: Dictionary, stats: Dictionary, dt: float) -> bool:
	if m.event.get("kind") != "packs" or e.has("move") or e.has("windup"):
		return false
	var rival: Dictionary = {}
	var nearest := INF
	for id in m.foes:
		var other: Dictionary = m.host.enemies.get(id,{})
		if other.get("pack",0) != -e.pack:
			continue
		var d: float = e.pos.distance_to(other.pos)
		if d < nearest:
			nearest = d
			rival = other
	if rival.is_empty():
		return false
	e.facing = e.pos.direction_to(rival.pos)
	if nearest > 30:
		var dir: Vector2 = m.host.nav.dir(e,rival.pos,stats.radius*0.5)
		m.host._step(e,dir*minf(nearest-24,stats.speed*dt),stats)
	elif e.cd <= 0:
		e.cd = stats.cooldown
		m.host._all("c_enemy_windup",[e.id,0.3,rival.pos,"melee"])
		e.duel_hit = {"id":rival.id,"at":Time.get_ticks_msec()+300}
	return true


static func strike(m,e: Dictionary) -> bool:
	if Time.get_ticks_msec() < e.duel_hit.at:
		return true
	var foe: Dictionary = m.host.enemies.get(e.duel_hit.id,{})
	e.erase("duel_hit")
	if not foe.is_empty() and e.pos.distance_to(foe.pos) <= 37:
		foe.hp = maxi(1, int(foe.hp)-maxi(1,int(foe.max_hp)/32))
		m.host._all("c_enemy_hit",[foe.id,foe.hp,0,false])
	return true


static func killed(m, enemy: Dictionary, party: Array) -> void:
	var e: Dictionary = m.event
	if e.get("kind") == "hunt" and e.eid == enemy.id:
		m.finish(true, "Редкий зверь повержен.", party)
	elif e.get("kind") == "packs" and enemy.id in e.chiefs:
		m.finish(true, "Победившая стая оставила добычу.", party)


static func hint(e: Dictionary) -> String:
	match e.kind:
		"hunt": return ["Иди по следам", "Оставь приманку [E]", "Одолей зверя"][int(e.phase)]
		"caravan": return "Выбери путь у повозки [E]" if e.phase == 0 else "Держись рядом и отбей засаду"
		"trader": return "Один самоцвет за рецепт [E]"
		"fog": return "Прогони три волны чужаков"
		"packs": return "Одолей одного из вожаков"
	return ""
