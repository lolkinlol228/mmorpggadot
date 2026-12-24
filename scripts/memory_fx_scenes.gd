extends RefCounted
## Двадцать одна сцена из story.gd («feat:relic:...»), по функции на вещь. m - узел memory_fx.gd, a - секунды действия (0..4.7).
## Всё описано от времени, поэтому сцену можно показать с любого места.

const Pose := preload("res://scripts/native_pose.gd")
const CharBaker := preload("res://scripts/char_baker.gd")
const DOOR := preload("res://assets/custom/props/eve_door.png")


static func _i(a: float, fps: float, n: int) -> int:
	return posmod(int(a * fps), n)


static func _go(a: float, from: float, to: float, x0: float, x1: float) -> float:
	return lerpf(x0, x1, clampf((a - from) / (to - from), 0.0, 1.0))


## Проявился после from, рассыпался после to.
static func _on(a: float, from: float, to := 99.0, soft := 0.35) -> float:
	return minf(clampf((a - from) / soft, 0.0, 1.0), clampf((to - a) / soft, 0.0, 1.0))


## Какой шаг рассказа идёт: list - начала шагов.
static func _at(a: float, list: Array) -> int:
	var n := 0
	for i in list.size():
		if a >= list[i]:
			n = i
	return n


# ---------- звери
static func acid_blade(m, a: float) -> void:
	var out := a > 2.5                                        # пруд поднялся и уполз искать хозяина ножа
	m.thing("pond", _i(a, 2.0, 2) if not out else 4 + _i(a, 2.0, 2), -26, 0)
	var x := _go(a, 0.0, 2.4, 10, 62)
	if a < 2.5:
		m.folk("boy", _i(a, 9.0, 8), x, 4, false, 0, _on(a, -1, 2.45, 0.5))
	for i in 9:                                               # босые мокрые следы
		if 8 + i * 6 < x:
			m.print_at(6 + i * 6, 4 + (i % 2) * 3, "mid")
	m.sound("up", a, 2.6, "splash", 0.7)
	m.puff("up", a, 2.7, -26, -8, 9)
	if a > 2.55:
		var sx := _go(a, 3.1, 4.7, -22, 26)
		var c := _i(a, 7.0, 8)
		m.beast("slime", c, 0, sx, 5, true, 0, _on(a, 2.5, 99, 0.3))
		m.thing("spark:knife", 2, sx, 6, false, 7 + (1 if c in [2, 3, 4] else 0), _on(a, 2.6, 99, 0.2))


static func moon_bow(m, a: float) -> void:
	var up := a > 1.7
	m.beast("wolf", 5 if a < 1.5 else 3, 2 if a < 1.7 else 1, 6, -2, false)
	m.thing("pups", 0 if a < 2.7 else (1 if a < 3.5 else 2), 10, 8)
	m.sound("ring", a, 1.2, "bell", 0.8)
	for i in 3:                                               # звон приходит из-за спины героя
		var u := (a - 1.0 - i * 0.22) / 0.7
		if u > 0.0 and u < 1.0:
			m.thing("bats:%d" % i, 4, lerpf(-58, -18, u), 1, true, 14 + i * 3)
	if up:
		m.print_at(-14, 6)


static func tusk_axe(m, a: float) -> void:
	var step := _at(a, [0.0, 1.9, 2.9, 3.15, 3.3, 3.9])
	var col: int = [_i(a, 11.0, 2), 2 + _i(a, 14.0, 2), 4, 5, 6, 7][step]
	m.folk("lad", col, -26 if step < 3 else -17, 2)
	m.thing("acorns", 0, 44, 6)
	if step < 3:
		m.beast("boar", [2, 2, 3, 2][_i(a, 3.0, 4)], 1, 26, 0, true)     # ест и не смотрит
	else:
		m.beast("boar", 0 if a < 3.75 else 1, 2, 28 if a < 3.75 else 30, 0, true)
	m.sound("hit", a, 3.15, "hit", 0.8)
	m.puff("hit", a, 3.15, 8, -12, 10)
	for i in 10:                                              # изрытая борозда
		m.print_at(-8 + i * 7, 9 + (i % 3))


