extends SceneTree
## Пугала и погреб, тень башни, ямы под пеплом, следы к тайнику мародёров.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var S
var x


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Тайны"
	S = load("res://scripts/secrets.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	x = h.land.secrets
	p = h.players[1]
	p.firsts = []
	p.max_hp = 1000
	p.hp = 1000
	farm(game)
	tower(game)
	pits(game)
	trail(game)
	print("OK secrets: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func act(id: String) -> void:
	h.adventure("land", "secret:" + id)


func farm(game) -> void:
	for at in S.CROWS + [S.HATCH, S.NOTE, S.TOWER, S.shadow_end(0), S.shadow_end(45)]:
		check(world.region_at(at) == "meadow", "на лугах")
		check(load("res://scripts/terrain.gd").cell(at) == 0, "не в уступе и не в воде %s" % at)
	for s in 200:                                          # в любом мире: решаемо, с запада не открыто, тень не упёрлась в стену
		var signs: Array = S.signs(s * 977)
		check(signs.size() == 4 and range(4).all(func(k): return k in signs), "знаки разные")
		for i in 4:
			check(range(4).any(func(d): return S.right(i, signs[i], d)) and not S.right(i, signs[i], 2), "пугало %d, знак %d решается" % [i, signs[i]])
		check(not world.blocked(load("res://scripts/adventure_sites.gd").open_point(world, S.shadow_end(s)), 5.0) and not world.blocked(S.shadow_end(s), 2.0), "конец тени свободен %d" % s)
	p.pos = Vector2(1100, 4700)
	act("crow:0")
	check(x.turns == 0, "издалека не повернуть")
	act("crow:9")
	act("crow")
	var coins: int = p.coins
	p.pos = S.HATCH
	act("hatch")
	check(int(p.coins) == coins, "закрытый погреб ничего не даёт")
	p.pos = S.CROWS[0]
	for i in 12:
		act("crow:0")
	check(x.turns == 12 and x.farm().crows.size() >= 3, "вороны прилетели на ошибки")
	check(game.land_view.secrets.birds.filter(func(b): return b.visible).size() == x.farm().crows.size(), "и видны на экране")
	var signs: Array = S.signs(x.world_seed())
	for i in 4:
		p.pos = S.CROWS[i]
		for k in 4:
			if not S.right(i, signs[i], x.dirs[i]):
				act("crow:%d" % i)
	check(x.open_until > 0 and game.land_view.secrets.lid.frame == 1, "погреб открыт")
	var turns: int = x.turns
	act("crow:3")
	check(x.turns == turns, "открытое уже не крутят")
	p.pos = S.HATCH
	act("hatch")
	check(int(p.coins) == coins + 60, "награда погреба")
	act("hatch")
	check(int(p.coins) == coins + 60, "один раз")
	x.open_until = 1
	x.tick(h.gifts.now())
	check(x.open_until == 0 and x.dirs == [2, 2, 2, 2], "погреб закрылся для следующих")


func tower(game) -> void:
	p.pos = S.shadow_end(x.world_seed())
	var coins: int = p.coins
	act("dig")                                              # тест идёт с --day: до заката
	check(int(p.coins) == coins and "secret:tower" not in p.firsts, "днём копать негде")
	check(S.dusk(0.5) and not S.dusk(0.2) and not S.dusk(0.7), "закат")
	check(S.until_dusk(0.2) == 125 and S.until_dusk(0.7) == 365, "сколько ждать")
	check(x.clock(125) == "2 мин 05 с" and x.clock(40) == "40 с", "время словами")
	var spot := {"id": "secret:dig", "x": 0.0, "y": 0.0}
	check(not game.land_view.secrets.spot_visible(spot), "днём точка не видна")


func pits(game) -> void:
	var all: Array = S.pits(world)
	check(all.size() == S.PITS, "ям двенадцать: %d" % all.size())
	for at in all:
		check(world.region_at(at) == "burnt" and not world.blocked(at, 12.0) and not S.on_road(world, at, 40.0), "яма на открытом месте")
	p.pos = all[0]
	p.invuln_until = 0
	p.sprinting = false
	p.hp = 1000
	x.tick(h.gifts.now())
	check(int(p.hp) == 1000, "шагом корка держит")
	p.sprinting = true
	x.tick(h.gifts.now())
	check(int(p.hp) < 1000 and int(p.hp) > 850 and x.pit_until.has(0), "бегом ломается: %d" % p.hp)
	check(game.client_input.root_until > Time.get_ticks_msec(), "герой застрял")
	check(0 in game.land_view.secrets.pits, "яма видна")
	var hp: int = p.hp
	x.tick(h.gifts.now())
	check(int(p.hp) == hp, "одна яма ранит один раз")
	x.pit_until[0] = 1
	p.sprinting = false
	x.tick(h.gifts.now())
	check(not x.pit_until.has(0), "корка наросла")


func trail(game) -> void:
	for k in 12:
		x.lay_trail()
		check(x.trail.size() > 16, "следы проложены: %d" % x.trail.size())
		for at in x.trail:
			check(not S.pits(world).any(func(q): return q.distance_to(at) < 10.0), "следы обходят ямы")
	check(game.land_view.secrets.trail == x.trail, "клиент знает следы")
	var coins: int = p.coins
	p.pos = x.trail[0]
	act("stash")
	check(int(p.coins) == coins, "издалека тайник не взять")
	p.pos = x.trail[-1]
	act("stash")
	check(int(p.coins) >= coins + 25 and x.trail.is_empty(), "тайник даёт награду один раз")
	coins = p.coins
	act("stash")
	check(int(p.coins) == coins, "и исчезает")
