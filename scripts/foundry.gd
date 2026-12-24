extends RefCounted
## Литейная (ур. 24–26): здесь льют колокол. Всё стоит по ходу работы, металл течёт с севера на юг сам.
## Верх: руду везут из штольни к печам, рядом мехи. Двор: печи, главный жёлоб, заслонки и малые формы. Запад: глина, лепка, сушка.
## Восток: детали идут под прессы и на сборку. Юг: яма, в ней стоит форма колокола и заперся Северин.
## Земля — art/terrain/foundry.py, постройки — art/buildings/hearth.py и casting.py, правила — foundry_host.gd.

const O := Vector2(30, 1490)
const RECT := Rect2(O, Vector2(1620, 1360))
const NEED := "secret:third_master"                        # к третьему мастеру не дойти без первых двух
const DUCT := Vector2(5400 + 1020, 60 + 1118)               # воздуховод на подъёмном острове Парящих скал: он дул в мехи
const DUCT_IN := Rect2(6400, 1168, 40, 24)
const DUCT_OUT := Rect2(200, 1666, 40, 24)
const BOSS := O + Vector2(760, 1180)
const PIT := Rect2(450, 2542, 680, 264)                     # пол ямы
const GATE := Rect2(1006, 2484, 68, 14)                     # решётка над спуском
const STONE := O + Vector2(300, 262)
const TAP := O + Vector2(712, 546)
const BROTHER := O + Vector2(118, 716)
const PLANS := O + Vector2(1296, 384)
const SHIFT := O + Vector2(592, 196)
const ANVIL := O + Vector2(690, 1286)
const BELL := O + Vector2(760, 1200)
const IV := O + Vector2(822, 1216)
const TOWN_BELL := Vector2(832, 1112)                      # угол площади Брода у костра Ива, старого звонаря: сюда привозят колокол или его осколки
# жёлоб: где стоят заслонки и куда из каждой уходит металл — прямо или в отвод
const GATES := [O + Vector2(760, 644), O + Vector2(950, 672), O + Vector2(760, 728), O + Vector2(580, 764), O + Vector2(760, 822)]
const FORK := [["g2", "g1"], ["parts", "pigs"], ["g4", "g3"], ["weight", "corner"], ["pit", "drain"]]
const SIDE := ["l", "l", "r", "r", "l"]                     # с какой стороны жёлоба стоит колесо
const ENDS := {"parts": O + Vector2(1112, 690), "pigs": O + Vector2(1050, 790), "weight": O + Vector2(432, 806), "corner": O + Vector2(590, 846), "drain": O + Vector2(900, 852), "pit": O + Vector2(760, 986)}
const SPOUT := O + Vector2(760, 520)
const LANES := [Rect2(454, 2542, 256, 260), Rect2(710, 2542, 160, 260), Rect2(870, 2542, 256, 260)]    # три русла ямы
const PRESSES := [O + Vector2(520, 1190), O + Vector2(980, 1220)]
const YARD := O + Vector2(1370, 1140)                       # сборка: отсюда выходят машины
# вид, x, y, уровень, сколько, радиус
const CAMPS := [["founder", 640, 250, 24, 2, 40], ["founder", 1060, 260, 24, 2, 40], ["furnace_machine", 860, 230, 24, 1, 20], ["founder", 500, 660, 25, 2, 40], ["founder", 1060, 560, 25, 2, 36],
	["founder", 230, 1000, 25, 3, 46], ["furnace_machine", 1350, 820, 25, 1, 24], ["furnace_machine", 1250, 1160, 25, 1, 28], ["furnace_machine", 1460, 1220, 25, 2, 36], ["founder", 1380, 960, 25, 2, 30], ["boss_severin", 760, 1160, 26, 1, 8]]
