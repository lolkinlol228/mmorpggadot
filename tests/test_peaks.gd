extends SceneTree
## Загадки Седых пиков: места свободны и доступны, ответы ясны и в мирах разные, ошибка сбрасывает туры и зовёт зверей,
## весы сходятся только верно, шум роняет карниз, тихий герой откапывает ящик, награды и листы журнала один раз,
## листы идут по порядку при любом порядке загадок, гости издалека ничего не получают.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var P
var K


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Пики"
	P = load("res://scripts/peaks.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	K = h.land.riddles.peaks
	p = h.players[1]
	p.level = 10
	p.max_hp = 1000
	fresh()
	places()
	cairns()
	hoist()
	slope()
	order()
	far()
	print("OK peaks: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func fresh() -> void:
	p.firsts = []
	p.hp = 1000
	p.coins = 0
	p.materials = {}
	p.sprinting = false
	p.invuln_until = 0
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


func use(what: String, i := -1) -> void:
	h.land.riddles.handle(1, what, i)


## Куда герой доходит ногами, без прыжков с уступов.
func flood(from: Vector2) -> Dictionary:
	var seen := {Vector2i(from / 6.0): true}
	var queue := [Vector2i(from / 6.0)]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			var at := Vector2(q) * 6.0 + Vector2(3, 3)
			if not seen.has(q) and world.region_at(at) == "highlands" and not world.blocked(at, 5.0):
				seen[q] = true
				queue.append(q)
	return seen


func places() -> void:
	var start := Vector2(4960, 930)
	var walk := flood(start)
	for at in P.CAIRNS + P.STONES + [P.BOARD, P.HOIST + P.BASKET, P.NICHE]:
		var foot: Vector2 = at + Vector2(0, 12)
		check(world.region_at(at) == "highlands" and not world.blocked(foot, 6.0), "место на пиках и подойти можно: " + str(at))
		check(walk.has(Vector2i(foot / 6.0)), "от развилки можно дойти пешком: " + str(at))
	for at in P.CAIRNS + P.STONES:
		for node in world.nodes.values():
			check(Vector2(node.x, node.y).distance_to(at) > 24.0, "загадка не закрывает жилу: " + str(at))
	check(P.SLOPE.grow(-8).has_point(P.NICHE + Vector2(0, 12)), "ящик под карнизом")
	var all: Array = P.routes()
	check(all.size() >= 6, "путей по турам несколько: %d" % all.size())
	for way in all:
		check(way[0] == 0 and way.size() == P.CAIRNS.size(), "путь начинается с ленты и обходит все туры")
	var seen := {}
	var loads := {}
	for s in 60:
		seen[str(P.route(s * 977))] = true
		var weight: int = P.load_of(s * 977)
		loads[weight] = true
		var fits: int = range(16).filter(func(m): return P.weigh(P._bits(m)) == weight).size()
		check(fits == 1, "вес корзины набирается единственным способом")
		check(P.pointers(s * 977).count(-1) == 1, "плашмя лежит только последний камень")
	check(seen.size() >= 5 and loads.size() >= 5, "ответы в мирах разные: %d путей, %d весов" % [seen.size(), loads.size()])


func cairns() -> void:
	var way: Array = P.route(K.world_seed())
	p.pos = P.CAIRNS[way[1]] + Vector2(0, 12)
	use("cairn", way[1])
	check(K.step == 0, "без ленты путь не начинается")
	use("cairn", way[0])
	check(K.step == 0, "издалека тур не тронуть")
	for i in [0, 1]:
		p.pos = P.CAIRNS[way[i]] + Vector2(0, 12)
		use("cairn", way[i])
	check(K.step == 2, "два верных тура")
	use("cairn", way[1])
	check(K.step == 2, "повторно тронутый тур не сбивает")
	p.pos = P.CAIRNS[way[4]] + Vector2(0, 12)
	var eid: int = h.host_enemies.spawn_at("wolf", p.pos + Vector2(60, 0))
	h.enemies[eid].target = -1
	use("cairn", way[4])
	check(K.step == 0 and int(h.enemies[eid].target) == 1, "ошибка сбрасывает туры и будит зверя")
	h.host_enemies.despawn(eid)
	for i in way:
		p.pos = P.CAIRNS[i] + Vector2(0, 12)
		use("cairn", i)
	check("secret:cairns" in p.firsts and int(p.coins) == 70 and "story:page1" in p.firsts, "последний тур даёт свёрток и первый лист")
	use("cairn", way[-1])
	check(int(p.coins) == 70, "второй раз свёртка нет")
	K.tick(K.cairns_until)
	check(K.step == 0, "потом туры ждут следующих")


func hoist() -> void:
	p.pos = P.HOIST + Vector2(0, 30)
	use("basket")
	check("secret:hoist" not in p.firsts, "пока весы не ровные, корзина закрыта")
	var weight: int = P.load_of(K.world_seed())
	for mask in 16:
		var bits: Array = P._bits(mask)
		if P.weigh(bits) == weight:
			for i in 4:
				if bits[i]:
					check(K.hoist_until == 0, "раньше времени корзина не открылась")
					use("weight", i)
	check(K.hoist_until > 0, "верные камни уравновесили корзину")
	var before: Array = K.on.duplicate()
	use("weight", 0)
	check(K.on == before, "у открытой корзины камни не трогают")
	use("basket")
	use("basket")
	check("secret:hoist" in p.firsts and int(p.coins) == 150 and int(p.materials.silver) == 1, "корзина один раз")
	K.tick(K.hoist_until)
	check(K.hoist_until == 0 and K.on.count(true) == 0, "потом камни снова на земле")


func slope() -> void:
	var t := 1000000
	p.pos = P.NICHE + Vector2(0, 16)
	K.last = t
	K.tick(t)
	p.sprinting = true
	for i in 2:
		t += 1000
		K.tick(t)
	check(K.cracks == 2, "бег добавляет трещины: %d" % K.cracks)
	p.sprinting = false
	K.drops.clear()
	use("niche")
	check(K.dig.has(1), "копать можно и с трещинами")
	p.atk_at = 77
	t += 1000
	K.drop_at = t + 99999
	K.tick(t)
	check(K.buried_until > 0 and K.cracks == 0 and not K.dig.has(1) and int(p.hp) < 800, "третий шум роняет карниз, раскопки прерваны, герой ранен")
	use("niche")
	check(not K.dig.has(1), "под завалом не копают")
	t = K.buried_until
	K.tick(t)
	check(K.buried_until == 0, "снег осел")
	p.hp = 1000
	K.tick(t + 50)
	t += 50
	K.drop_at = 0
	p.invuln_until = 0
	K.tick(t + 50)
	check(K.drops.size() == 1, "на того, кто под карнизом, падает ком")
	K.drop_at = t + 999999
	t += 50
	for i in 6:
		t += 200
		K.tick(t)
	check(int(p.hp) < 1000 and K.drops.is_empty(), "кто не отошёл, того ранит")
	t += 200
	K.tick(t)
	check(K.cracks == 1, "рана — тоже шум")
	p.hp = 1000
	use("niche")
	p.pos = P.NICHE + Vector2(-60, 40)
	for i in 10:
		t += 200
		K.tick(t)
	check(int(K.dig.get(1, -1)) == 0, "вдали от ящика раскопки стоят, но не пропадают")
	p.pos = P.NICHE + Vector2(0, 16)
	for i in 34:
		t += 200
		K.tick(t)
	check("secret:slope" not in p.firsts, "ещё рано")
	for i in 3:
		t += 200
		K.tick(t)
	check("secret:slope" in p.firsts, "тихий герой откопал ящик")
	check("secret:journal" in p.firsts and int(p.coins) == 350 and int(p.materials.gem) == 1, "три листа — журнал собран: %d" % int(p.coins))
	var hp := int(p.hp)
	p.sprinting = true
	K.drop_at = 0
	for i in 20:
		t += 500
		K.tick(t)
	check(K.cracks == 0 and int(p.hp) == hp and K.buried_until == 0, "кто открыл ящик, того снег не трогает")
	p.sprinting = false
	use("niche")
	check(not K.dig.has(1) and int(p.coins) == 350, "второй раз ящик пуст")


func order() -> void:
	fresh()
	K._share(1, p.pos, "secret:slope", "x", 1, {}, "x")
	check("story:page1" in p.firsts and "story:page3" not in p.firsts, "первым всегда читается первый лист")
	K._share(1, p.pos, "secret:cairns", "x", 1, {}, "x")
	check("story:page2" in p.firsts and "secret:journal" not in p.firsts, "затем второй")
	K._share(1, p.pos, "secret:hoist", "x", 1, {}, "x")
	check("story:page3" in p.firsts and "secret:journal" in p.firsts, "и третий")
	var talk = load("res://scripts/town_talk.gd")
	check("журнал" in str(talk.lines({"label": "Старый Ив", "x": 0.0}, p)[0]), "Старый Ив узнаёт журнал")


func far() -> void:
	fresh()
	p.pos = P.HOIST + Vector2(900, 0)
	K._share(2, P.HOIST, "secret:hoist", "x", 50, {}, "x")
	check(p.firsts.is_empty() and int(p.coins) == 0, "издалека награды нет")
