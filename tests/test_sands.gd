extends SceneTree
## Стеклянные пески: ворота открыты знающему о мастерах, места достижимы, жар растёт на солнце и спадает в тени, камень будят стоя на месте,
## ложного водоноса выдаёт тень, дверь мастера одна, а в бою настоящий Зеркальный один и отражения без добычи.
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
	root.get_node("Net").player_name = "Пески"
	S = load("res://scripts/sands.gd")
	M = load("res://scripts/sands_moves.gd")
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	K = h.land.riddles.sands
	p = h.players[1]
	p.level = 18
	p.equip = {}
	p.look = {"race": "human"}
	p.gifts = []
	p.stats = {}
	fresh()
	places()
	gate()
	heat()
	stone()
	twins()
	arches()
	fight()
	images()
	await looks()
	print("OK sands: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func fresh() -> void:
	p.firsts = [S.NEED]
	p.max_hp = 1000
	p.hp = 1000
	p.coins = 500
	p.materials = {}
	p.invuln_until = 0
	K.heat.clear()
	world.night = 0.0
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


func places() -> void:
	var seen := reach(S.O + Vector2(2300, 560))
	for c in S.CAMPS:
		check(near(seen, S.O + Vector2(c[1], c[2]), 30.0), "лагерь достижим: " + str(c))
	for k in S.NODES:
		for at in k[4]:
			check(near(seen, S.O + Vector2(at[0], at[1])), "жила достижима: " + str(at))
	check(near(seen, S.STONE), "камень достижим")
	for s in S.spots():
		check(near(seen, Vector2(s.x, s.y), 34.0), "место достижимо: " + str(s.id))
	for at in S.MIRRORS:                                       # из зеркала босс выходит на площадку, а не в стену
		check(not world.blocked(at + Vector2(0, 26), 8.0), "перед зеркалом свободно")
	for i in 12:
		check(near(seen, S.BOSS + Vector2.from_angle(TAU * i / 12.0) * (S.RING - Vector2(40, 40)), 20.0), "площадка свободна: %d" % i)
	for i in S.ARCHES.size():                                  # дверь ищут в отражении: под аркой лежит стекло
		var glass := 0
		for y in 56:
			glass += int(load("res://scripts/sands_glass.gd").on_glass(S.ARCHES[i] + Vector2(0, 10 + y)))
		check(glass >= 26, "отражение арки видно: %d, %d" % [i, glass])


func gate() -> void:
	p.firsts = []
	p.pos = exit("cross_w").rect.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "cross_w")
	check(world.region_at(p.pos) == "cross", "без следа мастеров не пускает")
	p.firsts = [S.NEED]
	p.portal_at = 0
	h.host_players.portal(1, "cross_w")
	check(world.region_at(p.pos) == "sands", "со следом пускает")
	p.pos = exit("sands_e").rect.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "sands_e")
	check(world.region_at(p.pos) == "cross", "и обратно")


func wait(seconds: float) -> void:
	for i in roundi(seconds / 0.2):
		step(200)


func heat() -> void:
	fresh()
	step()
	p.pos = S.O + Vector2(1300, 580)
	check(not K.shaded(p.pos), "дорога на солнце")
	wait(20.0)
	var hot := float(K.heat[1])
	check(hot > 15.0 and hot < 30.0, "на солнце жарко: %.1f" % hot)
	world.night = 1.0
	wait(2.0)
	check(K.heat[1] < hot, "ночью остывает")
	world.night = 0.0
	K.heat[1] = 80.0
	p.pos = S.O + Vector2(S.SHADE[0][0], S.SHADE[0][1])
	wait(5.0)
	check(K.heat[1] < 50.0, "в тени остывает")
	K.heat[1] = 90.0
	p.pos = S.DEW[0] + Vector2(0, 16)
	K.handle(1, "dew", 0)
	check(K.heat[1] == 0.0, "роса снимает жар")
	p.pos = S.O + Vector2(1300, 580)
	K.heat[1] = 100.0
	wait(4.0)
	check(p.hp < 1000, "полный жар отнимает здоровье")
	p.hp = 310
	wait(30.0)
	check(p.hp >= 300, "но не убивает: %d" % p.hp)
	p.firsts.append(K.SKIN_KEY)
	K.heat[1] = 0.0
	wait(20.0)
	check(K.heat[1] < hot * 0.7, "с бурдюком медленнее")
	p.pos = exit("cross_w").to + Vector2(-20000, 0)
	wait(3.0)
	check(K.heat[1] == 0.0, "вне песков жар проходит")


