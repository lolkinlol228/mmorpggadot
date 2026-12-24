extends SceneTree
## Парящие скалы: пускает знающего о втором мастере, каждый остров доступен по-своему, шагом не упасть, а порыв роняет и не добивает,
## мачта держит, парусина, флюгеры, вентили, босс и мастер идут по порядку, атаки видны заранее, перо зовёт молнию после рывка.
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
	root.get_node("Net").player_name = "Скалы"
	S = load("res://scripts/sky.gd")
	M = load("res://scripts/sky_moves.gd")
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	K = h.land.riddles.sky
	p = h.players[1]
	p.level = 23
	p.equip = {}
	p.look = {"race": "human"}
	p.gifts = []
	p.stats = {}
	fresh()
	gate()
	places()
	wind()
	stone()
	story()
	fight()
	rules()
	feather()
	await looks()
	print("OK sky: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func fresh() -> void:
	p.firsts = [S.NEED]
	p.max_hp = 1000
	p.hp = 1000
	p.coins = 500
	p.level = 23
	p.xp = 0                             # опыт приходит из общего сохранения: новый уровень посреди проверки лечит героя
	p.materials = {}
	ready()
	K.turned = []
	K.calm_down()
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


## Снова можно ронять и пускать в полёт.
func ready() -> void:
	p.invuln_until = 0
	p.forced_from_until = 0


func step(ms := 100) -> void:
	t += ms
	K.tick(t)


func stand(at: Vector2) -> void:
	p.pos = at
	step()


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
	p.pos = exit("cross_n").rect.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "cross_n")
	check(world.region_at(p.pos) == "cross", "без второго мастера не пускает")
	p.firsts = [S.NEED]
	p.portal_at = 0
	h.host_players.portal(1, "cross_n")
	check(world.region_at(p.pos) == "sky" and not world.blocked(p.pos, 6.0), "со следом пускает")
	p.pos = exit("sky_s").rect.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "sky_s")
	check(world.region_at(p.pos) == "cross", "и обратно")


func places() -> void:
	var low := reach(Vector2(exit("cross_n").to))
	var yard := reach(S.FLIGHTS[0][1])
	var nest := reach(S.FLIGHTS[1][1])
	var top := reach(S.FLIGHTS[2][1])
	var sets := {"dock": low, "mill": low, "village": low, "masons": low, "pasture": low, "yard": yard, "nest": nest, "tower": top}
	for id in ["yard", "nest", "tower"]:
		var i: Array = S.ISLES[id]
		check(not near(low, S.O + Vector2(i[0], i[1]), 40.0), "пешком не дойти: " + id)
	for c in S.CAMPS:
		var at: Vector2 = S.O + Vector2(c[1], c[2])
		check(near(sets[S.isle(at)], at, 30.0), "лагерь достижим: " + str(c))
	for k in S.NODES:
		for at in k[4]:
			var spot: Vector2 = S.O + Vector2(at[0], at[1])
			check(near(sets[S.isle(spot)], spot), "жила достижима: " + str(at))
	for s in S.spots():
		check(near(sets[S.isle(Vector2(s.x, s.y))], Vector2(s.x, s.y), 34.0), "место достижимо: " + str(s.id))
	for i in S.FLIGHTS.size():
		var f: Array = S.FLIGHTS[i]
		check(not world.blocked(f[1], 6.0) and K.firm(f[1]), "есть куда сесть: %d" % i)
		check(S.isle(f[0]) != S.isle(f[1]), "полёт меняет остров: %d" % i)
	check(near(low, S.STONE + Vector2(0, 20), 12.0), "камень достижим")
	for i in S.MASTS.size():
		check(near(sets[S.isle(S.MASTS[i])], S.MASTS[i], 24.0), "за мачту можно взяться: %d" % i)
	for d in S.DECOR + S.MASTS.map(func(v): return ["storm_mast", v.x - S.O.x, v.y - S.O.y]):
		for r in S.BODY.get(d[0], []):
			for k in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
				check(S.solid(S.O + Vector2(d[1], d[2]) + k), "постройка стоит на земле: %s" % str(d))
	for r in S.PIECES:
		for f in S.FLIGHTS:
			check(not r.has_point(f[1]) and not r.has_point(f[0]), "место полёта не отрывается")
		for i in S.ARENA_MASTS:
			check(not r.has_point(S.MASTS[i]), "мачта не отрывается")