static func weaver_cloak(m, a: float) -> void:
	var step := _at(a, [0.0, 1.0, 1.25, 1.5, 2.9, 3.5, 4.2])
	m.thing("web", [0, 1, 2, 3, 4, 5, 0][step], 0, 10)
	if a > 0.7 and a < 1.8:                                   # ветер несёт сор
		for i in 5:
			var u := (a - 0.7 - i * 0.09) / 0.7
			if u > 0.0 and u < 1.0:
				m.fleck(lerpf(-50, 48, u), -36 + i * 9 + sin(u * 9.0) * 3)
	m.sound("wind", a, 0.8, "rustle", 0.7)
	var spot := Vector2(-1, 28)                               # сидит в середине, бежит к дыре и ходит по кругу
	if a > 1.8:
		spot = Vector2(_go(a, 1.8, 2.4, -1, 17), _go(a, 1.8, 2.4, 28, 26))
		if a > 2.4 and a < 4.0:
			spot = Vector2(12 + 6 * cos(a * 6.0), 20 + 7 * sin(a * 6.0))
		elif a >= 4.0:
			spot = Vector2(_go(a, 4.0, 4.5, 14, -1), _go(a, 4.0, 4.5, 20, 28))
	m.thing("mite", _i(a, 10.0, 2) if a > 1.8 and a < 4.5 else 0, spot.x, 11, false, spot.y)


static func hive_amulet(m, a: float) -> void:
	m.thing("apple", 0 if a < 0.9 else 1, 18, 0)
	m.sound("hang", a, 0.9, "bell", 1.5)
	if a > 1.2:
		m.thing("swarm", [0, 1, 2, 3 + _i(a, 7.0, 2)][_at(a, [1.2, 1.7, 2.3, 2.9])], 18, 2)
	if a < 1.4:
		m.folk("bee", 0 if a < 0.9 else 1, -8, 1)
	elif a < 2.9:
		m.folk("bee", 2, _go(a, 1.4, 1.8, -8, -16), 1)
	else:
		m.folk("bee", 3 + _i(a, 5.0, 2), -16, 1)
	if a > 2.6:
		m.folk("gran", _i(a, 9.0, 8) if a < 3.7 else 8, _go(a, 2.6, 3.7, -66, -40), 4, false, 0, _on(a, 2.6))


static func winter_plate(m, a: float) -> void:
	var step := _at(a, [0.0, 1.6, 1.9, 2.2, 3.4])
	var pose: Vector2i = [Vector2i(5 + _i(a, 1.5, 2), 2), Vector2i(3, 2), Vector2i(2, 2), Vector2i(_i(a, 9.0, 2), 1), Vector2i(3, 0)][step]
	m.beast("bear", pose.x, pose.y, -10, 0)
	m.thing("cub", _i(a, 1.3, 2), 22, 6)
	for i in 26:                                              # снег на земле
		m.print_at(-48 + (i * 37) % 97, -8 + (i * 11) % 23, "light" if i % 3 else "mid")
	if step == 0:
		for i in 3:
			m.fleck(-34 + i * 2, -9 - i % 2, "light", 2)       # снег на носу у большого
	m.sound("ring", a, 1.5, "bell", 0.7)
	for i in 3:
		m.puff("snow%d" % i, a, 2.3 + i * 0.3, -30, -22, 7)
	for i in 6:                                               # снежинки
		m.fleck(-50 + i * 19 + sin(a * 2.0 + i) * 3, -46 + fposmod(a * 11.0 + i * 17.0, 46.0), "light", 1)


static func silent_dagger(m, a: float) -> void:
	m.thing("bats:roof", 0, 0, -4, false, 26)
	for i in 3:
		var x := -26.0 + i * 26
		var drop: float = 2.55 + [0.12, 0.0, 0.22][i]
		if a < drop:
			var jolt := (a > 1.5 and a < 1.62) or (a > 1.95 and a < 2.07) or a > 2.4
			m.thing("bats:h%d" % i, 3 if jolt else (2 if _i(a + i * 0.35, 1.6, 2) and a < 1.5 else 1), x, -3, false, 34)
			if a < 1.5:
				var u := fposmod(a * 1.6 + i * 0.5, 1.0)
				m.thing("bats:c%d" % i, 4, x + 6 + u * 14, 0, true, 32)
		else:
			var fall: float = (a - drop) / 0.35
			if i == 1 and fall > 1.0:
				m.thing("bats:hide", 5 + _i(a, 2.0, 2), x, 6, false)
			else:
				m.beast("bat:%d" % i, 2 if fall < 0.7 else mini(6, 3 + int((fall - 0.7) * 3)), 2, x, 3 + i * 2, false, maxf(0.0, 38.0 * (1.0 - fall * fall)))
	for i in 3:
		m.sound("ring%d" % i, a, 1.5 + i * 0.45, "bell", 0.9 - i * 0.1)
		m.puff("floor%d" % i, a, 2.95 + i * 0.05, -26 + i * 26, 2, 5, 1)


