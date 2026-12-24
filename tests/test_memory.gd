extends SceneTree
## Чья это вещь, веха 45 уровня: места двадцати одной реликвии, воспоминание, решение у Горна, вести и цена опытом.
## Сила помнящей и забывшей вещи — test_memory_power.gd.
var n := 0
var bad := 0
var h
var p: Dictionary
var M
var F
var Q
var D
var Awake
var Guard
var Story
var Sites
var R: Node
var items: Node
var world: Node
var game
var clock := 100000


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
	world = root.get_node("World")
	M = load("res://scripts/relic_memory.gd")
	F = load("res://scripts/feats.gd")
	Q = load("res://scripts/town_questions.gd")
	D = load("res://scripts/deeds.gd")
	Awake = load("res://scripts/relic_awake.gd")
	Guard = load("res://scripts/item_guard.gd")
	Story = load("res://scripts/story.gd")
	Sites = load("res://scripts/adventure_sites.gd")
	root.get_node("Net").player_name = "Память"
	root.get_node("Save").WORLD_PATH = "user://autotest/memory_world.json"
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
	await parts()
	print("OK memory: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


func parts() -> void:
	tables()
	places()
	prompts()
	for id in M.LIST:
		for way in M.WAYS:
			flow(id, way)
	copies()
	news()
	later()
	toll()
	saved()
	traded()


# ---------- помощники ----------

func fresh(level := 45) -> void:
	p.level = level
	p.cls = "warrior"
	p.gifts = []
	p.temp_gifts = {}
	p.gift_state = {"fate_blade": 0, "devourer": 0, "pet": false}
	p.firsts = []
	p.quests = {"journey": 99}
	p.inv = []
	p.bank = []
	p.equip = {}
	p.buyback = []
	p.trade = 0
	p.materials = {}
	p.stunned_until = 0
	p.rest = 0.0
	p.max_hp = 1000
	p.hp = 1000


func relic(id: String, memory := "", awake := true) -> Dictionary:
	var it: Dictionary = items.make(id, 4, "", false)
	it.affixes = []
	if awake:
		it.awake = true
	if memory != "":
		it.memory = memory
	Guard.fit(it, int(p.level))
	return it


func wear(it: Dictionary) -> Dictionary:
	p.equip[items.slot_of(it)] = it
	return it


func recall(id: String) -> void:
	game.adventure("land", "riddle:recall:%d" % M.LIST.keys().find(id))


func decide(way: String, uid: String) -> void:
	game.adventure("relic", "memory:%s:%s" % [way, uid])


func smithy() -> Vector2:
	var s: Dictionary = h.professions.spot_of("workshop")
	return Vector2(s.x, s.y)


func pay(way: String) -> void:
	p.materials = M.COST[way].duplicate()


# ---------- проверки ----------

func tables() -> void:
	var Relics = load("res://scripts/relics.gd")
	var all: Array = items.BASES.keys().filter(func(b): return items.BASES[b].get("relic", false))
	check(all.size() == 21 and all.all(func(b): return M.LIST.has(b)) and M.LIST.size() == 21, "у каждой реликвии есть память")
	check(Relics.RELICS.keys().all(func(b): return M.LIST.has(b)), "и у каждой кованой")
	var texts := {}
	for id in M.LIST:
		var row: Dictionary = M.LIST[id]
		check(row.whose in ["beast", "folk"] and not row.force.is_empty() and Story.SCENES.has("feat:relic:" + id), "запись целая: " + id)
		check(not texts.has(Story.SCENES["feat:relic:" + id][1]), "сцена своя: " + id)
		texts[Story.SCENES["feat:relic:" + id][1]] = true
		check(M.change(id, 1.5).size() == row.force.size(), "изменения словами: " + id)
		# число из списка есть и в описании силы: порядок такой же, сначала обычная, потом пробуждённая
		var words: String = str(load("res://scripts/relic_skills.gd").TEXT[id]) + " " + str(Awake.TEXT[id])
		for f in row.force:
			var num := str(f[1]).trim_suffix(".0").replace(".", ",")
			if f[0] in ["Сколько здоровья вернётся", "Яд, что переходит на соседа", "Яд после смерти врага", "Ответный удар"]:
				continue                                         # там словами: «с тем здоровьем», «травит», «целиком»
			var spoken: bool = num + {"%": "%", "с": " с"}.get(f[2], "") in words or (f[1] == 50 and ("половин" in words)) or (f[0] == "Обвал" and "60%" in words)
			check(spoken, "%s: в описании нет числа «%s %s»" % [id, f[0], num])
	for way in M.WAYS:
		check(Story.SCENES.has("feat:memory:" + way) and not Story.SCENES.has("feat:memory:%s:later" % way), "сцена решения: " + way)
		for whose in ["beast", "folk"]:
			check(Story.SCENES.has("feat:memory:%s:%s:later" % [way, whose]), "позже: %s %s" % [way, whose])
		for m in M.COST[way]:
			check(load("res://scripts/host_professions.gd").NAMES.has(m), "материал есть: " + m)
	check(F.MARKS[45] == "feat:45" and F.NEWS.has(45) and Story.SCENES.has("feat:45"), "веха записана")
	check("8%" in M.WAYS.keep.price and is_equal_approx(M.TOLL, 0.08) and "полтора" in M.WAYS.keep.gain and M.MORE == 1.5, "слова и числа: помнит")
	check("30%" in M.WAYS.clean.price and is_equal_approx(M.LESS, 0.7) and "%s" in M.WAYS.clean.gain and "урон +8%" in M.row(relic("moon_bow", "seen"), {}).ways[1][2], "слова и числа: забыла")


## Точка на твёрдой земле своей местности, до неё есть дорога, и она не спорит с другими подсказками E.
func places() -> void:
	var others: Array = game.interact.spots.filter(func(s): return s.get("action", "") != "memory")
	for id in M.LIST:
		var at: Vector2 = M.LIST[id].at
		var region: String = world.region_at(at)
		check(region != "" and str(M.LIST[id].where).begins_with(str(world.regions[region].name) + ","), "%s: место названо верно, а стоит в %s" % [id, region])
		check(not world.blocked(at, 10.0) and not Sites.water(at), "на месте можно стоять: " + id)
		var near: Array = others.filter(func(s): return Vector2(s.x, s.y).distance_to(at) <= 40.0)
		check(near.is_empty(), "%s: рядом чужая подсказка %s" % [id, near.map(func(s): return s.label)])
		var doors: Array = world.exits.filter(func(e): return e.region == region).map(func(e): return game.interact._exit_mark(e))
		match region:
			"cave", "mine": doors.append(load("res://scripts/way_stones.gd").STONES[region].pos + Vector2(0, 20))
			"sky":                                                 # между островами летают по канатам
				check(load("res://scripts/sky.gd").solid(at), "под ногами скала: " + id)
				for f in load("res://scripts/sky.gd").FLIGHTS:
					doors.append_array([f[0], f[1]])
		check(doors.any(func(d): return h.nav.reachable(at, d)), "есть дорога: " + id)   # от точки к двери: сама она может стоять у стены
		for other in M.LIST:
			check(other == id or at.distance_to(M.LIST[other].at) > 80.0, "места не сливаются: %s и %s" % [id, other])


## Подсказку видит только тот, чья вещь просится; знак есть на карте.
func prompts() -> void:
	fresh()
	var spots: Array = game.interact.spots.filter(func(s): return s.get("action", "") == "memory")
	check(spots.size() == 21, "точек столько же, сколько вещей")
	for id in M.LIST:
		var s: Dictionary = spots.filter(func(x): return x.relic == id)[0]
		for row in [["", true, 45, true], ["", false, 45, false], ["", true, 44, false], ["seen", true, 45, false], ["keep", true, 45, false]]:
			fresh(row[2])
			wear(relic(id, row[0], row[1]))
			game.me = h._private(1)
			check(game.interact.spot_visible(s) == row[3] and M.wants(game.me) == ([id] if row[3] else []), "подсказка %s %s" % [id, row])
		fresh()
		p.inv = [relic(id)]
		game.me = h._private(1)
		check(not game.interact.spot_visible(s), "из сумки вещь не просится: " + id)


func flow(id: String, way: String) -> void:
	var at: Vector2 = M.LIST[id].at
	var tag := "%s %s" % [id, way]
	# на месте: рано, спит, не надета, далеко, мёртв, обмен
	for why in ["low", "asleep", "bag", "far", "dead", "trade"]:
		fresh(44 if why == "low" else 45)
		var it := relic(id, "", why != "asleep")
		if why == "bag":
			p.inv.append(it)
		else:
			wear(it)
		p.pos = at + (Vector2(M.NEAR + 2.0, 0) if why == "far" else Vector2.ZERO)
		p.hp = 0 if why == "dead" else 1000
		p.trade = 7 if why == "trade" else 0
		recall(id)
		h.land.riddles.feats.handle(1, "recall", M.LIST.keys().find(id))     # и мимо общих ворот
		check(not it.has("memory") and p.firsts.is_empty(), "%s: не вспоминает, если %s" % [tag, why])
	fresh()
	var it := wear(relic(id))
	p.pos = smithy()
	pay(way)
	decide(way, it.uid)
	check(not it.has("memory") and p.materials == M.COST[way], "сначала место: " + tag)
	p.pos = at
	recall(id)
	check(it.memory == "seen" and "feat:relic:" + id in p.firsts and M.force(it) == 1.0, "вспомнила: " + tag)
	# у Горна: чужой uid, выдуманный, нет материалов, далеко, обмен
	p.pos = smithy()
	p.materials = {}
	decide(way, it.uid)
	check(it.memory == "seen" and p.materials.is_empty(), "без материалов нельзя: " + tag)
	var short: Dictionary = M.COST[way].duplicate()
	short[short.keys()[1]] -= 1
	p.materials = short.duplicate()
	var said: String = load("res://scripts/memory_host.gd").decide(h, 1, "%s:%s" % [way, it.uid])
	check(p.materials == short and it.memory == "seen" and "×1" in said, "не хватило одного: ничего не потрачено: " + tag)
	pay(way)
	var q: Dictionary = p.duplicate(true)
	q.equip = {}
	q.inv = [relic(id, "seen")]
	h.players[2] = q
	for uid in [q.inv[0].uid, "нет", ""]:
		decide(way, uid)
	h.players.erase(2)
	decide("lie", it.uid)
	check(it.memory == "seen" and q.inv[0].memory == "seen" and p.materials == M.COST[way], "чужая и выдуманная вещь: " + tag)
	p.pos = smithy() + Vector2(300, 0)
	decide(way, it.uid)
	load("res://scripts/memory_host.gd").decide(h, 1, "%s:%s" % [way, it.uid])
	p.pos = smithy()
	p.trade = 5
	decide(way, it.uid)
	load("res://scripts/memory_host.gd").decide(h, 1, "%s:%s" % [way, it.uid])
	p.trade = 0
	check(it.memory == "seen" and p.materials == M.COST[way], "далеко и во время обмена нельзя: " + tag)
	# решение, и второе такое же ничего не меняет
	if way == "keep":                                            # надетая и из сумки решаются одинаково
		p.equip.clear()
		p.inv = [it]
	decide(way, it.uid)
	check(it.memory == way and p.materials.values().all(func(v): return v == 0), "решено, материалы ушли: " + tag)
	var whose := "feat:memory:%s:%s" % [way, M.LIST[id].whose]
	check("feat:memory:" + way in p.firsts and p.firsts.count(whose) == 1 and M.echoes(p.firsts) == [whose], "память о решении: " + tag)
	pay(way)
	var size: int = p.firsts.size()
	decide(way, it.uid)
	decide("clean" if way == "keep" else "keep", it.uid)
	check(it.memory == way and p.materials == M.COST[way] and p.firsts.size() == size, "второй раз не решают: " + tag)
	p.equip = {}
	wear(it)
	p.pos = at
	recall(id)
	check(it.memory == way, "и место больше не зовёт: " + tag)


## Вторая такая же реликвия решается отдельно, а сцена и запись остаются одни.
func copies() -> void:
	fresh()
	var a := wear(relic("bog_boots"))
	var b := relic("bog_boots")
	p.pos = M.LIST.bog_boots.at
	recall("bog_boots")
	check(a.memory == "seen" and not b.has("memory"), "вспоминает только надетая")
	wear(b)
	recall("bog_boots")
	p.inv = [a]
	p.pos = smithy()
	p.materials = {"sailcloth": 9, "gem": 9, "guild_bronze": 9, "star_iron": 9}
	decide("keep", a.uid)
	decide("clean", b.uid)
	check(a.memory == "keep" and b.memory == "clean" and M.echoes(p.firsts).size() == 2 and p.firsts.count("feat:relic:bog_boots") == 1, "у каждой вещи своё решение")


func news() -> void:
	var W = h.land.riddles.feats
	for row in [["equip", 45, true, true], ["inv", 45, true, true], ["bank", 45, true, true], ["inv", 44, true, false], ["inv", 45, false, false]]:
		fresh(row[1])
		p.firsts = F.MARKS.values().slice(0, 7) + ["feat:habit:warrior:front", "feat:habit:warrior:front:later"]
		var it := relic("moon_bow", "", row[2])
		if row[0] == "equip":
			wear(it)
		else:
			p[row[0]].append(it)
		p.pos = Q.places("Лина")[0]
		clock += 60000
		W.tick(clock)
		check(("feat:45" in p.firsts) == row[3], "весть: %s" % [row])
		check(F.news(45, p) == (F.NEWS[45] if row[2] and row[1] == 45 else "Пробуди реликвию: с этого уровня она вспомнит прежнего хозяина."), "строка при уровне: %s" % [row])
	check(F.due("Горн, кузнец", ["feat:45"]) == "", "дела на один раз у Горна нет")
	# без реликвии веха не держит другие новости
	fresh()
	p.firsts = F.MARKS.values().slice(0, 7) + ["feat:habit:warrior:front"] + range(8).map(func(i): return "x%d" % i)
	p.pos = Q.places("Лина")[0]
	clock += 60000
	W.tick(clock)
	check("feat:habit:warrior:front:later" in p.firsts and "feat:45" not in p.firsts, "другие новости идут")


func later() -> void:
	var W = h.land.riddles.feats
	for way in M.WAYS:
		for whose in ["beast", "folk"]:
			fresh()
			var key := "feat:memory:%s:%s" % [way, whose]
			p.firsts = F.MARKS.values() + ["feat:memory:" + way, key]
			p.pos = Q.places("Лина")[0]
			clock += 60000
			W.tick(clock)
			check(key + ":later" not in p.firsts, "сразу не напоминает: " + key)
			p.firsts.append_array(range(7).map(func(i): return "x%d" % i))
			for i in 3:
				clock += 60000
				W.tick(clock)
			check(p.firsts.count(key + ":later") == 1 and "feat:memory:%s:later" % way not in p.firsts, "чем обернулось: " + key)
	check(D.says("Старый Ив", ["feat:memory:keep"]).any(func(s): return "кота" in s) and D.says("Горн, кузнец", ["feat:memory:clean"]).size() == 1, "в городе замечают")


func toll() -> void:
	fresh()
	var give := func() -> int:
		p.xp = 0
		h.skills.give_xp(1, 10000)
		return int(p.xp)
	p.level = 45
	var base: int = give.call()
	var set := ["moon_bow", "weaver_cloak", "hive_amulet", "winter_plate", "mirror_visor", "bog_boots", "deep_shield"]
	for i in set.size():
		wear(relic(set[i], "keep"))
		check(absf(give.call() - base * (1.0 - minf(0.4, 0.08 * (i + 1)))) <= 1.0, "опыт с %d вещами: %d из %d" % [i + 1, give.call(), base])
	for state in ["", "seen", "clean"]:
		p.equip = {}
		wear(relic("moon_bow", state))
		check(give.call() == base, "остальные опыта не берут: " + state)
	p.equip = {}
	p.inv = [relic("moon_bow", "keep")]
	check(give.call() == base, "и из сумки не берут")
	wear(relic("moon_bow", "keep"))
	p.xp = 0
	load("res://scripts/progress.gd").first(h, 1, "проба", "Проба", 10000)
	check(absi(int(p.xp) - roundi(base * 0.92)) <= 1, "и за первые разы тоже")
	p.level = R.MAX_LEVEL
	p.xp = R.xp_to_next(R.MAX_LEVEL)
	h.skills.give_xp(1, 10000)
	check(int(p.xp) == R.xp_to_next(R.MAX_LEVEL) and int(p.level) == R.MAX_LEVEL, "на последнем уровне ничего не ломает")


func saved() -> void:
	var S := root.get_node("Save")
	fresh()
	for state in ["seen", "keep", "clean"]:
		p.equip = {}
		var it := wear(relic("acid_blade", state))
		p.inv = [relic("bog_boots", state)]
		p.bank = [relic("moon_bow", state)]
		p.buyback = [{"item": relic("tusk_axe", state), "price": 5}]
		var kept: Dictionary = S.sanitize_char(JSON.parse_string(JSON.stringify(p.duplicate(true))))
		check(kept.equip.weapon.memory == state and kept.inv[0].memory == state and kept.bank[0].memory == state and kept.buyback[0].item.memory == state, "переживает сохранение: " + state)
		check(kept.equip.weapon.dmg == it.dmg, "и числа те же: " + state)
	for junk in ["", "KEEP", "forget", 1, true, null, ["keep"], {"keep": 1}]:
		var raw := relic("acid_blade")
		raw.memory = junk
		check(not items.normalize(raw).has("memory") and M.way(raw) == "" and M.force(raw) == 1.0, "мусор не память: %s" % [junk])
		check(not h.market.restore_item(raw).has("memory"), "и на рынке: %s" % [junk])
	var raw := relic("acid_blade", "keep", false)
	check(not items.normalize(raw).has("memory") and M.force(raw) == 1.0, "спящая не помнит")
	raw = items.make("sword", 0, "", false)
	raw.merge({"awake": true, "memory": "keep"})
	check(not items.normalize(raw).has("memory"), "обычный меч не помнит")
	check(h.market.restore_item(JSON.parse_string(JSON.stringify(relic("acid_blade", "clean")))).memory == "clean", "лот рынка помнит")


## Вещь меняет хозяина: память уходит с ней, младшему герою она по росту.
func traded() -> void:
	fresh()
	var it := relic("moon_bow", "clean")
	it.lock = false
	var strong: int = it.dmg
	p.inv = [it]
	var q: Dictionary = p.duplicate(true)
	q.merge({"name": "Друг", "peer_id": 2, "inv": [], "level": 20, "firsts": []}, true)
	h.players[2] = q
	h.trader.trades[77] = {"a": 1, "b": 2, "offer": {1: [it.uid], 2: []}, "ok": {1: true, 2: true}}
	p.trade = 77
	q.trade = 77
	h.trader._execute_trade(77)
	check(p.inv.is_empty() and q.inv.size() == 1 and q.inv[0].memory == "clean" and q.inv[0].lvl == 20 and q.inv[0].dmg < strong, "обмен несёт память")
	q.equip.weapon = q.inv[0]
	check(is_equal_approx(M.force(q.equip.weapon), 0.7), "и у младшего она работает")
	h.players.erase(2)
	p.inv = [relic("bog_boots", "keep")]
	p.inv[0].lock = false
	Guard.toss(h, p, p.inv[0].uid)
	check(h.loots.values().any(func(l): return l.item.base == "bog_boots" and l.item.memory == "keep"), "и на земле")
