extends SceneTree
## Прозвища 30 уровня: у каждого своя цена и свой приём, выбор один, сохраняется и виден другим.
var n := 0
var bad := 0
var h
var p: Dictionary
var F
var R: Node
var game
var paths
var foe := -1


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	R = root.get_node("Rules")
	F = load("res://scripts/feats.gd")
	root.get_node("Net").player_name = "Путь"
	root.get_node("Save").WORLD_PATH = "user://autotest/paths_world.json"
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	h.set_physics_process(false)
	p = h.players[1]
	p.gifts = []
	p.temp_gifts = {}
	paths = h.gifts.paths
	tables()
	choice()
	p.level = 30
	p.hp = 5000
	p.max_hp = 10000
	fighters()
	casters()
	shooters()
	saved()
	view()
	print("OK paths: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


func tables() -> void:
	var Story = load("res://scripts/story.gd")
	var source := FileAccess.get_file_as_string("res://scripts/paths_host.gd")
	for cls in R.CLASSES:
		check(F.Paths.PATHS[cls].size() == 2, "два прозвища: " + cls)
		for way in F.Paths.PATHS[cls]:
			var key := "feat:path:%s:%s" % [cls, way[0]]
			check(Story.SCENES.has(key + ":later") and F.Paths.SAYS.has(key), "город отзывается: " + key)
			check(F.valid(key) and F.gift(key + ":price").has("mods"), "цена есть: " + key)
			check('"%s"' % way[0] in source or way[4].has("mods"), "приём есть: " + key)
			var price := str(roundi(absf(float(way[5].mods.values()[0])) * 100)) + "%"
			check(price in way[3] or "вдвое" in way[3], "число в словах: " + key)


func hero(cls: String, id: String) -> void:
	p.cls = cls
	p.gift_state = {"path": "feat:path:%s:%s" % [cls, id]}
	for key in p.keys():
		if str(key) in ["_path_n", "_guard_at", "_dash_at", "_shade", "_duel", "_duel_n", "_ward_at", "_hammer_at", "_aimed", "_aim_at", "_path_sent", "gift_icd"]:
			p.erase(key)
	p.shield = 0


## Свежий враг рядом с героем в чистом поле.
func enemy(off := Vector2(20, 0)) -> Dictionary:
	h.host_enemies.spawn_at("slime", p.pos + off)
	foe = h.enemies.keys().max()
	var e: Dictionary = h.enemies[foe]
	e.pos = p.pos + off
	e.hp = 1000000
	e.max_hp = 1000000
	e.erase("elite")
	return e


func clear() -> void:
	h.enemies.clear()


func hit(skill := false) -> int:
	var before: int = h.enemies[foe].hp
	h.skills.hit_enemy(1, foe, 1.0, -1.0, {"skill": skill})
	return before - int(h.enemies[foe].hp)


func choice() -> void:
	p.pos = load("res://scripts/town_questions.gd").places("Лина")[0]
	for cls in R.CLASSES:
		for i in 2:
			p.cls = cls
			p.firsts = ["feat:30"]
			p.gift_state = {}
			check(F.due("Лина", p.firsts) == "path", "Лина спрашивает")
			var row: Dictionary = F.row("path", p)
			check(str(row.text).length() <= 215 and row.ways.size() == 2, "слова влезают")
			h.land.riddles.feats.handle(1, "path", i)
			h.land.riddles.feats.handle(1, "path", 1 - i)
			check(F.Paths.of(p) == F.Paths.PATHS[cls][i][0] and F.due("Лина", p.firsts) == "", "прозвище одно: %s %d" % [cls, i])
			check(game.player_views[1].role == F.Paths.PATHS[cls][i][1], "прозвище видно у имени")
	p.gift_state.path = "feat:path:warrior:guard"
	p.cls = "mage"
	check(F.Paths.of(p) == "" and F.ids(p).is_empty(), "чужое прозвище не действует")


func fighters() -> void:
	p.pos = Vector2(root.get_node("World").zones.camps[0].x, root.get_node("World").zones.camps[0].y)
	clear()
	hero("warrior", "guard")
	var e := enemy()
	for i in 7:
		p.erase("_guard_at")
		h.gifts.fire(1, "hurt", {"damage": 1, "enemy": e, "eid": foe})
	check(p._path_n == 5, "Страж копит не больше пяти")
	var was: int = e.hp
	h.gifts.fire(1, "skill", {"id": "smash", "dir": Vector2.RIGHT})
	check(p._path_n == 0 and was - e.hp >= int(R.damage(p) * 2.9), "Страж отдаёт накопленное")
	hero("warrior", "rage")
	p.hp = p.max_hp
	var calm: float = h.gifts.mod(1, "aspd")
	p.hp = int(p.max_hp * 0.4)
	check(is_equal_approx(h.gifts.mod(1, "aspd") - calm, 0.25) and is_equal_approx(h.gifts.factor(1, "heal_taken"), 0.5), "Берсерк быстр и плохо лечится")
	hero("rogue", "duel")
	for i in 12:
		hit()
	check(is_equal_approx(paths.power(1, foe), 1.24), "Дуэлянт разгоняется до предела")
	var first := foe
	enemy(Vector2(-20, 0))
	hit()
	check(is_equal_approx(paths.power(1, first), 1.0), "сменил врага — всё сначала")
	hero("rogue", "shade")
	h.gifts.fire(1, "dash", {"from": p.pos, "end": p.pos + Vector2(40, 0)})
	check(int(p.decoy_until) > Time.get_ticks_msec() and paths.sure(p) and not paths.sure(p), "Тень: копия и один крит")
	hero("paladin", "hammer")
	clear()
	enemy()
	enemy(Vector2(0, 40))
	var side: Dictionary = h.enemies[foe]
	foe = h.enemies.keys().min()
	for i in 3:
		check(int(side.hp) == 1000000, "Молот ждёт третьего удара")
		p.erase("_hammer_at")
		hit()
	check(int(side.hp) < 1000000 and p._path_n == 0, "третий удар задел соседа")
	hero("paladin", "ward")
	h.gifts.fire(1, "skill", {"id": "smite", "dir": Vector2.RIGHT})
	h.gifts.fire(1, "skill", {"id": "smite", "dir": Vector2.RIGHT})
	check(int(p.shield) == int(p.max_hp * 0.08), "Заступник: щит один и не копится")


func casters() -> void:
	clear()
	hero("mage", "fire")
	var e := enemy()
	hit(true)
	check(e.gift_dots.size() == 1, "Огневик поджёг")
	hit(true)
	check(e.gift_dots.is_empty(), "горящий взорвался")
	hit(false)
	check(e.gift_dots.is_empty(), "посох без умения не поджигает")
	hero("mage", "ice")
	e = enemy(Vector2(-30, 0))
	hit(true)
	hit(true)
	check(int(e.get("stun_until", 0)) <= Time.get_ticks_msec(), "двух попаданий мало")
	hit(true)
	check(int(e.stun_until) > Time.get_ticks_msec() + 1000 and is_equal_approx(paths.power(1, foe), 1.3), "третье заморозило")
	e.stun_until = 0
	for i in 4:
		hit(true)
	check(int(e.stun_until) == 0, "сразу второй раз не мёрзнет")
	hero("priest", "judge")
	p.hp = 5000
	var dealt := hit(true)
	check(int(p.hp) - 5000 == int(dealt * 0.08), "Судья лечит уроном")
	hero("priest", "heal")
	p.hp = p.max_hp
	h.skills._heal(1, 900, true, 1)
	check(int(p.shield) > 0 and int(p.shield) <= 2000, "лишнее лечение стало щитом")
	h.skills._heal(1, 9000, true, 1)
	check(int(p.shield) <= 2000, "щит Лекаря не больше пятой части")


func shooters() -> void:
	clear()
	hero("ranger", "shot")
	enemy()
	var now := Time.get_ticks_msec()
	p.moved_at = now - 500
	paths.tick(now)
	check(paths.power(1, foe) == 1.0, "Стрелку нужна секунда")
	p.moved_at = now - 1500
	paths.tick(now)
	check(is_equal_approx(paths.power(1, foe), 1.8) and paths.power(1, foe) == 1.0, "меткий выстрел один")
	paths.tick(now + 100)
	check(paths.power(1, foe) == 1.0, "снова целиться три секунды")
	hero("ranger", "trap")
	clear()
	h.gifts.fire(1, "dash", {"from": p.pos, "end": p.pos + Vector2(60, 0)})
	h.gifts.fire(1, "dash", {"from": p.pos + Vector2(9, 0), "end": p.pos})
	check(paths.traps.size() == 1, "капкан раз в шесть секунд")
	check(game.entities.has_node("Trap%d" % paths.traps[0].id), "капкан видно")
	paths.tick(now)
	check(paths.traps.size() == 1, "пустой капкан ждёт")
	var e := enemy(Vector2(6, 0))
	paths.tick(now)
	check(paths.traps.is_empty() and int(e.stun_until) > Time.get_ticks_msec() + 1500 and int(e.hp) < 1000000, "враг попался")


func saved() -> void:
	hero("rogue", "duel")
	var S := root.get_node("Save")
	check(S.sanitize_char(p.duplicate(true)).gift_state.get("path", "") == p.gift_state.path, "сохраняется")
	p.gift_state.path = "feat:path:rogue:king"
	check(not S.sanitize_char(p.duplicate(true)).gift_state.has("path"), "выдуманное не проходит")


func view() -> void:
	hero("warrior", "guard")
	p._path_n = 3
	paths.tick(Time.get_ticks_msec())
	var pips = game.player_views[1].get_node("Path")
	check(pips.path == "guard" and pips.n == 3, "деления над героем")
	game.c_path(1, "frozen", 300, p.pos)
	check(game.entities.has_node("Ice"), "лёд видно")