static func storm_feather(m, a: float) -> void:
	var step := _at(a, [0.0, 0.6, 1.1, 1.5, 2.1, 3.0, 3.9])
	m.folk("fitter", [0, 1, 1, 2, 2, 3, 3][step] if step != 2 else 2, -26 + (2 if step in [1, 2] else 0), 3)
	m.thing("nest", [0, 1, 2, 2, 3, 3, 0][step], 14, 0)
	if step >= 3:
		m.thing("nest:string", 4 if step < 5 else 5, 14, 1, false, 0, _on(a, 1.6))
	m.sound("bite", a, 1.0, "hit", 1.6)
	m.puff("bite", a, 1.05, -8, -22, 5)
	m.puff("knot", a, 3.0, 9, 0, 5)


static func deep_shield(m, a: float) -> void:
	var fall := clampf(a / 0.9, 0.0, 1.0)
	m.thing("shard", 0 if a < 3.9 else 1, 6 + sin(fall * 7.0) * 5 * (1.0 - fall), 0, false, 58 * (1.0 - fall * fall))
	if a < 1.1:                                               # тёплый: пузыри вверх
		for i in 4:
			m.thing("choir:b%d" % i, 3 + i % 2, 2 + i * 4 + sin(a * 8.0 + i) * 2, 1, false, 20 + fposmod(a * 60.0 + i * 13.0, 44.0))
	m.puff("land", a, 0.9, 6, 2, 10, 1)
	m.sound("land", a, 0.9, "bell", 0.6)
	if a > 0.7 and a < 3.85:
		var x := _go(a, 0.7, 1.7, -56, -22)
		var y := 4.0
		if a > 1.7:                                           # обходит спереди на другую сторону
			x = _go(a, 1.7, 2.6, -22, 34)
			y = 12.0 - 6.0 * absf(x) / 34.0
		var touch := a > 2.8 and a < 3.3
		if a >= 3.3:
			x = _go(a, 3.3, 3.8, 34, 12)
		m.thing("crab", 2 if touch else (_i(a, 10.0, 2) if a < 2.6 or a > 3.3 else 0), x - (4 if touch else 0), y, false, 0, _on(a, 0.7, 3.85, 0.25))


static func dawn_scepter(m, a: float) -> void:
	var step := _at(a, [0.0, 2.1, 3.2, 4.0])
	m.thing("kennel", 0, 36, -4)
	var x := [6.0, _go(a, 2.1, 2.4, 6, -6), -4.0, 0.0][step] as float
	var pose: Vector2i = [Vector2i([1, 2, 2, 1][_i(a, 8.0, 4)], 2), Vector2i(_i(a, 12.0, 8), 1), Vector2i(_i(a, 2.0, 2), 0), Vector2i(4, 5)][step]
	m.beast("ember_dog", pose.x, pose.y, x, 4).material.set_shader_parameter("calm", 1.0)
	for i in 11:                                              # цепь: тугая, когда рвётся за людьми, потом провисла
		var u := i / 10.0
		m.fleck(lerpf(x - 8, 30, u), lerpf(-10 if step < 3 else 0, -3, u) + sin(u * PI) * (1.0 if step == 1 else 6.0), "light" if i % 2 else "mid", 2)
	for i in 3:
		m.sound("bark%d" % i, a, 0.1 + i * 0.6, "hit", 1.7)
	if a > 1.0 and a < 2.7:
		m.folk("folkman", _i(a, 13.0, 8), _go(a, 1.0, 2.7, 62, -66), -8, true, 0, _on(a, 1.0, 2.7))
	if a > 1.5 and a < 3.3:
		m.folk("folkwoman", _i(a, 12.0, 8), _go(a, 1.5, 3.3, 62, -66), 11, true, 0, _on(a, 1.5, 3.3))
	for i in 7:                                               # искры зарева
		m.fleck(-58 + i * 6 + sin(a * 3.0 + i) * 3, -10 - fposmod(a * 26.0 + i * 11.0, 40.0), "light" if i % 2 else "mid", 1 + i % 2)


