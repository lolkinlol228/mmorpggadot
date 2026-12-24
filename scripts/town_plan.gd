extends RefCounted
## Пепельный Брод: где что стоит. Земля и улицы по этому же плану — art/terrain/town_plan.py, стены — town_walls.gd.
## Правило: у каждой двери и мастерской есть свой двор, на улицах и дворах ничего не стоит (проверка: python art/terrain/town_plan.py).
## Старый город вырос у брода и обнесён стеной; с востока его закрывает река. За рекой посад: его после пожара
## построили погорельцы из Сгоревшего квартала, на вторую стену камня уже не хватило.
## Поля и дорога у ворот переезжают из layout.json вместе со стеной, пруд и дороги на восток и юг — на прежнем месте.

const OLD := Rect2(480, 600, 1000, 820)
const RECT := Rect2(10, 10, 2400, 1410)
const INNER := Rect2(794, 860, 453, 330)                 # всё, что стояло внутри прежних стен
const TOWN := [330.0, 270.0, 2360.0, 1240.0]
const SPAWN := Vector2(880, 900)
const WEST := Vector2(-470, -90)                         # поля, дом земледельца и дорога у западных ворот
const NORTH := Vector2(-140, -580)                       # северные ворота со стражей
const PINES := ["pine", "pine_big", "pine_small"]
# вид, x, y
const PLACE := [
	["forge", 640, 730], ["anvil", 690, 753], ["barrel", 572, 738], ["barrel", 582, 746],                         # двор кузницы
	["haybale", 566, 902], ["haybale", 580, 892],                                                                # лён у станка
	["tavern", 640, 1120], ["barrel", 702, 1118], ["planter", 580, 1120], ["campfire0", 740, 1086], ["bench", 712, 1068], ["bench", 768, 1068],
	["well", 880, 970], ["bench", 826, 974], ["bench", 934, 974], ["board", 960, 866], ["chest", 990, 906],         # площадь
	["stall", 1120, 926], ["sacks", 1086, 936], ["cart", 1146, 900], ["crate", 1152, 926], ["crate", 1162, 936],     # торговый двор
	["home_moss", 628, 494], ["home_red", 712, 476], ["bakery", 804, 494], ["barrel", 760, 492], ["fence_long", 640, 392], ["fence_long", 680, 392],     # Верхняя, запад
	["tall_slate", 806, 632], ["gable_red", 724, 612], ["home_straw", 648, 626], ["shed", 594, 640], ["log", 768, 628],
	["home_slate", 962, 468], ["gable_red", 1040, 474], ["tall_red", 1120, 484], ["barrel", 1080, 478], ["fence_long", 1000, 392], ["fence_long", 1040, 392], ["fence_long", 1080, 392],     # Верхняя, восток
	["barracks", 1262, 404], ["dummy", 1214, 462], ["dummy", 1262, 474], ["dummy", 1310, 462], ["barrel", 1336, 408],             # двор стражи
	["gable_moss", 1382, 488], ["shed", 1428, 462], ["haybale", 1454, 480],
	["home_wash", 962, 638], ["laundry", 1036, 646], ["barrel", 1006, 640], ["gable_straw", 1096, 622], ["home_red", 1172, 632], ["planter", 1122, 624],     # за Верхней
	["tall_slate", 1312, 626], ["shed", 1366, 604], ["gable_moss", 1310, 742], ["home_straw", 1290, 852], ["fence_long", 1336, 800], ["log", 1354, 752],
	["house_c", 1110, 740], ["planter", 1066, 736], ["planter2", 1154, 736], ["gable_slate", 984, 762], ["shed", 1040, 776], ["home_moss", 1086, 856], ["gable_red", 962, 812],     # середина, у Косой
	["gable_red", 1258, 966], ["tall_red", 1330, 972], ["shed", 1390, 964], ["barrel", 1372, 966],                 # к броду
	["house_b", 1190, 1118], ["planter", 1148, 1116], ["gable_slate", 1262, 1108], ["shed", 1310, 1092], ["home_straw", 984, 1124],
	["carpenter", 425, 650], ["log", 470, 704], ["log", 462, 692], ["stump", 396, 700], ["gable_slate", 380, 780], ["shed", 432, 768],     # Плотницкая
	["home_red", 425, 860], ["planter", 470, 858], ["fence_long", 376, 846], ["gable_moss", 372, 936], ["tall_red", 456, 938], ["gable_straw", 582, 860], ["home_moss", 800, 702],
	["tall_slate", 384, 1064], ["gable_red", 454, 1070], ["home_slate", 540, 1078],         # у Западных ворот
	["town_stable", 420, 1206], ["haybale", 500, 1196], ["haybale", 514, 1188], ["wagon", 580, 1212], ["gable_straw", 666, 1214], ["shed", 712, 1206],
	["lamp", 910, 420], ["lamp", 846, 590], ["lamp", 912, 560], ["lamp", 742, 846], ["lamp", 1018, 836], ["lamp", 742, 1066], ["lamp", 1050, 1066],
	["lamp", 560, 1010], ["lamp", 1224, 984], ["lamp", 488, 740], ["lamp", 1206, 556], ["lamp", 570, 566], ["lamp", 676, 542], ["lamp", 1038, 536], ["lamp", 572, 780], ["lamp", 400, 990],
	["lamp", 1326, 1040], ["lamp", 1418, 980], ["lamp", 1456, 556], ["lamp", 1392, 780], ["lamp", 1250, 760],
	["pine", 766, 380], ["pine_small", 740, 392], ["pine_small", 1172, 336], ["pine", 356, 512], ["pine_small", 380, 522], ["pine", 1004, 590], ["pine", 1440, 380], ["pine_small", 1456, 392],
	["pine", 1160, 836], ["pine_small", 1024, 694], ["pine_small", 798, 1112], ["pine", 930, 1108], ["pine_small", 760, 566], ["pine", 636, 1066],
	["bush_berry", 700, 660], ["bush_berry", 1006, 810], ["bush_berry", 846, 750], ["bush_berry", 1202, 652], ["bush", 940, 700], ["bush", 484, 806], ["bush", 1350, 856], ["bush", 1356, 652], ["bush_berry", 344, 860],
	["pine", 430, 330], ["pine_small", 454, 342], ["pine_big", 1120, 170], ["pine_small", 1142, 186], ["pine", 1320, 200],      # за стеной
	["pine", 400, 1330], ["pine_small", 424, 1342], ["pine", 850, 1296], ["pine_small", 1230, 1300]]
