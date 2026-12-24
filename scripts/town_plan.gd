extends RefCounted
## Пепельный Брод: где что стоит. Земля и улицы по этому же плану — art/terrain/town_plan.py, стены — town_walls.gd.
## Правило: у каждой двери и мастерской есть свой двор, на улицах и дворах ничего не стоит.
## Поля и дорога у ворот переезжают из layout.json вместе со стеной, пруд и дороги на восток и юг — на прежнем месте.

const OLD := Rect2(480, 600, 1000, 820)
const RECT := Rect2(10, 10, 1470, 1410)
const INNER := Rect2(794, 860, 453, 330)                 # всё, что стояло внутри прежних стен
const TOWN := [330.0, 270.0, 1240.0, 1170.0]
const SPAWN := Vector2(880, 900)
const WEST := Vector2(-470, -90)                         # поля, дом земледельца и дорога у западных ворот
const NORTH := Vector2(-140, -580)                       # северные ворота со стражей
const PINES := ["pine", "pine_big", "pine_small"]
# вид, x, y
const PLACE := [
	["forge", 640, 730], ["anvil", 690, 753], ["barrel", 594, 745], ["barrel", 606, 751],                         # двор кузницы
	["haybale", 566, 902], ["haybale", 580, 892],                                                                # лён у станка
	["tavern", 640, 1120], ["barrel", 690, 1118], ["planter", 595, 1120], ["campfire0", 740, 1086], ["bench", 712, 1068], ["bench", 768, 1068],
	["well", 880, 970], ["bench", 826, 974], ["bench", 934, 974], ["board", 960, 866], ["chest", 990, 906],         # площадь
	["stall", 1120, 926], ["sacks", 1086, 936], ["cart", 1176, 908], ["crate", 1166, 930], ["crate", 1178, 938],     # торговый двор
	["house_c", 1110, 740], ["planter", 1066, 736], ["planter2", 1154, 736], ["house_b", 1180, 1118], ["planter", 1138, 1116],
	["home_straw", 400, 480], ["home_moss", 510, 480], ["home_red", 640, 480], ["bakery", 775, 480], ["home_slate", 975, 480],   # Верхняя улица
	["barrel", 826, 478], ["planter2", 582, 480],
	["barracks", 1130, 402], ["dummy", 1082, 462], ["dummy", 1130, 474], ["dummy", 1178, 462], ["barrel", 1210, 404],             # двор стражи
	["carpenter", 425, 650], ["log", 470, 704], ["log", 462, 692], ["stump", 396, 700], ["home_red", 425, 860], ["planter", 470, 858],   # западный квартал
	["town_stable", 440, 1118], ["haybale", 522, 1114], ["haybale", 536, 1106], ["wagon", 552, 1066],
	["home_wash", 975, 650], ["laundry", 1040, 654], ["barrel", 924, 650],
	["lamp", 846, 420], ["lamp", 914, 420], ["lamp", 846, 640], ["lamp", 914, 600], ["lamp", 742, 846], ["lamp", 1018, 846], ["lamp", 742, 1066], ["lamp", 1018, 1066],
	["lamp", 600, 1004], ["lamp", 1214, 980], ["lamp", 566, 726], ["lamp", 1030, 1118], ["lamp", 566, 496], ["lamp", 692, 496], ["lamp", 1038, 496], ["lamp", 506, 760], ["lamp", 400, 1004],
	["lamp", 1326, 992], ["lamp", 1326, 1222],
	["pine", 600, 606], ["pine_small", 624, 616], ["pine_small", 760, 622], ["pine", 786, 634], ["pine_small", 800, 700], ["pine_small", 1204, 646], ["pine", 1186, 634],
	["pine", 1210, 850], ["pine_small", 1192, 862], ["pine_small", 940, 1098], ["pine_small", 798, 1112], ["pine", 960, 1112], ["pine", 356, 780], ["pine_small", 372, 792],
	["pine", 940, 340], ["pine_small", 964, 350], ["pine_small", 1020, 330], ["pine", 352, 1050], ["pine", 1000, 750],
	["bush_berry", 700, 640], ["bush_berry", 798, 580], ["bush_berry", 1006, 780], ["bush_berry", 660, 1040], ["bush_berry", 1192, 772], ["bush", 940, 730], ["bush", 484, 780],
	["pine", 480, 190], ["pine_small", 504, 202], ["pine_big", 1120, 170], ["pine_small", 1142, 186], ["pine", 1330, 520], ["pine_small", 1310, 540], ["pine", 1396, 900], ["pine", 1320, 330],      # за стеной
	["pine", 400, 1300], ["pine_small", 424, 1312], ["pine", 850, 1296], ["pine_small", 1230, 1300]]
