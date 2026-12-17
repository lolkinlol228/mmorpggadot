extends SceneTree
## Бои с боссами: огонь Голема, темнота и колокола Стража, коронные атаки вожаков, камера и полоса босса.
var n := 0
var bad := 0


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var items: Node = root.get_node("Items")
	var world: Node = root.get_node("World")
	root.get_node("Net").player_name = "Тест боя"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	var h = game.host
	var F = h.fights
	var p: Dictionary = h.players[1]
	h.set_process(false)
	world.zones.camps = []
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	p.gifts = []
	p.equip = {}
	var heal := func():
		p.max_hp = 100000
		p.hp = 100000
		p.invuln_until = 0
	# Голем: место кончается
	var mid := Vector2(world.zones.golem[0], world.zones.golem[1])
	var g: Dictionary = h.enemies[h.host_enemies.spawn_at("golem", mid)]
	F.tick()
	check(not g.has("fight"), "здоровый босс поле не трогает")
	g.hp = g.max_hp - 1
	F.tick()
	check(int(g.fight.stage) == 0 and game.boss_stage.fights.has(g.id), "бой начался, экран знает")
	g.hp = int(g.max_hp * 0.6)
	F.tick()
	var edge := mid + Vector2(float(F.FIRE[1]) + 20.0, 0)
	check(int(g.fight.stage) == 1 and h.moves._boulders().size() >= 2, "вышли валуны")
	heal.call()
	p.pos = edge
	F.tick()
	check(int(p.hp) == 100000, "земля сперва трескается")
	g.fight.at = 0
	for i in 12:
		g.fight.next = 0
		F.tick()
	check(int(p.hp) < 100000, "на краю жжёт")
	heal.call()
	p.pos = mid + Vector2(60, 0)
	for i in 5:
		g.fight.next = 0
		F.tick()
	check(int(p.hp) == 100000, "внутри круга безопасно")
	g.hp = int(g.max_hp * 0.2)
	F.tick()
	g.fight.at = 0
	check(F.burning(g, mid + Vector2(160, 0)) and not F.burning(g, mid + Vector2(130, 0)), "места стало меньше")
	check(F.anger(g) > 1.2, "раненый Голем злее")
	g.hp = g.max_hp
	F.tick()
	check(not g.has("fight") and not game.boss_stage.fights.has(g.id), "все ушли — поле целое")
	h.host_enemies.despawn(g.id)
	# Страж: темнота и колокола
	h.mine.opened = true
	var w: Dictionary = h.enemies[h.host_enemies.spawn_at("warden", Vector2(3400, 300))]
	for b in F.BELLS:
		check(world.region_at(b) == "mine" and not world.blocked(b, 8.0), "к колоколу можно подойти %s" % b)
	w.hp = int(w.max_hp * 0.6)
	F.tick()
	check(int(w.fight.stage) == 1 and game.boss_stage.bells.size() == 3, "в темноте видны три колокола")
	p.pos = F.BELLS[0]
	heal.call()
	h.moves.start("warden_clapper", w, 1, items.ENEMIES.warden, 1.0)
	for z in h.moves.zones.values():
		z.at = 0
	h.moves.update()
	check(int(w.get("open_until", 0)) > Time.get_ticks_msec() + 1500, "удар в колокол глушит Стража")
	check(int(w.fight.lit) > Time.get_ticks_msec() and not w.has("move"), "загорается свет, атака сбита")
	var open: int = w.open_until
	h.moves.start("warden_clapper", w, 1, items.ENEMIES.warden, 1.0)
	for z in h.moves.zones.values():
		z.at = 0
	h.moves.update()
	check(int(w.open_until) == open, "тот же колокол сразу не звенит")
	for b in F.BELLS.size():
		check(int(w.fight.bells[b]) > Time.get_ticks_msec() + 10000, "остывают все колокола сразу")
	h.combat.cancel(w)
	h.moves.zones.clear()
	h.moves.start("warden_waves", w, 1, items.ENEMIES.warden, 1.0)
	w.fight.bells = {}
	for z in h.moves.zones.values():
		z.at = 0
	h.moves.update()
	check(w.fight.bells.is_empty(), "волна вокруг себя колокол не трогает: удар надо заманить")
	h.host_enemies.despawn(w.id)
	check(game.boss_stage.bells.is_empty() and game.boss_stage.fights.is_empty(), "после победы светло")
	# Вожаки: у каждого своя атака, и она опасна
	var L = load("res://scripts/leader_moves.gd")
	var field: Vector2 = world.regions.forest.rect.get_center()
	var looks := {}
	for id in L.MOVES:
		var mv: Dictionary = L.MOVES[id]
		h.moves.zones.clear()
		for eid in h.enemies.keys():
			h.host_enemies.despawn(eid)
		var at := field
		for i in 4000:
			at = field + Vector2(randf_range(-900, 900), randf_range(-700, 700))
			var probe := {"pos": at, "home": at, "kind": mv.who, "fly": false}
			if not h.Sites.is_safe(world, at, 300.0) and not world.blocked(at, 20.0) and h.moves.path(probe, at + Vector2(150, 0)).distance_to(at + Vector2(150, 0)) < 1.0:
				break
		var e: Dictionary = h.enemies[h.host_enemies.spawn_at(mv.who, at)]
		check(id not in h.moves.list_for(e), id + " только у вожака")
		e.leader = mv.leader
		check(id in h.moves.list_for(e), id + " есть у вожака")
		p.pos = at + Vector2(80, 0)
		p._vel = Vector2.ZERO
		p._vp = p.pos
		e.move_at = 0
		check(h.moves.try_start(e, 1, items.ENEMIES[mv.who], 80.0, 1.0) and e.move.id == id, id + " идёт первой")
		looks[h.moves.zones.values().map(func(z): return z.shape + str(z.look))] = true
		for z in h.moves.zones.values():
			check(float(z.warn) >= 0.7, id + " видна заранее")
		var hurt := false
		for i in 10:                                            # уклонение случайно
			for z in h.moves.zones.values().duplicate():
				heal.call()
				p.pos = z.pos + (Vector2(float(z.r) - 4.0, 0) if z.shape == "ring" else (Vector2(z.dir) * 40.0 if z.shape in ["line", "cone"] else Vector2.ZERO))
				h.moves._land(z, int(z.dmg), {})
				hurt = hurt or int(p.hp) < 100000
		check(hurt, id + " ранит")
		h.combat.cancel(e)
	check(looks.size() == L.MOVES.size(), "рисунок у всех атак разный")
	# Камера: герой в углу — над ним и рядом остаётся место под панели
	for spot in [Vector2(3480, 250), world.regions.arena.rect.position + Vector2(780, 30)]:
		game.my_pos = spot
		game.camera.follow(0.1)
		var rect: Rect2 = world.region_rect(spot)
		check(game.camera.limit_right >= rect.end.x + 138 and game.camera.limit_top <= rect.position.y - 90, "за краем есть место под карту")
	print("OK boss fights: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)