# за рекой: ставится, когда старые земли уже разъехались по новым местам (scripts/atlas.gd)
const POSAD := [
	["home_red", 1690, 474], ["gable_slate", 1766, 462], ["home_moss", 1846, 456], ["gable_red", 1930, 482], ["tall_slate", 2014, 510], ["barrel", 1808, 458],     # Мостовая
	["gable_straw", 1660, 606], ["home_slate", 1828, 616], ["gable_moss", 1910, 624], ["home_straw", 1990, 636], ["fence_long", 1846, 560], ["fence_long", 1886, 560],
	["shed", 1660, 716], ["gable_moss", 1652, 826], ["home_wash", 1684, 946], ["laundry", 1676, 896], ["barrel", 1610, 946],     # Рыбацкая
	["gable_red", 1822, 822], ["tall_red", 1900, 804], ["home_red", 1986, 796], ["gable_slate", 2050, 862], ["fence_long", 1852, 850], ["fence_long", 1892, 850],
	["home_straw", 1816, 966], ["gable_straw", 1884, 950], ["home_moss", 1958, 962], ["shed", 2018, 950], ["log", 1916, 1046],     # к лесной дороге
	["gable_moss", 1700, 1096], ["home_red", 1772, 1104], ["shed", 1836, 1092], ["gable_red", 1960, 1100], ["home_slate", 2040, 1096], ["shed", 1706, 1166], ["gable_straw", 1762, 1188],
	["fence_long", 2200, 562], ["fence_long", 2240, 562], ["fence_long", 2280, 562], ["fence_long", 2320, 562], ["fence_long", 2200, 768], ["fence_long", 2240, 768], ["fence_long", 2280, 768], ["fence_long", 2320, 768],     # поле
	["haybale", 2170, 700], ["haybale", 2184, 690], ["haybale", 2170, 690], ["scarecrow", 2300, 640], ["cart", 2160, 760],
	["boat", 1614, 800], ["boat", 1660, 890], ["boat", 1494, 872], ["crate", 1636, 736], ["barrel", 1650, 744], ["crate", 1452, 830],
	["lamp", 1612, 470], ["lamp", 1786, 546], ["lamp", 1948, 552], ["lamp", 1764, 700], ["lamp", 1700, 1034], ["lamp", 1840, 984], ["lamp", 1980, 1040], ["lamp", 2118, 1024], ["lamp", 2084, 860], ["lamp", 1880, 696], ["lamp", 1622, 960], ["lamp", 1910, 1160],
	["bench", 1738, 1060], ["bench", 1790, 1056], ["campfire0", 1764, 1070],
	["pine", 1760, 390], ["pine_small", 1784, 400], ["pine", 1960, 400], ["pine", 2110, 610], ["pine_small", 2086, 620], ["pine_small", 1790, 760], ["pine", 2160, 900], ["pine_small", 2140, 910], ["pine", 1640, 1290], ["pine", 2100, 1130], ["pine_small", 2124, 1140], ["pine", 1950, 1230],
	["bush", 1744, 560], ["bush_berry", 1960, 720], ["bush_berry", 1760, 900], ["bush", 2090, 960], ["bush_berry", 1660, 1140], ["bush_berry", 1900, 1210], ["bush", 2150, 480]]
