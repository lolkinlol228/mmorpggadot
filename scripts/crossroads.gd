extends RefCounted
## Перекрёсток: второй безопасный город. Стен нет: он вырос там, где сошлись четыре дороги, и живёт с проезжих.
## У восточной дороги двор обозов с водопоем, посередине весы и рынок, у дороги кулачный круг, в тихом углу дома с огородами.
## Земля — art/terrain/layouts.py (cross), постройки — art/buildings/lands.py, works.py, gear.py, edge.py и relics.py, правила дел — cross_host.gd.

const O := Vector2(5520, 3800)
const RECT := Rect2(5520, 3800, 1280, 960)
const BEATEN := "kill:boss_ataman"
const EAST := Rect2(6760, 4226, 40, 84)
const WEST := Rect2(5520, 4226, 40, 84)
const NORTH := Rect2(6118, 3800, 84, 40)
const SOUTH := Rect2(6118, 4720, 84, 40)
const STONE := O + Vector2(744, 536)
const SCALES := O + Vector2(640, 470)
const TABLE := O + Vector2(560, 556)
const RING := O + Vector2(960, 702)
const RING_R := Vector2(88, 56)
const GONG := O + Vector2(846, 650)
const OUT := O + Vector2(830, 702)
const HORSES := [O + Vector2(1046, 394), O + Vector2(1084, 312)]
const CORNERS := [RING + Vector2(-54, 0), RING + Vector2(54, 0)]
const SIGNS := [O + Vector2(236, 436), O + Vector2(588, 176), O + Vector2(694, 770)]      # запад, север, юг
const ROADS := ["Стеклянные пески", "Парящие скалы", "Утонувший город"]
const MASTERS := ["Аглая", "Тихон", "Остап"]
const MARKS := ["ковш", "клещи", "молот"]
const CUPS := [TABLE + Vector2(-24, 16), TABLE + Vector2(0, 16), TABLE + Vector2(24, 16)]
const SLEEVES := [TABLE + Vector2(-46, 2), TABLE + Vector2(46, 2), TABLE + Vector2(0, -44)]
const SLEEVE_NAMES := ["левый рукав", "правый рукав", "шляпу"]
const DECOR := [["exchange", 560, 352], ["arcade", 728, 352], ["city_scales", 640, 470], ["board", 508, 430], ["shell_table", 560, 556],                 # площадь
	["lamp", 498, 380], ["lamp", 782, 380], ["lamp", 498, 562], ["lamp", 782, 562], ["bench", 536, 480], ["bench", 746, 470], ["barrel", 794, 362], ["sacks", 804, 372],
	["stable", 952, 350], ["wagon", 1092, 446], ["wagon_open", 872, 412], ["haybale", 1034, 346], ["haybale", 1050, 356], ["crate", 916, 416], ["barrel", 870, 352],     # двор обозов
	["stands", 962, 624], ["gong", 846, 650], ["sacks", 1062, 640],                                                                                              # кулачный круг
	["house_b", 170, 632], ["house_c", 372, 632], ["house", 458, 634], ["well", 440, 700], ["bench", 400, 690], ["scarecrow", 243, 748], ["fence_long", 136, 706],
	["fence_long", 176, 706], ["fence_long", 270, 706], ["fence_long", 310, 706], ["fence_long", 350, 706], ["haybale", 92, 740], ["cart", 540, 690],               # дома и огороды
	["signpost", 236, 436], ["signpost", 588, 176], ["signpost", 694, 770], ["signpost", 1180, 438]]
const BODY := {"exchange": [Rect2(-48, -25, 94, 22)], "arcade": [Rect2(-54, -20, 114, 21)], "city_scales": [Rect2(-34, -18, 64, 16)], "stable": [Rect2(-64, -25, 126, 22)],
	"stands": [Rect2(-62, -26, 124, 24)], "gong": [Rect2(-16, -4, 32, 4)], "shell_table": [Rect2(-34, -13, 68, 11)], "wagon": [Rect2(-40, -16, 60, 13)], "wagon_open": [Rect2(-40, -16, 60, 13)],
	"house_b": [Rect2(-34, -24, 62, 22)], "house_c": [Rect2(-31, -24, 58, 22)], "well": [Rect2(-14, -12, 28, 12)], "board": [Rect2(-14, -5, 28, 5)], "lamp": [Rect2(-3, -4, 6, 4)], "bench": [Rect2(-12, -6, 24, 5)]}