# ---------- люди
static func soul_lantern(m, a: float) -> void:
	var step := _at(a, [0.0, 0.5, 1.0, 1.5, 2.0, 3.0, 4.0])
	m.thing("board", [1, 2, 3, 4, 5, 5, 5][step], 12, -4)
	m.folk("reader", [0, 0, 1, 2, 3, 4, 5][step], -8 if step < 5 else -12, 2)
	m.sound("own", a, 2.0, "shimmer", 1.2)
	m.puff("own", a, 2.05, 16, -20, 8)


static func shadow_fang(m, a: float) -> void:
	var step := _at(a, [0.0, 1.2, 1.6, 3.0, 3.3, 3.7, 4.1])
	m.thing("locket:ash", 4, 24, 4)
	m.thing("locket:sack", 2 if a < 4.05 else 3, -38, 4)
	m.folk("poor", [_i(a, 4.0, 2), 2, 3, 4, 5, 6, 7][step], 0, 1, step >= 5)
	if step == 0:
		m.puff("dig%d" % int(a * 3.0), a, 0.0, 16, -4, 4, 1)
	if step == 2:
		m.thing("locket:big", 1, 2, 3, false, 34, _on(a, 1.6, 3.0, 0.2))
	if step == 5:
		var u := (a - 3.7) / 0.4
		m.thing("locket:fly", 0, lerpf(-8, -38, u), 6, false, lerpf(4, 2, u) + sin(u * PI) * 12)
	m.sound("in", a, 4.05, "hit", 1.5)
	m.puff("in", a, 4.05, -38, -18, 5)


static func mountain_hammer(m, a: float) -> void:
	var step := _at(a, [0.0, 1.1, 1.9, 2.5, 2.9, 3.3])
	var pose: Vector2i = [Vector2i(7, 2), Vector2i(6, 2), Vector2i(5, 2), Vector2i(3, 2), Vector2i(2, 2), Vector2i(0, 0)][step]
	m.beast("golem", pose.x, pose.y, 16, 0)
	for i in 3:
		m.sound("stone%d" % i, a, 1.1 + i * 0.7, "hit", 0.6)
		m.puff("stone%d" % i, a, 1.1 + i * 0.75, 16, -8, 8, 1)
	if a < 1.2:
		m.folk("smith", _i(a, 9.0, 8), _go(a, 0.0, 1.1, -54, -20), 3)
	else:                                                     # старший: искра, хлопок по боку
		m.folk("smith", 11 if a < 2.0 else (8 if a < 2.6 else (11 if a < 3.5 else (9 if a < 3.8 else (10 if a < 4.15 else 11)))), -20, 3)
	if a > 0.4 and a < 2.2:
		m.folk("smith:two", _i(a, 9.0, 8), _go(a, 0.4, 1.9, 66, 46), 5, true, 0, _on(a, 0.4, 2.15))
	if a > 2.0 and a < 3.3:
		m.thing("spark", _i(a, 9.0, 2), _go(a, 2.4, 2.65, -6, 14), 6, false, _go(a, 2.4, 2.65, 12, 18))
	m.sound("spark", a, 2.6, "shimmer", 0.8)
	m.puff("slap", a, 3.8, -8, -14, 5, 1)
	m.sound("slap", a, 3.8, "hit", 1.3)


static func bell_hammer(m, a: float) -> void:
	var step := _at(a, [0.0, 1.3, 2.4, 2.75, 3.1, 3.5, 4.0])
	m.thing("bell:wall", 0 if a < 3.6 else 1, 24, -3)
	m.folk("ringer", [_i(a, 5.0, 2), 2, 3, 3, 4, 4, 5][step], _go(a, 3.1, 3.5, -22, 14) if step >= 4 else -22.0, 1, step == 3)
	if step in [1, 2, 3, 4]:                                  # крупно: трещина, потом целый бок
		m.thing("bell:big", 2 if step < 4 else 3, -14, 3, false, 30, _on(a, 1.3, 3.5, 0.2))
	m.sound("rub", a, 0.1, "rustle", 1.3)
	m.sound("hang", a, 3.6, "bell", 1.5)
	m.puff("hang", a, 3.6, 24, -24, 5)


