extends SceneTree
## Суперредкие находки: шансы, защита от невезения, свой счёт у каждого, пыль, книга врагов, сохранение.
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
	var save: Node = root.get_node("Save")
	root.get_node("Net").player_name = "Находки"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	var h = game.host
	var F = load("res://scripts/finds.gd")
	var R = load("res://scripts/relics.gd")
	h.set_process(false)
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	var p: Dictionary = h.players[1]
	p.inv = []
	p.book = {}
	# у каждого врага своя вещь, со значком, ценой и местом
	for kind in items.ENEMIES:
		check(F.OF.has(kind), "находка есть у каждого: " + kind)
	for base in F.OF.values() + [F.DUST]:
		check(items.BASES.has(base) and items.VALUE.has(base) and items.DrawnIcons.get_icon(base) != null, "вещь описана: " + base)
		check(load("res://scripts/item_guide.gd").find_use(base) != "—", "ясно, зачем нужна: " + base)
	check(F.OF.crab == "lake_pincer" and F.OF.water_snake == "reed_scale" and F.OF.shell == "bell_bronze", "находки озера и шахты разделены")
	for kind in ["crab", "water_snake"]:
		F.page(p, kind).luck = F.SURE - 1
		F.on_kill(h, {"kind":kind, "pos":p.pos}, [1])
		var base: String = F.OF[kind]
		check(h.loots.values().any(func(drop): return drop.item.base == base) and p.book[kind].luck == 0, "личная находка " + kind)
		check("Оберег заводи" in R.used_in(base), "книга ведёт к оберегу")
	# шансы честные: обычный враг, вожак, босс; точно выпадает к обещанному разу
	check(is_equal_approx(F.chance(0, 1), 1.0 / 300.0) and is_equal_approx(F.chance(0, F.LEADER), 1.0 / 25.0), "первый бросок")
	for w in [[1, 600], [F.LEADER, 50], [F.BOSS, 25]]:
		check(F.chance((w[1] - 1) * w[0], w[0]) >= 1.0 and F.chance((w[1] - 2) * w[0], w[0]) < 1.0, "гарантия на %d" % w[1])
	var last := 0.0
	for i in 600:
		check(F.chance(i, 1) >= last, "шанс только растёт")
		last = F.chance(i, 1)
	# счёт растёт, находка его обнуляет и ложится на землю, подбирает её хозяин
	var at: Vector2 = world.regions.meadow.rect.get_center()
	p.pos = at
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at("slime", at)]
	p.book = {"slime": {"kills": 5, "luck": 599, "found": 0}}
	h.host_enemies._kill(e.id, 1)
	check(int(p.book.slime.kills) == 6 and int(p.book.slime.luck) == 0 and int(p.book.slime.found) == 1, "книга записала находку")
	var lid := -1
	for id in h.loots:
		if h.loots[id].item.base == "slime_tear":
			lid = id
	check(lid >= 0 and h.rewards.reservations.has(lid), "находка лежит и ждёт хозяина")
	p.pos = h.loots[lid].pos
	h.pickup(lid)
	check(R.count(p.inv, "slime_tear") == 1, "находка в сумке")
	check(load("res://scripts/item_guard.gd").locked(p.inv[0]), "находка сразу под замком")
	e = h.enemies[h.host_enemies.spawn_at("wolf", at)]
	h.host_enemies._kill(e.id, 1)
	check(int(p.book.wolf.kills) == 1 and (int(p.book.wolf.luck) == 1 or int(p.book.wolf.found) == 1), "неудача копит удачу")
	e = h.enemies[h.host_enemies.spawn_at("slime", at, 0, "warrior", true)]
	h.host_enemies._kill(e.id, 1)
	check(int(p.book.slime.kills) == 6, "малыши в счёт не идут")
	# пыль: запертое не трогаем; пять порций — любая находка
	check("замком" in F.craft(h, 1, "dust:slime_tear"), "запертую находку не распылить")
	p.inv[0].lock = false
	F.craft(h, 1, "dust:slime_tear")
	check(R.count(p.inv, "slime_tear") == 0 and R.count(p.inv, F.DUST) == 1, "стала пылью")
	F.craft(h, 1, "find:severin_seal")
	check(R.count(p.inv, "severin_seal") == 0 and R.count(p.inv, F.DUST) == 1, "одной порции мало")
	p.inv.filter(func(it): return it.base == F.DUST)[0].count = 6
	F.craft(h, 1, "find:core_spark")
	check(R.count(p.inv, "core_spark") == 1 and R.count(p.inv, F.DUST) == 1, "пять порций — искра")
	check(F.craft(h, 1, "find:abyss_blade") == "" and F.craft(h, 1, "dust:") == "", "чужое не меняется")
	# полная сумка: обмен ничего не тратит
	var full: Array = []
	for i in items.bag_capacity(p):
		full.append(items.make("sword", 0, "", false))
	var dust: Dictionary = items.make(F.DUST, 0, "", false)
	dust.count = 9
	full[0] = dust
	for i in items.POUCH:                                # мешок трофеев тоже полон
		full.append(items.make("wolf_fang", 0, "", false))
	p.inv = full
	F.craft(h, 1, "find:core_spark")
	check(int(dust.count) == 9, "полная сумка: пыль цела")
	# реликвии просят находку
	p.recipes = ["acid_blade"]
	p.materials.star_iron = 50
	p.inv = [items.make("acid_essence", 0, "", false), items.make("acid_essence", 0, "", false)]
	check(not R.can_make(p, "acid_blade"), "без слезы клинка нет")
	p.inv.append(items.make("slime_tear", 0, "", false))
	check(R.can_make(p, "acid_blade"), "со слезой можно ковать")
	# сохранение и мусор из файла
	p.book = {"slime": {"kills": 12, "luck": 340, "found": 2}}
	var back: Dictionary = save.sanitize_char(JSON.parse_string(JSON.stringify(h._private(1))))
	check(back.book == {"slime": {"kills": 12, "luck": 340, "found": 2}}, "книга сохраняется")
	check(F.sanitize({"slime": {"kills": "x", "luck": 99999}, "dragon": {}, "wolf": 5}) == {"slime": {"kills": 0, "luck": 600, "found": 0}}, "мусор отброшен")
	# окно
	p.book = {"slime": {"kills": 12, "luck": 340, "found": 2}, "wolf": {"kills": 3, "luck": 3, "found": 0}}
	h._send_self(1)
	game.ui.bookwin.toggle()
	check(game.ui.bookwin.grid.get_child_count() == F.OF.size(), "страница на каждого врага")
	for kind in F.OF:
		game.ui.bookwin.chosen = kind
		game.ui.bookwin.refresh(game.me)
		check(load("res://scripts/book_window.gd").where(kind) != "неизвестно", "место известно: " + kind)
		await process_frame
		check(game.ui.bookwin.panel.size.y <= 344.0, "книга влезает: %s %s" % [kind, game.ui.bookwin.panel.size])
	game.ui.close_panels()
	check(not game.ui.bookwin.panel.visible, "Esc закрывает")
	print("OK finds: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)
