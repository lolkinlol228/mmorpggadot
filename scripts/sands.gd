extends RefCounted
## Стеклянные пески (ур. 17–20). Дорогу проложили стекловары: белый песок копали в карьере, плавили печью из больших зеркал,
## стекло везли на восток. Звон сплавил пустыню: стоянка каравана с колодцем ушла под лист стекла, большая дюна застыла стеной.
## Люди режут теперь готовое стекло и собирают им росу: другой воды нет. Правило места: днём на солнце жар, спасают тень и роса.
## Земля — art/terrain/layouts.py (sands) и sand.py, постройки — art/buildings/lands.py, works.py, gear.py, edge.py и relics.py, правила — sands_host.gd.

const O := Vector2(4860, 5140)
const RECT := Rect2(4860, 5140, 2400, 1160)
const NEED := "secret:masters"
const EAST := Rect2(7220, 5658, 40, 84)
const STONE := O + Vector2(1000, 374)                      # камня не видно, пока спит: только его отражение в стекле
const BOSS := O + Vector2(420, 330)
const RING := Vector2(206, 142)                            # площадка печи
const MIRRORS := [O + Vector2(238, 286), O + Vector2(330, 214), O + Vector2(512, 214), O + Vector2(604, 286)]
const ARCHES := [O + Vector2(230, 946), O + Vector2(345, 946), O + Vector2(460, 946), O + Vector2(575, 946)]
const BURIED := O + Vector2(1800, 790)                     # сквозь стекло виден колодец
const ZAHRA := O + Vector2(1090, 850)
const DEW := [O + Vector2(2076, 498), O + Vector2(1010, 916)]     # рососборники
const TWINS := [O + Vector2(2148, 512), O + Vector2(2214, 512)]
# тень: x, y, rx, ry; навесы, стены и глыбы
const SHADE := [[2184, 488, 58, 26], [1254, 812, 34, 22], [395, 958, 270, 18], [1262, 906, 30, 14], [996, 834, 40, 16], [430, 236, 34, 16], [1500, 160, 120, 20], [1716, 820, 40, 16], [1884, 896, 40, 16], [700, 566, 16, 10]]
# вид, x, y, уровень, сколько, радиус
const CAMPS := [["scorpion", 1960, 690, 17, 2, 50], ["scorpion", 1640, 470, 17, 2, 50], ["glass_double", 1780, 880, 18, 2, 70], ["scorpion", 1920, 930, 18, 2, 50], ["glass_double", 2110, 760, 17, 1, 40],
	["scorpion", 1400, 330, 18, 2, 46], ["scorpion", 1600, 300, 18, 2, 46], ["glass_double", 1370, 850, 18, 2, 50], ["glass_double", 1010, 430, 18, 1, 40],
	["scorpion", 760, 720, 19, 3, 60], ["glass_double", 700, 400, 19, 2, 46], ["glass_double", 400, 1040, 19, 2, 90], ["scorpion", 180, 620, 19, 3, 60], ["boss_mirror", 420, 330, 20, 1, 20]]
const DECOR := [["signpost", 2292, 530], ["sand_shade", 2180, 506], ["dew_trap", 2070, 484], ["sacks", 2246, 498], ["barrel", 2112, 508],                          # последний навес
	["way_pole", 2330, 602], ["way_pole", 2010, 548], ["way_pole", 1836, 544], ["way_pole", 1560, 550], ["way_pole", 1300, 614], ["way_pole", 1006, 540], ["way_pole", 700, 536], ["way_pole", 560, 540],
	["sunk_wagon", 1700, 812], ["sunk_wagon", 1870, 890], ["well", 1800, 770], ["glass_spikes", 1950, 842], ["glass_spikes", 1640, 900],                          # старая стоянка под стеклом
	["quarry_crane", 1436, 212], ["sacks", 1552, 262], ["sacks", 1570, 270], ["crate", 1460, 330], ["cart", 1594, 236], ["glass_panes", 1352, 392],                 # карьер
	["dune_house", 966, 820], ["dune_house", 1240, 910], ["glassworks", 1196, 818], ["dew_trap", 1010, 902], ["glass_panes", 1138, 926], ["crate", 1150, 818], ["bench", 1040, 834], ["glass_panes", 906, 846],   # двор стекловаров
	["crucible", 420, 232], ["sun_mirror_l", 238, 286], ["sun_mirror_l", 330, 214], ["sun_mirror_r", 512, 214], ["sun_mirror_r", 604, 286], ["glass_spikes", 208, 440], ["glass_spikes", 640, 420]]        # солнечная печь
