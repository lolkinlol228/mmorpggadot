extends SceneTree
## Вехи героя: привычка с выгодой и ценой у каждого класса, второй набор и пятое умение, пробуждение с памятью в уплату.
var n := 0
var bad := 0
var h
var p: Dictionary
var W
var F
var R: Node
var G
var game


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
	G = load("res://scripts/gifts.gd")
	root.get_node("Net").player_name = "Веха"
	root.get_node("Save").WORLD_PATH = "user://autotest/feats_world.json"
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	p = h.players[1]
	W = h.land.riddles.feats
	tables()
	marks()
	habit()
	sets()
	wake()
	saved()
	await windows()
	print("OK feats: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


func tables() -> void:
	var Story = load("res://scripts/story.gd")
	for cls in R.CLASSES:
		check(F.HABITS[cls].size() == 2, "два пути: " + cls)
		for way in F.HABITS[cls]:
			var key := "feat:habit:%s:%s" % [cls, way[0]]
			check(Story.SCENES.has(key + ":later"), "есть последствие: " + key)
			check(F.gift(key).mods.values().any(func(v): return v != 0) and F.gift(key + ":price").has("mods"), "выгода и цена: " + key)
			for part in [way[4], way[5]]:                       # число в словах то же, что в правиле
				var pct := str(roundi(absf(float(part.mods.values()[0])) * 100)) + "%"
				check(pct in str(way[2 if part == way[4] else 3]), "число в словах: " + key)
	for way in ["road", "price", "keep"]:
		check(Story.SCENES.has("feat:wake:" + way) and Story.SCENES.has("feat:wake:%s:later" % way), "сцены пробуждения: " + way)


func place(who: String) -> Vector2:
	return load("res://scripts/town_questions.gd").places(who)[0]


func marks() -> void:
	p.firsts = []
	p.pos = place("Стражница")
	p.level = 9
	W.tick(100000)
	check(p.firsts.is_empty(), "до десятого уровня тихо")
	p.level = 30
	var t := 200000
	for want in ["feat:10", "feat:15", "feat:20", "feat:25", "feat:30"]:
		W.tick(t)
		check(p.firsts.back() == want, "веха пришла: " + want)
		W.tick(t + 1000)
		check(p.firsts.back() == want, "новости не сыплются разом")
		t += 60000


func habit() -> void:
	p.gifts = []                                                # врождённые дары не мешают считать
	for cls in R.CLASSES:
		for i in 2:
			p.cls = cls
			p.firsts = ["feat:10"]
			p.gift_state.erase("habit")
			p.pos = Vector2.ZERO
			W.handle(1, "habit", i)
			check(not p.gift_state.has("habit"), "издали не выбрать")
			p.pos = place("Стражница")
			W.handle(1, "habit", i)
			W.handle(1, "habit", 1 - i)
			var key := "feat:habit:%s:%s" % [cls, F.HABITS[cls][i][0]]
			check(p.gift_state.habit == key and G.ids(p).has(key + ":price"), "привычка одна: " + key)
			var price: Dictionary = F.HABITS[cls][i][5].mods
			for k in price:
				check(h.gifts.mod(1, k) <= price[k] + 0.001 or k == "aspd", "цена действует: " + key)
			check(F.due("Стражница", p.firsts) == "", "второй раз не спросит")
	p.cls = "warrior"
	p.gift_state.habit = "feat:habit:warrior:wound"
	p.hp = p.max_hp
	var calm: float = h.gifts.mod(1, "dmg")
	p.hp = 1
	check(is_equal_approx(h.gifts.mod(1, "dmg") - calm, 0.30), "раненый бьёт сильнее")
	p.hp = p.max_hp
	p.cls = "mage"
	check(F.ids(p).is_empty(), "чужая привычка не действует")
	p.cls = "warrior"
	p.firsts = [p.gift_state.habit] + range(8).map(func(i): return "x%d" % i)
	check(F.echo(p.firsts) == "feat:habit:warrior:wound:later", "последствие приходит позже")


func sets() -> void:
	p.loadout = []
	p.level = 19
	check(R.class_skills(p).size() == 4, "до двадцатого четыре умения")
	h.skills.set_loadout(4, "cleave")
	check(p.loadout.is_empty(), "пятое рано")
	p.level = 20
	check(R.class_skills(p).size() == 5 and R.skill_level(p, R.class_skills(p)[4]) == 20, "пятое умение есть")
	for cls in R.CLASSES:
		p.cls = cls
		p.loadout = []
		for id in F.class_book(cls):
			h.skills.set_loadout(4, id)
			var now: Array = R.class_skills(p)
			check(now.size() == 5 and now.all(func(s): return now.count(s) == 1), "без повторов: %s %s" % [cls, id])
	p.cls = "warrior"
	p.loadout = []
	h.skills.set_loadout(4, "cleave")
	h.skills.set_loadout(0, "cleave")
	check(R.class_skills(p)[0] == "cleave" and R.class_skills(p)[4] == "smash", "пятое и первое поменялись местами")
	var first: Array = R.class_skills(p)
	p.hurt_at = Time.get_ticks_msec()
	W.handle(1, "skillset", 0)
	check(R.class_skills(p) == first, "в бою набор не сменить")
	p.hurt_at = -9999
	p.atk_at = -9999
	p.cds = {}
	W.handle(1, "skillset", 0)
	var second: Array = R.class_skills(p)
	check(second != first and second[0] == "smash", "второй набор свой")
	check(second.all(func(id): return id in first or int(p.cds.get(id, 0)) > Time.get_ticks_msec()), "новые умения на перезарядке")
	h.skills.set_loadout(1, "quake")
	W.handle(1, "skillset", 0)
	check(R.class_skills(p) == first and "quake" in F.spare(p), "первый набор вернулся, второй запомнился")
	p.level = 14
	W.handle(1, "skillset", 0)
	check(R.class_skills(p).slice(0, 4) == first.slice(0, 4), "до пятнадцатого набор один")


func wake() -> void:
	p.level = 25
	p.gift_state.erase("habit")
	var D = load("res://scripts/deeds.gd")
	for i in 3:
		p.gifts = ["strong_arm"]
		p.firsts = ["feat:25"]
		p.pos = place("Старый Ив")
		var offers: Array = F.gifts(p)
		check(offers.size() == 2 and offers == F.gifts(p) and offers[0] != offers[1], "два дара, и они не меняются")
		var row: Dictionary = F.row("wake", p)
		check(row.ways.size() == 3 and str(row.text).length() <= 215, "три пути")
		W.handle(1, "wake", i)
		W.handle(1, "wake", 0)
		check(p.gifts == (["strong_arm", offers[i]] if i < 2 else ["strong_arm"]), "дар на месте: %d" % i)
		check(is_equal_approx(D.factor(p, "memory"), [1.33, 1.0, 0.5][i]) and is_equal_approx(D.factor(p, "buy"), [1.0, 1.1, 1.0][i]), "цена: %d" % i)
	for id in range(40):
		p.hid = "h%d" % id
		p.cls = R.CLASSES.keys()[id % 6]
		for g in F.gifts(p):
			check(G.get_gift(g).rarity in ["r", "e"] and (G.get_gift(g).cat != "magic" or R.res_kind(p) == "mana"), "дар пригодится: " + g)


func saved() -> void:
	p.cls = "rogue"
	p.gift_state.habit = "feat:habit:rogue:away"
	p.loadout = ["", "", "", "", "execute", "hamstring_cut", "", "", "", ""]
	var kept: Dictionary = root.get_node("Save").sanitize_char(p.duplicate(true))
	check(kept.gift_state.habit == p.gift_state.habit and kept.loadout == p.loadout, "сохраняется")
	var forged := p.duplicate(true)
	forged.gift_state.habit = "feat:habit:rogue:king"
	check(not root.get_node("Save").sanitize_char(forged).gift_state.has("habit"), "выдуманная привычка не проходит")


func windows() -> void:
	p.level = 25
	p.firsts = ["feat:10", "feat:25"]
	h._send_self(1)
	await create_timer(0.1).timeout
	check(game.ui.hud.skills.ids.size() == 5, "пять умений на панели")
	var dock = game.ui.hud.dock
	check(dock.skills.position.x + 5 * 28 <= dock.potion.position.x and dock.bars.xp.frame.position.x + dock.bars.xp.frame.size.x <= dock.size.x, "пятое умение не под зельем")
	game.ui.skillwin.toggle()
	for i in 5:
		game.ui.skillwin.select_slot(i)
		check(game.ui.skillwin.rows.get_child_count() == (12 if i == 4 else 4), "варианты клавиши %d" % (i + 1))
	game.ui.skillwin.toggle()
	for what in F.WHO:
		game.ui.shop.deed.show_row(F.row(what, game.me), "riddle:%s:" % what, 0)
		check(game.ui.shop.deed.cards.size() == F.row(what, game.me).ways.size(), "окно решения: " + what)
