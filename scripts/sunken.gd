extends RefCounted
## Утонувший город (ур. 19–22): первый город гильдии. Он сошёл к реке тремя уступами: наверху жили и держали ворот плотины,
## посередине торговали, внизу грузили колокола на баржи. Третий удар расколол плотину, а нижний шлюз остался заперт.
## Правило места: под водой кончается воздух, его дают пузыри из старых труб. Воротом воду опускают и поднимают, и каждый уровень открывает своё.
## Земля — art/terrain/sunken.py, постройки — art/buildings/lands.py, works.py, gear.py, edge.py и relics.py, правила — sunken_host.gd.

const O := Vector2(2400, 5160)
const RECT := Rect2(2400, 5160, 2200, 1280)
const NEED := "secret:first_master"
const NORTH := Rect2(3466, 5160, 68, 40)
const HEIGHT := preload("res://assets/custom/world/sunken_height.png")      # высота места: 80 на уступ
const FACE := 40.0                                         # высота подпорной стены в точках
const LEVELS := [0.85, 1.85, 2.85]                         # поверхность воды: гавань, набережная, улицы
const HALL := Rect2(2566, 5804, 474, 342)                  # Певческий дом внутри стен
const GATE := Rect2(3040, 5958, 16, 72)                    # проём в его восточной стене
const OUTSIDE := O + Vector2(704, 836)
const BOSS := O + Vector2(404, 812)
const STONE := O + Vector2(1100, 476)
const TOWER := O + Vector2(420, 436)
const WHEEL := O + Vector2(1900, 170)
const STORE := O + Vector2(1820, 430)
const BARGE := O + Vector2(1400, 1160)
const BELL := O + Vector2(1120, 1176)                      # водолазный колокол на дне гавани
const FLOAT := O + Vector2(1240, 300)                      # здесь он встаёт у верхней стенки, когда вода высокая
const TIM := O + Vector2(1112, 218)
const FEKLA := O + Vector2(1166, 172)
# трубы старых мехов: из них идут пузыри
const VENTS := [O + Vector2(620, 540), O + Vector2(1240, 560), O + Vector2(1960, 552), O + Vector2(860, 900), O + Vector2(1480, 800), O + Vector2(1980, 900), O + Vector2(1010, 1110), O + Vector2(1720, 1110),
	O + Vector2(300, 1120), O + Vector2(220, 930), O + Vector2(588, 930)]
const HALL_VENTS := [9, 10]
# вид, x, y, уровень, сколько, радиус
const CAMPS := [["drowned", 560, 500, 19, 2, 50], ["jellyfish", 890, 520, 19, 2, 46], ["drowned", 1330, 520, 19, 2, 50], ["jellyfish", 1700, 520, 20, 2, 60], ["drowned", 1960, 390, 20, 2, 40], ["drowned", 170, 520, 19, 2, 40],
	["drowned", 1000, 880, 20, 3, 70], ["jellyfish", 800, 780, 20, 2, 50], ["drowned", 1700, 830, 21, 3, 60], ["jellyfish", 1950, 820, 21, 2, 60], ["jellyfish", 1300, 860, 20, 2, 60],
	["jellyfish", 700, 1120, 21, 3, 70], ["drowned", 1640, 1130, 21, 3, 70], ["jellyfish", 1950, 1130, 21, 2, 50], ["boss_choir", 404, 760, 22, 1, 8]]
const DECOR := [["diver_tent", 950, 150], ["diver_tent", 1330, 140], ["air_pump", 1080, 244], ["crate", 1022, 146], ["sacks", 1262, 142], ["barrel", 1248, 152], ["bench", 1180, 206], ["lamp", 1050, 110], ["lamp", 1150, 110],       # лагерь водолазов
	["sluice_wheel", 1900, 170], ["lamp", 1830, 172], ["crate", 1980, 160], ["guild_house", 270, 160], ["guild_house", 520, 160], ["guild_ruin", 1660, 150], ["well", 660, 150],                                                    # верхний уступ: дома и ворот
	["guild_tower", 420, 436], ["guild_house", 210, 420], ["guild_ruin", 610, 424], ["guild_house", 1430, 420], ["guild_ruin", 1670, 420], ["guild_store", 1820, 430],                                                          # торговый уступ
	["drowned_stall", 880, 430], ["drowned_stall", 1300, 430], ["drowned_stall", 940, 590], ["drowned_stall", 1360, 592], ["cast_bells", 1640, 590], ["kelp", 330, 580], ["kelp", 1010, 344], ["kelp", 1930, 590],
	["guild_store", 990, 740], ["guild_store", 1190, 740], ["guild_store", 1860, 740], ["guild_ruin", 1380, 734], ["cast_bells", 1470, 960], ["cast_bells", 1340, 962], ["port_crane", 1690, 976], ["crate", 1790, 960], ["crate", 1810, 968],   # набережная
	["kelp", 96, 760], ["kelp", 760, 960], ["kelp", 1090, 970], ["kelp", 2010, 740], ["kelp", 1620, 720],
	["sunk_barge", 1400, 1160], ["sunk_barge", 560, 1160], ["lock_gate", 230, 1268], ["kelp", 420, 1210], ["kelp", 880, 1200], ["kelp", 1560, 1215], ["kelp", 1830, 1200], ["kelp", 1240, 1070]]                                       # гавань
