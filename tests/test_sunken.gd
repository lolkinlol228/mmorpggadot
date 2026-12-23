extends SceneTree
## Утонувший город: пускает знающего о первом мастере, места достижимы, воздух кончается и не добивает, вода идёт по уровням,
## рукоять, склад, хор, колокол и мастер идут по порядку, пузырь будит камень, медузы живут только в воде, голос не выходит из дома.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var game
var S
var M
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
	root.get_node("Net").player_name = "Город"
	S = load("res://scripts/sunken.gd")
	M = load("res://scripts/sunken_moves.gd")
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	K = h.land.riddles.sunken
	p = h.players[1]
	p.level = 20
	p.equip = {}
	p.look = {"race": "human"}
	p.gifts = []
	p.stats = {}
	fresh()
	gate()
	places()
	air()
	stone()
	story()
	jellies()
	fight()
	quiet()
	fork()
	await looks()
	print("OK sunken: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func fresh() -> void:
	p.firsts = [S.NEED]
	p.max_hp = 1000
	p.hp = 1000
	p.coins = 500
	p.materials = {}
	p.invuln_until = 0
	K.air.clear()
	K.bubbles.clear()
	K.loose = false
	K.hall = 0.0
	level(2)
	clear()


## Сразу нужный уровень воды.
func level(to: int) -> void:
	K.target = to
	K.flow = S.LEVELS[to]
	K.start_at = 0
	K.turned_at = -K.AGAIN
	step()


func step(ms := 100) -> void:
	t += ms
	K.tick(t)


func wait(seconds: float) -> void:
	for i in roundi(seconds / 0.2):
		step(200)


func clear() -> void:
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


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
			if not seen.has(q) and S.RECT.has_point(v) and not world.blocked(v, 6.0):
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


func gate() -> void:
	p.firsts = []
	p.pos = exit("cross_s").rect.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "cross_s")
	check(world.region_at(p.pos) == "cross", "без первого мастера не пускает")
	p.firsts = [S.NEED]
	p.portal_at = 0
	h.host_players.portal(1, "cross_s")
	check(world.region_at(p.pos) == "sunken", "со следом пускает")
	check(not S.wet(p.pos, S.LEVELS[2]), "вход всегда сухой")
	p.pos = exit("sunken_n").rect.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "sunken_n")
	check(world.region_at(p.pos) == "cross", "и обратно")


func places() -> void:
	level(1)
	var from: Vector2 = Vector2(exit("cross_s").to)
	var seen := reach(from)
	check(not near(seen, S.BOSS, 20.0), "пока вода на набережной, дом закрыт")
	level(0)
	seen = reach(from)
	check(near(seen, S.BOSS, 20.0), "вода ушла, дом открыт")
	for c in S.CAMPS:
		check(near(seen, S.O + Vector2(c[1], c[2]), 30.0), "лагерь достижим: " + str(c))
		var wet: bool = S.wet(S.O + Vector2(c[1], c[2]), S.LEVELS[2])
		check(wet or c[0] == "boss_choir", "лагерь под водой: " + str(c))
	for k in S.NODES:
		for at in k[4]:
			check(near(seen, S.O + Vector2(at[0], at[1])), "жила достижима: " + str(at))
	check(near(seen, S.STONE, 40.0), "камень достижим")
	for s in S.spots():
		check(near(seen, Vector2(s.x, s.y), 34.0), "место достижимо: " + str(s.id))
	for at in S.VENTS + M.SPOTS.map(func(v): return S.BOSS + v):
		check(near(seen, at, 12.0), "на трубу и к свече можно встать: " + str(at - S.O))
	for at in M.SPOTS:
		check(S.in_hall(S.BOSS + at), "свеча в доме")
	for v in S.VENTS.size():                                   # от пузырей до пузырей хватает дыхания
		var least := INF
		for o in S.VENTS.size():
			if o != v:
				least = minf(least, S.VENTS[v].distance_to(S.VENTS[o]))
		check(least < 640.0, "следующая труба близко: %d" % v)


