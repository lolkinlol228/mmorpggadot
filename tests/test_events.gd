extends SceneTree
## События мира: золотой слизень, падающая звезда, набег на Пристань.
var n := 0
var bad := 0
var h
var V
var p: Dictionary


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func heal() -> void:
	p.max_hp = 100000
	p.hp = 100000


func drop_event() -> void:
	var eid: int = V.event.eid
	V.finish(false, "")
	if h.enemies.has(eid):
		h.host_enemies.despawn(eid)


func run() -> void:
	var world: Node = root.get_node("World")
	var items: Node = root.get_node("Items")
	root.get_node("Net").player_name = "События"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	V = h.events
	p = h.players[1]
	h.set_process(false)
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	p.level = 8
	heal()
	check(V.wait == INF, "в проверках событие само не начнётся")
	V.wait = 0.0
	V.tick(0.1)
	check(V.event.is_empty() and V.wait > 0.0, "в городе событий нет")
	p.pos = load("res://scripts/adventure_sites.gd").open_point(world, Vector2(1330, 4360))
	game.my_pos = p.pos
	for i in 30:                                             # само выбирает, не повторяется
		var before: String = V.last
		check(V.begin(), "в поле событие начинается")
		check(V.event.kind != before and V.event.kind != "pier", "не повторяется; набег только при герое в лесу")
		check(world.region_at(V.event.pos) == "meadow" and not world.blocked(V.event.pos, 8.0) and world.region_rect(V.event.pos).grow(-129.0).has_point(V.event.pos), "место открытое")
		check(not V.begin("star"), "два события сразу не идут")
		drop_event()
	gold(game, items)
	star(world)
	pier(world, items)
	print("OK events: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func gold(game, items) -> void:
	check(V.begin("gold"), "слизень вышел")
	var e: Dictionary = h.enemies[V.event.eid]
	p.pos = e.pos + Vector2(40, 0)
	var start: Vector2 = e.pos
	var loots: int = h.loots.size()
	for i in 120:
		V.run(e, items.ENEMIES.slime, 1.0 / 30.0)
		V.tick(1.0 / 30.0)
	check(e.pos.distance_to(p.pos) > 120.0 and e.pos.distance_to(start) > 90.0, "слизень убегает: %s" % e.pos.distance_to(start))
	check(h.loots.size() > loots, "сыплет монетами")
	check(game.event_view.state.get("kind", "") == "gold", "экран знает о событии")
	p.pos = e.pos
	p.book = {}
	var xp: int = p.xp
	var coins: int = p.coins
	h.host_enemies._kill(e.id, 1)
	check(V.event.is_empty() and int(p.coins) > coins and (int(p.xp) > xp or int(p.level) > 8), "поймал — награда")
	check(game.event_view.state.is_empty(), "строка события ушла")
	check(int(p.book.slime.luck) == 12 or int(p.book.slime.found) == 1, "золотой слизень стоит двенадцати")
	p.pos = game.my_pos                                      # слизень мог увести к краю, где новому событию нет места
	V.begin("gold")
	var eid: int = V.event.eid
	V.tick(V.GOLD_TIME + 1.0)
	check(V.event.is_empty() and not h.enemies.has(eid), "не поймал — ушёл")


func star(world) -> void:
	p.level = 8
	check(V.begin("star"), "звезда летит")
	p.pos = V.event.pos + Vector2(400, 0)
	V.tick(V.STAR_FALL + 0.1)
	check(int(V.event.phase) == 1, "упала")
	for i in 20:
		V.tick(0.5)
	check(is_zero_approx(float(V.event.progress)) and V.foes.is_empty(), "без героя не остывает и зверей не зовёт")
	p.pos = V.event.pos
	V.tick(0.5)
	check(V.alive() >= 1, "на свет сбежались звери")
	for id in V.foes:
		check(world.region_at(h.enemies[id].pos) == "meadow" and h.enemies[id].home == V.event.pos, "звери идут к звезде")
	var iron := int(p.materials.get("star_iron", 0))
	for i in 100:
		if V.event.is_empty():
			break
		heal()
		V.tick(0.5)
	check(V.event.is_empty() and int(p.materials.get("star_iron", 0)) == iron + 1, "остыла — звёздное железо")
	check(V.alive() > 0, "звери ещё тут")
	V.tick(41.0)
	check(V.foes.is_empty(), "потом расходятся")
	V.begin("star")
	p.pos = V.event.pos + Vector2(400, 0)
	V.tick(V.STAR_FALL + 0.1)
	iron = int(p.materials.star_iron)
	V.tick(V.STAR_TIME + 1.0)
	check(V.event.is_empty() and int(p.materials.star_iron) == iron, "не пришёл — ничего не потерял")


func pier(world, items) -> void:
	var Sites = load("res://scripts/adventure_sites.gd")
	var dock: Vector2 = Sites.CAMPS.east
	p.pos = dock
	p.level = 8
	var got := {}
	for i in 60:
		if V.begin():                                        # у воды место для звезды найдётся не всегда
			got[V.event.kind] = true
			drop_event()
	check(got.has("pier"), "набег бывает")
	check(Sites.is_safe(world, dock), "до набега безопасно")
	check(V.begin("pier") and not Sites.is_safe(world, dock), "набег начался")
	for wave in 3:
		V.tick(6.1)
		check(int(V.event.phase) == wave + 1 and V.alive() >= 3, "волна %d" % (wave + 1))
		check(V.foes.any(func(id): return h.enemies.has(id) and h.enemies[id].has("leader")) == (wave == 2), "вожак идёт последним")
		for id in V.foes.duplicate():
			if h.enemies.has(id):
				check(h.enemies[id].pos.distance_to(dock) > 150.0 and world.region_at(h.enemies[id].pos) == "forest", "приходят издалека")
				h.host_enemies._kill(id, 1)
	var coins: int = p.coins
	V.tick(4.5)
	check(V.event.is_empty() and int(p.coins) > coins and Sites.is_safe(world, dock), "Пристань устояла, снова безопасно")
	V.begin("pier")
	V.tick(6.1)
	for id in V.foes:
		h.enemies[id].pos = dock
	V.tick(1.0)
	check(is_equal_approx(float(V.event.progress), 1.0), "пока враги дерутся с героем, причал цел")
	p.pos = dock + Vector2(0, 2000)
	for i in 200:
		if V.event.is_empty():
			break
		V.tick(0.5)
	check(V.event.is_empty() and Sites.is_safe(world, dock), "причал разграблен: событие кончилось")
	V.tick(0.1)
	check(V.alive() == 0, "стая ушла")
	V.begin("pier", 1)                                       # враги сами доходят до причала
	V.tick(6.1)
	for i in 900:
		h.nav.clock = i * 50
		for id in V.foes:
			h.host_enemies._wander(h.enemies[id], items.ENEMIES[h.enemies[id].kind], 1.0 / 20.0)
	h.nav.clock = -1
	var came := 0
	for id in V.foes:
		came += int(h.enemies[id].pos.distance_to(dock) < 90.0)
	check(came >= 2, "дошли до причала: %d из %d" % [came, V.foes.size()])
	V.finish(false, "")