const LAMPS_OUT := [[Vector2(950, 1260), Vector2(964, 1252)], [Vector2(1130, 1260), Vector2(1102, 1252)], [Vector2(910, 1290), Vector2(1000, 1252)], [Vector2(1170, 1290), Vector2(1066, 1252)]]   # у пруда
# сколько места занимает предмет у основания
const BODY := {"forge": Rect2(-38, -36, 76, 36), "tavern": Rect2(-40, -36, 80, 36), "house_b": Rect2(-36, -36, 72, 36), "house_c": Rect2(-36, -36, 72, 36),
	"anvil": Rect2(-8, -6, 16, 6), "barrel": Rect2(-6, -6, 12, 6), "crate": Rect2(-6, -6, 12, 6), "haybale": Rect2(-9, -5, 18, 5), "sacks": Rect2(-9, -5, 18, 5),
	"planter": Rect2(-9, -5, 18, 5), "planter2": Rect2(-9, -5, 18, 5), "bench": Rect2(-12, -6, 24, 6), "well": Rect2(-12, -10, 24, 10), "board": Rect2(-12, -5, 24, 5),
	"chest": Rect2(-9, -6, 18, 6), "stall": Rect2(-28, -20, 56, 20), "cart": Rect2(-18, -8, 36, 8), "laundry": Rect2(-20, -3, 40, 3), "lamp": Rect2(-3, -3, 6, 3),
	"home_red": Rect2(-37, -30, 74, 30), "home_straw": Rect2(-33, -30, 66, 30), "home_moss": Rect2(-35, -30, 70, 30), "home_slate": Rect2(-40, -30, 80, 30), "home_wash": Rect2(-37, -30, 74, 30),
	"bakery": Rect2(-42, -30, 84, 30), "barracks": Rect2(-62, -34, 124, 34), "carpenter": Rect2(-54, -30, 112, 30), "town_stable": Rect2(-58, -30, 116, 30), "wagon": Rect2(-36, -14, 64, 14),
	"dummy": Rect2(-4, -4, 8, 4), "log": Rect2(-16, -6, 32, 6), "stump": Rect2(-8, -6, 16, 6), "fence_long": Rect2(-19, -4, 38, 4),
	"bush_berry": Rect2(-8, -5, 16, 5), "bush": Rect2(-8, -5, 16, 5)}
const PEOPLE := {"Хранилище": Vector2(990, 906), "Лавка Миры": Vector2(1120, 923), "Мира": Vector2(1079, 919), "Доска заказов": Vector2(960, 866),
	"Горн, кузнец": Vector2(690, 741), "Горн": Vector2(690, 741), "Лина": Vector2(910, 988), "Старый Ив": Vector2(756, 1100)}
const SMOKE := [[640.0, 730.0, "forge"], [1110.0, 740.0, "house"], [640.0, 1120.0, "tavern"], [1180.0, 1118.0, "house"]]
const ROADS := [[[880.0, 270.0], [880.0, 10.0]], [[1240.0, 1010.0], [1380.0, 1012.0], [1480.0, 1004.0]], [[330.0, 970.0], [180.0, 970.0], [10.0, 976.0]]]
# куда лес не заходит: дороги, поля, дом земледельца, пруд, стены
const CLEAR := [Rect2(842, 0, 76, 270), Rect2(0, 936, 330, 70), Rect2(1240, 976, 250, 72), Rect2(1318, 1000, 76, 430), Rect2(38, 660, 290, 510),
	Rect2(890, 1220, 300, 166), Rect2(300, 210, 970, 990)]


