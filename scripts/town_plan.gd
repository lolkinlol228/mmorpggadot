extends RefCounted
## Пепельный Брод: где что стоит. Земля и улицы по этому же плану — art/terrain/town_plan.py, стены — town_walls.gd.
## Правило: каждая дверь выходит на улицу, на улицах ничего не стоит, крыши их не закрывают (проверяет town_plan.py).
## Город вырос у брода, на его месте теперь каменный мост. Заречную половину после пожара построили погорельцы из Сгоревшего
## квартала; камень с пожарища пошёл на вторую стену и на мост, так что обе половины за общей стеной, а между ними река.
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
	["forge", 640, 730], ["anvil", 690, 743], ["barrel", 572, 732], ["barrel", 582, 738],     # двор кузницы
	["home_slate", 640, 372], ["gable_red", 727, 372], ["home_straw", 808, 372], ["gable_slate", 946, 372], ["home_red", 1030, 372], ["gable_moss", 1104, 372],     # Подстенная
	["home_moss", 652, 496], ["shed", 724, 496], ["bakery", 804, 496], ["home_slate", 954, 496], ["gable_red", 1040, 496], ["gable_straw", 1112, 496], ["gable_moss", 1382, 496],     # Верхняя
	["barracks", 1262, 404], ["dummy", 1214, 462], ["dummy", 1262, 474], ["dummy", 1310, 462], ["barrel", 1336, 408], ["shed", 1434, 470], ["haybale", 1462, 484], ["shed", 1376, 380], ["crate", 1404, 384], ["barrel", 1416, 380], ["cart", 1400, 350], ["log", 1186, 334], ["haybale", 1186, 306],     # двор стражи
	["carpenter", 425, 628], ["home_straw", 586, 628], ["gable_red", 676, 628], ["gable_moss", 756, 628], ["gable_straw", 826, 628], ["home_wash", 962, 628], ["home_red", 1160, 628], ["house_b", 1310, 628], ["laundry", 1036, 624], ["barrel", 1006, 624],     # Прачечная
	["log", 470, 704], ["log", 462, 692], ["stump", 396, 700], ["shed", 484, 740], ["log", 408, 738], ["log", 416, 728], ["cart", 398, 676],     # двор плотника через улицу
	["home_moss", 800, 744], ["home_red", 952, 744], ["gable_moss", 1036, 744], ["gable_straw", 1108, 744], ["gable_red", 1178, 744], ["home_moss", 1288, 744], ["shed", 1350, 744],     # Кузнечная
	["shed", 394, 946], ["house_c", 458, 946], ["gable_straw", 740, 946], ["haybale", 566, 902], ["haybale", 580, 892],     # Западная, лён у станка
	["fence_long", 386, 792], ["fence_long", 426, 792], ["fence_long", 466, 792], ["fence_long", 488, 792], ["fence_long", 556, 792], ["fence_long", 596, 792], ["fence_long", 636, 792], ["fence_long", 676, 792], ["fence_long", 716, 792], ["fence_long", 756, 792], ["log", 398, 822], ["log", 452, 818], ["barrel", 490, 824], ["laundry", 640, 826], ["barrel", 676, 824], ["log", 738, 828], ["crate", 768, 838], ["crate", 758, 846],     # задние дворы: забор, дрова, бельё
	["gable_red", 819, 858], ["home_red", 952, 858], ["gable_moss", 1036, 858], ["home_straw", 1112, 858], ["gable_straw", 1184, 858], ["home_red", 1294, 858], ["shed", 1352, 858],     # Торговая, лицом к площади
	["home_moss", 1290, 980], ["shed", 1350, 980], ["home_straw", 1440, 980],     # у Косой
	["well", 880, 970], ["bench", 826, 974], ["bench", 934, 974], ["board", 960, 900], ["chest", 990, 906],     # площадь
	["stall", 1120, 926], ["sacks", 1086, 936], ["cart", 1150, 902], ["crate", 1152, 926], ["crate", 1162, 936], ["cart", 1186, 1066], ["sacks", 1158, 1072], ["crate", 1212, 1066], ["bench", 1060, 974],     # торговый двор
	["home_red", 416, 1080], ["shed", 486, 1080],     # у Западных ворот
	["shed", 564, 1113], ["tavern", 640, 1113], ["barrel", 690, 1110], ["campfire0", 740, 1086], ["bench", 712, 1068], ["bench", 768, 1068],     # Заднетынная
	["shed", 1268, 1110], ["barrel", 1300, 1108], ["crate", 1310, 1100], ["crate", 1386, 1112], ["sacks", 1402, 1112], ["cart", 1396, 1070],     # сторожка и досмотр у южных ворот
	["sacks", 1420, 760], ["sacks", 1432, 770], ["crate", 1452, 818],     # у мельницы: мешки ждут лодку
	["town_stable", 420, 1206], ["haybale", 500, 1196], ["haybale", 514, 1188], ["wagon", 596, 1208], ["shed", 664, 1206], ["shed", 704, 1206],     # двор обоза
	["lamp", 908, 372], ["lamp", 908, 497], ["lamp", 543, 497], ["lamp", 1181, 497], ["lamp", 543, 629], ["lamp", 908, 629], ["lamp", 1249, 629], ["lamp", 543, 745], ["lamp", 908, 745], ["lamp", 1249, 745], ["lamp", 373, 745], ["lamp", 543, 947], ["lamp", 1249, 981], ["lamp", 1405, 981], ["lamp", 543, 1114], ["lamp", 1372, 1112],     # фонари: на углах улиц
	["pine", 356, 512], ["pine_small", 380, 522], ["shed", 436, 524], ["log", 472, 526], ["log", 480, 516], ["cart", 410, 556], ["sacks", 440, 556], ["pine", 1440, 380], ["pine_small", 1456, 392], ["oak", 1444, 1090], ["bench", 1444, 1106],     # деревья в клумбах
	["pine", 430, 330], ["pine_small", 454, 342], ["pine_big", 1120, 170], ["pine_small", 1142, 186], ["pine", 1320, 200],     # за стеной
	["pine", 400, 1330], ["pine_small", 424, 1342], ["pine", 850, 1296], ["pine_small", 1230, 1300]]