const LABELS := [["Лагерь водолазов", 1120, 70], ["Ворот плотины", 1900, 62], ["Звонница", 420, 240], ["Колокольная площадь", 1100, 372], ["Счётный склад", 1820, 322], ["Певческий дом", 404, 632], ["Набережная", 1250, 820], ["Гавань", 1180, 1050]]
const BODY := {"guild_house": [Rect2(-38, -28, 78, 20)], "guild_ruin": [Rect2(-34, -30, 70, 20)], "guild_store": [Rect2(-52, -36, 108, 22)], "guild_tower": [Rect2(-24, -36, 54, 20)], "sluice_wheel": [Rect2(-42, -30, 86, 20)],
	"air_pump": [Rect2(-54, -16, 84, 11)], "diver_tent": [Rect2(-42, -24, 82, 15)], "port_crane": [Rect2(-36, -20, 40, 14)], "cast_bells": [Rect2(-42, -17, 82, 13)], "sunk_barge": [Rect2(-76, -36, 152, 20)],
	"lock_gate": [], "drowned_stall": [Rect2(-30, -20, 62, 12)], "kelp": [], "well": [Rect2(-14, -12, 28, 12)], "bench": [Rect2(-12, -6, 24, 5)]}
const NODES := [["herb", "herb", "moonflower", "Луноцвет", [[140, 110], [1480, 90], [760, 100]]], ["herb", "herb", "frostleaf", "Морозник", [[2010, 230], [420, 230]]],
	["sunk_beam", "wood", "bog_oak", "Затонувшие балки", [[694, 442], [1742, 458], [1462, 756]], 4]]      # только у рухнувших домов: это их крыши
const NPCS := [["Фёкла", "старшая водолазов", 1166, 172, "fekla"]]

static var map: Image


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	z.regions.append({"id": "sunken", "name": "Утонувший город", "sub": "ур. 19–22 · вода, воздух, Хор утопленных", "rect": _a(RECT)})
	for e in z.exits:
		if e.id == "cross_s":
			e.merge({"locked": false, "to": [NORTH.get_center().x, NORTH.end.y + 34], "min_level": 18, "label": "Утонувший город · ур. 19–22", "need": NEED,
				"why": "Водолазы пускают только с делом. Найди первого мастера: он знает, что спрятано под водой."}, true)
	z.exits.append({"id": "sunken_n", "region": "sunken", "rect": _a(NORTH), "side": "top", "to": [6160, 4680], "label": "Перекрёсток · город"})
	for c in CAMPS:
		z.camps.append({"kind": c[0], "x": O.x + c[1], "y": O.y + c[2], "level": c[3], "n": c[4], "r": c[5], "leader": ""})
	for l in LABELS:
		z.labels.append([l[0], O.x + l[1], O.y + l[2]])
	for n in NPCS:
		z.npcs.append([n[0], n[1], O.x + n[2], O.y + n[3], n[4], "down"])
	for n in NODES:
		for at in n[4]:
			z.nodes.append({"id": "sunken_%d_%d" % [at[0], at[1]], "sprite": n[0], "res": n[1], "yield_base": n[2], "label": n[3], "tier": n[5] if n.size() > 5 else 3, "x": O.x + at[0], "y": O.y + at[1]})
	for d in DECOR:
		if d[0] == "kelp":                                     # колышется, рисует её sunken_view.gd
			continue
		var at := O + Vector2(d[1], d[2])
		if BODY.has(d[0]):
			data.props.append({"k": d[0], "x": at.x, "y": at.y})
		else:
			preload("res://scripts/new_lands.gd").place(data, d[0], at)
		for r: Rect2 in BODY.get(d[0], []):
			data.rects.append([at.x + r.position.x, at.y + r.position.y, r.size.x, r.size.y])
	data.rects.append([STONE.x - 37, STONE.y - 22, 74, 38])    # чаша фонтана


static func _a(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


static func inside(at: Vector2) -> bool:
	return RECT.has_point(at)


static func in_hall(at: Vector2) -> bool:
	return HALL.has_point(at)


## Высота места в уступах: 0 дно гавани, 1 набережная, 2 улицы, 3 верх; на лестнице между ними.
static func ground(at: Vector2) -> float:
	if not RECT.has_point(at):
		return 9.0
	if map == null:
		map = HEIGHT.get_image()
		if map.is_compressed():
			map.decompress()
	return map.get_pixelv(Vector2i(at - O)).r * 255.0 / 80.0


## Сколько воды над местом, в уступах: flow — поверхность в городе, hall — насколько хор затопил свой дом.
static func depth(at: Vector2, flow: float, hall := 0.0) -> float:
	return maxf(flow - ground(at), hall if in_hall(at) else 0.0)


static func wet(at: Vector2, flow: float, hall := 0.0) -> bool:
	return depth(at, flow, hall) > 0.3


static func spots() -> Array:
	var out := [_spot("balcony", "Всплыть к балкону", TOWER + Vector2(-4, 10), 60), _spot("wheel:0", "Опустить воду", WHEEL + Vector2(-26, 12), 58), _spot("wheel:1", "Поднять воду", WHEEL + Vector2(26, 12), 58),
		_spot("store", "Открыть ворота склада", STORE + Vector2(0, 8), 52), _spot("cargo", "Обыскать баржу", BARGE + Vector2(6, 8), 44), _spot("chain", "Осмотреть водолазный колокол", BELL + Vector2(0, 12), 60),
		_spot("rise", "Постучать в колокол", FLOAT + Vector2(0, -44), 70), _spot("fekla", "Поговорить с Фёклой", FEKLA + Vector2(0, 14), 48), _spot("tim", "Поговорить с Тимом", TIM + Vector2(0, 14), 60)]
	for i in VENTS.size():
		if i not in HALL_VENTS:
			out.append(_spot("vent:%d" % i, "Взять пузырь воздуха", VENTS[i] + Vector2(0, 8), 34))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}
