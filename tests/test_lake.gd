extends SceneTree
## Тихое озеро и Шепчущая роща: лодки по кругу, зеркала и луч маяка, сундук на Туманном острове один раз,
## омут будит путевой камень, вторая дорога к Голему через рощу, краб и водяная змея со своими приёмами.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var Q
var Lake


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func heal() -> void:
	p.max_hp = 100000
	p.hp = 100000
	p.erase("hurt_at")
	p.invuln_until = 0


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Озеро"
	Q = load("res://scripts/quiet_lake.gd")
	Lake = load("res://scripts/lake_moves.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	p = h.players[1]
	h.set_process(false)
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	p.firsts = []
	p.level = 7
	heal()
	beam()
	boats()
	mirrors()
	chest()
	pool()
	roads()
	enemies()
	trout()
	print("OK lake: %d" % n if bad == 0 else "lake: %d of %d failed" % [bad, n])
	quit(1 if bad > 0 else 0)


## Луч: только одна связка зеркал ведёт на Туманный остров, и начало мира её не выдаёт.
func beam() -> void:
	var lit := 0
	for a in 2:
		for b in 3:
			for c in 3:
				for d in 2:
					if Q.lit_mist([a, b, c, d]):
						lit += 1
	check(lit > 0 and lit <= 8, "на Туманный ведут немногие связки из 36: %d" % lit)
	for s in ["a", "b", "seed 7", "мир", "12345"]:
		var st: Array = Q.start(s)
		check(st.size() == 4 and not Q.lit_mist(st), "начало не светит на остров: " + s)
	check(Q.lit_mist([1, 2, 2, 0]), "камыш → рыбачий → туман")
	check(not Q.lit_mist([1, 2, 0, 0]), "камыш → рыбачий → ивовый — мимо")
	for i in 4:
		var m: Vector2 = Q.ISLANDS[i].mid
		check(world.region_at(m) == "lake", "остров в озере: %d" % i)


## Лодки ходят по кругу; к Туманному — только с Рыбачьего и только пока он виден.
func boats() -> void:
	var seen_all := {}
	var at := "north"
	for _i in Q.RING.size():
		seen_all[at] = true
		at = Q.next_stop(at, false)
	check(at == "north" and seen_all.size() == Q.RING.size(), "лодки обходят круг")
	check(Q.next_stop("fisher", false) == "south", "днём с Рыбачьего — на юг")
	check(Q.next_stop("fisher", true) == "mist", "в луче — на Туманный")
	check(Q.next_stop("mist", false) == "fisher", "с Туманного всегда назад")
	for st in [Q.PIER_N, Q.PIER_S] + Q.ISLANDS:
		var open: Vector2 = load("res://scripts/adventure_sites.gd").open_point(world, st.land)
		check(open.distance_to(st.land) < 12.0, "причал свободен: " + str(st.id))
	var lh = h.land.lake
	lh.seen = false
	p.pos = Q.PIER_N.land
	h.land.handle(1, "lake:boat:north")
	check(p.pos.distance_to(Q.pier("willow").land) < 20.0, "лодка довезла до Ивового")
	p.pos = Q.pier("fisher").land
	h.land.handle(1, "lake:boat:fisher")
	check(p.pos.distance_to(Q.PIER_S.land) < 20.0, "без луча с Рыбачьего — на юг")
	p.pos = Q.PIER_N.land
	p.hurt_at = Time.get_ticks_msec()
	h.land.handle(1, "lake:boat:north")
	check(p.pos.distance_to(Q.PIER_N.land) < 1.0, "из боя лодку не взять")
	heal()
	p.pos = Q.PIER_N.land + Vector2(0, -200)
	h.land.handle(1, "lake:boat:north")
	check(p.pos.distance_to(Q.PIER_N.land + Vector2(0, -200)) < 1.0, "издалека лодку не взять")


## Зеркала крутятся только рядом; ночью нужная связка открывает Туманный остров, днём — нет.
func mirrors() -> void:
	var lh = h.land.lake
	lh.aims = [0, 0, 0, 0]
	lh.seen = false
	p.pos = Q.ISLANDS[1].mid + Vector2(0, 200)
	h.land.handle(1, "lake:mirror:1")
	check(lh.aims[1] == 0, "издалека зеркало не повернуть")
	p.pos = Q.ISLANDS[1].land
	h.land.handle(1, "lake:mirror:1")
	check(lh.aims[1] == 1, "зеркало повернулось")
	for _i in 3:
		h.land.handle(1, "lake:mirror:1")
	check(lh.aims[1] == 1, "зеркало ходит по кругу")
	lh.aims = [1, 2, 2, 0]
	world.night = 0.1
	lh.tick()
	check(not lh.seen, "днём луча нет")
	world.night = 0.9
	lh.tick()
	check(lh.seen, "ночью луч открыл Туманный")
	p.pos = Q.pier("fisher").land
	h.land.handle(1, "lake:boat:fisher")
	check(p.pos.distance_to(Q.ISLANDS[Q.MIST].land) < 20.0, "лодка на Туманный")
	world.night = 0.1
	lh.tick()
	check(not lh.seen, "утром остров снова в тумане")
	h.land.handle(1, "lake:boat:mist")
	check(p.pos.distance_to(Q.pier("fisher").land) < 20.0, "с Туманного можно уплыть и днём")


## Сундук смотрителя даёт награду один раз и только рядом.
func chest() -> void:
	p.pos = Q.PIER_N.land
	var coins := int(p.coins)
	h.land.handle(1, "lake:chest")
	check(int(p.coins) == coins, "сундук издалека не открыть")
	p.pos = Q.ISLANDS[Q.MIST].land
	h.land.handle(1, "lake:chest")
	check(int(p.coins) == coins + 120 and "secret:lighthouse" in p.firsts, "сундук открыт")
	h.land.handle(1, "lake:chest")
	check(int(p.coins) == coins + 120, "второй раз сундук пуст")


## Путевой камень озера будит рыбалка в омуте рядом; другая рыбалка — нет.
func pool() -> void:
	var Stones = load("res://scripts/way_stones.gd")
	p.erase("wake")
	h.land.lake.fished(1, Q.PIER_N.boat)
	check(not Stones.awake(p, "lake"), "рыбалка у причала камень не будит")
	h.land.lake.fished(1, Q.POOL)
	check(Stones.awake(p, "lake"), "омут разбудил камень")
	check(not world.blocked(Q.STONE + Vector2(0, 24), 8.0), "к камню можно подойти")
	var found := false
	for s in load("res://scripts/world_points.gd").SOURCES:
		if s[0] == "fish" and Vector2(s[2]).distance_to(Q.POOL) < 10.0:
			found = true
	check(found, "в омуте можно рыбачить")


## Выходы: озеро — Дальний бор и роща; роща — холмы и Круг Голема. Вторая дорога к Голему без леса.
func roads() -> void:
	var to := {}
	for e in world.exits:
		to[e.id] = world.region_at(e.to)
	check(to.get("lake_n", "") == "forest" or to.get("lake_n", "") == "highlands", "из озера наверх: " + str(to.get("lake_n", "")))
	check(to.get("lake_s", "") == "grove", "из озера в рощу")
	check(to.get("grove_n", "") == "lake", "из рощи к озеру")
	check(to.get("grove_s", "") == "arena", "из рощи к Голему")
	check(to.get("ring_e", "") == "grove", "от Голема в рощу")
	check(to.get("grove_w", "") != "" and to.get("hills_e", "") == "grove", "холмы и роща связаны")


## Краб закрывается клешнёй — спереди почти не пробить, со спины больнее. Змея бросается и плюёт водой.
func enemies() -> void:
	for kind in ["crab", "water_snake"]:
		check(root.get_node("Items").ENEMIES.has(kind) and root.get_node("Rules").XP_FOR_KILL.has(kind), "вид есть: " + kind)
		var own: Array = Lake.MOVES.keys().filter(func(id): return Lake.MOVES[id].who == kind)
		check(own.size() >= 2, "свои приёмы: " + kind)
	var eid: int = h.host_enemies.spawn_at("crab", Vector2(4300, 3100), 5, "warrior", true)
	var e: Dictionary = h.enemies[eid]
	e.facing = Vector2.LEFT
	p.pos = e.pos + Vector2(-30, 0)
	e.target = 1
	h.moves.start("crab_guard", e, 1, root.get_node("Items").ENEMIES.crab, 1.0)
	e.facing = Vector2.LEFT
	e.guard.dir = Vector2.LEFT
	var front: float = h.moves.guard(e, e.pos + Vector2(-30, 0))
	var back: float = h.moves.guard(e, e.pos + Vector2(30, 0))
	check(front <= 0.2 and back > 1.0, "клешня держит спереди, сзади больнее: %.2f / %.2f" % [front, back])
	h.host_enemies.despawn(eid)
	for id in ["crab_side", "snake_lunge", "snake_spit", "snake_dive"]:
		var kind: String = Lake.MOVES[id].who
		var sid: int = h.host_enemies.spawn_at(kind, Vector2(4300, 3100), 6, "warrior", true)
		var s: Dictionary = h.enemies[sid]
		p.pos = s.pos + Vector2(-60, 0)
		var before: int = h.moves.zones.size()
		h.moves.start(id, s, 1, root.get_node("Items").ENEMIES[kind], 1.0)
		check(s.has("move") and h.moves.zones.size() > before, "приём начался и видна зона: " + id)
		h.moves.cancel(s)
		h.host_enemies.despawn(sid)


func trout() -> void:
	var prof = h.professions
	var lake = h.land.lake
	var bank: Dictionary = {}
	for s in prof.spots:
		if s.label == "Лунная заводь":
			bank = s
	check(not bank.is_empty(), "есть место ловли")
	if bank.is_empty():
		return
	var at := Vector2(bank.x, bank.y)
	check(not world.blocked(at, 9.0) and at.distance_to(Q.ISLANDS[Q.MIST].land) > 18, "можно подойти отдельно от лодки")
	current_scene.my_pos = Q.PIER_N.land
	check(not current_scene.interact.spot_visible(bank), "заводь не выдаёт скрытый остров")
	current_scene.my_pos = at
	check(current_scene.interact.spot_visible(bank), "на острове видна точка рыбалки")
	p.gifts = ["steady_craft"]
	p.equip = {}
	p.temp_gifts = {}
	p.inv = []
	p.materials = {}
	p.tools = {"rod": 2}
	p.pos = at
	p.erase("hurt_at")
	lake.aims = [1, 2, 2, 0]
	world.night = 0.1
	check(not lake.trout(p, at), "днём форели нет")
	world.night = 0.9
	check(not lake.trout(p, Q.POOL), "в другом омуте форели нет")
	prof.handle(1, "spot", bank.id)
	check(p.has("work"), "закинули удочку")
	if not p.has("work"):
		return
	lake.aims = [1, 2, 0, 0]
	p.work.done = 0
	seed(3)                                                  # без случайного двойного улова
	prof.update()
	check(p.materials.get("rich_fish", 0) == 1 and not p.materials.has("moon_trout"), "луч ушёл во время ловли")
	prof.ready_at.erase(bank.id)
	lake.aims = [1, 2, 2, 0]
	prof.handle(1, "spot", bank.id)
	p.work.done = 0
	seed(3)                                                  # без случайного двойного улова
	prof.update()
	check(p.materials.get("moon_trout", 0) == 1 and "gather:moon_trout" in p.firsts, "первая форель и опыт")
	var kept: Dictionary = root.get_node("Save").sanitize_char({"materials": p.materials, "firsts": p.firsts})
	check(kept.materials.get("moon_trout", 0) == 1 and "gather:moon_trout" in kept.firsts, "сохранились улов и открытие")
	var shop: Dictionary = prof.spot_of("workshop")
	p.pos = Vector2(shop.x, shop.y)
	prof.handle(1, "make", "keeper_soup")
	check(p.has("work"), "варим уху")
	if not p.has("work"):
		return
	p.work.done = 0
	seed(3)                                                  # без случайного двойного улова
	prof.update()
	check(p.materials.get("moon_trout", -1) == 0 and p.inv.size() == 1 and p.inv[0].base == "keeper_soup", "одна форель на уху")
	if p.inv.is_empty():
		return
	p.max_hp = 200
	p.hp = 50
	h.eco._use(p, p.inv[0].uid)
	check(p.hp == 110 and p.inv.is_empty(), "уха лечит на 60 и расходуется")
