extends SceneTree
## Изнанка: дома стоят там же, где руины, до каждой двери можно дойти, чужая вещь съедает вечер, удар возвращает к входу,
## вспомнившие дома остаются и укрывают, Тень приходит один раз на мир, а дверь закрывают насовсем.
const E := preload("res://scripts/eve.gd")
var n := 0
var bad := 0
var h
var p: Dictionary
var world: Node
var save: Node
var game
var K
var t := 1000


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
	root.get_node("Net").player_name = "Вечер"
	save.WORLD_PATH = "user://autotest/eve_world.json"
	save.store_world({"eve": {}})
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
	K = h.land.riddles.eve
	places()
	await evening()
	await shade()
	choice()
	print("OK eve: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


func places() -> void:
	var goals := [E.EXIT + Vector2(0, 10), E.WELL + Vector2(0, 12), E.FAR]
	for i in 6:
		goals.append(E.porch(i))
		check(E.house(i) - E.O == E.Quarter.HOUSES[i] - E.FROM, "дом на месте руин: %d" % i)
	for i in 5:
		goals.append(E.thing(i) + Vector2(0, 8))
		check(E.Quarter.SIGNS[i] == E.THINGS[i] or i == 3, "вещь и знак совпадают: " + E.THINGS[i])
	var seen := {}                                           # обход от входа шагом 6
	var queue := [E.START]
	while not queue.is_empty():
		var at: Vector2 = queue.pop_back()
		for d in [Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6)]:
			var to: Vector2 = at + d
			if not seen.has(to) and E.RECT.has_point(to) and not world.blocked(to, 6.0):
				seen[to] = true
				queue.append(to)
	for g in goals:
		check(seen.keys().any(func(s): return s.distance_to(g) < 12.0), "сюда можно дойти: %s" % (g - E.O))
	check(not seen.keys().any(func(s): return E._depth(s - E.O) > 6.0), "в пустоту не выйти")
	check(not world.blocked(E.DOOR + Vector2(0, 18), 5.0) and world.region_at(E.DOOR) == "burnt", "дверь стоит в квартале")
	for r in world.regions.values():
		check(r.id == "eve" or not r.rect.intersects(E.RECT), "место свободно: " + r.id)


func step(sec: float) -> void:
	for i in int(ceil(sec / 0.4)):
		t += 400
		K.tick(t)


func give(item: int, house: int) -> void:
	p.pos = E.thing(item) + Vector2(0, 8)
	K.handle(1, "evetake", item)
	p.pos = E.porch(house)
	K.handle(1, "evehome", house)


func evening() -> void:
	p.pos = E.DOOR + Vector2(0, 18)
	K.handle(1, "evedoor", 0)
	check(world.region_at(p.pos) == "burnt", "до судьбы колокола дверь закрыта")
	p.firsts = ["secret:bell_fate"]
	K.handle(1, "evedoor", 0)
	check(world.region_at(p.pos) == "eve" and "story:eve" in p.firsts, "герой в Изнанке")
	step(1.0)
	var was: float = K.left
	give(0, 1)
	check(not K.lit.has(true) and was - K.left >= E.SLIP - 0.1, "чужая дверь съедает вечер")
	p.pos = Vector2.ZERO
	K.handle(1, "evetake", 0)
	check(K.carry.is_empty(), "издали не взять")
	give(0, 0)
	check(K.lit[0] and "story:eve_shoe" in p.firsts, "дом вспомнили")
	p.pos = E.thing(1) + Vector2(0, 8)
	K.handle(1, "evetake", 1)
	check(K.carry == {1: 1}, "вещь в руках")
	step(E.EVENING + 1.0)
	check(p.pos.distance_to(E.START) < 20.0 and K.carry.is_empty() and K.lit[0], "удар вернул к входу, а дом остался")
	p.pos = E.thing(1) + Vector2(0, 8)
	K.handle(1, "evetake", 1)
	p.pos = E.porch(0)
	step(E.EVENING + 0.5)
	check(p.pos.distance_to(E.porch(0)) < 2.0 and K.carry == {1: 1}, "у горящего окна удар не страшен")
	check(save.load_world().eve.lit == [0.0], "дома переживают перезапуск")
	p.pos = E.DOOR
	step(0.5)
	check(K.carry.is_empty() and K.left == E.EVENING, "вещь отсюда не вынести")
	var v = game.land_view.riddles.eve
	check(not v.spot_visible("riddle:evetake:0") and v.spot_visible("riddle:evetake:1") and not v.spot_visible("riddle:evevera"), "видно, что ещё на столе")
	p.pos = E.START
	game.my_pos = E.START
	h._send_self(1)
	K._send()
	await create_timer(0.2).timeout
	check(v.panel.visible and "1 из 5" in v.count.text, "часы на экране")


func shade() -> void:
	for i in range(1, 5):
		give(i, i)
	check(not K.lit.has(false), "пять окон горят")
	step(0.5)
	check(h.enemies.has(K.shade) and h.enemies[K.shade].kind == "shade", "Тень пришла")
	var first: int = K.shade
	p.pos = E.DOOR
	step(0.5)
	check(K.shade == -1 and not h.enemies.has(first) and not K.open, "ушёл из боя: Тень ждёт")
	p.pos = E.START
	step(0.5)
	check(K.shade >= 0 and h.enemies[K.shade].home == E.START, "Тень идёт следом")
	h.enemies.erase(K.shade)
	step(0.5)
	check(K.open and save.load_world().eve.open == true, "дверь мастера открыта")
	step(2.0)
	check(K.shade == -1 and not h.enemies.values().any(func(e): return e.kind == "shade"), "второй раз Тень не приходит")
	await create_timer(0.1).timeout
	check(game.land_view.riddles.eve.vera.visible, "Вера у двери")


func choice() -> void:
	var D = load("res://scripts/deeds.gd")
	p.pos = E.porch(E.HOME) + Vector2(10, 6)
	K.handle(1, "evevera", 0)
	check("story:eve_vera" in p.firsts, "Вера заговорила")
	var i: int = D.due("Вера", p.firsts)
	check(i >= 0, "она просит решить")
	h.land.riddles.deeds.handle(1, "deed", i * 10 + 1)
	check("deed:eve:shut" in p.firsts and world.region_at(p.pos) == "burnt", "закрыл дверь и остался снаружи")
	K.handle(1, "evedoor", 0)
	check(world.region_at(p.pos) == "burnt", "закрыта насовсем")
	check(is_equal_approx(D.factor(p, "purse"), 0.5), "выгода действует")
