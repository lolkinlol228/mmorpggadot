extends SceneTree
## Гнилые топи: дорога открыта победившему Стража, короткая — спасшему Луку, места достижимы, трясина вяжет, топь затягивает,
## «удача наоборот» не делает бой легче, загадки решаются верно и только один раз, Матка давится чужой едой и пьёт удар «Назло».
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var B
var S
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
	root.get_node("Net").player_name = "Топь"
	B = load("res://scripts/bog.gd")
	S = load("res://scripts/swamp.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	K = h.land.riddles.bog
	p = h.players[1]
	p.level = 15
	p.equip = {}
	p.look = {"race": "human"}
	p.gifts = []
	p.stats = {}                                             # без случайных уклонений: здесь проверяются ловушки, а не ловкость
	check(root.get_node("Rules").dodge_bonus(p) + h.gifts.mod(1, "dodge") == 0.0, "герой в проверке не уклоняется")
	fresh()
	places()
	gates()
	luck()
	fresh()
	sink()
	wisps()
	chests()
	gat()
	order()
	mother()
	print("OK swamp: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func fresh() -> void:
	p.firsts = []
	p.max_hp = 1000
	p.hp = 1000
	p.coins = 0
	p.materials = {}
	p.invuln_until = 0
	p.erase("spite")
	world.night = 0.0


func step(ms := 100) -> void:
	t += ms
	K.tick(t)


func clear() -> void:
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


## Номера клеток сетки 8 px, до которых от входа доходят, не заходя в глубокую топь.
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
			if not seen.has(q) and S.RECT.has_point(v) and not world.blocked(v, 6.0) and S.mud(v) != 2:
				seen[q] = true
				queue.append(q)
	return seen


func near(seen: Dictionary, at: Vector2, r := 24.0) -> bool:
	for x in range(-3, 4):
		for y in range(-3, 4):
			var q := Vector2i(at / 8.0) + Vector2i(x, y)
			if seen.has(q) and (Vector2(q) * 8.0 + Vector2(4, 4)).distance_to(at) <= r:
				return true
	return false


func places() -> void:
	S.laid = 0
	S.back = false
	var seen := reach(Vector2(4830, 2158))
	for s in B.spots():
		var at := Vector2(s.x, s.y)
		check(near(seen, at) != (s.id == "riddle:luka"), "можно ли дойти без настила: " + s.id)
	for c in S.CAMPS:
		check(near(seen, S.ORIGIN + Vector2(c[1], c[2]), 30.0), "лагерь достижим: " + str(c))
	for k in S.NODES:
		for at in k[4]:
			check(near(seen, S.ORIGIN + Vector2(at[0], at[1])), "жила достижима: " + str(at))
	check(near(seen, S.STONE), "камень достижим")
	for line in [S.FOREST_PATH, S.LAKE_PATH]:
		for k in line.size() - 1:
			for i in 20:                                     # последняя точка пути лежит уже за кромкой ворот
				var v: Vector2 = line[k].lerp(line[k + 1], i / 20.0)
				check(not world.blocked(v, 6.0) or not world.exit_at(v).is_empty(), "дорога к воротам свободна: " + str(v))
	S.laid = 4
	check(near(reach(Vector2(4830, 2158)), B.LUKA), "по настилу до Луки дойти можно")
	S.laid = 3
	check(not near(reach(Vector2(4830, 2158)), B.LUKA), "трёх досок мало")
	S.laid = 0


func exit(id: String) -> Dictionary:
	return world.exits.filter(func(e): return e.id == id)[0]


func gates() -> void:
	for row in [["forest_e", S.BEATEN], ["lake_e", S.SAVED], ["swamp_s", S.SAVED]]:
		var e := exit(row[0])
		check(not e.locked and not S.allowed(p, e) and e.why != "", "без дела закрыт: " + row[0])
		var from: Vector2 = e.rect.get_center()
		p.pos = from
		h.host_players.portal(1, row[0])
		check(p.pos == from, "хост не пускает: " + row[0])
		p.firsts = [row[1]]
		p.portal_at = 0
		h.host_players.portal(1, row[0])
		check(world.region_at(p.pos) == world.region_at(e.to) and p.pos.distance_to(e.to) < 60.0, "хост пускает: " + row[0])
		p.firsts = []
	check(S.allowed(p, exit("swamp_w")), "назад в лес пускает всегда")


## Урон в топях не больше, чем был бы вне их, при любом шансе крита.
func luck() -> void:
	p.pos = S.STONE
	p.erase("spite")
	check(S.luck(p, false) == [false, 1.0], "обычный удар обычный")
	check(S.luck(p, true) == [false, S.BAD] and p.spite, "удача выходит слабым ударом")
	check(S.luck(p, false) == [true, 1.0] and not p.has("spite"), "следующий удар назло")
	seed(5)
	for chance in [0.1, 0.4, 0.75]:
		var here := 0.0
		var there := 0.0
		for i in 20000:
			var crit: bool = randf() < chance
			var r: Array = S.luck(p, crit)
			here += (2.0 if r[0] else 1.0) * r[1]
			there += 2.0 if crit else 1.0
		check(here <= there, "в топях не легче при шансе %.2f" % chance)
	p.spite = true
	p.pos = Vector2(1000, 1000)
	check(S.luck(p, true) == [true, 1.0] and not p.has("spite"), "вне топей удача обычная")


func deep() -> Vector2:
	return S.ORIGIN + Vector2(1090, 960)


func sink() -> void:
	clear()
	var dry: Vector2 = S.ORIGIN + Vector2(1000, 990)
	check(S.mud(deep()) == 2 and S.mud(dry) == 0, "топь и берег на месте")
	p.pos = dry
	step()
	p.pos = deep()
	step()
	step(500)
	check(p.hp == 1000, "сразу не топит")
	step(200)
	check(p.hp < 1000 and p.pos.distance_to(dry) < 30.0, "затянуло: урон и берег")
	var hp: int = p.hp
	p.pos = deep()
	p.invuln_until = Time.get_ticks_msec() + 60000
	for i in 12:
		step(200)
	check(p.hp == hp, "рывок держит на поверхности")
	p.invuln_until = 0
	p.pos = dry
	step()
	var Motion = load("res://scripts/player_gift_motion.gd")
	var mire := Vector2.INF
	for x in range(0, 1440, 16):
		if S.mud(S.ORIGIN + Vector2(x, 520)) == 1:
			mire = S.ORIGIN + Vector2(x, 520)
	check(Motion.terrain({"equip": {}}, mire, false) < 0.6, "трясина вяжет")
	check(Motion.terrain({"equip": {"feet": {"base": "bog_boots", "gifts": []}}, "gifts": []}, mire, false) == 1.0, "сапоги Дозорного идут по трясине")


func act(id: String) -> void:
	p.invuln_until = 0
	var i := id.get_slice(":", 1)
	K.handle(1, id.get_slice(":", 0), int(i) if ":" in id else 0)


func wisps() -> void:
	fresh()
	step()
	check(K.right == -1, "днём огней нет")
	world.night = 1.0
	step()
	check(K.right >= 0, "ночью огни вышли")
	for k in 3:
		p.pos = B.shore(K.right)
		var was: int = K.right
		act("wisp:%d" % was)
		check(K.right != was, "огонь перелетает")
	check("secret:lights" in p.firsts and p.coins == 90, "три верных огня")
	var i: int = (K.right + 1) % 5
	p.pos = B.shore(i)
	act("wisp:%d" % i)
	check(p.hp < 1000 and p.pos.distance_to(B.MIRE) < 40.0 and h.enemies.size() == 2, "ложный огонь заводит к пиявкам")
	check(h.enemies.values().all(func(e): return e.get("mini", false)), "призванные пиявки без добычи")
	p.pos = B.shore(i)
	act("wisp:%d" % ((K.right + 1) % 5) if false else "wisp:%d" % i)
	check(h.enemies.size() <= 2, "пиявок не больше двух")
	clear()


func chests() -> void:
	for sd in 40:
		var o: Array = B.order(sd).duplicate()
		o.sort()
		check(o == [0, 1, 2], "сундуки разные")
	fresh()
	var o: Array = B.order(K.world_seed())
	for kind in [0, 1, 2]:
		var i := o.find(kind)
		p.pos = B.CHESTS[i] + Vector2(0, 10)
		p.hp = 1000
		p.gifts = []                                            # случайный дар героя мог отбить укус
		act("bogchest:%d" % i)
		check(("secret:badchests" in p.firsts) == (kind == 2), "награда только в гнилом")
		check((p.hp < 1000) == (kind == 0), "кусается только нарядный")
		act("bogchest:%d" % o.find(2))
		check(kind == 2 or "secret:badchests" not in p.firsts, "после ошибки сундуки закрыты")
		step(16000)
		clear()
	check(p.coins == 110, "награда одна")
	p.pos = B.CHESTS[o.find(2)] + Vector2(0, 10)
	act("bogchest:%d" % o.find(2))
	check(p.coins == 110, "второй раз пусто")
	step(16000)


func gat() -> void:
	fresh()
	step()
	for i in 4:
		p.pos = B.PLANKS[i]
		act("plank:%d" % i)
		check(K.carry.has(1) and not K.lying[i], "доска взята")
		if i == 0:
			act("plank:0")
			p.hurt_at = int(p.get("hurt_at", 0)) + 1
			step()
			check(not K.carry.has(1) and K.lying[0], "рана роняет доску")
			act("plank:0")
		p.pos = B.BANK
		act("bank")
		check(S.laid == i + 1 and not K.carry.has(1), "доска легла")
	p.pos = B.LUKA + Vector2(0, 8)
	step()
	step(900)
	check(p.hp == 1000, "у Луки сухо")
	act("luka")
	check("secret:brother" in p.firsts and p.coins == 100 and S.back, "Лука спасён, тропа на юг лежит")
	act("luka")
	check(p.coins == 100, "второй раз награды нет")
	for k in 9:
		p.pos = S.GAT[0].lerp(S.GAT[1], k / 8.0)
		check(S.mud(p.pos) != 2, "настил держит")
		p.pos = S.GAT_BACK[0].lerp(S.GAT_BACK[1], k / 8.0)
		check(S.mud(p.pos) != 2, "настил на юг держит")


func order() -> void:
	fresh()
	for k in 3:
		p.firsts.append(B.PAGES[k])
		K._page(1, p)
		check("story:bog%d" % (k + 1) in p.firsts, "лист по порядку")
	check("secret:swamp" in p.firsts, "три листа дают последнюю награду")
	var money: int = p.coins
	K._page(1, p)
	check(p.coins == money, "последняя награда одна")
	var shop: Dictionary = world.zones.interact.filter(func(s): return s.kind == "shop")[0]
	p.pos = Vector2(shop.x, shop.y)
	step()
	check("story:mira" in p.firsts, "Мира видит листы")


func mother() -> void:
	fresh()
	clear()
	p.pos = S.BOSS + Vector2(-90, 30)
	var id: int = h.host_enemies.spawn_at("boss_bog_mother", S.BOSS, 16)
	var e: Dictionary = h.enemies[id]
	e.hp = int(e.max_hp * 0.6)
	h.fights.tick()
	step()
	check(K.feed.want == -1, "сразу еду не просит")
	step(4100)
	var want: int = K.feed.want
	check(want >= 0, "просит еду")
	var hp: int = e.hp
	p.pos = B.FOODS[want]
	act("food:%d" % want)
	check(e.hp > hp and K.feed.want == -1, "что просила — лечит")
	step(21100)
	want = K.feed.want
	hp = e.hp
	var other := (want + 1) % 3
	p.pos = B.FOODS[other]
	act("food:%d" % other)
	check(e.hp == hp and int(e.stun_until) > Time.get_ticks_msec() and h.moves.guard(e, p.pos) > 1.2, "чужая еда — подавилась и открылась")
	var stun: int = e.stun_until
	act("food:%d" % other)
	check(e.stun_until == stun, "дважды подряд не накормить")
	step(21100)
	hp = e.hp
	step(14100)
	check(e.hp > hp, "голодная лечится сама")
	# удача
	e.erase("guard")
	e.bad_luck = Time.get_ticks_msec() + 5000
	p.spite = true
	e.hp = int(e.max_hp * 0.5)
	hp = e.hp
	h.skills.hit_enemy(1, id, 1.0, 0.0)
	check(e.hp > hp and not p.has("spite"), "удар назло она выпила")
	e.erase("bad_luck")
	p.spite = true
	e.stun_until = Time.get_ticks_msec() + 5000
	hp = e.hp
	for i in 6:
		h.skills.hit_enemy(1, id, 1.0, 0.0)
	check(e.hp < hp, "без её чар удары ранят")
	# яйца
	var M = load("res://scripts/bog_moves.gd")
	M.finish(h.moves, "mother_eggs", e, {"pid": 1, "dir": Vector2.LEFT})
	var eggs: Array = h.enemies.values().filter(func(a): return a.get("role", "") == "egg")
	check(eggs.size() == 3 and eggs.all(func(a): return a.mini and a.stun_until > Time.get_ticks_msec()), "три яйца лежат смирно")
	check(not M.can(h.moves, "mother_eggs", e) and not M.can(h.moves, "mother_brood", e), "лишнего выводка нет")
	h.host_enemies.despawn(eggs[0].id)
	for a in eggs.slice(1):
		a.hatch_at = 0
		M.tick(h, a)
	var young: Array = h.enemies.values().filter(func(a): return a.get("parent_boss", -1) == id)
	check(young.size() == 2 and young.all(func(a): return a.get("role", "") != "egg" and a.mini), "из целых яиц вышли пиявки")
	# каждая атака ставит зоны и не ломается
	for key in M.MOVES:
		var who: String = M.MOVES[key].who
		var foe: Dictionary = e if who == M.BOSS else h.enemies[h.host_enemies.spawn_at(who, S.BOSS + Vector2(-40, 40), 15)]
		h.moves.start(key, foe, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
		check(foe.has("move") and foe.move.id == key, "атака началась: " + key)
		foe.move.until = 0
		h.moves.tick(foe)
		h.moves.drop_zones(foe.id)
		foe.erase("move")
	M.died(h.moves, e)
	check(h.enemies.values().filter(func(a): return a.get("parent_boss", -1) == id).is_empty(), "с Маткой гибнет выводок")
	clear()
	step()
	check(K.feed.is_empty(), "кормить некого")
