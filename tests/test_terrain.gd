extends SceneTree
## Рельеф и большие локации: всё доступно пешком, с уступа можно спрыгнуть и вернуться,
## валун и заросли работают, тайник на поляне даётся один раз.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var Land
var nav


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func pause(sec: float) -> void:
	await create_timer(sec).timeout


func clear() -> void:
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	h.moves.zones.clear()


func foe(kind: String, at: Vector2) -> Dictionary:
	var before: Array = h.enemies.keys()
	h.moves.spawn_mini(kind, at, {"level": 3, "home": at, "roam": 80.0}, "", 1)
	for id in h.enemies:
		if id not in before:
			h.enemies[id].max_hp = 100000
			h.enemies[id].hp = 100000
			h.enemies[id].pos = at
			return h.enemies[id]
	return {}


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Рельеф"
	Land = load("res://scripts/terrain.gd")
	nav = load("res://scripts/host_nav.gd").new()
	places()
	ledges()
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await pause(0.4)
	h = game.host
	p = h.players[1]
	p.max_hp = 100000
	p.hp = 100000
	p.firsts = []
	h.set_process(false)
	game.client_world.game.set_process(false)
	clear()
	jump(game)
	boulder(game)
	grass()
	cache()
	old_map()
	print("OK terrain: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


## Куда можно дойти пешком от входа локации.
func flood(region: String, from: Vector2) -> Dictionary:
	var g: AStarGrid2D = nav.grid(region)
	var start: Vector2i = nav._free_cell(g, nav._cell(g, from))
	var seen := {start: true}
	var queue := [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			if g.is_in_boundsv(q) and not seen.has(q) and not g.is_point_solid(q):
				seen[q] = true
				queue.append(q)
	return seen


func near(g: AStarGrid2D, seen: Dictionary, at: Vector2, reach: int) -> bool:
	var c: Vector2i = nav._cell(g, at)
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			if seen.has(c + Vector2i(x, y)):
				return true
	return false


func places() -> void:
	var entry := {"meadow": Vector2(800, 5030), "forest": Vector2(1770, 2260), "highlands": Vector2(4110, 1240), "burnt": Vector2(2100, 3075)}
	var want := {"meadow": 3352.0, "forest": 3000.0, "highlands": 1600.0, "burnt": 2000.0}
	for id in entry:
		check(world.regions[id].rect.size.x == want[id], "размер " + id)
		check(not world.blocked(entry[id], 8.0), "вход свободен: " + id)
		var t := Time.get_ticks_msec()
		var g: AStarGrid2D = nav.grid(id)
		var took := Time.get_ticks_msec() - t
		print("  сетка %s: %d мс" % [id, took])
		var seen := flood(id, entry[id])
		for c in world.zones.camps:
			var at := Vector2(c.x, c.y)
			if world.region_at(at) == id:
				check(near(g, seen, at, 1), "лагерь доступен: %s %s" % [c.kind, at])
		for node in world.nodes.values():
			var at := Vector2(node.x, node.y)
			if world.region_at(at) == id:
				check(near(g, seen, at, 3), "добыча доступна: %s %s" % [node.id, at])
		for s in load("res://scripts/adventure_sites.gd").spots(world) + world.zones.interact:
			var at := Vector2(s.x, s.y)
			if world.region_at(at) == id:
				check(near(g, seen, at, 3), "место доступно: %s %s" % [s.label, at])
		for e in world.exits:
			if e.region == id and not e.locked:
				check(near(g, seen, e.rect.get_center(), 2), "выход доступен: " + e.id)
			if e.region == id and e.locked:
				check(not near(g, seen, e.rect.get_center(), 0), "завал закрыт: " + e.id)
			if world.region_at(e.to) == id and not e.locked:
				check(not world.blocked(e.to, 8.0) and near(g, seen, e.to, 1), "место прибытия: " + e.id)
		for gl in Land.glades:
			if world.region_at(gl.pos) == id:
				check(near(g, seen, gl.pos, 2), "поляна доступна: %s %s" % [gl.id, gl.pos])
		for b in Land.boulders:
			if world.region_at(b.pos) == id:
				check(near(g, seen, b.pos, 2), "валун доступен: %s %s" % [b.id, b.pos])
		for th in Land.thickets:
			if world.region_at(th.pos) == id:
				check(near(g, seen, th.pos, 2), "заросли доступны: %s %s" % [th.id, th.pos])
		lost(id, g, seen)
	check(Land.level(Vector2(2860, 2300)) == Land.level(Vector2(2600, 2260)), "волки живут не в яме с лестницей")
	check(Land.level(Vector2(2900, 3370)) == Land.level(Vector2(2100, 3200)), "двор старосты вровень с улицей")
	check(Land.level(Vector2(4110, 4520)) == Land.level(Vector2(3700, 4690)), "дорога рощи не ныряет в яму")
	for at in [Vector2(250, 4592), Vector2(520, 4330), Vector2(2860, 4300), Vector2(2950, 4910)]:      # двор фермы, топь, покос и круг лежат вровень с дорогой
		check(Land.level(at) == Land.level(Vector2(800, 4640)) and not world.blocked(at, 6.0), "на лугах ямы и ступени без нужды: %s" % at)
	var meadow := 0
	for b in Land.boulders:
		meadow += int(str(b.id).begins_with("meadow"))
	check(Land.boulders.size() >= 12, "валунов на месте: %d, на лугах %d" % [Land.boulders.size(), meadow])


## С любой кромки: место приземления свободно, ниже, и оттуда можно уйти.
func lost(id: String, _g: AStarGrid2D, seen: Dictionary) -> void:
	var g: AStarGrid2D = nav.grid(id)
	var jumps := 0
	var trapped := []
	for c in seen:
		var at: Vector2 = g.offset + Vector2(c) * nav.CELL
		for i in 8:
			var to: Vector2 = Land.jump(world, at, Vector2.from_angle(TAU * i / 8.0))
			if to == Vector2.INF:
				continue
			jumps += 1
			if world.blocked(to, 5.0) or Land.level(to) >= Land.level(at) or not near(g, seen, to, 2):
				trapped.append([to.round(), world.blocked(to, 5.0), Land.level(to), Land.level(at)])
	check(jumps > 40 or id == "burnt", "прыжков в %s: %d" % [id, jumps])
	check(trapped.is_empty(), "прыжок в ловушку %s: %d %s" % [id, trapped.size(), str(trapped.slice(0, 5))])


func ledges() -> void:
	check(Land.jump(world, Vector2(800, 4700), Vector2.DOWN) == Vector2.INF, "на ровном месте прыжка нет")
	for w in world.zones.camps:
		check(Land.cell(Vector2(w.x, w.y)) != Land.WALL, "лагерь не в уступе")


func jump(game) -> void:
	var b: Dictionary = Land.boulders[0]
	var from: Vector2 = b.pos
	var to: Vector2 = Land.jump(world, from, b.dir)
	check(to != Vector2.INF, "с кромки у валуна можно прыгнуть")
	p.pos = from
	game.my_pos = from
	var e := foe("boar", to)
	var hp: int = e.hp
	h.dash(b.dir)
	check(h.land.leaps.size() == 1, "хост принял прыжок")
	p.pos = to
	h.land.leaps[0].at = 0
	h.land.tick(0.03)
	check(int(e.hp) < hp, "приземление бьёт врага внизу")
	check(int(e.get("slow_until", 0)) > Time.get_ticks_msec(), "и замедляет")
	hp = e.hp
	p.pos = from
	h.land.leap(1, from, b.dir)
	p.pos = to
	h.land.leaps[0].at = 0
	h.land.tick(0.03)
	check(int(e.hp) == hp, "второй прыжок подряд не бьёт")
	game.my_pos = from
	game.land_view.hop = {}
	check(game.land_view.leap(b.dir), "клиент начинает прыжок")
	for i in 20:
		if game.land_view.flying():
			game.land_view.fly(0.03)
	check(game.my_pos.distance_to(to) < 1.0, "и приземляется там же, где решил хост")
	check(not game.land_view.leap(Vector2.UP * 0.0), "без направления прыжка нет")
	clear()


func boulder(game) -> void:
	var b: Dictionary = Land.boulders[0]
	p.pos = b.pos
	var e := foe("boar", b.pos.lerp(b.end, 0.8))
	var hp: int = e.hp
	h.adventure("land", "boulder:0")
	check(h.land.rolling.has(0), "валун покатился")
	for i in 80:
		h.land.tick(0.03)
	check(int(e.hp) < hp and int(e.get("stun_until", 0)) > Time.get_ticks_msec(), "валун бьёт и оглушает")
	check(h.land.back_at.has(0) and not h.land.rolling.has(0), "валун докатился")
	h.adventure("land", "boulder:0")
	check(not h.land.rolling.has(0), "второй раз его нет")
	h.land.back_at[0] = 0
	h.land.tick(0.03)
	check(not h.land.back_at.has(0), "валун вернулся")
	h.adventure("land", "boulder:999")
	p.pos = Vector2(800, 4700)
	h.adventure("land", "boulder:0")
	check(h.land.rolling.is_empty(), "издалека не столкнуть")
	check(game.land_view.stones.size() == Land.boulders.size(), "валуны нарисованы")
	clear()


func grass() -> void:
	var t: Dictionary = Land.thickets[0]
	p.pos = t.pos
	p.erase("hurt_at")
	p.erase("loud_at")
	p.hidden = false
	var away := Vector2(110, 0)
	var e := foe("boar", t.pos + away)
	var stats: Dictionary = root.get_node("Items").ENEMIES.boar
	h.land.tick(0.03)
	check(not p.get("hidden", false), "сразу не прячет")
	p.grass_at = -5000
	p.loud_at = -9000
	p.hurt_at = -9000
	h.land.tick(0.03)
	check(p.hidden, "постоял в зарослях — не видно")
	check(h.enemy_gift_ai.target(e, stats) == -1, "враг потерял героя")
	e.pos = t.pos + Vector2(30, 0)
	check(h.enemy_gift_ai.target(e, stats) == 1, "вплотную находит")
	check(h.land.ambush(1) == h.land.AMBUSH, "первый удар сильнее")
	check(h.land.ambush(1) == 1.0, "второй обычный")
	h.land.tick(0.03)
	check(not p.hidden, "удар выдаёт героя")
	e.pos = t.pos + away
	check(h.enemy_gift_ai.target(e, stats) == 1, "и враг снова видит")
	p.pos = t.pos + Vector2(0, 200)
	h.land.tick(0.03)
	check(not p.has("grass_at"), "вышел из зарослей")
	clear()


func cache() -> void:
	var coins: int = p.coins
	p.pos = Land.glades[0].pos
	h.adventure("land", "cache:0")
	check(int(p.coins) > coins, "тайник даёт монеты")
	coins = p.coins
	h.adventure("land", "cache:0")
	check(int(p.coins) == coins, "второй раз пуст")
	p.pos = Vector2(800, 4700)
	h.adventure("land", "cache:1")
	check(int(p.coins) == coins, "издалека не взять")


## Разведанное в маленькой локации переносится на большую.
func old_map() -> void:
	var fog = load("res://scripts/exploration.gd").new()
	var raw := PackedByteArray()
	raw.resize(34 * 23)
	raw[34 * 5 + 7] = 1
	fog.load_from({"meadow": Marshalls.raw_to_base64(raw)})
	check(fog.is_seen("meadow", 7, 5) and not fog.is_seen("meadow", 8, 5), "карта старого сохранения")
	var same = load("res://scripts/exploration.gd").new()
	same.load_from(fog.dump())
	check(same.is_seen("meadow", 7, 5), "и сохраняется дальше")
