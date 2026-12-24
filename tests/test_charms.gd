extends SceneTree
## Подарок соседа, веха 35 уровня: кто оставил свёртки, выбор у Горна, просьба дарителя и сила на шее. Сама вещь — test_charms_item.gd.
var n := 0
var bad := 0
var h
var p: Dictionary
var F
var C
var G
var Q
var Guard
var Story
var W                        # feats_host.gd
var R: Node
var items: Node
var game
var clock := 100000
const ALL := ["watch", "savva", "zahra", "fekla", "yana", "til"]
## Какой точкой говорят с дарителем: [загадка, номер]; у Стражницы обычный разговор в городе.
const TALK := {"savva": ["tell", 0], "zahra": ["zahra", -1], "fekla": ["fekla", -1], "yana": ["yana", -1], "til": ["til", -1]}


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
	F = load("res://scripts/feats.gd")
	C = load("res://scripts/charms.gd")
	G = load("res://scripts/gifts.gd")
	Q = load("res://scripts/town_questions.gd")
	Guard = load("res://scripts/item_guard.gd")
	Story = load("res://scripts/story.gd")
	root.get_node("Net").player_name = "Подарок"
	root.get_node("Save").WORLD_PATH = "user://autotest/charms_world.json"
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
	await parts()
	print("OK charms: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


func parts() -> void:
	tables()
	offers()
	news()
	for id in ALL:
		flow(id)
	refusals()
	powers()


# ---------- помощники ----------

func fresh(firsts: Array) -> void:
	p.level = 35
	p.xp = 0                                                 # иначе опыт за сцены копится и герой посреди проверки дорастает до 36
	p.cls = "warrior"
	p.gifts = []
	p.temp_gifts = {}
	p.gift_state = {"fate_blade": 0, "devourer": 0, "pet": false}
	p.firsts = F.MARKS.values().slice(0, 5) + ["feat:habit:warrior:front", "feat:habit:warrior:front:later", "feat:wake:keep", "feat:wake:keep:later",
		"feat:path:warrior:guard", "feat:path:warrior:guard:later"] \
		+ firsts.filter(func(k): return k.begins_with("deed:")).map(func(k): return k + ":later") + firsts    # последствия старых дел уже позади
	p.inv = []
	p.bank = []
	p.equip = {}
	p.buyback = []
	p.trade = 0
	p.materials = {}
	p.max_hp = 1000
	p.hp = 1000


func place(who: String) -> Vector2:
	return Q.places(who)[0]


func do(what: String, i: int) -> void:
	game.adventure("land", "riddle:%s:%d" % [what, i])


func tick() -> void:
	clock += 60000
	h.land.riddles.deeds.tick(clock)                          # очередь новостей общая: проверяем обоих в том же порядке, что и мир
	W.tick(clock)


func helped(id: String) -> Array:
	return C.LIST[id]["for"].duplicate()


func have() -> Array:
	return (p.inv + p.bank + p.equip.values()).filter(func(it): return Guard.kept(it))


## Герой с подарком id на шее на нужной ступени: "", ":help" или ":free".
func wear(id: String, stage := "") -> void:
	fresh([])
	p.gift_state.charm = "feat:charm:" + id + stage
	p.equip.neck = items.make("charm_" + id, 3, "", false)
	Guard.fit_all(p)


func percent(text: String) -> float:
	var found := RegEx.create_from_string("(\\d+)%").search(text)
	return float(found.get_string(1)) / 100.0 if found else -1.0


# ---------- проверки ----------

func tables() -> void:
	var names: Dictionary = load("res://scripts/host_professions.gd").NAMES
	var code := ""
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f not in ["charms.gd", "story.gd", "town_questions.gd", "town_talk.gd"]:
			code += FileAccess.get_file_as_string("res://scripts/" + f)
	check(C.LIST.keys() == ALL, "дарителей шестеро")
	check(Story.SCENES.has("feat:35") and Story.SCENES.has("feat:charm") and F.NEWS.has(35), "весть и сцена выбора есть")
	for id in ALL:
		var c: Dictionary = C.LIST[id]
		for key in c["for"]:
			var ok := false
			match str(key).get_slice(":", 0):
				"kill": ok = items.ENEMIES.has(key.get_slice(":", 1))
				"ask": ok = Q.LIST.any(func(row): return "ask:" + str(row.id) == key)
				"deed": ok = load("res://scripts/deeds.gd").LIST.any(func(d): return d.ways.any(func(w): return "deed:%s:%s" % [d.id, w[0]] == key))
				"secret": ok = '"%s"' % key in code
			check(ok, "дело есть в игре: " + key)
		for tail in ["later", "help", "free", "help:later", "free:later"]:
			check(Story.SCENES.has("feat:charm:%s:%s" % [id, tail]), "сцена есть: %s %s" % [id, tail])
		check(not Q.places(c.who).is_empty(), "даритель стоит в мире: " + c.who)
		check(c.mods.size() == 1 and c.cost.size() == 1, "одна выгода и одна цена: " + id)
		var key: String = "feat:charm:" + id
		for stage in [["", 1.0], [":help", 1.5], [":free", 0.5]]:
			var g: Dictionary = F.gift(key + stage[0])
			var real := absf(float(g.mods.values()[0]))
			check(is_equal_approx(real, absf(float(c.mods.values()[0])) * stage[1]) and is_equal_approx(percent(g.desc), snappedf(real, 0.01)), "число в словах: " + key + stage[0])
			check(G.get_gift(key + stage[0]) == g and g.get("when", "") == c.when, "дар находится по ключу: " + key + stage[0])
			check((str(c.price) in g.desc) == (stage[0] != ":free"), "цена в словах: " + key + stage[0])
			check("подарок" in G.tooltip(key + stage[0]), "в подсказке это подарок")
		check(is_equal_approx(percent(c.price), absf(float(c.cost.values()[0]))) and F.gift(key + ":price").mods == c.cost, "цена равна словам: " + id)
		for m in c.ask:
			check(names.has(m) and "%s ×%d" % [names[m], c.ask[m]] in F.stuff(c.ask), "материал известен: " + m)
		var b: Dictionary = items.BASES["charm_" + id]
		check(b.name == c.name and b.slot == "neck" and b.keepsake and not b.has("relic") and not b.has("grants"), "вещь: " + id)
	for junk in ["feat:charm:king", "feat:charm:yana:lie", "feat:charm:yana:help:x", "feat:charm:yana:price", "feat:path:mage:ice", ""]:
		check(not C.valid(junk), "выдумка не ключ: " + junk)


func offers() -> void:
	var me := {"hid": "aa", "firsts": helped("til") + [helped("yana")[0], helped("zahra")[0], helped("fekla")[0]]}
	var got: Array = C.offers(me)
	check(got.size() == 3 and got[0] == "til" and "watch" not in got and "savva" not in got, "первым тот, кому помогли больше")
	check(got == C.offers(me), "порядок не меняется")
	var orders := {}
	for i in 40:
		me.hid = "hero%d" % i
		orders[str(C.offers(me))] = true
		check(C.offers(me)[0] == "til", "доля важнее случая")
	check(orders.size() > 1, "при равной доле у героев разный порядок")
	check(C.offers({"hid": "a", "firsts": []}).is_empty() and C.offers({}).is_empty(), "без помощи нет и подарков")


func news() -> void:
	fresh(helped("yana"))
	p.pos = place("Лина")
	tick()
	check("feat:35" not in p.firsts, "один помощник: свёртков ещё нет")
	p.firsts.erase("feat:wake:keep:later")
	p.firsts.append_array(["x1", "x2"])
	tick()
	check("feat:wake:keep:later" in p.firsts, "ожидание свёртков не держит другие новости")
	p.firsts.append("secret:tower")
	p.level = 34
	tick()
	check("feat:35" not in p.firsts, "до 35 уровня тихо")
	p.level = 35
	p.pos = place("Захра")
	tick()
	check("feat:35" not in p.firsts, "вдали от города новостей нет")
	p.pos = place("Лина")
	tick()
	check("feat:35" in p.firsts and F.due("Горн, кузнец", p.firsts) == "charm" and Q.fresh("Горн, кузнец", p.firsts), "весть пришла, Горн ждёт")
	check(F.due("Лина", p.firsts) == "", "остальным сказать нечего")


func flow(id: String) -> void:
	var c: Dictionary = C.LIST[id]
	var other: String = "yana" if id != "yana" else "til"
	for way in 2:
		fresh(helped(id) + [helped(other)[0], "feat:35"])
		var at: int = ALL.find(id)
		p.pos = place("Горн, кузнец") + Vector2(400, 0)
		do("charm", at)
		check(not p.gift_state.has("charm") and p.inv.is_empty(), "издали свёрток не взять: " + id)
		p.pos = place("Горн, кузнец")
		p.hp = 0
		do("charm", at)
		p.hp = 1000
		do("charm", ALL.find("watch" if id != "watch" else "savva"))
		do("charm", 77)
		do("charm", -1)
		do("favour", 0)
		check(not p.gift_state.has("charm"), "чужой номер не проходит: " + id)
		while items.bag_used(p.inv) < items.bag_capacity(p):
			p.inv.append(items.make("sword", 0, "", false))
		do("charm", at)
		check(not p.gift_state.has("charm") and have().is_empty() and C.picked(p.firsts) == "" and "feat:charm" not in p.firsts, "полная сумка: ничего не записано")
		p.inv.clear()
		do("charm", at)
		do("charm", ALL.find(other))
		var key: String = "feat:charm:" + id
		check(p.gift_state.charm == key and key in p.firsts and "feat:charm" in p.firsts, "выбор записан: " + id)
		check(have().size() == 1 and p.inv[0].base == "charm_" + id and p.inv[0].rarity == 3 and p.inv[0].affixes.is_empty() and p.inv[0].lvl == 35, "вещь одна и без случайного: " + id)
		check(F.due("Горн, кузнец", p.firsts) == "", "второй раз не предложит: " + id)
		check(F.due(c.who, p.firsts) == "", "просьба не сразу: " + id)
		p.pos = place("Лина")
		tick()
		check(key + ":later" not in p.firsts, "письмо рано: " + id)
		p.firsts.append_array(["y1", "y2", "y3", "y4", "y5", "y6"])
		tick()
		check(key + ":later" in p.firsts and F.due(c.who, p.firsts) == "favour" and Q.fresh(c.who, p.firsts), "даритель просит: " + id)
		check(ALL.filter(func(o): return F.due(C.LIST[o].who, p.firsts) == "favour") == [id], "просит только он: " + id)
		speak(id)
		p.pos = place(c.who) + Vector2(0, 300)
		for m in c.ask:
			p.materials[m] = 50
		do("favour", way)
		check(p.gift_state.charm == key, "издали не ответить: " + id)
		p.pos = place(c.who)
		for m in c.ask:
			p.materials[m] = int(c.ask[m]) - 1
		var before: Dictionary = p.materials.duplicate()
		do("favour", 2)
		do("favour", -1)
		if way == 0:
			do("favour", 0)
			check(p.gift_state.charm == key and p.materials == before and F.due(c.who, p.firsts) == "favour", "мало материалов: можно вернуться: " + id)
			for m in c.ask:
				p.materials[m] = int(c.ask[m]) + 3
		do("favour", way)
		do("favour", 1 - way)
		do("favour", way)
		var done: String = key + ([":help", ":free"][way])
		check(p.gift_state.charm == done and p.firsts.count(done) == 1 and C.answer(p.firsts) == done, "ответ один: " + done)
		check(c.ask.keys().all(func(m): return p.materials[m] == (3 if way == 0 else before[m])), "материалы: " + done)
		check(F.due(c.who, p.firsts) == "", "больше не просит: " + id)
		p.pos = place("Лина")
		tick()
		check(done + ":later" not in p.firsts, "развязка рано: " + done)
		p.firsts.append_array(["z1", "z2", "z3", "z4", "z5", "z6"])
		tick()
		check(done + ":later" in p.firsts, "развязка пришла: " + done)
		var size: int = p.firsts.size()
		tick()
		check(p.firsts.size() == size and p.firsts.all(func(k): return p.firsts.count(k) == 1), "развязка одна: " + done)
		check(have().size() == 1, "вещь всё ещё одна: " + done)


## Разговор у настоящей точки открывает окно с кнопкой решения, а она — карточки.
func speak(id: String) -> void:
	var c: Dictionary = C.LIST[id]
	var talk = game.ui.shop.talk
	p.pos = place(c.who)
	game.me = h._private(1)
	if TALK.has(id):
		h.land.riddles.handle(1, TALK[id][0], TALK[id][1])
	else:
		game.ui.shop.open("talk", root.get_node("World").zones.interact.filter(func(s): return Q.who(s) == c.who)[0])
	check(talk.who == c.who and talk.win.visible, "разговор открылся: " + c.who)
	var title := "Решить: " + str(c.title)
	check(talk.extra.find_children("*", "Button", true, false).any(func(b): return title in b.text or title in str(b.find_children("*", "Label", true, false).map(func(l): return l.text))), "в разговоре есть просьба: " + c.who)
	var row: Dictionary = F.row("favour", game.me)
	check(row.who == c.who and row.ways.size() == 2 and str(row.text).length() <= 215 and F.stuff(c.ask) in row.ways[0][3], "окно просьбы: " + id)
	game.ui.shop.close_all()


## У Стражницы сразу и привычка, и дело о воре, и просьба: всё по очереди, ничего не теряется.
func refusals() -> void:
	fresh(helped("yana") + ["feat:35", "feat:charm:watch", "feat:charm:watch:later", "ask:thieves"])
	p.firsts = p.firsts.filter(func(k): return not str(k).begins_with("feat:habit"))
	p.gift_state.charm = "feat:charm:watch"
	p.pos = place("Стражница")
	check(F.due("Стражница", p.firsts) == "habit", "сначала привычка")
	do("favour", 1)
	check(p.gift_state.charm == "feat:charm:watch", "просьба ждёт очереди")
	do("habit", 0)
	check(F.due("Стражница", p.firsts) == "favour" and p.gift_state.has("habit"), "потом просьба")
	do("favour", 1)
	do("deed", 0)
	check(p.gift_state.charm == "feat:charm:watch:free" and "deed:thief:free" in p.firsts and p.gift_state.habit.begins_with("feat:habit:warrior:"), "всё решилось по отдельности")
	fresh(helped("yana") + helped("til") + ["feat:35"])
	p.pos = place("Горн, кузнец")
	p.trade = 5
	do("charm", ALL.find("yana"))
	check(not p.gift_state.has("charm"), "во время обмена свёрток не взять")


func powers() -> void:
	p.pos = Vector2(root.get_node("World").zones.camps[0].x, root.get_node("World").zones.camps[0].y)
	h.enemies.clear()
	h.host_enemies.spawn_at("slime", p.pos + Vector2(20, 0))
	var foe: int = h.enemies.keys().max()
	for id in ALL:
		var c: Dictionary = C.LIST[id]
		var gain: String = c.mods.keys()[0]
		var price: String = c.cost.keys()[0]
		for stage in [["", 1.0, 1.0], [":help", 1.5, 1.0], [":free", 0.5, 0.0]]:
			wear(id, stage[0])
			var e: Dictionary = h.enemies[foe]
			e.erase("elite")
			h.players.erase(2)
			var now := Time.get_ticks_msec()
			p.moved_at = now
			var ctx := {"enemy": e, "eid": foe}
			var worn: Dictionary = p.equip
			p.equip = {}
			var bare: float = h.gifts.mod(1, gain, ctx)
			var free: float = h.gifts.mod(1, price, ctx)
			check(C.ids(p).is_empty() and G.ids(p).is_empty(), "снятый оберег молчит: " + id)
			p.equip = worn
			if c.when != "":
				check(is_equal_approx(h.gifts.mod(1, gain, ctx), bare), "без условия силы нет: " + id)
			match c.when:
				"outnumbered":
					for k in 2:
						h.enemies[90001 + k] = e.duplicate(true)
						h.enemies[90001 + k].pos = p.pos + Vector2(30, 20 * k)
				"still": p.moved_at = now - 1000
				"low_hp": p.hp = 300
				"vs_elite": e.elite = true
			var tag: String = id + stage[0]
			check(is_equal_approx(h.gifts.mod(1, gain, ctx) - bare, float(c.mods[gain]) * stage[1]), "выгода: " + tag)
			check(is_equal_approx(h.gifts.mod(1, price, ctx) - free, float(c.cost[price]) * stage[2]), "цена: " + tag)
			numbers(id, stage, e, foe, ctx, worn)
			h.enemies.erase(90001)
			h.enemies.erase(90002)
	h.players.erase(2)
	h.enemies.erase(foe)
	for id in ALL:                                             # чужой оберег
		wear(id)
		p.gift_state.charm = "feat:charm:" + ("til" if id != "til" else "yana")
		check(G.ids(p).is_empty(), "чужой оберег не помогает: " + id)
		p.gift_state.erase("charm")
		check(G.ids(p).is_empty(), "без выбора не помогает: " + id)
		check("Подарено не тебе" in "".join(C.lines("charm_" + id, p)), "и карточка об этом говорит")
	wear("savva")
	p.equip.neck = items.make("hive_amulet", 4, "", false)
	check(not G.ids(p).any(func(k): return k.begins_with("feat:charm")), "с другим амулетом подарок молчит")


## Те же числа, которыми дерётся хост: урон, броня, здоровье, бег, уклонение, крит.
func numbers(id: String, stage: Array, e: Dictionary, foe: int, ctx: Dictionary, worn: Dictionary) -> void:
	var c: Dictionary = C.LIST[id]
	var tag: String = id + stage[0]
	for part in [[c.mods, stage[1]], [c.cost, stage[2]]]:
		var key: String = part[0].keys()[0]
		var add: float = float(part[0][key]) * part[1]
		match key:
			"dmg":
				p.gift_attacks = 0
				check(is_equal_approx(h.gifts.attack_factor(1, foe, false, ctx), 1.0 + add), "урон удара: " + tag)
			"armor":
				p.equip = worn.duplicate()
				p.equip.body = items.apply_level(items.make("armor", 2, "", false), 35)
				check(is_equal_approx(h.gifts.factor(1, "armor", ctx), 1.0 + add), "множитель брони: " + tag)
				check(absi(R.armor(p, h.gifts.factor(1, "armor", ctx)) - int(R.armor(p, 1.0) * (1.0 + add))) <= 1, "броня: " + tag)
				p.equip = worn
			"hp":
				check(absi(R.max_hp(p) - int(R.max_hp(p, 1.0) * (1.0 + add))) <= 1, "здоровье: " + tag)
				var hp: int = p.max_hp
				h.gifts.tick_at = 0
				h.gifts.update()
				check(p.max_hp == R.max_hp(p, h.gifts.factor(1, "hp")) and p.max_hp != hp, "здоровье пересчиталось у хоста: " + tag)
			"speed":
				p.equip = {}
				var slow: float = R.speed_mult(p)
				p.equip = worn
				check(is_equal_approx(R.speed_mult(p) / slow, 1.0 + add), "бег: " + tag)
			"dodge":
				check(is_equal_approx(G.mod(p, "dodge"), add), "уклонение в окне героя: " + tag)
			"crit":
				p.stats.agi = 40
				p.equip = {}
				var calm: float = R.crit_chance(p)
				p.equip = worn
				check(is_equal_approx(R.crit_chance(p) - calm, add), "крит: " + tag)