const DECOR := [["wind_duct", 190, 186], ["bellows", 350, 196], ["lamp", 276, 200], ["bench", 440, 240],                                                      # мехи и воздуховод
	["barrack", 620, 196], ["bench", 560, 214], ["barrel", 694, 204], ["lamp", 540, 216],                                                                      # казарма смены
	["adit", 1150, 122], ["coal_heap", 1030, 222], ["ore_heap", 1246, 232], ["ore_cart", 900, 332], ["ore_cart", 1150, 250], ["drawing_house", 1300, 384],      # штольня, рельсы, чертёжная
	["furnace_dead", 500, 534], ["furnace_lit", 760, 534], ["furnace_lit", 1020, 534], ["tap_bell", 712, 546], ["pig_stack", 1130, 872], ["pig_stack", 1160, 590],  # литейный двор
	["bell_scrap", 246, 566], ["flawed_bell", 92, 700], ["mold_kiln", 98, 920], ["mold_bench", 262, 846], ["sacks", 60, 1000], ["barrel", 288, 880],           # формовочная
	["press", 1300, 722], ["press", 1450, 722], ["pig_stack", 1240, 830], ["crate", 1550, 600], ["crate", 1530, 612], ["lamp", 1220, 600],                     # прессы
	["machine_shell", 1270, 1050], ["machine_shell2", 1480, 1080], ["machine_shell", 1360, 1240], ["crate", 1560, 960], ["lamp", 1420, 930],                    # сборка
	["press", 520, 1190], ["press", 980, 1220], ["cast_anvil", 690, 1290]]                                                                                          # яма
const LABELS := [["Мехи", 350, 92], ["Казарма", 620, 110], ["Штольня", 1150, 40], ["Чертёжная", 1300, 262], ["Формовочная", 180, 470], ["Литейный двор", 760, 590], ["Кузня", 1390, 560], ["Сборка", 1370, 980], ["Яма колокола", 760, 1072]]
const BODY := {"wind_duct": [Rect2(-40, -30, 26, 24), Rect2(14, -30, 26, 24), Rect2(-40, -44, 80, 16)], "bellows": [Rect2(-54, -34, 108, 28)], "barrack": [Rect2(-54, -36, 108, 28)], "adit": [Rect2(-44, -44, 88, 30)],
	"coal_heap": [Rect2(-26, -16, 52, 12)], "ore_heap": [Rect2(-28, -18, 56, 14)], "ore_cart": [Rect2(-16, -16, 32, 12)], "drawing_house": [Rect2(-34, -36, 68, 26)],
	"furnace_dead": [Rect2(-30, -40, 60, 24)], "furnace_lit": [Rect2(-30, -40, 60, 24)], "tap_bell": [Rect2(-10, -8, 20, 6)], "pig_stack": [Rect2(-18, -20, 36, 16)],
	"bell_scrap": [Rect2(-34, -18, 68, 12)], "flawed_bell": [Rect2(-26, -28, 52, 18)], "mold_kiln": [Rect2(-48, -34, 96, 24)], "mold_bench": [Rect2(-22, -18, 44, 14)],
	"press": [Rect2(-38, -36, 14, 24), Rect2(24, -36, 14, 24)], "cast_anvil": [Rect2(-12, -12, 24, 8)], "machine_shell": [Rect2(-24, -22, 48, 14)], "machine_shell2": [Rect2(-24, -22, 48, 14)]}
const NODES := [["vein_cobalt", "ore", "cobalt_ore", "Кобальтовая руда", [[1330, 150], [1430, 190], [960, 140]]],
	["bronze_waste", "ore", "guild_bronze", "Бракованная отливка", [[262, 716], [92, 1096], [984, 868]], 4]]      # у битых колоколов, на свалке старых форм у карьера, под сливом