const LABELS := [["Меняльный дом", 548, 236], ["Торговый ряд", 728, 274], ["Городские весы", 640, 380], ["Двор обозов", 952, 262], ["Кулачный круг", 962, 552], ["Водопой", 1135, 176]]
# имя, дело, x, y, рисунок
const NPCS := [["Агата", "весовщица", 690, 474, "agata"], ["Бруно", "хранитель", 528, 376, "bruno"], ["Зарина", "торговка", 690, 378, "zarina"], ["Лис", "напёрсточник", 560, 529, "lis"],
	["Марта", "хозяйка круга", 812, 668, "marta"], ["Савва", "конюх", 996, 384, "savva"]]


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	z.regions.append({"id": "cross", "name": "Перекрёсток", "sub": "безопасный город · рынок, весы, кулачный круг", "rect": _a(RECT)})
	for e in z.exits:
		if e.id == "tract_w":
			e.merge({"locked": false, "to": [EAST.position.x - 40, EAST.get_center().y], "min_level": 15, "label": "Перекрёсток · город", "need": BEATEN,
				"why": "Перевал держит Атаман. Победи его, и дорога откроется."}, true)
	z.exits.append({"id": "cross_e", "region": "cross", "rect": _a(EAST), "side": "right", "to": [5592, 3190], "label": "Западный тракт · ур. 15–17"})
	z.exits.append({"id": "cross_w", "region": "cross", "rect": _a(WEST), "side": "left", "to": null, "locked": true, "label": "Стеклянные пески · ур. 17+ · ещё строится"})
	z.exits.append({"id": "cross_n", "region": "cross", "rect": _a(NORTH), "side": "top", "to": null, "locked": true, "label": "Парящие скалы · ещё строится"})
	z.exits.append({"id": "cross_s", "region": "cross", "rect": _a(SOUTH), "side": "bottom", "to": null, "locked": true, "label": "Утонувший город · ещё строится"})
	for l in LABELS:
		z.labels.append([l[0], O.x + l[1], O.y + l[2]])
	for n in NPCS:
		z.npcs.append([n[0], n[1], O.x + n[2], O.y + n[3], n[4], "down"])
	for s in [["bank", "Хранилище Бруно", 560, 366, 44], ["shop", "Лавка Зарины", 690, 392, 58], ["market", "Рынок", 752, 366, 44], ["board", "Доска заказов", 508, 440, 40]]:
		z.interact.append({"kind": s[0], "label": s[1], "x": O.x + s[2], "y": O.y + s[3], "h": s[4]})
	for d in DECOR:
		var at := O + Vector2(d[1], d[2])
		if BODY.has(d[0]):
			data.props.append({"k": d[0], "x": at.x, "y": at.y})
		else:
			preload("res://scripts/new_lands.gd").place(data, d[0], at)
		for r: Rect2 in BODY.get(d[0], []):
			data.rects.append([at.x + r.position.x, at.y + r.position.y, r.size.x, r.size.y])
	for h in HORSES:
		data.rects.append([h.x - 20, h.y - 9, 40, 8])
	for p in fence():                                            # ограда круга, вход с запада
		data.circles.append([p.x, p.y, 4])


static func _a(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


## Частые точки ограды: сквозь верёвки не пройти, проход слева.
static func fence() -> Array:
	var out := []
	for i in 72:
		var a := TAU * i / 72.0
		if absf(angle_difference(a, PI)) > 0.24:
			out.append(RING + Vector2(cos(a) * (RING_R.x + 5.0), sin(a) * (RING_R.y + 5.0)))
	return out


static func inside(at: Vector2) -> bool:
	return RECT.has_point(at)


static func in_ring(at: Vector2, grow := 0.0) -> bool:
	return ((at - RING) / (RING_R + Vector2(grow, grow))).length() <= 1.0


## Какой мастер ушёл какой дорогой: номер мастера для запада, севера и юга.
static func masters(world_seed: int) -> Array:
	var all := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
	return all[absi(world_seed * 7 + 3) % all.size()]


## Знаки на столбах сначала: все не на месте.
static func scrambled(world_seed: int) -> Array:
	return masters(world_seed).map(func(m): return (m + 1) % 3)


static func spots() -> Array:
	var out := [_spot("gong", "Ударить в гонг: поединок", GONG + Vector2(0, 12), 40), _spot("bout", "Бой с наёмником", O + Vector2(812, 682), 58),
		_spot("shell", "Сыграть в напёрстки", TABLE + Vector2(0, 16), 60), _spot("ledger", "Поговорить с Агатой", O + Vector2(690, 490), 58),
		_spot("tell:0", "Поговорить с Саввой", O + Vector2(996, 400), 58), _spot("tell:1", "Поговорить с Мартой", O + Vector2(786, 672), 40),
		_spot("tell:2", "Поговорить с Бруно", O + Vector2(520, 392), 58)]
	for i in 3:
		out.append(_spot("cup:%d" % i, ["Левый стакан", "Средний стакан", "Правый стакан"][i], CUPS[i], 36))
		out.append(_spot("sleeve:%d" % i, "Схватить за " + SLEEVE_NAMES[i], SLEEVES[i], 30 if i < 2 else 42))
		out.append(_spot("mark:%d" % i, "Повернуть знак", SIGNS[i] + Vector2(0, 12), 44))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}