func wind() -> void:
	fresh()
	stand(S.O + Vector2(1200, 330))
	var at: Vector2 = p.pos
	for i in 60:                                              # шагом с края не сойти
		at = world.move(at, Vector2(0, 5))
	check(S.solid(at) and at.y < S.O.y + 440.0, "край держит идущего")
	K.blow(1, Vector2.UP, 60.0)
	check(p.hp == 1000, "внутри острова порыв только двигает")
	stand(S.O + Vector2(1200, 384))
	var safe: Vector2 = p.pos
	K.blow(1, Vector2.DOWN, 170.0)
	check(p.hp == 880 and p.pos == safe, "сдуло: больно, но вытянули: %d" % p.hp)
	K.blow(1, Vector2.DOWN, 170.0)
	check(p.hp == 880, "сразу второй раз не роняет")
	for i in 20:
		ready()
		K.blow(1, Vector2.DOWN, 170.0)
	check(p.hp == 100, "страховка не добивает: %d" % p.hp)
	fresh()
	stand(S.MASTS[3] + Vector2(10, 16))
	K.blow(1, Vector2.DOWN, 400.0)
	check(p.hp == 1000, "у мачты держит")
	K.spent[3] = t + 50000
	K.blow(1, Vector2.DOWN, 400.0)
	check(p.hp < 1000, "сгоревшая мачта не держит")


func stone() -> void:
	fresh()
	var Stones = load("res://scripts/way_stones.gd")
	var Wake = load("res://scripts/stone_wake.gd")
	stand(S.STONE + Vector2(0, 20))
	check("0 из 3" in Wake.touch(h, 1, "sky"), "без осколков спит")
	for i in 3:
		stand(S.CHUNKS[i] + Vector2(0, 14))
		K.handle(1, "chunk", i)
	stand(S.STONE + Vector2(0, 20))
	Wake.touch(h, 1, "sky")
	check(Stones.awake(p, "sky"), "собран и проснулся")


func story() -> void:
	fresh()
	stand(S.FLIGHTS[0][0])
	K.handle(1, "fly", 0)
	check(S.isle(p.pos) == "mill", "без парусины не летит")
	K.handle(1, "sail", -1)
	check(K.MILL not in p.firsts, "натягивать нечего")
	stand(S.CLOTH + Vector2(8, 10))
	var coins: int = p.coins
	K.handle(1, "cloth", -1)
	K.handle(1, "cloth", -1)
	check(K.CLOTH in p.firsts and p.coins == coins + 170, "парусина одна")
	stand(S.FLIGHTS[0][0])
	K.handle(1, "sail", -1)
	K.handle(1, "fly", 0)
	check(S.isle(p.pos) == "yard" and p.invuln_until > Time.get_ticks_msec(), "долетел до двора, в полёте не ранить")
	ready()
	stand(S.FLIGHTS[1][0])
	K.handle(1, "fly", 1)
	check(S.isle(p.pos) == "yard", "без ветров к вышке не летит")
	var order: Array = S.winds(K.world_seed())
	check(order.size() == 3 and 0 in order and 1 in order and 2 in order, "у каждого флюгера свой ветер")
	stand(S.VALVES + Vector2(0, 14))
	K.handle(1, "valve", order[0])
	K.handle(1, "valve", order[2])
	check(K.turned.is_empty() and p.hp == 880 and S.isle(p.pos) == "yard", "не тот порядок: сдуло и вытянуло")
	ready()
	stand(S.VALVES + Vector2(0, 14))
	for i in order:
		K.handle(1, "valve", i)
	check(K.WINDS in p.firsts, "три ветра открыты")
	stand(S.FLIGHTS[1][0])
	K.handle(1, "fly", 1)
	check(S.isle(p.pos) == "nest", "долетел до вышки")
	ready()
	stand(S.FLIGHTS[2][0])
	K.handle(1, "fly", 2)
	check(S.isle(p.pos) == "nest", "сквозь бурю не пускает")
	p.firsts.append(K.STORM)
	K.handle(1, "fly", 2)
	K._master(1)
	check(S.isle(p.pos) == "tower" and K.MASTER in p.firsts and "story:third_master" in p.firsts, "третий мастер найден")
	coins = p.coins
	K._master(1)
	check(p.coins == coins, "вторая награда не положена")
	for i in [5, 3, 4]:
		ready()
		stand(S.FLIGHTS[i][0])
		K.handle(1, "fly", i)
		check(S.isle(p.pos) == S.isle(S.FLIGHTS[i][1]), "канат вниз возит всегда: %d" % i)
	ready()
	stand(S.NEST + Vector2(0, 12))
	coins = p.coins
	K.handle(1, "griffnest", -1)
	K.handle(1, "griffnest", -1)
	check(p.coins == coins + 220, "гнездо обыскивают один раз")


