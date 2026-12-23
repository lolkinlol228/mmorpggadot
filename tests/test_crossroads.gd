extends SceneTree
## Перекрёсток: вход после Атамана, всё достижимо, город безопасен, рынок и хранилище работают, круг не убивает и платит один раз,
## поединок героев без потерь, напёрсточника ловят за нужный рукав, знаки мастеров ставятся по свидетельствам.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var C
var K
var A
var Sites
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
	root.get_node("Net").player_name = "Перекрёсток"
	C = load("res://scripts/crossroads.gd")
	Sites = load("res://scripts/adventure_sites.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	K = h.land.riddles.cross
	A = K.arena
	p = h.players[1]
	p.level = 17
	p.equip = {}
	p.look = {"race": "human"}
	p.gifts = []
	p.stats = {}
	fresh()
	step()
	gate()
	places()
	safe()
	services()
	bout()
	duel()
	shells()
	masters()
	print("OK crossroads: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func fresh() -> void:
	p.firsts = []
	p.rest = 0.0                                             # отдых удваивает опыт: уровень вырос бы посреди проверки
	p.xp = 0
	p.level = 17
	p.max_hp = 1000
	p.hp = 1000
	p.coins = 500
	p.materials = {}
	p.invuln_until = 0
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


func step(ms := 100) -> void:
	t += ms
	K.tick(t)


func exit(id: String) -> Dictionary:
	return world.exits.filter(func(e): return e.id == id)[0]


func gate() -> void:
	var S = load("res://scripts/swamp.gd")
	var Stones = load("res://scripts/way_stones.gd")
	check(not S.allowed(p, exit("tract_w")), "до победы над Атаманом закрыт")
	check(not Stones.awake(p, "cross"), "камень спит, пока герой здесь не был")
	p.firsts = [C.BEATEN]
	p.pos = exit("tract_w").rect.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "tract_w")
	check(world.region_at(p.pos) == "cross", "хост пускает")
	p.look_acc = 2.0
	load("res://scripts/progress.gd").tick(h, 1, 0.1)
	check(Stones.awake(p, "cross"), "камень открыт с приходом")
	p.pos = exit("cross_e").rect.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "cross_e")
	check(world.region_at(p.pos) == "tract" and not world.blocked(p.pos, 6.0), "и обратно на тракт")
	for id in ["cross_w", "cross_s", "cross_n"]:
		check(not exit(id).locked and exit(id).has("need"), "дорога открыта, но пускает по делу: " + id)


func reach(from: Vector2) -> Dictionary:
	var seen := {Vector2i(from / 8.0): true}
	var queue: Array = seen.keys()
	var at := 0
	while at < queue.size():
		var c: Vector2i = queue[at]
		at += 1
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			var v := Vector2(q) * 8.0 + Vector2(4, 4)
			if not seen.has(q) and C.RECT.has_point(v) and not world.blocked(v, 6.0):
				seen[q] = true
				queue.append(q)
	return seen


func near(seen: Dictionary, at: Vector2, r: float) -> bool:
	for x in range(-7, 8):
		for y in range(-7, 8):
			var q := Vector2i(at / 8.0) + Vector2i(x, y)
			if seen.has(q) and (Vector2(q) * 8.0 + Vector2(4, 4)).distance_to(at) <= r:
				return true
	return false


func places() -> void:
	var seen := reach(C.EAST.position + Vector2(-40, 42))
	for s in world.zones.interact:
		if C.RECT.has_point(Vector2(s.x, s.y)):
			check(near(seen, Vector2(s.x, s.y), 34.0), "подойти можно: " + str(s.label))
	for e in [C.WEST, C.NORTH, C.SOUTH]:
		check(near(seen, e.get_center(), 40.0), "дорога доходит до края: " + str(e))
	for v in C.CORNERS + [C.OUT, C.STONE + Vector2(0, 16)]:
		check(near(seen, v, 12.0) and not world.blocked(v, 7.0), "место свободно: " + str(v - C.O))
	for a in C.NPCS.size():
		for b in a:
			check(Vector2(C.NPCS[a][2], C.NPCS[a][3]).distance_to(Vector2(C.NPCS[b][2], C.NPCS[b][3])) > 60.0, "жители не толпятся")
	check(world.zones.camps.all(func(c): return not C.RECT.has_point(Vector2(c.x, c.y))) if world.zones.has("camps") else true, "лагерей в городе нет")