const MILL := Vector2(1448, 712)                          # колесо в реке, зерно везут через мост
const LAMPS_OUT := [[Vector2(950, 1260), Vector2(964, 1252)], [Vector2(1130, 1260), Vector2(1102, 1252)], [Vector2(910, 1290), Vector2(1000, 1252)], [Vector2(1170, 1290), Vector2(1066, 1252)]]   # у пруда
# сколько места занимает предмет у основания
const BODY := {"forge": Rect2(-44, -30, 78, 30), "tavern": Rect2(-50, -30, 90, 30), "house_b": Rect2(-40, -30, 70, 30), "house_c": Rect2(-38, -30, 66, 30),
	"anvil": Rect2(-8, -6, 16, 6), "barrel": Rect2(-6, -6, 12, 6), "crate": Rect2(-6, -6, 12, 6), "haybale": Rect2(-9, -5, 18, 5), "sacks": Rect2(-9, -5, 18, 5),
	"planter": Rect2(-9, -5, 18, 5), "planter2": Rect2(-9, -5, 18, 5), "bench": Rect2(-12, -6, 24, 6), "well": Rect2(-12, -10, 24, 10), "board": Rect2(-12, -5, 24, 5),
	"chest": Rect2(-9, -6, 18, 6), "stall": Rect2(-28, -20, 56, 20), "cart": Rect2(-18, -8, 36, 8), "laundry": Rect2(-20, -3, 40, 3), "lamp": Rect2(-3, -3, 6, 3),
	"home_red": Rect2(-43, -30, 76, 30), "home_straw": Rect2(-40, -30, 70, 30), "home_moss": Rect2(-41, -30, 72, 30), "home_slate": Rect2(-47, -30, 84, 30), "home_wash": Rect2(-43, -30, 76, 30),
	"bakery": Rect2(-50, -30, 90, 30), "barracks": Rect2(-66, -30, 122, 30), "carpenter": Rect2(-60, -30, 110, 30), "town_stable": Rect2(-64, -30, 118, 30), "wagon": Rect2(-36, -14, 64, 14),
	"gable_red": Rect2(-33, -30, 56, 30), "gable_slate": Rect2(-35, -30, 60, 30), "gable_moss": Rect2(-31, -30, 52, 30), "gable_straw": Rect2(-30, -30, 50, 30),
	"tall_red": Rect2(-40, -30, 70, 30), "tall_slate": Rect2(-40, -30, 70, 30), "shed": Rect2(-24, -16, 38, 16), "scarecrow": Rect2(-3, -3, 6, 3),
	"dummy": Rect2(-4, -4, 8, 4), "log": Rect2(-16, -6, 32, 6), "stump": Rect2(-8, -6, 16, 6), "fence_long": Rect2(-19, -4, 38, 4),
	"bush_berry": Rect2(-8, -5, 16, 5), "bush": Rect2(-8, -5, 16, 5)}
const PEOPLE := {"Хранилище": Vector2(990, 906), "Лавка Миры": Vector2(1120, 923), "Мира": Vector2(1079, 919), "Доска заказов": Vector2(960, 866),
	"Горн, кузнец": Vector2(690, 741), "Горн": Vector2(690, 741), "Лина": Vector2(910, 988), "Старый Ив": Vector2(756, 1100)}
const SMOKE := [[640.0, 730.0, "forge"], [1110.0, 740.0, "house"], [640.0, 1120.0, "tavern"], [1190.0, 1118.0, "house"]]
const ROADS := [[[880.0, 270.0], [880.0, 10.0]], [[1240.0, 1010.0], [1500.0, 1002.0], [1660.0, 1003.0], [1890.0, 996.0], [2160.0, 1000.0], [2400.0, 1010.0]], [[330.0, 970.0], [180.0, 970.0], [10.0, 976.0]]]
# куда лес не заходит: дороги, поля, дом земледельца, река, пруд, город
const CLEAR := [Rect2(842, 0, 76, 270), Rect2(0, 936, 330, 70), Rect2(2200, 966, 220, 92), Rect2(1316, 1180, 76, 250), Rect2(38, 660, 290, 510),
	Rect2(890, 1220, 300, 166), Rect2(300, 210, 1960, 1000), Rect2(1510, 0, 180, 270), Rect2(1490, 1200, 210, 230), Rect2(2180, 540, 180, 240)]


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
		elif e.id == "town_e":
			e.rect = [2370, 966, 40, 90]
		elif e.id == "forest_w":
			e.to = [2330, 1010]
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
	# к дому Пахома в поле: в заборе проход, пугало стоит в капусте, а не на тропе
	preload("res://scripts/atlas.gd").drop(data, func(p): return Vector2(p.x, p.y) in [Vector2(182, 794), Vector2(180, 880)])
	_put(data, "scarecrow", Vector2(243, 880))
	for p in PLACE:
		_put(data, p[0], Vector2(p[1], p[2]))
	for r: Rect2 in preload("res://scripts/town_walls.gd").BODY:
		data.rects.append([r.position.x, r.position.y, r.size.x, r.size.y])


## Посад, река и лес: после scripts/atlas.gd, иначе они уехали бы вместе со старыми землями.
static func posad(data: Dictionary) -> void:
	for p in POSAD:
		_put(data, p[0], Vector2(p[1], p[2]))
	data.props.append({"k": "watermill", "x": MILL.x, "y": MILL.y})
	data.rects.append([MILL.x - 34, MILL.y - 20, 68, 20])
	data.rects.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/world/town_river.json")))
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