func fight() -> void:
	fresh()
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at(M.BOSS, S.BOSS, 24)]
	for key in M.MOVES:
		var who: String = M.MOVES[key].who
		var at: Vector2 = S.BOSS if who == M.BOSS else S.O + Vector2(1960, 580)
		var foe: Dictionary = e if who == M.BOSS else h.enemies[h.host_enemies.spawn_at(who, at, 22)]
		ready()
		stand(at + Vector2(-50, 40))
		check(M.can(h.moves, key, foe), "атака возможна: " + key)
		var zones: int = h.moves.zones.size()
		h.moves.start(key, foe, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
		check(foe.has("move") and foe.move.id == key, "атака началась: " + key)
		check(h.moves.zones.size() > zones or key in ["storm_gust", "storm_chain", "storm_tear", "storm_nest"], "атака видна заранее: " + key)
		foe.move.until = 0
		h.moves.tick(foe)
		h.moves.drop_zones(foe.id)
		foe.erase("move")
		foe.erase("guard")
		foe.erase("dash")
		if who == M.BOSS:
			e.pos = S.BOSS


## Правила боя: оторванный край роняет, мачту разряжают, двоих бьёт сильнее, под птицей тихо.
func rules() -> void:
	fresh()
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at(M.BOSS, S.BOSS, 24)]
	stand(S.O + Vector2(1200, 330))
	step()
	K.tear(1, 1000, 5000)
	p.pos = S.PIECES[1].get_center()
	step(500)
	check(p.hp == 1000 and not world.blocked(p.pos, 5.0), "трещина ещё только предупреждает")
	step(600)
	check(p.hp == 880 and not S.PIECES[1].has_point(p.pos), "кусок улетел вместе с землёй под ногами")
	check(world.blocked(S.PIECES[1].get_center(), 5.0), "на его месте пусто")
	step(6000)
	check(not world.blocked(S.PIECES[1].get_center(), 5.0), "кусок вернулся")
	ready()
	K.charge(2, 3000, e, 50)
	check(K.mast_at(S.MASTS[2]) == -1, "заряженная мачта не держит")
	stand(S.MASTS[2] + Vector2(0, 14))
	K.handle(1, "mast", 1)
	check(K.charged == 2, "чужую мачту не разрядить")
	K.handle(1, "mast", 2)
	check(K.charged == -1 and int(e.stun_until) > Time.get_ticks_msec(), "разрядил, птица оглушена")
	e.erase("stun_until")
	K.charge(2, 1000, e, 50)
	step(1100)
	check(K.spent.has(2) and not h.moves.zones.is_empty(), "не успел: взрыв и мачта сгорела")
	h.moves.zones.clear()
	h.moves.start("storm_eye", e, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
	var z: Dictionary = h.moves.zones.values()[0]
	var Shape = load("res://scripts/zone_shape.gd")
	check(not Shape.hits(z, e.pos + Vector2(20, 10)) and Shape.hits(z, e.pos + Vector2(120, 0)), "тихо только под птицей")
	h.moves.drop_zones(e.id)
	e.erase("move")
	K.spent.clear()
	var hit := func(at: Vector2) -> int:
		ready()
		p.hp = 1000
		p.pos = at
		M._chain(h.moves, e, {"marked": [1], "dmg": 100})
		return 1000 - int(p.hp)
	check(hit.call(S.MASTS[1] + Vector2(0, 14)) == 0 and hit.call(S.BOSS + Vector2(0, 60)) > 0, "мачта уводит одинокую молнию в землю")
	check(M.sees({"kind": M.BOSS, "pos": S.BOSS}, S.BOSS + Vector2(60, 0)) and not M.sees({"kind": M.BOSS, "pos": S.BOSS}, S.FLIGHTS[0][1]), "босс ждёт на вышке")
	check(not M.sees({"kind": "stone_bird", "pos": S.CHUNKS[1]}, S.VANES[0][1]) and M.sees({"kind": "griffin", "pos": S.CHUNKS[1]}, S.VANES[0][1]), "камень стережёт свой остров, грифон летает")
	check(S.in_ring(S.BOSS + Vector2(900, 0)).x < S.BOSS.x + 280.0, "с вышки не улетает")
	h._kill(e.id, 1)
	check(K.STORM in p.firsts and "story:storm" in p.firsts and K.torn == -1, "победа открывает небо")


func feather() -> void:
	fresh()
	var Relic = load("res://scripts/relic_skills.gd")
	var Worn = load("res://scripts/relic_worn.gd")
	p.equip = {"neck": {"base": "storm_feather", "rarity": 4, "lvl": 23}}
	p.pos = S.O + Vector2(1960, 580)
	var foes: Array = range(4).map(func(i): return h.enemies[h.host_enemies.spawn_at("stone_bird", p.pos + Vector2(24 * i, 0), 22)])
	var now := Time.get_ticks_msec() + 100000
	Relic.contact(h, 1, foes[0].id, 5, false, now)
	check(foes.all(func(e): return e.hp == e.max_hp), "без рывка тихо")
	Worn.dash(h, 1, p.pos, now)
	Relic.contact(h, 1, foes[0].id, 5, false, now + 100)
	check(foes.filter(func(e): return e.hp < e.max_hp).size() == 3, "после рывка молния бьёт троих")
	var before: int = foes[0].hp
	Worn.dash(h, 1, p.pos, now + 200)
	Relic.contact(h, 1, foes[0].id, 5, false, now + 300)
	check(foes[0].hp == before, "чаще раза в четыре секунды не бьёт")
	p.equip = {}


func looks() -> void:
	fresh()
	await create_timer(0.5).timeout                         # долетели прежние толчки и прыжки
	game.land_view.hop = {}
	p.pos = S.O + Vector2(1200, 330)
	game.my_pos = p.pos
	game.me.firsts = p.firsts.duplicate()
	await create_timer(0.3).timeout
	var v = game.land_view.riddles.sky
	check(v.under.visible and v.air.visible and not v.master.visible, "пустота и небо нарисованы, мастера ещё нет")
	check(v.spot_visible("riddle:cloth") and not v.spot_visible("riddle:fly:0") and v.spot_visible("riddle:fly:4") and not v.spot_visible("riddle:mast:1"), "кнопки по делу")
	v.c_vane([1, 2])
	check(v.label("riddle:vane:1", "?") == "Рыба: ветер 3", "осмотренный флюгер помнится")
	v.wind = {"dir": Vector2.RIGHT, "warn": 0.0, "blow": 3.0, "force": 46.0}
	var from: Vector2 = game.my_pos
	await create_timer(0.3).timeout
	check(game.my_pos.x > from.x + 4.0, "порыв сносит: %s %s %s %s" % [from - S.O, game.my_pos - S.O, v.wind, game.me.hp])
	game.my_pos = S.MASTS[1] + Vector2(0, 14)
	from = game.my_pos
	await create_timer(0.2).timeout
	check(game.my_pos == from, "у мачты не сносит")
	v.wind.blow = 0.0
	v.c_fly([1, from, S.FLIGHTS[2][1], 0.3, 2])
	check(game.land_view.flying(), "герой летит")
	await create_timer(0.5).timeout
	check(not game.land_view.flying() and game.my_pos == S.FLIGHTS[2][1], "и садится")
	p.firsts += [K.MASTER]
	game.me.firsts = p.firsts
	v.c_gust([Vector2.UP, 0.2])
	v.c_chain([[1], 0.2])
	v.c_fall([1, from + Vector2(0, 60), from])
	v.c_state({"torn": 0, "tear": 100, "stay": 5000, "charged": 1, "left": 3000, "spent": [2], "turned": []})
	await create_timer(0.3).timeout
	check(v.master.visible and world.shut.sky_torn.has_area() and v.spot_visible("riddle:mast:1"), "мастер дома, кусок оторван, мачта трещит")
	for kind in ["griffin", "stone_bird", "boss_stormbird"]:
		var e: Dictionary = h.enemies[h.host_enemies.spawn_at(kind, p.pos + Vector2(60, 0), 22)]
		await create_timer(0.1).timeout
		check(game.enemy_views.has(e.id) and game.enemy_views[e.id].sheet_rows == (8 if kind == "boss_stormbird" else 6), "лист кадров: " + kind)