static func backwater_charm(m, a: float) -> void:
	var step := _at(a, [0.0, 0.8, 1.2, 1.9, 2.3, 3.0])
	m.thing("pond", 4 + _i(a, 3.0, 2), 26, 2)
	m.folk("mum", 0 if step == 0 else (1 if step == 1 else (3 if step < 5 else 2)), -34, 1)
	match step:
		0, 1:
			m.folk("imp", step, -17, 2, true)
		2:
			m.folk("imp", 2 + _i(a, 10.0, 4), _go(a, 1.2, 1.9, -17, 4), 2)
		3:
			var u := (a - 1.9) / 0.4
			m.folk("imp", 6, lerpf(4, 26, u), 3, false, sin(u * PI) * 14, 1.0 if u < 0.8 else 0.4)
		5:                                                    # выскочил с раком на пальце и орёт
			var u := a - 3.0
			m.folk("imp", 7 + _i(a, 8.0, 2), _go(a, 3.0, 3.4, 26, 4), 6, false, 18 * sin(minf(u / 0.4, 1.0) * PI) if u < 0.4 else 3.0 * absf(sin(u * 9.0)))
			for i in 2:
				m.thing("bats:y%d" % i, 4, (16 if i else -8) + 4, 7, i == 1, 22 + _i(a, 8.0, 2) * 2)
	m.sound("in", a, 2.25, "splash", 1.0)
	m.puff("in", a, 2.25, 26, -4, 12)
	m.sound("out", a, 3.0, "splash", 1.3)
	m.puff("out", a, 3.0, 26, -4, 12)


static func master_apron(m, a: float) -> void:
	var step := _at(a, [0.0, 2.1, 2.7, 3.3])
	m.folk("papa", [0, 1, 2, 3][step], 26 if step in [0, 3] else 22, 1, true)
	if step == 0:
		m.folk("girl", _i(a, 8.0, 8), _go(a, 0.0, 2.0, -50, 4), 3)
		if _i(a, 2.0, 2):
			m.fleck(_go(a, 0.0, 2.0, -50, 4) + 15, -8)
	else:
		m.thing("spark:ladle", 3, -20, 6)
		var hop := a > 3.3
		m.folk("girl", 8 if not hop else (9 if _i(a, 3.0, 2) == 0 else 10), 4 + (sin(a * 9.0) * 1.4 if hop else 0.0), 3)
	m.sound("gift", a, 2.7, "rustle", 1.2)
	for i in 3:
		m.puff("joy%d" % i, a, 3.3 + i * 0.45, 4, -24, 5)


static func choir_fork(m, a: float) -> void:
	var step := _at(a, [0.0, 0.9, 2.2, 2.9, 3.9])            # поют, смеются, регент стучит, сначала, опять смешно
	var laugh := step in [1, 4]
	for i in 2:
		m.folk("singer:%d" % i, 1 + _i(a + i * 0.1, 9.0, 2) if laugh else (3 if step == 2 else 0), -32 + i * 24, -4)
	m.thing("choir:pew", 2, -20, 2)
	var tap := step == 2 and _i(a, 6.0, 2) == 0
	m.folk("regent", (0 if tap else 1) if step == 2 else (2 if _i(a, 2.0, 2) else 0) if not laugh else 1, 44, 1, true)
	m.thing("choir", 1 if tap else 0, 25, 3)
	for i in 3:
		m.sound("tap%d" % i, a, 2.2 + i * 0.25, "hit", 1.8)
	for i in 6:                                               # поют под водой: изо рта пузыри
		var u := fposmod(a * 0.7 + i * 0.37, 1.0)
		if not (step == 2 and u < 0.5):
			m.thing("choir:b%d" % i, 3 + i % 2, -36 + (i % 2) * 24 + sin(u * 9.0 + i) * 3, 5, false, 30 + u * 34)


static func mirror_visor(m, a: float) -> void:
	var step := _at(a, [0.0, 1.0, 1.5, 2.0, 2.5, 3.6])
	m.thing("mirror", 0, 24, -3)
	m.folk("twin", [0, 1, 2, 3, 0 if a < 3.3 else 4, 5][step], 24, -2, true, 1)
	m.thing("mirror:rim", 1, 24, -1)
	if a < 4.0:
		m.folk("glass", _i(a, 5.0, 2) if step == 0 else ([0, 2, 3, 4][step] if step < 4 else 5 + _i(a, 9.0, 8)), _go(a, 2.5, 4.0, -14, -64), 2, step >= 4, 0, _on(a, -1, 4.0, 0.4))
	m.sound("wipe", a, 0.1, "rustle", 1.4)
	m.sound("tongue", a, 3.6, "shimmer", 1.4)
	m.puff("tongue", a, 3.6, 24, -26, 6)