# за рекой: ставится, когда старые земли уже разъехались по новым местам (scripts/atlas.gd)
const POSAD := [
	["home_slate", 1704, 372], ["gable_moss", 1794, 372], ["home_red", 1878, 372], ["gable_straw", 1962, 372], ["home_straw", 2046, 372],     # Подстенная
	["home_red", 1722, 496], ["gable_slate", 1812, 496], ["home_moss", 1900, 496], ["gable_red", 1986, 496], ["gable_moss", 2059, 496],     # Верхняя
	["home_slate", 1814, 628], ["gable_moss", 1904, 628], ["home_straw", 1988, 628], ["gable_straw", 2062, 628],     # Прачечная
	["gable_moss", 1690, 744], ["home_red", 1690, 858], ["home_wash", 1691, 980], ["shed", 1704, 622], ["boat", 1660, 594], ["boat", 1662, 570], ["laundry", 1700, 566], ["crate", 1672, 626], ["barrel", 1682, 630], ["crate", 1640, 736], ["barrel", 1650, 740],     # Рыбацкая: дома, на берегу сушат лодки
	["gable_red", 1800, 744], ["home_moss", 1888, 744], ["gable_slate", 1976, 744], ["gable_straw", 2054, 744],     # Средняя
	["home_red", 1812, 858], ["gable_straw", 1898, 858], ["home_straw", 1976, 858], ["gable_moss", 2054, 858],     # Сетевая
	["gable_slate", 1802, 980], ["home_slate", 1898, 980], ["gable_red", 1990, 980], ["gable_straw", 2062, 980],     # Мостовая
	["home_moss", 1808, 1113], ["gable_red", 1892, 1113], ["home_slate", 1984, 1113], ["gable_straw", 2062, 1113],     # Заднетынная
	["campfire0", 1696, 1080], ["bench", 1672, 1064], ["bench", 1716, 1064], ["log", 1690, 1170], ["log", 1704, 1178], ["shed", 1764, 1204], ["shed", 1804, 1204], ["shed", 1904, 1204], ["shed", 1944, 1204], ["shed", 1984, 1204], ["haybale", 1840, 1196], ["haybale", 1856, 1202], ["haybale", 1848, 1188], ["cart", 2036, 1194], ["sacks", 2066, 1196],     # костёр у воды; амбары, дрова и сено под стеной
	["lamp", 1612, 478], ["lamp", 1767, 497], ["lamp", 2088, 497], ["lamp", 1767, 629], ["lamp", 2088, 629], ["lamp", 1767, 745], ["lamp", 2088, 745], ["lamp", 1767, 981], ["lamp", 2088, 981], ["lamp", 1767, 1113], ["lamp", 2088, 1113],     # фонари: на углах улиц
	["fence_long", 2200, 562], ["fence_long", 2240, 562], ["fence_long", 2280, 562], ["fence_long", 2320, 562], ["fence_long", 2200, 768], ["fence_long", 2240, 768], ["fence_long", 2280, 768], ["fence_long", 2320, 768],    # поле
	["haybale", 2216, 806], ["haybale", 2230, 796], ["haybale", 2216, 796], ["scarecrow", 2300, 640], ["cart", 2262, 806],
	["boat", 1614, 800], ["boat", 1494, 872],
	["pine", 2100, 1200], ["pine_small", 2124, 1206]]