func stone() -> void:
	fresh()
	var Stones = load("res://scripts/way_stones.gd")
	p.pos = S.STONE + Vector2(0, 14)
	wait(1.0)
	p.pos += Vector2(12, 0)
	wait(2.0)
	check(not Stones.awake(p, "sands"), "кто шевелится, того камень не признаёт")
	wait(1.4)
	check(Stones.awake(p, "sands"), "постоял на месте, камень проснулся")


func twins() -> void:
	fresh()
	step()
	check(K.liar in [0, 1], "один из двух ненастоящий")
	var fake: int = K.liar
	p.pos = S.TWINS[fake] + Vector2(0, 14)
	K.handle(1, "trust", fake)
	check(h.enemies.size() == 1 and K.SKIN_KEY not in p.firsts, "ошибся: на тебя бросился двойник")
	check(h.enemies.values()[0].mini, "и добычи с него нет")
	p.pos = S.TWINS[1 - fake] + Vector2(0, 14)
	K.handle(1, "trust", 1 - fake)
	check(K.SKIN_KEY not in p.firsts, "пока второго нет, выбора тоже нет")
	step(K.COPY_AGAIN + 100)
	p.pos = S.TWINS[1 - K.liar] + Vector2(0, 14)
	K.handle(1, "trust", 1 - K.liar)
	check(K.SKIN_KEY in p.firsts, "настоящий отдал бурдюк")
	var coins: int = p.coins
	K.handle(1, "trust", 1 - K.liar)
	check(p.coins == coins, "второй раз не платит")


func arches() -> void:
	fresh()
	var d: int = K.door()
	p.pos = S.ARCHES[d] + Vector2(0, 16)
	K.handle(1, "arch", d)
	check(K.DOOR_KEY not in p.firsts, "без осколка дверь не открыть")
	p.firsts.append(K.BOSS_KEY)
	var wrong := (d + 1) % 4
	p.pos = S.ARCHES[wrong] + Vector2(0, 16)
	K.handle(1, "arch", wrong)
	check(h.enemies.size() == 2 and h.enemies.values().all(func(e): return e.mini), "ошибка зовёт двойников без добычи")
	p.pos = S.ARCHES[d] + Vector2(0, 16)
	K.handle(1, "arch", d)
	check(K.DOOR_KEY not in p.firsts, "стена молчит после ошибки")
	step(K.LOCK + 100)
	K.handle(1, "arch", d)
	check(K.DOOR_KEY in p.firsts and "story:first_master" in p.firsts, "дверь открылась, письмо прочитано")
	p.pos = S.BURIED
	var coins: int = p.coins
	K.handle(1, "buried", -1)
	K.handle(1, "buried", -1)
	check(p.coins == coins + 140, "за стоянку платят один раз: %d" % (p.coins - coins))