func air() -> void:
	fresh()
	p.pos = S.O + Vector2(1000, 520)
	check(S.wet(p.pos, K.flow), "площадь под водой")
	wait(10.0)
	check(absf(K.air[1] - 50.0) < 3.0, "за десять секунд ушла половина: %.0f" % K.air[1])
	p.pos = S.VENTS[1]
	wait(1.2)
	check(K.air[1] == 100.0, "в пузырях дыхание вернулось")
	p.pos = S.O + Vector2(1000, 520)
	p.hp = 1000
	wait(26.0)
	check(p.hp < 1000, "без воздуха больно")
	wait(60.0)
	check(p.hp >= 100, "но вода не добивает: %d" % p.hp)
	p.pos = S.FEKLA + Vector2(0, 30)
	wait(2.0)
	check(K.air[1] == 100.0, "на суше дышит")
	p.firsts.append(K.PIN)
	p.pos = S.O + Vector2(1000, 520)
	wait(10.0)
	check(K.air[1] > 70.0, "с загубником вдвое дольше: %.0f" % K.air[1])


func stone() -> void:
	fresh()
	var Stones = load("res://scripts/way_stones.gd")
	p.pos = S.VENTS[1] + Vector2(0, 8)
	K.handle(1, "vent", 1)
	check(K.bubbles.has(1), "пузырь в руках")
	p.pos = S.O + Vector2(1160, 540)
	wait(15.0)
	check(not K.bubbles.has(1) and not Stones.awake(p, "sunken"), "долго нёс, лопнул")
	p.pos = S.VENTS[1] + Vector2(0, 8)
	K.handle(1, "vent", 1)
	p.hurt_at = Time.get_ticks_msec() + 5
	step()
	check(not K.bubbles.has(1), "ранили, лопнул")
	p.erase("hurt_at")
	K.handle(1, "vent", 1)
	p.pos = S.STONE + Vector2(0, 30)
	step()
	check(Stones.awake(p, "sunken"), "донёс, камень проснулся")


func story() -> void:
	fresh()
	p.pos = S.WHEEL + Vector2(0, 14)
	K.handle(1, "wheel", 0)
	check(K.target == 2, "без рукояти ворот не крутят")
	level(1)
	p.pos = S.TOWER + Vector2(0, 14)
	K.handle(1, "balcony", -1)
	check(K.CRANK not in p.firsts, "посуху до балкона не достать")
	level(2)
	K.handle(1, "balcony", -1)
	check(K.CRANK in p.firsts, "вода подняла к рукояти")
	p.pos = S.STORE + Vector2(0, 14)
	K.handle(1, "store", -1)
	check(K.PIN not in p.firsts, "вода держит ворота склада")
	p.pos = S.WHEEL + Vector2(0, 14)
	K.handle(1, "wheel", 0)
	check(K.target == 1 and not K.calm(), "вода пошла вниз")
	K.handle(1, "wheel", 0)
	check(K.target == 1, "пока идёт, крутить нельзя")
	wait(16.0)
	check(K.calm() and not S.wet(S.STORE, K.flow), "улицы сухие")
	K.handle(1, "wheel", 0)
	check(K.target == 1, "без штифта ниже не идёт")
	p.pos = S.STORE + Vector2(0, 14)
	var coins: int = p.coins
	K.handle(1, "store", -1)
	K.handle(1, "store", -1)
	check(K.PIN in p.firsts and p.coins == coins + 160, "Тим спасён, награда одна")
	check(world.blocked(S.GATE.get_center(), 4.0), "дом ещё закрыт")
	p.pos = S.WHEEL + Vector2(0, 14)
	K.handle(1, "wheel", 0)
	wait(16.0)
	check(K.target == 0 and not world.blocked(S.GATE.get_center(), 4.0), "дом открылся")
	p.pos = S.BELL + Vector2(0, 14)
	K.handle(1, "chain", -1)
	check(not K.loose, "без ключа хора цепь не снять")
	p.firsts.append(K.CHOIR)
	K.handle(1, "chain", -1)
	check(K.loose and not K.risen(), "цепь снята, колокол ещё на дне")
	p.pos = S.FLOAT + Vector2(0, -44)
	K.handle(1, "rise", -1)
	check(K.MASTER not in p.firsts, "колокола у стенки пока нет")
	p.pos = S.BOSS
	K._wheel(1, p, 1)
	check(p.pos == S.OUTSIDE and not world.blocked(p.pos, 6.0), "вода вынесла из дома наружу")
	wait(16.0)
	K._wheel(1, p, 1)
	wait(16.0)
	check(K.risen(), "колокол всплыл")
	p.pos = S.FLOAT + Vector2(0, -44)
	check(not S.wet(p.pos, K.flow), "встречают на сухом")
	coins = p.coins
	K.handle(1, "rise", -1)
	K.handle(1, "rise", -1)
	check(K.MASTER in p.firsts and "story:second_master" in p.firsts and p.coins == coins + 300, "мастер спасён, чертёж прочитан")
	p.pos = S.BARGE + Vector2(0, 14)
	coins = p.coins
	K.handle(1, "cargo", -1)
	K.handle(1, "cargo", -1)
	check(p.coins == coins + 180, "трюм обыскивают один раз")