# дворы: чей дом, что во дворе и где калитка — считает art/terrain/town_yards.py
static var _yards: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/world/town_yards.json")).props
const MILL := Vector2(1448, 712)                          # колесо в реке, зерно везут через мост
const LAMPS_OUT := [[Vector2(950, 1260), Vector2(964, 1252)], [Vector2(1130, 1260), Vector2(1102, 1252)], [Vector2(910, 1290), Vector2(1000, 1252)], [Vector2(1170, 1290), Vector2(1066, 1252)]]   # у пруда
# сколько места занимает предмет у основания
const BODY := {"forge": Rect2(-38, -36, 76, 36), "tavern": Rect2(-40, -36, 80, 36), "house_b": Rect2(-40, -30, 70, 30), "house_c": Rect2(-38, -30, 66, 30),
	"anvil": Rect2(-8, -6, 16, 6), "barrel": Rect2(-6, -6, 12, 6), "crate": Rect2(-6, -6, 12, 6), "haybale": Rect2(-9, -5, 18, 5), "sacks": Rect2(-9, -5, 18, 5),
	"planter": Rect2(-9, -5, 18, 5), "planter2": Rect2(-9, -5, 18, 5), "bench": Rect2(-12, -6, 24, 6), "well": Rect2(-12, -10, 24, 10), "board": Rect2(-12, -5, 24, 5),
	"chest": Rect2(-9, -6, 18, 6), "stall": Rect2(-28, -20, 56, 20), "cart": Rect2(-18, -8, 36, 8), "laundry": Rect2(-20, -3, 40, 3), "lamp": Rect2(-3, -3, 6, 3),
	"home_red": Rect2(-43, -30, 76, 30), "home_straw": Rect2(-40, -30, 70, 30), "home_moss": Rect2(-41, -30, 72, 30), "home_slate": Rect2(-47, -30, 84, 30), "home_wash": Rect2(-43, -30, 76, 30),
	"bakery": Rect2(-50, -30, 90, 30), "barracks": Rect2(-66, -30, 122, 30), "carpenter": Rect2(-60, -30, 110, 30), "town_stable": Rect2(-64, -30, 118, 30), "wagon": Rect2(-36, -14, 64, 14),
	"gable_red": Rect2(-33, -30, 56, 30), "gable_slate": Rect2(-35, -30, 60, 30), "gable_moss": Rect2(-31, -30, 52, 30), "gable_straw": Rect2(-30, -30, 50, 30),
	"tall_red": Rect2(-40, -30, 70, 30), "tall_slate": Rect2(-40, -30, 70, 30), "shed": Rect2(-24, -16, 38, 16), "scarecrow": Rect2(-3, -3, 6, 3),
	"fence": Rect2(-13, -4, 26, 4), "fence_side": Rect2(-3, -24, 6, 24), "apple": Rect2(-6, -6, 12, 6), "oak": Rect2(-6, -6, 12, 6),
	"dummy": Rect2(-4, -4, 8, 4), "log": Rect2(-16, -6, 32, 6), "stump": Rect2(-8, -6, 16, 6), "fence_long": Rect2(-19, -4, 38, 4),
	"bush_berry": Rect2(-8, -5, 16, 5), "bush": Rect2(-8, -5, 16, 5)}
