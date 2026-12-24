extends SceneTree
## Большая тайна и решения: колокольчики висят у дорог и до них можно дойти, порядок звона держится по ночам, вода уходит навсегда,
## язык колокола открывает третью судьбу. У каждого решения есть и выгода, и цена, они действуют, а позже о них напоминают.
const R := preload("res://scripts/ringer.gd")
var n := 0
var bad := 0
var h
var p: Dictionary
var world: Node
var save: Node
var game
var K
var D


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	world = root.get_node("World")
	save = root.get_node("Save")
	root.get_node("Net").player_name = "Звонарь"
	save.WORLD_PATH = "user://autotest/ringer_world.json"
	save.store_world({"ringer": {}, "bell": "", "bell_at": 0})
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
	p.firsts = []
	K = h.land.riddles.ringer
	D = load("res://scripts/deeds.gd")
	places()
	bells()
	await room()
	deeds()
	vote()
	print("OK ringer: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


func places() -> void:
	for i in R.BELLS.size():
		var at: Vector2 = R.BELLS[i]
		check(world.region_at(at) == R.ORDER[i], "колокольчик в своей локации: " + R.ORDER[i])
		check(not world.blocked(at + Vector2(0, 10), 5.0), "к нему можно подойти: " + R.ORDER[i])
		check(root.get_node("Items").BASES.has("map_" + R.ORDER[i]), "карту места рисует Лина: " + R.ORDER[i])
		check(R.SIGNS[i].size() == 5 and R.SIGNS.count(R.SIGNS[i]) == 1, "знак свой")
		for other in world.zones.interact:
			check(Vector2(other.x, other.y).distance_to(at) > 24.0 or "guild" in str(other.get("id", "")), "не слипается с точкой %s" % other.label)
	var seen := {}
	for s in 12:
		var o := R.order(s)
		check(o.duplicate().filter(func(x): return o.count(x) == 1).size() == 7, "все семь по разу")
		seen[str(o)] = true
	check(seen.size() > 8, "порядок у миров разный")
	for at in [R.DOWN, R.LADDER + Vector2(0, 14), R.DESK, R.TONGUE + Vector2(0, 8)]:
		check(world.region_at(at) == "ringer" and not world.blocked(at, 5.0), "в комнате можно стоять: %s" % at)
	check(not world.blocked(R.UP, 5.0) and world.region_at(R.UP) == "town", "выход у колодца свободен")


func ring(i: int) -> void:
	p.pos = R.BELLS[i] + Vector2(0, 10)
	K.handle(1, "guild", i)


func bells() -> void:
	var o: Array = R.order(K.world_seed())
	K.phase = func(): return 0.2
	ring(o[0])
	check(K.step == 0, "днём не считается")
	K.phase = func(): return 0.75
	p.pos = Vector2.ZERO
	K.handle(1, "guild", o[0])
	check(K.step == 0, "издали не позвонить")
	ring(o[1])
	check(K.step == 0, "начинать с первого")
	ring(o[0])
	ring(o[1])
	check(K.step == 2 and K.state().hum == o.slice(0, 2), "два гудят")
	ring(o[0])
	check(K.step == 2, "гудящий не сбивает")
	check(int(save.load_world().ringer.step) == 2, "гул переживает перезапуск")
	ring(o[4])
	check(K.step == 0, "ошибка обрывает гул")
	ring(o[0])
	K.until = Time.get_unix_time_from_system() - 1.0
	K.tick(0)
	check(K.step == 0, "через три ночи гул стихает")
	K.handle(1, "well", 0)
	p.pos = R.UP
	K.handle(1, "well", 0)
	check(world.region_at(p.pos) == "town", "пока вода, вниз не спуститься")
	for i in o:
		ring(i)
	check(K.open and "story:seven" in p.firsts, "вода ушла")
	check(save.load_world().ringer.open == true, "и не вернётся")


func room() -> void:
	p.pos = R.UP
	K.handle(1, "well", 0)
	check(world.region_at(p.pos) == "ringer", "герой в комнате")
	await create_timer(0.1).timeout
	check(world.region_at(game.my_pos) == "ringer", "и на экране тоже")
	p.pos = R.DESK
	for i in 5:
		K.handle(1, "diary", 0)
	check(["story:iv1", "story:iv2", "story:iv3", "story:iv4"].all(func(k): return k in p.firsts), "тетрадь прочитана")
	p.pos = R.TONGUE
	var coins: int = p.coins
	K.handle(1, "tongue", 0)
	K.handle(1, "tongue", 0)
	check("secret:tongue" in p.firsts and p.coins == coins + 300, "язык найден, награда одна")
	p.pos = R.LADDER + Vector2(0, 14)
	K.handle(1, "up", 0)
	check(world.region_at(p.pos) == "town", "обратно в городе")


func deeds() -> void:
	var Q = load("res://scripts/town_questions.gd")
	var Story = load("res://scripts/story.gd")
	var W = h.land.riddles.deeds
	for i in D.LIST.size():
		var d: Dictionary = D.LIST[i]
		check(not Q.places(d.who).is_empty(), "житель есть: " + d.who)
		check(str(d.text).length() <= 215, "слова короткие: " + d.id)
		for k in 2:
			var key := "deed:%s:%s" % [d.id, d.ways[k][0]]
			check(Story.SCENES.has(key) and Story.SCENES.has(key + ":later"), "есть сцена и её продолжение: " + key)
			var good := 0
			var ill := 0
			for what in D.EFFECT[key]:
				var up: bool = float(D.EFFECT[key][what]) > 1.0
				if up == (what in ["sell", "bounty"]):
					good += 1
				else:
					ill += 1
			check(ill == 1 and good == 1, "выгода и цена: " + key)
		p.firsts = []
		p.pos = Q.places(d.who)[0]
		W.handle(1, "deed", i * 10)
		check(p.firsts.is_empty(), "без повода не решают: " + d.id)
		p.firsts = [d.need]
		check(D.due(d.who, p.firsts) == i and Q.fresh(d.who, p.firsts), "житель ждёт решения: " + d.id)
		p.pos = Vector2.ZERO
		W.handle(1, "deed", i * 10)
		check(D.chosen(i, p.firsts) == "", "издали не решают: " + d.id)
		p.pos = Q.places(d.who)[0]
		W.handle(1, "deed", i * 10 + 1)
		W.handle(1, "deed", i * 10)
		check(D.chosen(i, p.firsts) == "deed:%s:%s" % [d.id, d.ways[1][0]] and D.due(d.who, p.firsts) == -1, "решение одно: " + d.id)
		check(not D.says(d.who, p.firsts).is_empty() or d.who in ["Савва", "Вера"], "о нём говорят: " + d.id)
	var items: Node = root.get_node("Items")
	var it: Dictionary = items.shop_item("sword", 5)
	p.firsts = []
	var buy: int = items.shop_price(p, it, true)
	var sell: int = items.shop_price(p, it, false)
	p.firsts = ["deed:mira:vouch"]
	check(items.shop_price(p, it, true) < buy and items.shop_price(p, it, false) < sell, "поручитель покупает дешевле и продаёт дешевле")
	p.firsts = ["deed:mira:vouch", "deed:thief:free", "deed:mira:trial"]
	check(items.shop_price(p, it, true) > items.shop_price(p, it, false), "перепродажей не заработать")
	var b: Dictionary = items.BOUNTIES[0]
	p.firsts = ["deed:thief:lock"]
	check(D.bounty(p, b) == roundi(int(b.reward) * 1.15), "заказы дороже")
	for row in [["deed:ataman:word", 0.0, 1.0], ["deed:thief:lock", 1.5, 1.0], ["deed:diary:keep", 1.0, 0.5]]:
		p.level = 10
		p.firsts = []
		p.coins = 1000
		p.xp = 500
		h.talents.death(1)
		var coins: int = 1000 - p.coins
		var xp: int = 500 - p.xp
		p.firsts = [row[0]]
		p.coins = 1000
		p.xp = 500
		h.talents.death(1)
		check(absi((1000 - p.coins) - roundi(coins * row[1])) <= 1 and absi((500 - p.xp) - roundi(xp * row[2])) <= 1, "цена смерти: " + row[0])
	# позже
	p.hp = p.max_hp
	p.pos = R.UP
	p.firsts = ["deed:thief:free"]
	W.next_at.clear()
	W.look_at.clear()
	W.tick(1000)
	check(p.firsts.size() == 1, "сразу не напоминает")
	for i in 6:
		p.firsts.append("x%d" % i)
	W.tick(9000)
	check("deed:thief:free:later" in p.firsts, "последствие пришло")
	var talk = game.ui.shop
	p.firsts = ["ask:thieves"]
	h._send_self(1)
	talk.deed.open(0)
	check(talk.deed.visible and talk.deed.ok.disabled and talk.deed.cards.size() == 2, "окно решения")
	talk.deed._choose(1)
	check(not talk.deed.ok.disabled, "подтверждают отдельно")
	talk.close_all()
	check(not talk.deed.visible, "окно закрылось")


func vote() -> void:
	var F = h.land.riddles.foundry
	var S = load("res://scripts/foundry.gd")
	for e in h.enemies.keys():
		if h.enemies[e].kind == "boss_severin":
			h.host_enemies.despawn(e)
	p.firsts = ["kill:boss_severin"]
	p.pos = S.BELL + Vector2(0, 20)
	F.handle(1, "fate", 0)
	F.handle(1, "vote", 2)
	check(F.vote.picked.is_empty(), "без языка не позвонить")
	p.firsts.append("secret:tongue")
	F._show_vote()
	check(game.land_view.riddles.foundry.vote.cards[2].visible, "третий путь виден")
	F.handle(1, "vote", 2)
	F.tick(F.last + 10)
	check(world.bell == "ring" and "title:ringer" in p.firsts and "story:ring" in p.firsts, "герои позвонили")
	check(D.factor(p, "memory") == 2.0 and D.factor(p, "buy") == 1.1 and D.find(p) == 0.1, "звонарь платит памятью, город ценами")
	check(D.factor({"firsts": []}, "memory") == 1.0 and D.find({"firsts": []}) == 0.0, "кто не звонил, тому ни удачи, ни цены")
	check(1 in K.state().ringers, "колокольчик на поясе")
	var W = h.land.riddles.deeds
	p.pos = R.UP
	W.next_at.clear()
	W.look_at.clear()
	W.tick(20000)
	check("story:ring_later" not in p.firsts, "последствия не сразу")
	W.bell_at = 0.0
	W.next_at.clear()
	W.look_at.clear()
	W.tick(30000)
	check("story:ring_later" in p.firsts, "последствия судьбы колокола пришли")
	world.bell = "recast"
	check(D.factor({"firsts": []}, "sell") == 0.9, "перелитый колокол берёт сбор")
	world.bell = ""