func fight() -> void:
	fresh()
	p.pos = S.BOSS + Vector2(-100, 20)
	p.last_skill = "fireball"
	var id: int = h.host_enemies.spawn_at(M.BOSS, S.BOSS, 20)
	var e: Dictionary = h.enemies[id]
	for key in M.MOVES:
		var who: String = M.MOVES[key].who
		var foe: Dictionary = e if who == M.BOSS else h.enemies[h.host_enemies.spawn_at(who, S.BOSS + Vector2(-40, 30), 18)]
		if who == M.BOSS:
			e.pos = S.BOSS
			p.pos = S.BOSS + Vector2(-100, 20)
		var zones: int = h.moves.zones.size()
		h.moves.start(key, foe, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
		check(foe.has("move") and foe.move.id == key, "атака началась: " + key)
		check(key in ["double_palm", "mirror_copies"] or h.moves.zones.size() > zones, "атака видна заранее: " + key)
		foe.move.until = 0
		if key == "mirror_swap":
			var a: Vector2 = p.pos
			h.moves.tick(foe)
			check(p.pos.distance_to(S.BOSS) < 5.0 and e.pos.distance_to(a) < 40.0, "босс и герой поменялись местами")
		else:
			h.moves.tick(foe)
		check(S.in_ring(e.pos, 30.0), "босс не ушёл с площадки: " + key)
		h.moves.drop_zones(foe.id)
		foe.erase("move")
		if who != M.BOSS:
			h.host_enemies.despawn(foe.id)
	for sk in root.get_node("Rules").SKILLS:           # повторить может любое умение
		p.last_skill = sk
		var zones: int = h.moves.zones.size()
		h.moves.start("mirror_echo", e, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
		check(h.moves.zones.size() > zones, "повторяет: " + sk)
		h.moves.drop_zones(e.id)
		e.erase("move")
	K.heat[1] = 50.0
	p.pos = e.pos + M.SHADOW
	check(K.shaded(p.pos), "тень босса прячет от солнца")


func images() -> void:
	fresh()
	p.pos = S.BOSS + Vector2(-60, 20)
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at(M.BOSS, S.BOSS, 20)]
	M.finish(h.moves, "mirror_copies", e, {"pid": 1, "dir": Vector2.LEFT, "dmg": 30})
	var made: Array = M.images(h, e)
	check(made.size() == M.COPIES and made.all(func(a): return a.mini and a.hp == 1), "три отражения без добычи")
	check(not M.can(h.moves, "mirror_copies", e), "пока живы, новых не будет")
	check(M.can(h.moves, "image_cut", made[0]) and not M.can(h.moves, "double_cut", made[0]), "у отражения свой удар")
	var coins: int = p.coins
	var zones: int = h.moves.zones.size()
	made[0].hp = 0
	h.moves.died(made[0])
	h.host_enemies.despawn(made[0].id)
	check(h.moves.zones.size() == zones + 1, "отражение лопается осколками")
	for z in h.moves.zones.values():
		z.at = 0
	p.pos = made[0].pos
	h.moves.update()
	check(p.coins == coins, "монет за него нет")
	made[1].fade = 0
	M.tick(h, made[1])
	check(not h.enemies.has(made[1].id), "отражение гаснет само")
	M.died(h.moves, e)
	check(M.images(h, e).is_empty(), "без босса отражений нет")
	var d: Dictionary = h.enemies[h.host_enemies.spawn_at("glass_double", S.BOSS, 18)]
	d.mirror_until = Time.get_ticks_msec() + 5000
	d.mirror_dmg = 5
	check(M.mirrored(h, {"pid": 1, "look": "arrow"}, d), "ладони возвращают снаряд")
	check(not M.mirrored(h, {"pid": 1, "look": "arrow"}, d), "но только один")


## На экране копия не отличается от босса ничем, кроме тени; спящего камня наверху нет.
func looks() -> void:
	fresh()
	p.pos = S.STONE + Vector2(0, 40)
	game.my_pos = p.pos
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at(M.BOSS, S.BOSS, 20)]
	var copy: Dictionary = h.moves.spawn_mini("glass_double", S.BOSS + Vector2(40, 0), e, "image", 1)
	await create_timer(0.3).timeout
	var a = game.enemy_views.get(e.id)
	var b = game.enemy_views.get(copy.id)
	check(a != null and b != null and b.kind == a.kind and b.mirrored and not a.mirrored, "копия нарисована боссом")
	check(a.level_label.visible == b.level_label.visible and a.level_label.text == b.level_label.text, "и подписана так же: %s · %s" % [a.level_label.text, b.level_label.text])
	check(not game.burnt_view.stones["sands"].visible, "спящий камень виден только в стекле")
	var view = game.land_view.riddles.sands
	game.me.firsts = []
	view.c_state({"door": 2, "liar": 1})
	view.c_warm([40, false, false, false])
	view._process(0.1)
	check(view.twins[0].shadow and not view.twins[1].shadow, "ложный водонос без тени")
	check(view.chip.visible and "40" in view.value.text and view.chip.tooltip_text != "", "жар виден и объяснён")
	check(view.arches.all(func(s): return s.frame == 0), "наверху все арки глухие")