const LABELS := [["Последний навес", 2180, 410], ["Старая стоянка", 1790, 700], ["Карьер белого песка", 1500, 118], ["Двор стекловаров", 1096, 690], ["Солнечная печь", 420, 156], ["Стена мастера", 402, 868]]
const BODY := {"sand_shade": [Rect2(-42, -3, 5, 4), Rect2(-2, -3, 5, 4), Rect2(38, -3, 5, 4)], "dew_trap": [Rect2(-42, -20, 82, 20)], "sunk_wagon": [Rect2(-40, -18, 76, 17)], "dune_house": [Rect2(-38, -24, 66, 22), Rect2(8, -30, 26, 8)],
	"glassworks": [Rect2(-60, -22, 56, 20), Rect2(-4, -14, 48, 8)], "glass_panes": [Rect2(-24, -8, 46, 7)], "crucible": [Rect2(-20, -16, 42, 15)], "sun_mirror_l": [Rect2(-18, -9, 36, 8)], "sun_mirror_r": [Rect2(-18, -9, 36, 8)],
	"way_pole": [Rect2(-5, -4, 9, 5)], "quarry_crane": [Rect2(-38, -12, 32, 9)], "well": [Rect2(-14, -12, 28, 12)], "bench": [Rect2(-12, -6, 24, 5)]}
# жилы в срезе карьера, солнечный кварц у брызг, сухоцвет
const NODES := [["vein_cobalt", "ore", "cobalt_ore", "Кобальтовая руда", [[1340, 214], [1660, 246], [900, 260]]], ["herb", "herb", "moonflower", "Луноцвет", [[2060, 930], [1180, 1030], [820, 690]]],
	["herb", "herb", "frostleaf", "Морозник", [[1720, 330], [120, 540]]]]
const NPCS := [["Захра", "стекловар", 1090, 850, "zahra"]]


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	z.regions.append({"id": "sands", "name": "Стеклянные пески", "sub": "ур. 17–20 · жар, скорпионы, Зеркальный", "rect": _a(RECT)})
	for e in z.exits:
		if e.id == "cross_w":
			e.merge({"locked": false, "to": [EAST.position.x - 34, EAST.get_center().y], "min_level": 16, "label": "Стеклянные пески · ур. 17–20", "need": NEED,
				"why": "Савва не пускает в пустыню наугад. Сначала узнай, какой мастер ушёл этой дорогой."}, true)
	z.exits.append({"id": "sands_e", "region": "sands", "rect": _a(EAST), "side": "right", "to": [5596, 4268], "label": "Перекрёсток · город"})
	for c in CAMPS:
		z.camps.append({"kind": c[0], "x": O.x + c[1], "y": O.y + c[2], "level": c[3], "n": c[4], "r": c[5], "leader": ""})
	for l in LABELS:
		z.labels.append([l[0], O.x + l[1], O.y + l[2]])
	for n in NPCS:
		z.npcs.append([n[0], n[1], O.x + n[2], O.y + n[3], n[4], "down"])
	for n in NODES:
		for at in n[4]:
			z.nodes.append({"id": "sands_%d_%d" % [at[0], at[1]], "sprite": n[0], "res": n[1], "yield_base": n[2], "label": n[3], "tier": 3, "x": O.x + at[0], "y": O.y + at[1]})
	for d in DECOR:
		var at := O + Vector2(d[1], d[2])
		if BODY.has(d[0]):
			data.props.append({"k": d[0], "x": at.x, "y": at.y})
		else:
			preload("res://scripts/new_lands.gd").place(data, d[0], at)
		for r: Rect2 in BODY.get(d[0], []):
			data.rects.append([at.x + r.position.x, at.y + r.position.y, r.size.x, r.size.y])


static func _a(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


static func inside(at: Vector2) -> bool:
	return RECT.has_point(at)


static func shaded(at: Vector2) -> bool:
	var v := at - O
	return SHADE.any(func(s): return Vector2((v.x - s[0]) / s[2], (v.y - s[1]) / s[3]).length() <= 1.0)


static func in_ring(at: Vector2, grow := 0.0) -> bool:
	return ((at - BOSS) / (RING + Vector2(grow, grow))).length() <= 1.0


static func spots() -> Array:
	var out := []
	for i in DEW.size():
		out.append(_spot("dew:%d" % i, "Напиться росы", DEW[i], 44))
	for i in TWINS.size():
		out.append(_spot("twin:%d" % i, "Расспросить", TWINS[i] + Vector2(-10, 10), 56))
		out.append(_spot("trust:%d" % i, "Признать настоящим", TWINS[i] + Vector2(12, 24), 70))
	for i in ARCHES.size():
		out.append(_spot("arch:%d" % i, "Постучать в камень", ARCHES[i] + Vector2(0, 12), 52))
	out.append(_spot("buried", "Заглянуть в стекло", BURIED, 30))
	out.append(_spot("zahra", "Поговорить с Захрой", ZAHRA + Vector2(0, 12), 46))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}