static func ataman_cloak(m, a: float) -> void:
	var step := _at(a, [0.0, 1.0, 1.2, 1.5, 2.1, 3.0, 3.7])
	m.folk("coach", [0, 1, 1, 2, 3, 4, 5][step], 0, -5, false, _i(a, 12.0, 2) if step == 0 else 0)
	m.thing("table", [0, 1, 2, 3, 3, 4, 4][step], 0, 4)
	m.sound("roll", a, 1.0, "hit", 1.9)
	m.puff("six", a, 1.55, 0, -14, 6)
	m.sound("six", a, 2.1, "coins", 1.0)
	if step == 6:
		m.puff("coin", a, 3.8, -2, -24, 6)


static func bog_boots(m, a: float) -> void:
	var step := _at(a, [0.0, 0.6, 1.5, 1.9, 2.5])
	m.thing("fire", _i(a, 9.0, 6), 6, 0)
	if step < 4:
		m.folk("watch", [0, 1, 2, 3][step], -22, 2)
	else:                                                     # на минутку, босиком
		var x := _go(a, 2.5, 4.6, -22, 58)
		m.folk("watch", 4 + _i(a, 8.0, 8), x, -9, false, 0, _on(a, -1, 4.6, 0.6))
		for i in 12:
			if -20 + i * 6 < x:
				m.print_at(-22 + i * 6, -8 + (i % 2) * 2, "mid")
	if step == 1:
		m.thing("boots:mud", 2 + _i(a, 9.0, 2), -10, 4, false, 2)
	if step >= 3:
		m.thing("boots", 1 if _i(a, 2.0, 2) and step == 4 else 0, -12, 8)
	if a > 1.7:                                               # огонёк в темноте зовёт
		m.thing("boots:wisp", 4 + _i(a, 6.0, 2), 62 + sin(a * 2.0) * 3, -14, false, 10 + sin(a * 3.0) * 2, 1.0 if _i(a, 3.0, 5) else 0.5)
	m.sound("call", a, 1.8, "shimmer", 1.5)


## Герой видит себя: один остался лежать, другой встал и ушёл не оглянувшись.
static func spare_minute(m, a: float) -> void:
	var tex: Texture2D = m.done.get("hero")
	if tex == null:
		var v = m.game.player_views.get(m.game.my_id)
		tex = v.sheet if v != null and is_instance_valid(v) and v.sheet != null else CharBaker.bake({}, {})
		m.done.hero = tex
	var c := float(Pose.cell_size(tex))
	var foot := Vector2(c * 0.5, c * 0.5 + 14.0)
	m.fig("door", DOOR, Rect2(0, 0, 54, 70), Vector2(27, 68), Vector2(-34, -6))
	var look := a > 2.3                                       # приподнялся на локте и смотрит вслед
	m.thing("spark:lie", 5 if look else 4, -4, 8)
	var top := float(tex.get_meta("kin").lower) if tex.has_meta("kin") else 6.0
	var neck := foot.y - 46.0 + 24.0 + top                    # выше этой строки только голова
	var head: Sprite2D = m.fig("me:head", tex, Rect2(0, 2.0 * c, c, neck), Vector2(foot.x, neck), Vector2(-9, 9), false, 12.0)
	head.rotation = 0.0
	if not look:                                              # лежит на спине лицом вверх
		head.rotation = -PI * 0.5 * m.side
		head.offset = Vector2(-c * 0.5, -neck)
		head.position = Vector2(roundf(-14.0 * m.side), 9)
		head.offset += Vector2(6.0 * m.side, 0)
	if a > 0.8:
		var walk := a > 1.5
		var x := _go(a, 1.5, 4.7, 0, 62)
		m.fig("me:go", tex, Rect2((2 + _i(a, 9.0, 8) if walk else 38 + int(a < 1.15)) * c, 2 * c, c, c), foot, Vector2(x, 10), false, 0.0, _on(a, 0.8, 99, 0.4))
	m.sound("rise", a, 0.8, "shimmer", 0.6)