func jellies() -> void:
	fresh()
	var id: int = h.host_enemies.spawn_at("jellyfish", S.O + Vector2(890, 520), 19)
	step()
	check(h.enemies.has(id), "в воде живёт")
	h.enemies[id].pos = S.FEKLA + Vector2(0, 40)
	step()
	check(h.enemies.has(id) and S.wet(h.enemies[id].pos, K.flow), "с суши её смывает обратно")
	level(1)
	check(not h.enemies.has(id), "ушла вода, ушла и медуза")
	check(not K.can_live("jellyfish", S.O + Vector2(890, 520)) and K.can_live("drowned", S.O + Vector2(890, 520)), "посуху новых не будет")


func fight() -> void:
	fresh()
	level(0)
	var id: int = h.host_enemies.spawn_at(M.BOSS, S.BOSS, 22)
	var e: Dictionary = h.enemies[id]
	for key in M.MOVES:
		var who: String = M.MOVES[key].who
		var at: Vector2 = S.BOSS if who == M.BOSS else S.O + Vector2(700, 1120)
		var foe: Dictionary = e if who == M.BOSS else h.enemies[h.host_enemies.spawn_at(who, at, 20)]
		if who == "jellyfish":
			h.host_enemies.spawn_at(who, at + Vector2(80, 0), 20)
		p.pos = at + Vector2(-60, 50)
		check(M.can(h.moves, key, foe), "атака возможна: " + key)
		var zones: int = h.moves.zones.size()
		h.moves.start(key, foe, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
		check(foe.has("move") and foe.move.id == key, "атака началась: " + key)
		check(key in ["choir_wrong", "choir_candles"] or h.moves.zones.size() > zones, "атака видна заранее: " + key)
		foe.move.until = 0
		h.moves.tick(foe)
		check(h.moves.zones.size() > zones, "и достаёт: " + key)
		h.moves.drop_zones(foe.id)
		foe.erase("move")
		e.erase("stun_until")
	check(K.stolen > K.last, "хор забрал пузыри")
	check(K.vent(S.VENTS[9]) == -1, "трубы дома молчат")
	wait(10.0)
	check(K.vent(S.VENTS[9]) == 9, "и снова дышат")


## Тихие места: напротив среднего, у последней свечи, на сухой ступени, за стеной.
func quiet() -> void:
	fresh()
	level(0)
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at(M.BOSS, S.BOSS, 22)]
	p.pos = S.BOSS + Vector2(0, 90)
	h.moves.start("choir_halves", e, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
	var first: Array = h.moves.zones.values().filter(func(z): return z.warn < 1.5)
	check(first.size() == 2 and first.all(func(z): return not load("res://scripts/zone_shape.gd").hits(z, p.pos)), "напротив среднего тихо")
	check(first.any(func(z): return load("res://scripts/zone_shape.gd").hits(z, p.pos + Vector2(80, 0))), "а рядом нет")
	h.moves.drop_zones(e.id)
	h.moves.start("choir_candles", e, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
	var safe: Vector2 = e.move.safe
	check(safe.distance_to(p.pos) < 300.0, "до последней свечи можно добежать")
	e.move.until = 0
	h.moves.tick(e)
	for at in [safe, S.OUTSIDE, S.BOSS + Vector2(-190, 150)]:
		p.pos = at
		p.hp = 1000
		p.invuln_until = 0
		for z in h.moves.zones.values():
			z.at = 0
			z.erase("landed")
			z.end = Time.get_ticks_msec() + 5000
		h.moves.update()
		check((p.hp == 1000) == (at != S.BOSS + Vector2(-190, 150)), "голос достаёт только в доме и не у свечи: %s %d" % [at - S.O, p.hp])
	h.moves.zones.clear()
	h.moves.start("choir_wrong", e, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
	var side: Vector2 = e.guard.dir
	check(h.moves.guard(e, e.pos + side * 50.0) > 1.0 and h.moves.guard(e, e.pos - side * 50.0) < 1.0, "сбившегося бьют с его стороны")
	e.hp -= ceili(e.max_hp * 0.05)
	e.move.until = 0
	h.moves.tick(e)
	check(int(e.get("stun_until", 0)) > Time.get_ticks_msec() and h.moves.zones.is_empty(), "помешал, и хор осёкся")
	e.hp = int(e.max_hp * 0.5)
	p.pos = S.BOSS + Vector2(0, 90)
	check(K.fighting() and K.hall_goal() > 0.0, "ниже 70% дом заливает")
	p.pos = S.OUTSIDE
	check(h.enemy_gift_ai.target(e, {"aggro": 600.0}) == -1, "сквозь стену хор не видит")
	var z := {"wet": true}
	check(M.spares(h, z, S.FEKLA) and not M.spares(h, z, S.O + Vector2(1000, 1120)), "ток не идёт по сухому")
	K.air[1] = 50.0
	h.moves._effects(1, p, {"pos": p.pos}, {"air": 20.0}, e.id)
	check(is_equal_approx(K.air[1], 30.0), "выбивает воздух")
	h.moves._effects(1, p, {"pos": p.pos}, {"bubble": 1.5}, e.id)
	check(K.air[1] == 100.0, "в пузыре утопца дышат")


func fork() -> void:
	fresh()
	var Relic = load("res://scripts/relic_skills.gd")
	p.equip = {"weapon": {"base": "choir_fork", "rarity": 4, "lvl": 20}}
	p.pos = S.FEKLA + Vector2(0, 30)
	var a: Dictionary = h.enemies[h.host_enemies.spawn_at("drowned", p.pos + Vector2(40, 0), 20)]
	var b: Dictionary = h.enemies[h.host_enemies.spawn_at("drowned", p.pos + Vector2(80, 0), 20)]
	for i in 3:
		check(b.hp == b.max_hp, "до третьего попадания тихо")
		Relic.contact(h, 1, a.id, 5, false, Time.get_ticks_msec())
	check(b.hp < b.max_hp, "третье звенит и достаёт соседа")
	p.equip = {}


func looks() -> void:
	fresh()
	p.pos = S.STONE + Vector2(0, 40)
	game.my_pos = p.pos
	game.me.firsts = p.firsts.duplicate()
	await create_timer(0.3).timeout
	var v = game.land_view.riddles.sunken
	check(v.water.visible and v.gate.frame == 0, "вода видна, ворота закрыты")
	check(v.chip != null and "Воздух" in v.value.text, "воздух подписан")
	check(not v.tim.visible and not v.master.visible, "спасённых ещё нет")
	check(not v.spot_visible("riddle:rise") and v.spot_visible("riddle:vent:1"), "кнопки по делу")
	p.firsts += [K.PIN, K.MASTER]
	game.me.firsts = p.firsts
	await create_timer(0.1).timeout
	check(v.tim.visible and v.master.visible, "спасённые стоят в лагере")
	for kind in ["drowned", "jellyfish", "boss_choir"]:
		var e: Dictionary = h.enemies[h.host_enemies.spawn_at(kind, p.pos + Vector2(60, 0), 20)]
		await create_timer(0.1).timeout
		check(game.enemy_views.has(e.id) and game.enemy_views[e.id].sheet_rows == (8 if kind == "boss_choir" else 6), "лист кадров: " + kind)
	game.client_combat.c_zone({"id": 9999, "eid": 0, "shape": "circle", "pos": S.BOSS, "warn": 5.0, "r": 300.0, "dir": Vector2.DOWN, "look": "sound", "hall": true})
	var mark = game.client_combat.zone_views[9999]
	check(mark.get_parent().clip_contents and mark.global_position.distance_to(S.BOSS) < 1.0, "голос нарисован только в доме")
	game.client_combat.c_zone_end([9999])
	await create_timer(0.1).timeout
	check(not game.client_combat.zone_views.has(9999), "и рамка убрана")
	v.c_wrong([h.enemies.keys()[-1], 44, 1.0])
	v.c_candles([[0, 1, 2, 3, 4], 1.0])
	v.c_hold([1, 1.0])
	await create_timer(0.2).timeout
