extends SceneTree
## Сюжет: у каждого врага, вожака и босса есть причина, до каждой сцены и каждого вопроса можно дойти, фразы короткие.
## Вступление и первая смерть показываются один раз, вставшего зверя герой замечает, ответы остаются в герое.
var n := 0
var bad := 0
var h
var p: Dictionary
var world: Node


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


## Правило текстов: не больше трёх предложений и 215 знаков на листок.
func short(text: String, limit := 215, parts := 5) -> bool:
	var rx := RegEx.create_from_string("[.!?…]+[»\\s]|[.!?…]+$")
	return text.length() > 5 and text.length() <= limit and rx.search_all(text).size() <= parts


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Сюжет"
	root.get_node("Save").WORLD_PATH = "user://autotest/story_world.json"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	p = h.players[1]
	texts()
	questions()
	await flow(game)
	print("OK story: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


func texts() -> void:
	var Lore = load("res://scripts/lore.gd")
	var Voice = load("res://scripts/boss_voice.gd")
	var Story = load("res://scripts/story.gd")
	var Kinds = load("res://scripts/boss_kinds.gd")
	var items: Node = root.get_node("Items")
	for kind in items.ENEMIES:
		check(short(Lore.why(kind), 130, 3), "причина врага: " + kind)
	for b in items.BOUNTIES:
		check(Lore.why(str(b.kind)) != "", "причина заказа: " + str(b.id))
	for c in world.zones.camps:
		if c.leader != "":
			check(Lore.LEADERS.has(c.leader) or c.leader == "Поджигатель", "причина вожака: " + str(c.leader))
			check(Voice.line(str(c.kind), str(c.leader), 0, false) != "", "слова вожака: " + str(c.leader))
			check(Story.AFTER.has(c.leader), "сцена вожака: " + str(c.leader))
	for kind in Kinds.STAGED:
		for i in 4:
			var said: String = Voice.line(kind, "", maxi(0, i - 1), i == 1)
			check(short(said, 110, 4), "слова босса %s %d" % [kind, i])
	for kind in Kinds.FULL:
		check(Story.AFTER.has(kind), "после босса есть сцена: " + kind)
	for key in Story.SCENES:
		check(short(str(Story.SCENES[key][1])), "длина сцены " + key)
	var used := ""
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			var code := FileAccess.get_file_as_string("res://scripts/" + f)
			used += code if f != "story.gd" else code.get_slice("const SCENES", 0) + code.get_slice("static func show", 1)
			check("орок лет" not in code or "взял" in code, "двенадцать лет, а не сорок: " + f)
	for key in Story.SCENES:
		check('"' + key + '"' in used or ["story:bog", "story:cut", "story:page", "story:recast", "story:smash", "story:ring", "deed:", "feat:"].any(func(s): return key.begins_with(s)), "сцену кто-то показывает: " + key)
	for list in Story.AFTER.values():
		for key in list:
			check(Story.SCENES.has(key), "сцена есть: " + key)


func questions() -> void:
	var Q = load("res://scripts/town_questions.gd")
	var Story = load("res://scripts/story.gd")
	var code := ""
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f != "town_questions.gd":
			code += FileAccess.get_file_as_string("res://scripts/" + f)
	var ids := []
	for row in Q.LIST:
		check(row.id not in ids, "один id: " + str(row.id))
		ids.append(row.id)
		check(short(str(row.a), 200, 4) and str(row.q).length() <= 52, "вопрос и ответ короткие: " + str(row.id))
		check(not Q.places(row.who).is_empty(), "такой житель есть: " + str(row.who))
		for key in row.need + row.get("gone", []):
			var ok: bool = Story.SCENES.has(key) or '"' + key + '"' in code or key.begins_with("kill:") and root.get_node("Items").ENEMIES.has(key.trim_prefix("kill:")) \
				or key.begins_with("ask:") and Q.LIST.any(func(r): return "ask:" + str(r.id) == key)
			check(ok, "повод достижим: " + str(key))
	for who in ["Старый Ив", "Стражник", "Горн, кузнец", "Лина", "Рыбак"]:
		check(Q.fresh(who, []), "новичку есть о чём спросить: " + who)
	check("rise" in Q.of("Старый Ив", []).map(func(i): return Q.LIST[i].id), "про воскрешение можно спросить сразу")


func flow(game) -> void:
	var Q = load("res://scripts/town_questions.gd")
	var Story = load("res://scripts/story.gd")
	p.firsts = []                                            # герой прошлого прогона вступление уже видел
	game.ui.story.queue.clear()
	game.ui.story._next()
	Story.arrive(h, 1)
	check("story:intro1" in p.firsts and "story:intro3" in p.firsts, "вступление показано при входе")
	check(game.ui.story.visible and game.ui.story.queue.size() == 2, "три листка по очереди")
	await create_timer(0.3).timeout
	check(game.ui.story.size.y < 110.0, "листок по размеру текста: %d" % int(game.ui.story.size.y))
	var before: int = game.ui.story.queue.size()
	Story.arrive(h, 1)
	check(game.ui.story.queue.size() == before, "второй раз вступления нет")
	# вставший зверь
	var camp := -1
	for i in world.zones.camps.size():
		if world.zones.camps[i].kind == "bear" and world.zones.camps[i].leader == "":
			camp = i
	if camp < 0:
		for i in world.zones.camps.size():
			if world.zones.camps[i].kind == "slime":
				camp = i
	var c: Dictionary = world.zones.camps[camp]
	var e := {"kind": c.kind, "camp": camp, "pos": Vector2(c.x, c.y)}
	p.tired = {camp: [int(c.n) - 1, Time.get_ticks_msec()]}
	Story.kill(h, 1, e)
	check("story:returned" not in p.firsts, "пока бьёт новых, никто не вставал")
	p.tired = {camp: [int(c.n), Time.get_ticks_msec()]}
	Story.kill(h, 1, e)
	check("story:returned" in p.firsts, "вставший зверь замечен")
	# первая смерть
	p.hp = 0
	p.dead_t = 0.01
	h.host_players._players_tick(0.1) if h.host_players.has_method("_players_tick") else h._players_tick(0.1)
	check(int(p.hp) > 0 and "story:reborn" in p.firsts, "первая смерть объяснена")
	# вопросы
	var rise: int = Q.LIST.find(Q.LIST.filter(func(r): return r.id == "rise")[0])
	var stay: int = Q.LIST.find(Q.LIST.filter(func(r): return r.id == "stay")[0])
	var iv: Dictionary = world.zones.interact.filter(func(s): return s.label == "Старый Ив")[0]
	p.pos = Vector2(iv.x, iv.y) + Vector2(400, 0)
	h.land.handle(1, "riddle:ask:%d" % rise)
	check("ask:rise" not in p.firsts, "издали не спросить")
	p.pos = Vector2(iv.x, iv.y) + Vector2(0, 20)
	h.land.handle(1, "riddle:ask:%d" % stay)
	check("ask:stay" not in p.firsts, "без повода вопроса нет")
	h.land.handle(1, "riddle:ask:%d" % rise)
	h.land.handle(1, "riddle:ask:%d" % stay)
	h.land.handle(1, "riddle:ask:999")
	check("ask:rise" in p.firsts and "ask:stay" in p.firsts, "ответ открывает следующий вопрос")
	var kept: Dictionary = root.get_node("Save").sanitize_char(p.duplicate(true))
	check("ask:rise" in kept.firsts and "story:intro1" in kept.firsts, "всё сохраняется в герое")
	# окно разговора: щелчок по вопросу не сбивается обновлением героя
	p.level = 1
	h._send_self(1)
	game.ui.shop.open("talk", iv)
	var first = game.ui.shop.talk.extra.get_child(0)
	game.ui.refresh()
	check(is_instance_valid(first) and first.get_parent() == game.ui.shop.talk.extra, "обновление не перестраивает вопросы")
	game.ui.shop.close_all()
	# жители дальних мест: слова приходят в окно, спросить можно только рядом
	for person in Q.POINTS.values() + Q.SHOPS.values():
		var rows: Array = Q.LIST.filter(func(r): return r.who == person)
		check(rows.size() >= 2, "есть о чём спросить: " + person)
		check(rows.any(func(r): return r.need.is_empty()) or person in ["Лука", "Тим", "Третий мастер", "Вера"], "вопрос при первой встрече: " + person)
		var row: Dictionary = rows[0]
		p.firsts = row.need.duplicate()
		if person == "Третий мастер":
			p.firsts = ["secret:third_master"]
		p.pos = Q.places(person)[0] + Vector2(300, 0)
		h.land.handle(1, "riddle:ask:%d" % Q.LIST.find(row))
		check("ask:" + str(row.id) not in p.firsts, "издали не спросить: " + person)
		p.pos = Q.places(person)[0] + Vector2(0, 8)
		h.land.handle(1, "riddle:ask:%d" % Q.LIST.find(row))
		check("ask:" + str(row.id) in p.firsts, "ответ записан: " + person)
		var id = Q.POINTS.find_key(person)
		if id == null:
			game.ui.shop.open("shop", {"kind": "shop", "label": Q.SHOPS.find_key(person)})
			check(game.ui.shop.chat_btn.visible, "в лавке можно поговорить: " + person)
			game.ui.shop.talk.keeper(person)
		else:
			h.land.riddles.eve.open = true                      # Вера ждёт за последней дверью
			h.land.handle(1, id)
		check(game.ui.shop.mode == "talk" and game.ui.shop.talk.who == person and game.ui.shop.talk.text.text.length() > 8, "окно разговора открылось: " + person)
		check(game.ui.shop.talk.extra.get_child_count() >= 1, "вопросы видны: " + person)
		game.ui.shop.close_all()
	var mira: Array = ["story:mira", "story:store"]
	var buyer: Dictionary = Q.LIST.filter(func(r): return r.id == "mira_buyer")[0]
	check(Q.open(buyer, ["story:mira"]) and not Q.open(buyer, mira), "когда Мира созналась, старый вопрос уходит")
	check(Q.open(Q.LIST.filter(func(r): return r.id == "mira_til")[0], ["ask:til_mira"]), "весть от Тиля доходит до Миры")
	# после боссов
	for kind in Story.AFTER:
		var row := {"kind": kind if root.get_node("Items").ENEMIES.has(kind) else "wolf", "pos": Vector2.ZERO}
		if row.kind != kind:
			row.leader = kind
		Story.kill(h, 1, row)
		for key in Story.AFTER[kind]:
			check(key in p.firsts, "сцена после: " + str(kind))
