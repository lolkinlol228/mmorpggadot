extends SceneTree
## Загадки Дальнего бора: места доступны и не мешают зверям, брёвна сходятся в каждом мире и только верно повёрнутые,
## медведь уходит лишь на мёд, рана проливает мёд, светлячок ждёт в свету и гаснет в темноте,
## призванные осы и пауки ничего не дают, награды и зарубки один раз и по порядку.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var W
var K
var t := 1000000


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Бор"
	W = load("res://scripts/woods.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	K = h.land.riddles.woods
	p = h.players[1]
	p.level = 8
	p.max_hp = 1000
	fresh()
	step(0)
	places()
	layouts()
	logs()
	bear()
	glow()
	order()
	print("OK woods: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func fresh() -> void:
	p.firsts = []
	p.hp = 1000
	p.coins = 0
	p.materials = {}
	p.invuln_until = 0
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


func use(what: String, i := -1) -> void:
	h.land.riddles.handle(1, what, i)


func step(ms: int) -> void:
	t += ms
	K.tick(t)


## Куда герой доходит ногами, без прыжков с уступов.
func flood(from: Vector2) -> Dictionary:
	var seen := {Vector2i(from / 6.0): true}
	var queue := [Vector2i(from / 6.0)]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			var at := Vector2(q) * 6.0 + Vector2(3, 3)
			if not seen.has(q) and at.x > 3400 and world.region_at(at) == "forest" and not world.blocked(at, 5.0):
				seen[q] = true
				queue.append(q)
	return seen


func places() -> void:
	var walk := flood(Vector2(4020, 2240))
	var all: Array = [W.BOARD, W.WEDGE, W.DEN, W.STUMP, W.HIVE, W.LAMP, W.ROOT]
	for i in 9:
		all.append(W.post(i))
	for row in 3:
		all.append(W.crate(row))
	for at in all:
		var foot: Vector2 = at + Vector2(0, 14)
		check(world.region_at(at) == "forest" and not world.blocked(foot, 5.0), "место в бору и подойти можно: " + str(at))
		check(walk.has(Vector2i(foot / 6.0)), "от перекрёстка можно дойти пешком: " + str(at))
		for node in world.nodes.values():
			check(Vector2(node.x, node.y).distance_to(at) > 24.0, "загадка не закрывает добычу: " + str(at))
	for at in W.TURNS + [W.BEAR]:
		check(not world.blocked(at, 5.0) and walk.has(Vector2i(at / 6.0)), "светлячок и медведь на проходимом месте: " + str(at))


func layouts() -> void:
	var all: Array = W.layouts()
	check(all.size() >= 5, "раскладов несколько: %d" % all.size())
	for l in all:
		var way: Array = W.chain(l[0], l[1])
		check(way[0] == 0 and way.size() >= W.LONG and not way.any(func(i): return i in l[0]), "расклад решается: " + str(l))
	var seen := {}
	for s in 60:
		seen[str(W.layout(s * 977))] = true
	check(seen.size() >= 4, "в мирах брёвна лежат по-разному: %d" % seen.size())


func turn(i: int, dir: int) -> void:
	p.pos = W.post(i) + Vector2(0, 14)
	while int(K.dirs[i]) != dir:
		use("log", i)


func wedge() -> void:
	p.pos = W.WEDGE + Vector2(0, 14)
	use("wedge")
	p.pos = W.WEDGE + Vector2(-40, 30)


func logs() -> void:
	var l: Array = W.layout(K.world_seed())
	p.pos = W.post(l[0][0]) + Vector2(0, 14)
	use("log", l[0][0])
	check(int(K.dirs[l[0][0]]) == 3, "гнилое бревно не повернуть")
	p.pos = W.crate(l[1]) + Vector2(0, 14)
	use("crate", l[1])
	check(p.firsts.is_empty(), "сундук под засовом закрыт")
	turn(0, 3)
	wedge()
	step(K.FALL)
	check(K.raise_at > 0 and K.logs_until == 0, "бревно мимо: лебёдка поднимает всё")
	var was: Array = K.dirs.duplicate()
	use("log", 0)
	check(K.dirs == was, "пока брёвна лежат, их не крутят")
	step(K.LIE)
	check(K.fallen.is_empty() and K.raise_at == 0, "брёвна снова стоят")
	var way: Array = W.chain(l[0], l[1])
	for k in way.size():
		for d in 4:
			if W.hits(way[k], d) == (way[k + 1] if k + 1 < way.size() else 100 + int(l[1])):
				turn(way[k], d)
	wedge()
	for k in way.size():
		check(K.logs_until == 0, "сундук не открывается раньше последнего бревна")
		step(K.FALL)
	check(K.logs_until > 0 and K.fallen.size() == way.size(), "верная цепочка сбивает засов")
	p.pos = W.crate(l[1]) + Vector2(0, 14)
	use("crate", l[1])
	use("crate", l[1])
	check("secret:logs" in p.firsts and int(p.coins) == 60 and int(p.materials.oak) == 3 and "story:cut1" in p.firsts, "сундук один раз")
	step(K.OPEN)
	check(K.logs_until == 0 and K.fallen.is_empty(), "потом брёвна ждут остальных")
	p.pos = W.post(0) + Vector2(20, 0)
	turn(0, 0)
	p.pos = W.WEDGE + Vector2(0, 14)
	use("wedge")
	p.pos = W.post(0) + Vector2(24, 0)
	p.invuln_until = 0
	step(K.FALL)
	check(int(p.hp) < 1000, "бревно бьёт того, кто стоит на его пути")
	for i in 12:
		step(K.FALL)
	step(K.OPEN)                                             # цепочка могла и снова дойти до сундука
	check(K.falling < 0 and K.fallen.is_empty(), "цепочка всегда кончается")


func take_honey() -> void:
	p.pos = W.HIVE + Vector2(0, 14)
	use("honey")


func bear() -> void:
	p.hp = 1000
	p.pos = W.DEN + Vector2(-40, 14)
	use("den")
	check("secret:bear" not in p.firsts, "мимо спящего медведя в берлогу не пройти")
	p.invuln_until = 0
	p.pos = W.BEAR + Vector2(0, 10)
	step(10)
	check(int(p.hp) < 1000, "спящий медведь бьёт того, кто подошёл вплотную")
	p.hp = 1000
	take_honey()
	check(K.honey.has(1) and h.enemies.size() == K.WASPS and h.enemies.values().all(func(e): return e.get("mini", false)), "мёд взят, осы без добычи")
	p.hurt_at = int(p.get("hurt_at", 0)) + 5
	step(10)
	check(not K.honey.has(1), "рана проливает мёд")
	take_honey()
	check(not K.honey.has(1), "сразу снова мёд не взять")
	step(K.HONEY_AGAIN)
	take_honey()
	check(K.honey.has(1) and h.enemies.size() == K.WASPS, "новый мёд не плодит ос")
	step(K.HONEY)
	check(not K.honey.has(1), "мёд стекает со временем")
	p.pos = W.STUMP + Vector2(0, 14)
	use("stump")
	check(K.bear == "sleep", "без мёда медведь не идёт")
	take_honey()
	p.pos = W.STUMP + Vector2(0, 14)
	step(10)
	use("stump")
	check(K.bear == "go" and not K.honey.has(1), "медведь идёт на мёд")
	p.pos = W.DEN + Vector2(0, 14)
	var hp := int(p.hp)
	step(K.WALK)
	check(K.bear == "eat" and int(p.hp) == hp, "пока он ест, у берлоги тихо")
	use("den")
	use("den")
	check("secret:bear" in p.firsts and int(p.coins) == 130 and "story:cut2" in p.firsts, "берлога один раз")
	step(K.EAT)
	step(K.WALK)
	check(K.bear == "sleep", "медведь вернулся спать")


## Светлячок идёт dt шагами по 100 мс, герой стоит в свету, пока follow.
func fly(follow: bool) -> int:
	var ms := 0
	while K.fly_pid != 0 and ms < 90000:
		if follow:
			p.pos = K.fly + Vector2(10, 6)
		step(100)
		ms += 100
	return ms


func glow() -> void:
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	p.pos = W.LAMP + Vector2(0, 14)
	use("lamp")
	check(K.fly_pid == 1, "светлячок проснулся")
	var ms := fly(false)
	check(ms < 12000 and "secret:glow" not in p.firsts, "кто отстал, у того свет гаснет: %d" % ms)
	check(h.enemies.size() == K.SPIDERS and h.enemies.values().all(func(e): return e.get("mini", false)), "в темноте приходят пауки без добычи")
	use("lamp")
	check(K.fly_pid == 0, "сразу его не разбудить")
	step(K.FLY_AGAIN)
	var ways := {}
	for k in 12:
		K._route()
		ways[K.way.size()] = true
		check(K.way.size() > 10 and K.way[-1].distance_to(W.ROOT) < 40.0, "дорога доходит до корня")
		for at in K.way:
			check(not world.blocked(at, 5.0), "за светлячком можно пройти: " + str(at))
	check(ways.size() >= 3, "дорога каждый раз другая")
	p.pos = W.LAMP + Vector2(0, 14)
	use("lamp")
	ms = fly(true)
	check("secret:glow" in p.firsts and ms > 8000 and ms < 60000, "в свету герой доходит до корня: %d" % ms)
	check("secret:woodsman" in p.firsts and int(p.coins) == 320 and int(p.materials.gem) == 1, "три зарубки — история собрана: %d" % int(p.coins))
	step(K.FLY_AGAIN)
	p.pos = W.LAMP + Vector2(0, 14)
	use("lamp")
	check(K.fly_pid == 0, "второй раз светлячок не идёт")


func order() -> void:
	fresh()
	var keys := ["secret:glow", "secret:logs", "secret:bear"]
	for k in 3:
		check("story:cut%d" % (k + 1) not in p.firsts, "зарубка ещё не прочитана")
		K._share(1, p.pos, keys[k], "x", 1, {}, "x")
		check("story:cut%d" % (k + 1) in p.firsts, "зарубки по порядку")
	check("secret:woodsman" in p.firsts, "последняя награда")
	check("Закопал" in str(load("res://scripts/town_talk.gd").lines({"label": "Старый Ив", "x": 0.0}, p)[0]), "Старый Ив слышал про Егора")
	fresh()
	p.pos = W.LAMP + Vector2(-900, 0)
	K._share(2, W.LAMP, "secret:glow", "x", 50, {}, "x")
	check(p.firsts.is_empty() and int(p.coins) == 0, "издалека награды нет")