func safe() -> void:
	for at in [C.SCALES, C.RING, C.O + Vector2(200, 660)]:
		check(Sites.is_safe(world, at), "в городе безопасно")
	check(not Sites.is_safe(world, Vector2(5700, 3190)), "на тракте опасно")


func services() -> void:
	for kind in ["bank", "shop", "market", "board"]:
		var s: Dictionary = world.zones.interact.filter(func(q): return q.kind == kind and C.RECT.has_point(Vector2(q.x, q.y)))[0]
		p.pos = Vector2(s.x, s.y) + Vector2(0, 14)
		check(h.eco._near(p, kind), "работает: " + kind)


func bout() -> void:
	fresh()
	for k in 3:
		check(A.rank(p) == k, "ступень %d" % k)
		var coins: int = p.coins
		p.pos = C.O + Vector2(812, 690)
		p.hp = 700
		K.handle(1, "bout", 0)
		check(C.in_ring(p.pos) and p.hp == p.max_hp, "герой в круге и здоров")
		step()
		check(h.enemies.is_empty() and Sites.is_safe(world, C.RING), "три секунды на подготовку")
		step(3100)
		check(h.enemies.size() == k + 1 and not Sites.is_safe(world, C.RING) and Sites.is_safe(world, C.OUT), "наёмники вышли, опасно только в круге")
		check(h.enemies.values().all(func(e): return e.mini and int(e.bout) == 1 and not world.blocked(e.pos, 6.0)), "наёмники без добычи и не в ограде")
		h._hurt_player(1, 999999, h.enemies.keys()[0])
		check(p.hp >= 1, "в круге не умирают")
		p.hp = 1000
		for id in h.enemies.keys():
			h.host_enemies._kill(id, 1)
		step()
		check(A.fight.is_empty() and p.hp == 700 and "secret:arena%d" % k in p.firsts and p.coins == coins + A.PRIZE[k], "победа, здоровье прежнее, награда")
	var had: int = p.coins
	p.pos = C.O + Vector2(812, 690)
	K.handle(1, "bout", 0)
	step(3100)
	for id in h.enemies.keys():
		h.host_enemies._kill(id, 1)
	step()
	check(p.coins == had, "второй раз не платят")
	p.pos = C.O + Vector2(812, 690)
	K.handle(1, "bout", 0)
	step(3100)
	p.hp = 200
	step()
	check(A.fight.is_empty() and h.enemies.is_empty() and Sites.is_safe(world, C.RING), "слабого останавливают, наёмники уходят")