## Первым из всех: остальные места ставят своё уже в новый город.
static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	var ours := func(x, y): return OLD.has_point(Vector2(x, y))
	data.props = data.props.filter(func(p): return not (ours.call(p.x, p.y) and (INNER.has_point(Vector2(p.x, p.y)) or p.k in PINES + ["wall_h", "wall_v", "tower"])))
	data.circles = data.circles.filter(func(c): return not ours.call(c[0], c[1]))
	data.rects = data.rects.filter(func(r): return not ours.call(r[0], r[1]) or not (r[1] + r[3] <= 854 and r[0] > 780 and r[0] < 1250 and r[1] > 830) and not INNER.grow(16).has_point(Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)))
	for list in [data.props, z.nodes]:
		for p in list:
			_carry(p)
	for r in data.rects:
		if ours.call(r[0], r[1]):
			var d := _by(Vector2(r[0] + r[2] * 0.5, r[1] + r[3]))
			r[0] += d.x
			r[1] += d.y
	for m in LAMPS_OUT:
		_swap(data, m[0], m[1])
	for s in z.interact:
		if ours.call(s.x, s.y):
			if PEOPLE.has(s.label):
				s.x = PEOPLE[s.label].x
				s.y = PEOPLE[s.label].y
			else:
				_carry(s)
	for n in z.npcs:
		if ours.call(n[2], n[3]):
			var at: Vector2 = PEOPLE.get(n[0], Vector2(n[2], n[3]) + _by(Vector2(n[2], n[3])))
			n[2] = at.x
			n[3] = at.y
	for e in z.exits:
		if e.id == "town_n":
			e.rect = [830, 10, 100, 40]
		elif e.id == "town_w":
			e.rect = [10, 940, 40, 70]
		elif e.id == "meadow_s":
			e.to = [880, 90]
	z.chimneys = SMOKE.duplicate(true) + z.chimneys.filter(func(c): return not INNER.has_point(Vector2(c[0], c[1])))
	for c in z.chimneys:
		if c[0] == 630.0 and c[1] == 850.0:
			c[0] += WEST.x
			c[1] += WEST.y
	z.roads = ROADS.duplicate(true) + z.roads.slice(3)
	z.town = TOWN.duplicate()
	z.spawn = [SPAWN.x, SPAWN.y]
	for p in PLACE:
		_put(data, p[0], Vector2(p[1], p[2]))
	for r: Rect2 in preload("res://scripts/town_walls.gd").BODY:
		data.rects.append([r.position.x, r.position.y, r.size.x, r.size.y])
	_forest(data)


static func _by(at: Vector2) -> Vector2:
	if at.x < 794:
		return WEST
	return NORTH if at.x < 1250 and at.y < 860 else Vector2.ZERO


static func _carry(p: Dictionary) -> void:
	if OLD.has_point(Vector2(p.x, p.y)):
		var d := _by(Vector2(p.x, p.y))
		p.x += d.x
		p.y += d.y


static func _swap(data: Dictionary, from: Vector2, to: Vector2) -> void:
	for p in data.props:
		if Vector2(p.x, p.y) == from:
			p.x = to.x
			p.y = to.y
	for r in data.rects:
		if r[2] < 30 and Rect2(r[0], r[1], r[2], r[3]).grow(2.0).has_point(from):
			r[0] += to.x - from.x
			r[1] += to.y - from.y


static func _put(data: Dictionary, kind: String, at: Vector2) -> void:
	data.props.append({"k": kind, "x": at.x, "y": at.y})
	if kind in PINES:
		data.circles.append([at.x, at.y - 3, 7])
	elif BODY.has(kind):
		var r: Rect2 = BODY[kind]
		data.rects.append([at.x + r.position.x, at.y + r.position.y, r.size.x, r.size.y])


## Глухой лес по краям: город стоит на поляне, дороги прорублены.
static func _forest(data: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 512
	var edge := FastNoiseLite.new()
	edge.seed = 5
	edge.frequency = 0.012
	var busy := []
	for list in [data.zones.nodes, data.props]:
		for p in list:
			if RECT.has_point(Vector2(p.x, p.y)):
				busy.append(Vector2(p.x, p.y))
	var y := RECT.position.y + 14.0
	while y < RECT.end.y - 2.0:
		var x := RECT.position.x + 8.0 + rng.randf() * 10.0
		while x < RECT.end.x - 6.0:
			var at := Vector2(roundf(x + rng.randf_range(-5, 5)), roundf(minf(y + rng.randf_range(-4, 4), RECT.end.y - 3)))
			var deep := minf(minf(at.x - RECT.position.x, RECT.end.x - at.x), minf(at.y - RECT.position.y, RECT.end.y - at.y))
			if deep < 88.0 + edge.get_noise_2d(at.x, at.y) * 60.0 and not CLEAR.any(func(r): return r.has_point(at)) and not busy.any(func(b): return b.distance_squared_to(at) < 400.0):
				_put(data, PINES[[0, 0, 0, 1, 1, 2][rng.randi() % 6]], at)
			x += 23.0
		y += 17.0