const NPCS := [["Тиль", "глухой литейщик", 118, 716, "til"]]


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	preload("res://scripts/atlas.gd").drop(data, func(p): return RECT.has_point(Vector2(p.x, p.y)))     # под цехом лежала полоса старого леса
	z.regions.append({"id": "foundry", "name": "Литейная", "sub": "ур. 24–26 · печи, отливка, Северин", "rect": _a(RECT)})
	z.exits.append({"id": "sky_duct", "region": "sky", "rect": _a(DUCT_IN), "side": "top", "to": [220, 1712], "min_level": 23, "label": "Литейная · ур. 24–26", "need": NEED,
		"why": "Старый воздуховод заперт на три замка. Каждый мастер Литейной хранит свой ключ: найди всех троих."})
	z.exits.append({"id": "foundry_duct", "region": "foundry", "rect": _a(DUCT_OUT), "side": "top", "to": [DUCT.x, DUCT.y + 34], "label": "Парящие скалы"})
	for c in CAMPS:
		z.camps.append({"kind": c[0], "x": O.x + c[1], "y": O.y + c[2], "level": c[3], "n": c[4], "r": c[5], "leader": ""})
	for l in LABELS:
		z.labels.append([l[0], O.x + l[1], O.y + l[2]])
	for n in NPCS:
		z.npcs.append([n[0], n[1], O.x + n[2], O.y + n[3], n[4], "down"])
	for n in NODES:
		for at in n[4]:
			z.nodes.append({"id": "foundry_%d_%d" % [at[0], at[1]], "sprite": n[0], "res": n[1], "yield_base": n[2], "label": n[3], "tier": n[5] if n.size() > 5 else 3, "x": O.x + at[0], "y": O.y + at[1]})
	for d in DECOR:
		_put(data, d[0], O + Vector2(d[1], d[2]))
	_put(data, "wind_duct", DUCT)


static func _put(data: Dictionary, kind: String, at: Vector2) -> void:
	if not BODY.has(kind):
		preload("res://scripts/new_lands.gd").place(data, kind, at)
		return
	data.props.append({"k": kind, "x": at.x, "y": at.y})
	for r: Rect2 in BODY[kind]:
		data.rects.append([at.x + r.position.x, at.y + r.position.y, r.size.x, r.size.y])


static func _a(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


static func inside(at: Vector2) -> bool:
	return RECT.has_point(at)


static func in_pit(at: Vector2) -> bool:
	return PIT.grow(6.0).has_point(at)


## Северин не выходит из ямы: там форма и всё, что ему нужно.
static func hold(at: Vector2) -> Vector2:
	return at.clamp(PIT.position + Vector2(34, 40), PIT.end - Vector2(34, 16))


## Цепи под полом: какое ещё колесо повернётся вместе с этим, или -1. Цепи не замыкаются в круг, поэтому собрать можно любой путь.
static func chains(world_seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 53 + 11
	var order := [0, 1, 2, 3, 4]
	for i in range(4, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: int = order[i]
		order[i] = order[j]
		order[j] = keep
	var out := [-1, -1, -1, -1, -1]
	for i in range(1, 5):
		out[order[i]] = order[rng.randi_range(0, i - 1)]
	return out


## Куда придёт металл при таких заслонках.
static func route(turned: Array) -> String:
	var at := "g0"
	while at.begins_with("g"):
		var i := int(at.substr(1))
		at = FORK[i][int(turned[i])]
	return at


static func point(id: String) -> Vector2:
	return ENDS[id] if ENDS.has(id) else GATES[int(id.substr(1))]


static func spots() -> Array:
	var out := [_spot("tap", "Дать плавку", TAP + Vector2(0, 12), 44), _spot("til", "Поговорить с Тилем", BROTHER + Vector2(0, 14), 48), _spot("plans", "Осмотреть чертежи", PLANS + Vector2(-8, 14), 60),
		_spot("shift", "Прочесть доску смены", SHIFT + Vector2(0, 16), 60), _spot("fate", "Решить судьбу колокола", BELL + Vector2(0, 16), 70), _spot("ivbell", "Поговорить с Ивом", IV + Vector2(0, 14), 48)]
	for i in GATES.size():
		out.append(_spot("gate:%d" % i, "Повернуть колесо", GATES[i] + Vector2(-14 if SIDE[i] == "l" else 14, 14), 46))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}