const PEOPLE := {"Хранилище": Vector2(990, 906), "Лавка Миры": Vector2(1120, 923), "Мира": Vector2(1079, 919), "Доска заказов": Vector2(960, 900),
	"Горн, кузнец": Vector2(690, 731), "Горн": Vector2(690, 731), "Лина": Vector2(910, 988), "Старый Ив": Vector2(756, 1100)}
const SMOKE := [[640.0, 730.0, "forge"], [458.0, 946.0, "house"], [640.0, 1113.0, "tavern"], [1310.0, 628.0, "house"]]
const ROADS := [[[880.0, 270.0], [880.0, 10.0]], [[1240.0, 1004.0], [1500.0, 1004.0], [1660.0, 1004.0], [2150.0, 1004.0], [2300.0, 1012.0], [2400.0, 1010.0]], [[330.0, 970.0], [180.0, 970.0], [10.0, 976.0]]]
# куда лес не заходит: дороги, поля, дом земледельца, река, пруд, город
const CLEAR := [Rect2(842, 0, 76, 270), Rect2(0, 936, 330, 70), Rect2(2200, 966, 220, 92), Rect2(1316, 1180, 76, 250), Rect2(38, 660, 290, 510),
	Rect2(890, 1220, 300, 166), Rect2(300, 210, 1960, 1090), Rect2(1510, 0, 180, 270), Rect2(1490, 1200, 210, 230), Rect2(2180, 540, 180, 240)]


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
	for n in z.nodes:
		if Vector2(n.x, n.y) == Vector2(1340, 760):          # берёзу рубят за стеной, а не посреди улицы
			n.x = 1250
			n.y = 1310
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
	preload("res://scripts/atlas.gd").drop(data, func(p): return p.k in ["birch", "bush"] and Rect2(1241, 540, 150, 460).has_point(Vector2(p.x, p.y)))     # теперь тут дома
	for p in PLACE + _yards.filter(func(p): return p[1] < 1480):
		_put(data, p[0], Vector2(p[1], p[2]))
	for r: Rect2 in preload("res://scripts/town_walls.gd").BODY:
		data.rects.append([r.position.x, r.position.y, r.size.x, r.size.y])


## Посад, река и лес: после scripts/atlas.gd, иначе они уехали бы вместе со старыми землями.
static func posad(data: Dictionary) -> void:
	for p in POSAD + _yards.filter(func(p): return p[1] >= 1480):
		_put(data, p[0], Vector2(p[1], p[2]))
	data.props.append({"k": "watermill", "x": MILL.x, "y": MILL.y})
	data.rects.append([MILL.x - 34, MILL.y - 20, 68, 20])
	data.rects.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/world/town_river.json")))
	data.rects.append_array([[1484, 966, 192, 12], [1484, 1028, 192, 6]])          # перила каменного моста
	for r: Rect2 in preload("res://scripts/town_walls.gd").FAR:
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
