extends SceneTree
## Западный тракт: ворота открыты победившему Матку, места достижимы, полка перевала не проходит в ущелье, засада раскрывается один раз
## и без добычи, обоз идёт только под охраной и будит камень, наводчик находится по уликам, Атаман обезоруживает и дерётся один на один.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var C
var T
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
	root.get_node("Net").player_name = "Тракт"
	C = load("res://scripts/caravan.gd")
	T = load("res://scripts/tract.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	K = h.land.riddles.road
	p = h.players[1]
	p.level = 16
	p.equip = {}
	p.look = {"race": "human"}
	p.gifts = []
	p.stats = {}
	fresh()
	places()
	gate()
	ambush()
	convoy()
	wagon()
	ataman()
	coat()
	print("OK tract: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func fresh() -> void:
	p.firsts = []
	p.max_hp = 1000
	p.hp = 1000
	p.coins = 500
	p.materials = {}
	p.invuln_until = 0
	clear()


func step(ms := 100) -> void:
	t += ms
	K.tick(t)


func clear() -> void:
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


## Клетки сетки 8 px, до которых доходят от ворот города.
func reach(from: Vector2) -> Dictionary:
	var seen := {}
	var queue: Array = [Vector2i(from / 8.0)]
	seen[queue[0]] = true
	var at := 0
	while at < queue.size():
		var c: Vector2i = queue[at]
		at += 1
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			var v := Vector2(q) * 8.0 + Vector2(4, 4)
			if not seen.has(q) and T.RECT.has_point(v) and not world.blocked(v, 6.0):
				seen[q] = true
				queue.append(q)
	return seen


func near(seen: Dictionary, at: Vector2, r := 24.0) -> bool:
	for x in range(-4, 5):
		for y in range(-4, 5):
			var q := Vector2i(at / 8.0) + Vector2i(x, y)
			if seen.has(q) and (Vector2(q) * 8.0 + Vector2(4, 4)).distance_to(at) <= r:
				return true
	return false


func exit(id: String) -> Dictionary:
	return world.exits.filter(func(e): return e.id == id)[0]


func places() -> void:
	var seen := reach(exit("town_w").to if exit("town_w").to is Vector2 else Vector2(exit("town_w").to[0], exit("town_w").to[1]))
	for c in T.CAMPS:
		check(near(seen, T.ORIGIN + Vector2(c[1], c[2]), 30.0), "лагерь достижим: " + str(c))
	for k in T.NODES:
		for at in k[4]:
			check(near(seen, T.ORIGIN + Vector2(at[0], at[1])), "жила достижима: " + str(at))
	check(near(seen, T.STONE), "камень достижим")
	check(near(seen, T.CROSS_GATE.get_center(), 40.0), "дорога доходит до Перекрёстка")
	for i in C.CLUES.size():
		check(near(seen, C.CLUES[i], 20.0), "улика достижима: %d" % i)
	for i in C.BUSHES.size():
		check(near(seen, C.BUSHES[i], 20.0), "куст у дороги: %d" % i)
	for k in C.CONVOY.size() - 1:                            # обоз едет по чистой дороге
		for i in 20:
			var v: Vector2 = C.CONVOY[k].lerp(C.CONVOY[k + 1], i / 20.0)
			check(not world.blocked(v, 8.0), "дорога обоза свободна: " + str(v - T.ORIGIN))
	check(not near(seen, T.ORIGIN + Vector2(300, 770)), "в ущелье под перевалом не попасть")
	for i in C.TOWN.size():
		check(world.region_at(C.TOWN[i]) == "town" and not world.blocked(C.TOWN[i] + Vector2(0, 12), 8.0), "к подозреваемому можно подойти: %d" % i)
	for a in C.TOWN.size():                                  # по приметам всегда выходит один человек
		for b in C.TOWN.size():
			check(a == b or C.TRAITS[a] != C.TRAITS[b], "приметы различаются")


func gate() -> void:
	var S = load("res://scripts/swamp.gd")
	var e := exit("town_w")
	check(not e.locked and not S.allowed(p, e) and e.why != "", "без победы над Маткой закрыт")
	p.pos = e.rect.get_center()
	var from: Vector2 = p.pos
	h.host_players.portal(1, "town_w")
	check(p.pos == from, "хост не пускает")
	p.firsts = [T.BEATEN]
	p.portal_at = 0
	h.host_players.portal(1, "town_w")
	check(world.region_at(p.pos) == "tract", "хост пускает")
	p.pos = T.TOWN_GATE.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "tract_e")
	check(world.region_at(p.pos) == "town", "и обратно в город")
	check(not S.allowed(p, exit("tract_w")), "Перекрёсток закрыт, пока жив Атаман")
	fresh()


func ambush() -> void:
	p.pos = C.BUSHES[0] + Vector2(80, 0)
	p.facing = Vector2.LEFT
	p.atk_at = -99999
	step()
	check(h.enemies.is_empty(), "издали засада сидит")
	p.atk_at = Time.get_ticks_msec()
	p.facing = Vector2.RIGHT
	step()
	check(h.enemies.is_empty(), "удар в другую сторону их не тронет")
	p.facing = Vector2.LEFT
	step()
	check(h.enemies.size() == 2 and h.enemies.values().all(func(e): return e.mini and int(e.get("stun_until", 0)) > Time.get_ticks_msec()), "замеченная засада оглушена и без добычи")
	clear()
	step()
	check(h.enemies.is_empty(), "второй раз сразу не выскочат")
	p.atk_at = -99999
	p.pos = C.BUSHES[1] + Vector2(30, 0)
	step()
	check(h.enemies.size() == 2 and h.enemies.values().all(func(e): return int(e.get("stun_until", 0)) <= Time.get_ticks_msec()), "незамеченная бьёт первой")
	clear()
	step(K.HIDE + 100)
	check(K.hide[1] > 0, "пока герой рядом, в куст не садятся")
	p.pos = Vector2(1000, 1000)
	step()
	check(K.hide.all(func(v): return v == 0), "потом сидят снова")


func convoy() -> void:
	fresh()
	var Stones = load("res://scripts/way_stones.gd")
	for i in K.hide.size():
		K.hide[i] = t + 99999999
	p.pos = C.CONVOY[0] + Vector2(0, 14)
	K.handle(1, "convoy", 0)
	check(not K.cart.is_empty(), "обоз тронулся")
	step(500)
	var was: float = K.cart.walked
	check(was > 0.0, "едет, когда герой рядом")
	p.pos = C.CONVOY[0] + Vector2(300, 0)
	step(500)
	check(K.cart.walked == was, "без охраны стоит")
	var raids := 0
	for i in 400:
		if K.cart.is_empty():
			break
		p.pos = C.along(K.cart.walked) + Vector2(0, 20)
		step(500)
		if not K.cart.is_empty() and not K.cart.foes.is_empty():
			raids += 1
			was = K.cart.walked
			var full: float = K.cart.cargo
			step(500)
			check(K.cart.walked == was, "в засаде стоит")
			for id in K.cart.foes:
				h.enemies[id].pos = C.along(was)
			step(500)
			check(K.cart.cargo < full, "груз тащат")
			check(h.enemies.values().all(func(e): return e.mini), "засадные без добычи")
			clear()
	check(raids == 3 and Stones.awake(p, "tract"), "три засады, камень проснулся")
	K.handle(1, "convoy", 0)
	step(16000)
	p.pos = C.CONVOY[0]
	K.handle(1, "convoy", 0)
	check(not K.cart.is_empty(), "обоз можно повести снова")
	K.cart.raid = 3
	K.cart.cargo = 1.0
	K.cart.foes = [h.host_enemies.spawn_at("shield_bandit", C.CONVOY[0], 15, "warrior", true)]
	for i in 3:
		step(500)
	check(K.cart.is_empty() and h.enemies.is_empty(), "потерял груз — обоз ушёл, разбойники тоже")


func wagon() -> void:
	fresh()
	seed(3)
	p.pos = C.TOWN[0]
	K.handle(1, "accuse", 0)
	check(p.coins == 500, "без улик обвинить нельзя")
	for i in 5:
		p.pos = C.CLUES[i]
		K.handle(1, "clue", i)
		K.handle(1, "clue", i)
	check(K.found[1].size() == 5 and K.guilty >= 0, "пять улик")
	var notes: Array = K._notes()
	var fits: Array = range(3).filter(func(k): return range(5).all(func(i): return C.clue(i, k) == notes[i]))
	check(fits == [K.guilty], "улики указывают на одного")
	var wrong: int = (K.guilty + 1) % 3
	p.pos = C.TOWN[wrong]
	K.handle(1, "accuse", wrong)
	check(p.coins == 400 and K.found.is_empty() and "secret:wagon" not in p.firsts, "ошибка стоит монет, улики заново")
	for i in 5:
		p.pos = C.CLUES[i]
		K.handle(1, "clue", i)
	p.pos = C.TOWN[K.guilty]
	K.handle(1, "accuse", K.guilty)
	check("secret:wagon" in p.firsts and "story:store" in p.firsts and p.coins == 560, "наводчик найден")
	K.handle(1, "accuse", K.guilty)
	check(p.coins == 560, "награда одна")


func ataman() -> void:
	fresh()
	p.pos = T.BOSS + Vector2(-90, 20)
	var id: int = h.host_enemies.spawn_at("boss_ataman", T.BOSS, 17)
	var e: Dictionary = h.enemies[id]
	var M = load("res://scripts/tract_moves.gd")
	for key in M.MOVES:
		var who: String = M.MOVES[key].who
		var foe: Dictionary = e if who == M.BOSS else h.enemies[h.host_enemies.spawn_at(who, T.BOSS + Vector2(-40, 30), 15)]
		var zones: int = h.moves.zones.size()
		h.moves.start(key, foe, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
		check(foe.has("move") and foe.move.id == key, "атака началась: " + key)
		check(key == "door_cover" or h.moves.zones.size() > zones, "атака видна заранее: " + key)
		foe.move.until = 0
		h.moves.tick(foe)
		h.moves.drop_zones(foe.id)
		foe.erase("move")
	check(e.has("duel") and int(e.duel.pid) == 1 and e.has("hunt"), "поединок и кошель идут")
	check(M.alien(e, 1) == 1.0 and M.alien(e, 2) < 0.5, "в поединке ранит только вызванный")
	for i in 3:
		e.hunt.next = 0
		M.tick(h, e)
	e.hunt.next = 0
	M.tick(h, e)
	check(not e.has("hunt"), "после трёх ножей охота кончается")
	e.duel.until = 0
	M.tick(h, e)
	check(not e.has("duel"), "поединок кончается")
	p.disarmed_until = Time.get_ticks_msec() + 2000
	var hp: int = e.hp
	p.atk_at = -99999
	h.skills.basic_attack(1, p.pos.direction_to(e.pos))
	check(p.atk_at == -99999 and e.hp == hp, "без оружия не ударить")
	p.erase("disarmed_until")
	e.hp = int(e.max_hp * 0.5)
	M.finish(h.moves, "ataman_whistle", e, {"pid": 1, "dir": Vector2.LEFT})
	var gang: Array = h.enemies.values().filter(func(a): return a.get("parent_boss", -1) == id)
	check(gang.size() == 2 or gang.size() == 3, "на свист вышли люди")
	check(gang.all(func(a): return a.mini), "люди Атамана без добычи")
	M.died(h.moves, e)
	check(h.enemies.values().filter(func(a): return a.get("parent_boss", -1) == id).is_empty(), "без Атамана разбежались")
	clear()


func coat() -> void:
	var R = load("res://scripts/relic_worn.gd")
	p.pos = C.CONVOY[3]
	p.equip = {"back": {"base": "ataman_cloak", "rarity": 5, "gifts": [], "uid": 7}}
	p.erase("_smoke_at")
	var now := Time.get_ticks_msec()
	R._smoke(h, 1, p.pos, now, p.equip.back)
	check(not p.has("_smoke_at"), "без врага дым не тратится")
	h.host_enemies.spawn_at("shield_bandit", p.pos + Vector2(20, 0), 15)
	R._smoke(h, 1, p.pos, now, p.equip.back)
	check(int(p.get("_smoke_at", 0)) > now and h.gifts.buff_value(p, "dmg") >= 0.19, "дым поднялся, удар сильнее")
	p.equip = {}
	clear()
