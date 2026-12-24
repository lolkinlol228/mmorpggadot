extends SceneTree
## Чужой приём, веха 40 уровня: данные и слова, весть, выбор у Стражника, сохранение, клавиши, окна и нижняя панель.
## Сами удары — test_sixth_host.gd.
var n := 0
var bad := 0
var h
var p: Dictionary
var F
var S
var Q
var Story
var W                                # feats_host.gd
var R: Node
var items: Node
var saver: Node
var game
var clock := 100000
const ALL := ["golem", "ataman", "mirror", "choir", "storm", "severin"]
const BOSS := {"golem": "golem", "ataman": "boss_ataman", "mirror": "boss_mirror", "choir": "boss_choir", "storm": "boss_stormbird", "severin": "boss_severin"}


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	R = root.get_node("Rules")
	items = root.get_node("Items")
	saver = root.get_node("Save")
	F = load("res://scripts/feats.gd")
	S = load("res://scripts/sixth.gd")
	Q = load("res://scripts/town_questions.gd")
	Story = load("res://scripts/story.gd")
	root.get_node("Net").player_name = "Приём"
	saver.WORLD_PATH = "user://autotest/sixth_town.json"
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
	W = h.land.riddles.feats
	tables()
	news()
	for cls in S.FOR:
		for i in 2:
			flow(cls, i)
	refusals()
	saved()
	hands()
	await windows()
	print("OK sixth: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


# ---------- помощники ----------

func fresh(cls: String, beaten := true) -> void:
	p.cls = cls
	p.look = {"race": "human"}
	p.level = 40
	p.gifts = []
	p.temp_gifts = {}
	p.gift_state = {"fate_blade": 0, "devourer": 0, "pet": false}
	p.firsts = F.MARKS.values().slice(0, 6) + ["feat:habit:%s:x" % cls, "feat:habit:%s:x:later" % cls, "feat:wake:keep", "feat:wake:keep:later",
		"feat:path:%s:x" % cls, "feat:path:%s:x:later" % cls, "feat:charm:yana", "feat:charm:yana:later", "feat:charm:yana:help", "feat:charm:yana:help:later"]
	if beaten:
		p.firsts.append_array(S.FOR[cls].map(func(id): return S.LIST[id].need))
	p.equip = {}
	for base in R.CLASSES[cls].kit:
		var it: Dictionary = items.sale_item(base, 2, 26)
		p.equip[items.slot_of(it)] = it
	p.inv = []
	p.loadout = []
	p.skill_uses = {}
	p.skill_focus = {}
	p.skill_form = {}
	p.cross_skill = ""
	p.cds = {}
	p.buffs = {}
	p.trade = 0
	p.max_hp = 1000
	p.hp = 1000
	p.stunned_until = 0
	p.hurt_at = -10000
	p.atk_at = -10000


func place(who: String) -> Vector2:
	return Q.places(who)[0]


func do(what: String, i: int) -> void:
	game.adventure("land", "riddle:%s:%d" % [what, i])


func tick() -> void:
	clock += 60000
	h.land.riddles.deeds.tick(clock)
	W.tick(clock)


func pc(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


func num(value: float) -> String:
	return str(snappedf(value, 0.1)).trim_suffix(".0").replace(".", ",")


# ---------- проверки ----------

func tables() -> void:
	check(S.FOR.keys().size() == 6 and S.FOR.keys().all(func(c): return R.CLASSES.has(c)), "все классы")
	for cls in S.FOR:
		check(S.FOR[cls].size() == 2 and S.FOR[cls][0] != S.FOR[cls][1] and S.FOR[cls].all(func(id): return S.LIST.has(id)), "два босса: " + cls)
	check(Story.SCENES.has("feat:40") and Story.SCENES.has("feat:sixth") and F.NEWS.has(40), "весть и сцена выбора")
	check(not Q.places(S.TEACHER).is_empty(), "Стражник стоит в мире")
	var K = load("res://scripts/skill_icons.gd")
	for id in ALL:
		var d: Dictionary = S.LIST[id]
		var sk: Dictionary = S.SKILLS[S.skill(id)]
		var words: String = str(sk.desc)
		check(R.SKILLS[S.skill(id)] == sk and sk.kind == "sixth" and sk.own == id and not R.common_skill(S.skill(id)), "умение в правилах: " + id)
		check(K.has(S.skill(id)), "значок есть: " + id)
		check(load("res://scripts/boss_kinds.gd").FULL.has(BOSS[id]) and items.ENEMIES[BOSS[id]].name.contains(str(d.from).get_slice(" ", 0)), "имя босса: " + id)
		check(d.need in Array([Story.AFTER.get(BOSS[id], [])] if not Story.AFTER.get(BOSS[id]) is Array else Story.AFTER[BOSS[id]]), "запись приходит за победу: " + id)
		check(Story.SCENES.has("feat:sixth:%s:later" % id) and not S.SAYS["feat:sixth:" + id].is_empty(), "сцена и слова соседа: " + id)
		for who in S.SAYS["feat:sixth:" + id]:
			check(S.says(who, ["feat:sixth:" + id]) == [S.SAYS["feat:sixth:" + id][who]] and S.SAYS["feat:sixth:" + id][who] in load("res://scripts/deeds.gd").says(who, ["feat:sixth:" + id]), "сосед говорит: " + who)
		if sk.has("mult"):
			check(pc(sk.mult) in words, "урон в описании: " + id)
		if sk.has("mult") and id not in ["choir", "severin"]:
			check(pc(sk.mult) in str(d.gain), "урон в окне выбора: " + id)
	var g: Dictionary = S.SKILLS.own_golem
	check(num(g.hold) + " с" in S.LIST.golem.gain and num(g.hold) + " с" in g.desc and num(g.self_hold) + " с" in S.LIST.golem.price and num(g.self_hold) + " с" in g.desc, "числа Голема")
	var a: Dictionary = S.SKILLS.own_ataman
	check(int(a.count) == 3 and num(a.hurt_for) + " с" in S.LIST.ataman.price and pc(a.hurt) in S.LIST.ataman.price and pc(a.hurt) in a.desc, "числа Атамана")
	var m: Dictionary = S.SKILLS.own_mirror
	check(pc(m.part) in S.LIST.mirror.gain and pc(m.part) in m.desc and pc(m.longer) in S.LIST.mirror.price and pc(m.longer) in m.desc, "числа Зеркального")
	var c: Dictionary = S.SKILLS.own_choir
	check(num(c.dur) + " с" in S.LIST.choir.gain and "%d + Дух×%s" % [c.base, num(c.spi)] in c.desc and pc(c.self_slow) in S.LIST.choir.price and pc(c.self_slow) in c.desc, "числа Хора")
	var st: Dictionary = S.SKILLS.own_storm
	check(pc(st.wall) in S.LIST.storm.gain and pc(st.wall) in st.desc and num(st.stun) + " с" in S.LIST.storm.gain, "числа Буревестника")
	var v: Dictionary = S.SKILLS.own_severin
	check(pc(v.mult * v.dur / v.step) in S.LIST.severin.gain and pc(v.blood) in S.LIST.severin.price and pc(v.blood) in v.desc and num(v.dur) + " с" in v.desc, "числа Северина")
	for junk in ["feat:sixth:king", "feat:sixth:golem:later", "feat:sixth", "feat:path:mage:ice", ""]:
		check(not S.valid(junk), "выдумка не ключ: " + junk)
	check(S.of({"cls": "mage", "gift_state": {"sixth": "feat:sixth:golem"}}) == "", "приём чужого класса не считается")


func news() -> void:
	fresh("warrior", false)
	check(F.news(40, p) == "Руки пока не выучили чужой приём. Сначала победи: Голем и Атаман.", "сказано, кого победить: " + F.news(40, p))
	p.firsts.append("story:golem")
	check(F.news(40, p) == "Руки пока не выучили чужой приём. Сначала победи: Атаман.", "остался один")
	p.pos = place("Лина")
	p.firsts.erase("feat:wake:keep:later")
	p.firsts.append_array(["z1", "z2", "z3", "z4", "z5", "z6"])
	tick()
	check("feat:40" not in p.firsts and "feat:wake:keep:later" in p.firsts, "без победы вести нет, другие новости идут")
	Story.kill(h, 1, {"kind": "boss_ataman"})
	check("story:ataman" in p.firsts, "победа записана")
	p.level = 39
	tick()
	check("feat:40" not in p.firsts, "до 40 уровня тихо")
	p.level = 40
	check(F.news(40, p) == F.NEWS[40], "строка при уровне")
	tick()
	check("feat:40" in p.firsts and F.due(S.TEACHER, p.firsts) == "sixth", "Стражник ждёт")
	check(F.due("Стражница", p.firsts) == "", "Стражница нет")
	check(F.news(35, {"level": 35}) == "" and F.news(7, p) == "", "лишнего не говорит")


func flow(cls: String, i: int) -> void:
	var id: String = S.FOR[cls][i]
	var name := "%s, %s" % [cls, id]
	fresh(cls)
	p.pos = place(S.TEACHER)
	do("sixth", i)
	check(not p.gift_state.has("sixth"), "до вести выбирать нечего: " + name)
	p.firsts.append("feat:40")
	check(R.class_skills(p).size() == 5, "пока пять умений: " + name)
	p.pos = place(S.TEACHER) + Vector2(400, 0)
	do("sixth", i)
	check(not p.gift_state.has("sixth"), "издали нельзя: " + name)
	p.pos = place(S.TEACHER)
	p.firsts.erase(S.LIST[id].need)
	do("sixth", i)
	check(not p.gift_state.has("sixth"), "без победы нельзя: " + name)
	p.firsts.append(S.LIST[id].need)
	p.level = 39
	do("sixth", i)
	p.level = 40
	p.hp = 0
	do("sixth", i)
	p.hp = 1000
	do("sixth", 2)
	do("sixth", -1)
	check(not p.gift_state.has("sixth"), "лишнее не проходит: " + name)
	do("sixth", i)
	do("sixth", 1 - i)
	var key := "feat:sixth:" + id
	check(p.gift_state.sixth == key and p.firsts.count(key) == 1 and "feat:sixth:" + S.FOR[cls][1 - i] not in p.firsts and "feat:sixth" in p.firsts, "выбор один и записан: " + name)
	check(F.due(S.TEACHER, p.firsts) != "sixth", "второй раз не предложит: " + name)
	var ids: Array = R.class_skills(p)
	check(ids.size() == 6 and ids[5] == S.skill(id) and R.skill_level(p, ids[5]) == 40 and R.skill_slot(p, ids[5]) == 5 and R.skill_unlocked(p, ids[5]), "шестое умение: " + name)
	p.pos = place("Лина")
	tick()
	check(key + ":later" not in p.firsts, "продолжение рано: " + name)
	p.firsts.append_array(["y1", "y2", "y3", "y4", "y5", "y6"])
	tick()
	check(key + ":later" in p.firsts, "продолжение пришло: " + name)
	tick()
	check(p.firsts.count(key + ":later") == 1 and F.chosen("sixth", p.firsts) == key, "и только раз: " + name)


func refusals() -> void:
	fresh("mage")
	p.firsts.append_array(["feat:40", "deed:mira:trial"])
	var row: Dictionary = F.row("sixth", p)
	check(row.ways.size() == 2 and row.icons == ["own_mirror", "own_severin"] and row.who == S.TEACHER, "окно Стражника")
	p.gift_state.sixth = "feat:sixth:golem"
	check(R.class_skills(p).size() == 5, "подложенный чужой приём не работает")


func saved() -> void:
	fresh("rogue")
	p.gift_state.sixth = "feat:sixth:mirror"
	p.skill_uses = {"own_mirror": 5000, "own_golem": 5}
	p.skill_focus = {"own_mirror": "power"}
	p.skill_form = {"own_mirror": "echo"}
	var kept: Dictionary = saver.sanitize_char(p.duplicate(true))
	check(kept.gift_state.sixth == "feat:sixth:mirror" and kept.skill_focus.get("own_mirror") == "power" and int(kept.skill_uses.own_mirror) == 5000, "приём, ранг и усиление сохраняются")
	check(not kept.skill_form.has("own_mirror"), "формы у приёма нет")
	for junk in ["feat:sixth:king", "feat:sixth:mirror:later", 7, null, ["feat:sixth:mirror"]]:
		var forged := p.duplicate(true)
		forged.gift_state.sixth = junk
		var clean: Dictionary = saver.sanitize_char(forged)
		check(not clean.gift_state.has("sixth") and not clean.skill_focus.has("own_mirror"), "мусор не проходит: " + str(junk))
	var odd := p.duplicate(true)
	odd.cross_skill = "own_golem"
	odd.loadout = ["own_mirror", "", "", "", "own_storm"]
	var clean: Dictionary = saver.sanitize_char(odd)
	check(clean.cross_skill == "" and clean.loadout == ["", "", "", "", ""], "приём не пролезет ни в дар, ни в набор")


func cross_gift() -> String:
	return str(R.Gifts.all().filter(func(g): return g.get("flag", "") == "cross_skill")[0].id)


func hands() -> void:
	fresh("warrior")
	p.gift_state.sixth = "feat:sixth:ataman"
	p.gifts = [cross_gift()]
	p.cross_skill = "fireball"
	var ids: Array = R.class_skills(p)
	check(ids.size() == 7 and ids[5] == "own_ataman" and ids[6] == "fireball" and R.skill_level(p, "fireball") == 6, "пятое, приём и чужое умение вместе")
	p.cross_skill = "own_golem"
	check(R.class_skills(p).size() == 6, "дар не даёт чужой приём")
	p.cross_skill = ""
	p.pos = place("Лина")
	game.adventure("cross", "own_golem")
	check(p.cross_skill == "", "и хост его не примет")
	check(not F.put(p, 4, "own_ataman") and not F.put(p, 5, "own_golem") and not F.put(p, 0, "own_ataman"), "приём не поставить в другое место")
	p.loadout = []
	var five: String = R.class_skills(p)[4]
	do("skillset", 0)
	ids = R.class_skills(p)
	check(ids[5] == "own_ataman" and ids.size() == 6, "второй набор приём не трогает")
	check(ids[4] == five and five != "own_ataman", "пятое остаётся из книги класса")
	# усиление
	p.skill_uses.own_ataman = 100000
	h.skills.set_focus("own_ataman", "power")
	check(R.skill_focus(p, "own_ataman") == "power" and R.rank_power(p, "own_ataman") > 1.5, "сила работает")
	var slow: float = R.skill_cooldown(p, "own_ataman")
	h.skills.set_focus("own_ataman", "tempo")
	check(is_equal_approx(R.skill_cooldown(p, "own_ataman"), slow * 0.85), "откат работает")
	h.skills.set_form("own_ataman", "echo")
	check(not p.skill_form.has("own_ataman") and R.skill_form(p, "own_ataman") == "", "формы нет")
	p.skill_uses = {}
	p.res = 100.0
	p.res_max = 100
	p.pos = place("Лина") + Vector2(0, 40)
	h.skills.use("own_ataman", Vector2.RIGHT)
	check(int(p.skill_uses.get("own_ataman", 0)) == 1 and float(p.res) == 100.0 - R.skill_cost(p, "own_ataman"), "ранг растёт от применений, ресурс уходит")


func windows() -> void:
	var hud = game.ui.hud
	var win = game.ui.skillwin
	fresh("warrior", false)
	for row in [[39, false, "", "6  с 40 уровня"], [40, false, "", "6  ждёт босс"], [40, true, "", "6  ждёт Стражник"], [40, true, "golem", "6  Каменный замок"]]:
		fresh("warrior", row[1])
		p.level = row[0]
		if row[2] != "":
			p.gift_state.sixth = "feat:sixth:" + row[2]
			p.skill_uses.own_golem = 100000
		h._send_self(1)
		await create_timer(0.05).timeout
		if not win.panel.visible:
			win.toggle()
		win.select_slot(5)
		await process_frame
		check(win.tabs[5].text == row[3], "шестая клавиша: " + win.tabs[5].text)
		check(win.panel.get_rect().end.y <= 306.0, "окно не заходит на панель героя: %d" % win.panel.get_rect().end.y)
		check(win.rows.get_child_count() == (1 if row[2] != "" else 2), "строки шестой клавиши: " + row[3])
		check(("Голем и Атаман" in win.hint.text) == (not row[1]), "причина названа: " + win.hint.text)
		var words: String = JSON.stringify(win.rows.find_children("*", "Button", true, false).map(func(b): return b.text))
		check("Выбрать" not in words and (row[2] == "" or "Сила +15%" in words), "выбирать нечего, усиление есть: " + words)
	check("новое действие" not in hud.skills._tip("own_golem", game.me) and "заменить" not in hud.skills._tip("own_golem", game.me), "подсказка не зовёт выбирать действие")
	win.toggle()
	# нижняя панель с пятью, шестью и семью умениями
	for size in [5, 6, 7]:
		fresh("warrior")
		if size > 5:
			p.gift_state.sixth = "feat:sixth:golem"
		if size > 6:
			p.gifts = [cross_gift()]
			p.cross_skill = "fireball"
		h._send_self(1)
		for i in 3:
			await process_frame
		var dock = hud.dock
		var box: Rect2 = dock.get_global_rect()
		var last: Rect2 = hud.skills.slots[hud.skills.ids[-1]].slot.get_global_rect()
		check(hud.skills.ids.size() == size, "умений на панели %d" % size)
		check(last.end.x <= dock.potion.get_global_rect().position.x and last.end.y <= hud.get_viewport_rect().end.y, "%d: умения не под зельем" % size)
		check(dock.acts.parry.slot.get_global_rect().end.x <= box.end.x and box.end.x <= hud.menu_box.get_global_rect().position.x, "%d: рывок и кнопки окон свободны" % size)
		check(box.position.x >= 60.0 and not box.intersects(hud.chat.get_global_rect()), "%d: сообщения над панелью: %s, %s" % [size, box, hud.chat.get_global_rect()])
		hud.chat.open()
		await process_frame
		check(not box.intersects(hud.chat.panel.get_global_rect()) and hud.chat.panel.size.y > 60.0, "%d: открытый чат тоже" % size)
		hud.chat.close()
		var badge: Label = hud.skills.slots[hud.skills.ids[-1]].slot.find_children("*", "Label", true, false)[-1]
		check(R.SKILL_KEYS[size - 1] == str(size) and badge != null, "%d: клавиша подписана" % size)
	check(game.client_input.SKILL_KEYS[KEY_6] == 5 and game.client_input.SKILL_KEYS[KEY_7] == 6, "клавиши 6 и 7")
	for id in ALL:
		check(game.client_input.needs_aim(S.skill(id)) == (id in ["golem", "ataman", "storm", "severin"]), "прицел: " + id)
	# ноги в камне: клиент стоит и не рвётся
	p.buffs = {"own_golem": Time.get_ticks_msec() + 800}
	h._send_self(1)
	game.stamina = 100.0
	game.dash_left = 0.0
	game.client_input.dash()
	check(game.client_input.stone_feet() and game.dash_left == 0.0 and game.stamina == 100.0, "рывок из камня не тратит силы")
	p.buffs = {}
	h._send_self(1)
	# окно выбора и картинка
	for cls in S.FOR:
		fresh(cls)
		p.firsts.append("feat:40")
		h._send_self(1)
		game.ui.shop.deed.show_row(F.row("sixth", game.me), "riddle:sixth:", 0)
		await process_frame
		check(game.ui.shop.deed.cards.size() == 2 and game.ui.shop.deed.get_combined_minimum_size().y <= 350.0, "окно решения: " + cls)
	game.ui.shop.deed.hide()
	for id in ALL:
		game.c_sixth(1, id, game.my_pos, Vector2(60, 5), [])
	game.c_sixth(99, "choir", game.my_pos, Vector2(60, 0), [])
	var stood: Vector2 = game.player_views[1].position
	game.c_skill_fx(1, "smash", Vector2.RIGHT, "", game.my_pos + Vector2(50, 0))
	for id in ["whirl", "fireball", "arrow_rain", "holy_light", "meteor"]:
		game.c_skill_fx(1, id, Vector2(30, 0), "", game.my_pos + Vector2(50, 0))
	check(game.player_views[1].position == stood, "картинка двойника героя не двигает")
	await create_timer(0.3).timeout