func duel() -> void:
	fresh()
	var q: Dictionary = p.duplicate(true)
	q.name = "Второй"
	h.players[2] = q
	p.pos = C.GONG + Vector2(0, 14)
	q.pos = p.pos + Vector2(-20, 0)
	K.handle(1, "gong", 0)
	K.handle(1, "gong", 0)
	check(A.fight.is_empty() and A.waiting == 1, "сам с собой не бьётся")
	q.hp = 600
	K.handle(2, "gong", 0)
	check(not A.fight.is_empty() and C.in_ring(p.pos) and C.in_ring(q.pos), "поединок начат")
	check(not A.swing(1, q.pos, 30.0, 1.0, 0.0), "до сигнала удары не считаются")
	step(3100)
	check(h.enemies.is_empty() and A.foe(1) == 2 and A.foe(2) == 1, "соперники друг для друга")
	h.skills.strike(1, q.pos, 24.0, 1.0, 0.0)
	check(q.hp < q.max_hp and q.hp > q.max_hp * 0.7, "обычный взмах ранит соперника: %d" % q.hp)
	check(p.hp == p.max_hp, "сам себя не ранит")
	var was: int = q.hp
	q.parry_until = Time.get_ticks_msec() + 500
	A.swing(1, q.pos, 24.0, 1.0, 0.0)
	check(q.hp == was, "парирование работает")
	var s := {"pid": 1, "pos": q.pos, "aoe": 0.0, "mult": 1.0, "crit": 0.0}
	check(A.shot(s) and q.hp < was, "стрела долетает")
	s.pos = p.pos
	check(not A.shot(s), "в стрелявшего не попадает")
	h.players[3] = p.duplicate(true)
	h.players[3].pos = C.RING
	step()
	check(not C.in_ring(h.players[3].pos), "зритель за верёвками")
	h.players.erase(3)
	for i in 80:
		if A.fight.is_empty():
			break
		A.hit(1, 2, 1.0, 0.0)
	check(A.fight.is_empty() and q.hp == 600 and p.hp == 1000 and p.coins == 500 and q.coins == 500, "без потерь для обоих")
	check(A.foe(1) == -1 and not A.swing(1, q.pos, 90.0, 1.0, 0.0), "после боя друг друга не ранят")
	p.pos = C.GONG
	q.pos = C.GONG
	K.handle(1, "gong", 0)
	K.handle(2, "gong", 0)
	q.pos = C.OUT + Vector2(-60, 0)
	step()
	check(A.fight.is_empty(), "вышел из круга — сдался")
	p.pos = C.GONG
	K.handle(1, "gong", 0)
	step(A.CALL + 100)
	check(A.waiting == -1, "вызов не вечный")
	h.players.erase(2)


func shells() -> void:
	fresh()
	p.pos = C.TABLE + Vector2(0, 16)
	p.coins = 10
	K.handle(1, "shell", 0)
	check(K.game.is_empty(), "без ставки не играет")
	p.coins = 500
	K.handle(1, "shell", 0)
	check(p.coins == 480 and K.game.swaps.size() == K.SWAPS, "ставка принята")
	K.handle(1, "sleeve", K.game.sleeve)
	check(not K.game.is_empty(), "пока мешает, хватать рано")
	step(K.SHOW + K.SWAP * K.SWAPS)
	K.handle(1, "cup", K.game.ball)
	check(K.game.is_empty() and p.coins == 480, "под стаканом всегда пусто")
	K.handle(1, "shell", 0)
	step(K.SHOW + K.SWAP * K.SWAPS)
	K.handle(1, "sleeve", (K.game.sleeve + 1) % 3)
	check(p.coins == 400 and "secret:shells" not in p.firsts, "ошибка стоит монет")
	K.handle(1, "shell", 0)
	check(K.game.is_empty(), "обиделся")
	step(K.SULK + 100)
	K.handle(1, "shell", 0)
	step(K.SHOW + K.SWAP * K.SWAPS)
	K.handle(1, "sleeve", K.game.sleeve)
	check("secret:shells" in p.firsts and p.coins == 530 and p.materials.gem == 1, "пойман за руку")
	K.handle(1, "shell", 0)
	check(K.game.is_empty() and p.coins == 530, "больше не играет")


func masters() -> void:
	fresh()
	for s in 12:
		check(C.masters(s) != C.scrambled(s), "сначала знаки не те")
	var who: Array = C.masters(K.world_seed())
	var fits := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]].filter(func(m):
		return C.MARKS[m[0]] in K.clue(0) and C.MARKS[who[2]] in K.clue(1) and m[1] != who[2])
	check(fits == [who], "свидетельства указывают на один ответ")
	for i in 3:
		p.pos = C.SIGNS[i] + Vector2(0, 14)
		for k in 3:
			if K._dial()[i] != who[i]:
				K.handle(1, "mark", i)
	check("secret:masters" in p.firsts and "story:masters" in p.firsts and p.materials.gem == 1, "знаки встали, страница открыта")
	var coins: int = p.coins
	K.handle(1, "mark", 2)
	check(p.coins == coins and K._dial() == who, "дальше знаки не крутятся, награда одна")
