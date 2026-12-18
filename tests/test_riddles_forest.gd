extends SceneTree
## Загадки Волчьего леса: паучьи нити и следы без зверя. Всё стоит на открытом месте, ответ один на мир,
## ошибка выпускает пауков, награда один раз, белый волк ночью и не чаще раза в пять минут.
## Три жаровни перевала: порядок по ветру, тридцать секунд, сундук поста открыт недолго, награда один раз.
## Эхо пещеры: мелодия в каждом мире своя, повторять с конца, ошибка поднимает до трёх мертвецов, награда один раз.
## Имена на камнях Круга: от старшего мастера к младшему, ошибка гасит знаки, Голем трескается до своей смерти.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var R


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Лес"
	R = load("res://scripts/riddles.gd")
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
	p.firsts = []
	p.erase("torn")
	p.max_hp = 100000
	p.hp = 100000
	clear()
	places()
	threads(game)
	tracks()
	hollow()
	braziers(game)
	await echo(game)
	names(game)
	print("OK forest riddles: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func clear() -> void:
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


func places() -> void:
	for at in R.COCOONS + [R.HOLLOW + Vector2(0, 18), R.WEB + Vector2(0, 16)]:
		check(world.region_at(at) == "forest" and not world.blocked(at + Vector2(0, 10), 6.0), "место загадки в лесу и не занято: " + str(at))
	var spots: Array = load("res://scripts/terrain_view.gd").spots()
	check(spots.filter(func(s): return s.action == "riddle").size() == 19, "коконы, дупло, жаровни, сундук поста, трубы, надпись и столбы Круга можно потрогать")
	for at in R.PILLARS + [R.BOARD]:
		check(world.region_at(at) == "arena" and not world.blocked(at + Vector2(0, 14), 6.0), "к столбу и доске Круга можно подойти: " + str(at))
	var f: Dictionary = R.founders(4242)
	var sorted_marks: Array = f.marks.duplicate()
	sorted_marks.sort()
	var years := {}
	for y in f.years:
		years[y] = true
	check(sorted_marks == range(6) and years.size() == 6, "шесть разных знаков и шесть разных годов")
	var orders := {}
	for s in 30:
		orders[str(R.founder_order(s * 977))] = true
	check(orders.size() > 10, "в разных мирах разный порядок мастеров")
	for at in R.PIPES + [R.WORDS]:
		check(world.region_at(at) == "cave" and not world.blocked(at + Vector2(0, 12), 6.0), "труба или надпись в пещере и подойти можно: " + str(at))
	var tunes := {}
	for s in 40:
		var m: Array = R.melody(s * 977)
		var back := m.duplicate()
		back.reverse()
		check(m.size() == 4 and back != m, "мелодия из четырёх нот, с конца звучит иначе")
		tunes[str(m)] = true
	check(tunes.size() > 10, "в разных мирах разные мелодии (%d)" % tunes.size())
	for at in R.BRAZIERS + [R.POST]:
		check(world.region_at(at) == "highlands" and not world.blocked(at + Vector2(0, 12), 6.0), "жаровня или пост на перевале и подойти можно: " + str(at))
	var winds := {}
	for s in 40:
		winds[R.wind(s * 977)] = true
	check(winds.size() == 2, "в разных мирах ветер дует в разные стороны")
	var seeds := {}
	for s in 40:
		seeds[R.still(s * 977)] = true
	check(seeds.size() == 3, "в разных мирах добыча в разных коконах")


func threads(game) -> void:
	var right: int = R.still(h.land.riddles.world_seed())
	var wrong: int = (right + 1) % 3
	p.pos = R.COCOONS[wrong] + Vector2(0, 200)
	h.land.handle(1, "riddle:cocoon:%d" % wrong)
	check(not p.has("torn") or p.torn.is_empty(), "издалека кокон не вскрыть")
	for junk in ["riddle:cocoon:7", "riddle:cocoon:-1", "riddle:cocoon:x", "riddle:", "riddle:what:1"]:
		h.land.handle(1, junk)
	p.pos = R.COCOONS[wrong] + Vector2(0, 14)
	var before: int = h.enemies.size()
	h.land.handle(1, "riddle:cocoon:%d" % wrong)
	check(h.enemies.size() == before + 2 and h.enemies.values().all(func(e): return e.kind == "spider"), "не тот кокон: вылезли два паука")
	check("secret:threads" not in p.firsts, "за ошибку награды нет")
	h.land.handle(1, "riddle:cocoon:%d" % wrong)
	check(h.enemies.size() == before + 2, "вскрытый кокон второй раз пауков не даёт")
	check(game.land_view.riddles.state.get("torn", []) == [wrong], "игрок видит вскрытый кокон")
	clear()
	var coins := int(p.coins)
	var xp := int(p.xp) + int(p.level) * 100000
	p.pos = R.COCOONS[right] + Vector2(0, 14)
	h.land.handle(1, "riddle:cocoon:%d" % right)
	check("secret:threads" in p.firsts and int(p.coins) > coins and int(p.xp) + int(p.level) * 100000 > xp, "кокон с неподвижной нитью: монеты и опыт")
	check(h.enemies.is_empty(), "в верном коконе пауков нет")
	coins = int(p.coins)
	var third: int = (right + 2) % 3
	p.pos = R.COCOONS[third] + Vector2(0, 14)
	h.land.handle(1, "riddle:cocoon:%d" % third)
	check(int(p.coins) == coins and h.enemies.is_empty(), "после разгадки коконы пусты")


func tracks() -> void:
	var track: PackedVector2Array = R.track(world)
	check(track.size() > 40, "след длинный (%d отпечатков)" % track.size())
	check(track[0].distance_to(R.TRACK_FROM) < 30.0 and track[-1].distance_to(R.HOLLOW) < 60.0, "след идёт от дороги к дуплу")
	var gap := 0.0
	for i in track.size() - 1:
		gap = maxf(gap, track[i].distance_to(track[i + 1]))
	check(gap > 120.0, "посреди пути след пропадает (%d px)" % gap)
	check(track.size() == R.track(world).size(), "у всех один и тот же след")


func hollow() -> void:
	p.pos = R.HOLLOW + Vector2(0, 20)
	world.night = 0.0
	var coins := int(p.coins)
	h.land.handle(1, "riddle:hollow")
	check("secret:hollow" in p.firsts and int(p.coins) > coins, "днём в дупле заначка")
	coins = int(p.coins)
	h.land.handle(1, "riddle:hollow")
	check(int(p.coins) == coins, "заначка одна")
	check(h.enemies.is_empty(), "днём белого волка нет")
	world.night = 1.0
	h.land.handle(1, "riddle:hollow")
	var wolves: Array = h.enemies.values().filter(func(e): return e.get("leader", "") == "Белый волк")
	check(wolves.size() == 1 and wolves[0].elite, "ночью у дупла белый волк")
	check(world.region_at(wolves[0].pos) == "forest" and not world.blocked(wolves[0].pos, 6.0), "волк стоит на открытом месте")
	h.land.handle(1, "riddle:hollow")
	check(h.enemies.size() == 1, "второй белый волк не приходит, пока жив первый")
	clear()
	h.land.handle(1, "riddle:hollow")
	check(h.enemies.is_empty(), "следующий белый волк не сразу")
	h.land.riddles.wolf_at -= h.land.riddles.WOLF_AGAIN
	h.land.handle(1, "riddle:hollow")
	check(h.enemies.size() == 1, "через пять минут волк приходит снова")
	clear()
	world.night = 0.0


func braziers(game) -> void:
	var rh = h.land.riddles
	var order: Array = R.order(rh.world_seed())
	var light := func(i: int):
		p.pos = R.BRAZIERS[i] + Vector2(0, 14)
		h.land.handle(1, "riddle:brazier:%d" % i)
	p.pos = R.POST + Vector2(0, 14)
	var coins := int(p.coins)
	h.land.handle(1, "riddle:post")
	check(int(p.coins) == coins, "пока жаровни не горят, сундук заперт")
	p.pos = R.BRAZIERS[order[0]] + Vector2(0, 300)
	h.land.handle(1, "riddle:brazier:%d" % order[0])
	check(not rh.lit.has(true), "издалека жаровню не зажечь")
	for junk in ["riddle:brazier:5", "riddle:brazier:-1", "riddle:brazier:x"]:
		h.land.handle(1, junk)
	light.call(order[2])
	check(not rh.lit.has(true), "против ветра огонь сразу гаснет")
	light.call(order[0])
	light.call(order[2])
	check(not rh.lit.has(true), "пропустил среднюю: ветер задул и первую")
	light.call(order[0])
	light.call(order[1])
	check(rh.lit.count(true) == 2 and rh.open_until == 0, "две по ветру горят, пост ещё закрыт")
	check(game.land_view.riddles.fire.get("lit", []).count(true) == 2, "игрок видит, какие жаровни горят")
	rh.fire_from -= R.FIRE
	rh.tick(Time.get_ticks_msec())
	check(not rh.lit.has(true), "через тридцать секунд огонь прогорает")
	for i in order:
		light.call(i)
	check(rh.lit.count(true) == 3 and rh.open_until > Time.get_ticks_msec(), "все три по ветру: пост открыт")
	rh.tick(Time.get_ticks_msec() + R.FIRE + 1000)
	check(rh.lit.count(true) == 3, "открытый пост не гаснет через тридцать секунд")
	p.pos = R.POST + Vector2(0, 14)
	h.land.handle(1, "riddle:post")
	check("secret:braziers" in p.firsts and int(p.coins) > coins and int(p.materials.get("silver", 0)) > 0, "в сундуке поста монеты и серебро")
	coins = int(p.coins)
	h.land.handle(1, "riddle:post")
	check(int(p.coins) == coins, "награда поста одна")
	rh.tick(rh.open_until)
	check(not rh.lit.has(true) and rh.open_until == 0, "пост закрывается, огонь гаснет")
	check(game.land_view.riddles.fire.get("lit", [true]).count(true) == 0, "игрок видит, что огонь погас")


func echo(game) -> void:
	clear()
	var rh = h.land.riddles
	var want: Array = R.melody(rh.world_seed())
	var back := want.duplicate()
	back.reverse()
	var hit := func(i: int):
		p.pos = R.PIPES[i] + Vector2(0, 14)
		h.land.handle(1, "riddle:pipe:%d" % i)
	p.pos = R.WORDS + Vector2(0, 14)
	h.land.handle(1, "riddle:listen")
	await create_timer(R.NOTE * 3 + 0.1).timeout
	check(game.land_view.riddles.glow.max() > 0.0, "пещера сыграла мелодию: знаки над трубами вспыхнули")
	for junk in ["riddle:pipe:9", "riddle:pipe:-1", "riddle:pipe:x"]:
		h.land.handle(1, junk)
	for i in want:                                   # по порядку, а не с конца
		hit.call(i)
	check(h.enemies.size() >= 1 and h.enemies.values().all(func(e): return e.kind == "undead"), "сыграл не с конца: поднялся мертвец")
	check("secret:echo" not in p.firsts, "за ошибку награды нет")
	for k in 4:
		rh.echo_step = 0
		hit.call((back[0] + 1) % 4)
	check(rh.echo_step == 0 and h.enemies.size() == 3, "каждая ошибка поднимает мертвеца, но живых не больше трёх")
	clear()
	var coins := int(p.coins)
	for i in back:
		hit.call(i)
	check("secret:echo" in p.firsts and int(p.coins) > coins and int(p.materials.get("gem", 0)) > 0, "мелодия с конца: самоцвет и монеты")
	check(h.enemies.is_empty(), "верная мелодия мертвецов не поднимает")
	coins = int(p.coins)
	for i in back:
		hit.call(i)
	check(int(p.coins) == coins, "награда эха одна")
	p.pos = R.PIPES[0] + Vector2(0, 300)
	h.land.handle(1, "riddle:pipe:%d" % back[0])
	check(rh.echo_step == 0, "издалека в трубу не ударить")
	clear()


func names(game) -> void:
	clear()
	var rh = h.land.riddles
	var order: Array = R.founder_order(rh.world_seed())
	var f: Dictionary = R.founders(rh.world_seed())
	for k in order.size() - 1:
		check(int(f.years[f.marks[order[k]]]) < int(f.years[f.marks[order[k + 1]]]), "порядок от старшего к младшему")
	var touch := func(i: int):
		p.pos = R.PILLARS[i] + Vector2(0, 16)
		h.land.handle(1, "riddle:pillar:%d" % i)
	var golem: int = h.host_enemies.spawn_at("golem", R.RING)
	touch.call(order[0])
	touch.call(order[1])
	check(rh.names_step == 2, "два верных столба загорелись")
	check(game.land_view.riddles.names.get("step", 0) == 2, "игрок видит, сколько знаков горит")
	touch.call(order[3])
	check(rh.names_step == 0 and rh.names_wait > Time.get_ticks_msec(), "ошибка гасит знаки, камни остывают")
	touch.call(order[0])
	check(rh.names_step == 0, "пока камни остывают, касание не считается")
	rh.names_wait = 0
	for junk in ["riddle:pillar:9", "riddle:pillar:-1", "riddle:pillar:x"]:
		h.land.handle(1, junk)
	for i in order:
		touch.call(i)
	check(rh.cracked and float(h.enemies[golem].get("cracked", 1.0)) > 1.0, "все шесть знаков: броня Голема треснула")
	check("secret:names" in p.firsts, "за разгадку опыт")
	var hp := int(h.enemies[golem].hp)
	var plain: int = h.host_enemies.spawn_at("golem", R.RING + Vector2(60, 0))
	rh.tick(Time.get_ticks_msec())
	check(float(h.enemies[plain].get("cracked", 1.0)) > 1.0, "и новый Голем, пока этот жив, тоже треснувший")
	h.host_enemies.despawn(plain)
	touch.call(order[0])
	check(rh.names_step == 0, "пока трещина есть, столбы не трогаются заново")
	check(int(h.enemies[golem].hp) == hp, "загадка не бьёт Голема")
	rh.cracked = false
	clear()
