extends RefCounted
## Гнилые топи (ур. 14–16): чёрная вода, трясина и сухая дорога между ними. Земля — art/terrain/layouts.py и bog.py (swamp).
## Правило места — «удача наоборот»: критический удар выходит слабым, зато следующий бьёт сильно («назло»).
## Трясина вяжет, выбраться помогают кочки и рывок. В топи тонут: герой возвращается на берег и теряет здоровье.
## Вход из Волчьего леса открыт победившему Стража, короткая тропа к озеру — тому, кто вывел дозорного.

const ORIGIN := Vector2(4760, 1440)
const RECT := Rect2(4760, 1440, 1440, 1200)
const MIN_LEVEL := 13
const BEATEN := "kill:warden"
const SAVED := "secret:brother"
const WEST_GATE := Rect2(4760, 2120, 40, 80)
const FOREST_GATE := Rect2(4660, 2160, 40, 80)           # край Дальнего бора, раньше здесь был завал
const FOREST_PATH := [Vector2(4560, 2215), Vector2(4640, 2204), Vector2(4700, 2200)]
const SOUTH_GATE := Rect2(5900, 2600, 80, 40)
const LAKE_GATE := Rect2(5210, 3360, 40, 80)             # восточный берег Тихого озера
const LAKE_PATH := [Vector2(4910, 3200), Vector2(4970, 3240), Vector2(5080, 3270), Vector2(5150, 3360), Vector2(5250, 3400)]
const STONE := Vector2(5010, 2110)
const BOSS := Vector2(5950, 1775)
const MIRE_SLOW := 0.55
const CELL := 8.0
const BAD := 0.5                                         # во столько слабее «удачный» удар в топях
# гать к островку дозорного: четыре доски, а дальше настил кладёт он сам
const GAT := [Vector2(5784, 2448), Vector2(5922, 2424)]
const GAT_BACK := [Vector2(5950, 2446), Vector2(5944, 2532)]
const PLANKS := 4
const GAT_WIDE := 13.0
# вид, x, y, уровень, сколько, радиус (местные координаты)
const CAMPS := [["leech", 620, 520, 14, 4, 60], ["leech", 480, 800, 14, 4, 60], ["leech", 760, 770, 14, 3, 50], ["leech", 1130, 640, 15, 5, 70], ["leech", 700, 1030, 15, 4, 60],
	["bogman", 330, 420, 14, 2, 46], ["bogman", 880, 450, 14, 2, 46], ["bogman", 960, 700, 15, 3, 60], ["bogman", 440, 1080, 15, 3, 50], ["bogman", 960, 200, 15, 2, 46],
	["bogman", 1320, 1010, 16, 2, 40], ["leech", 890, 930, 15, 3, 46], ["boss_bog_mother", 1190, 335, 16, 1, 20]]
const DECOR := [["pillar_broken", 292, 176], ["pillar", 330, 150], ["pillar_broken", 470, 150], ["pillar", 508, 178], ["fence_long", 300, 262], ["cart", 470, 250], ["barrel", 356, 168], ["crate", 372, 172],
	["signpost", 196, 676], ["signpost", 592, 668], ["campfire0", 160, 900], ["sacks", 186, 890], ["crate", 250, 905], ["fence_long", 250, 990], ["cart", 1010, 390]]
const LABELS := [["Гнилые топи", 150, 640], ["Старая усадьба", 400, 130], ["Лагерь дозорных", 215, 880], ["Поляна Матки", 1190, 230], ["Чёрная топь", 1090, 930]]
# руда, дерево и травы: болотное железо растёт только здесь
const NODES := [["vein_rich", "ore", "bog_iron", "Болотное железо", [[250, 1010], [1290, 690], [560, 250], [1360, 480]]], ["herb", "herb", "moonflower", "Луноцвет", [[700, 215]]],
	["herb", "herb", "frostleaf", "Морозник", [[1080, 760], [330, 640]]]]

static var _mud := PackedByteArray()                     # 0 — сухо, 1 — трясина, 2 — топь
static var _cols := 0
static var laid := 0                                     # сколько досок настила лежит; пишут bog_host.gd и bog_view.gd
static var back := false                                 # лежит ли вторая половина, от островка на юг


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	z.regions.append({"id": "swamp", "name": "Гнилые топи", "sub": "ур. 14–16 · пиявки, болотники, удача наоборот", "rect": _a(RECT)})
	for e in z.exits:
		if e.id == "forest_e":
			e.merge({"locked": false, "rect": _a(FOREST_GATE), "to": [4830, 2158], "min_level": MIN_LEVEL, "label": "Гнилые топи · ур. 14–16",
				"need": BEATEN, "why": "Болотные огни сбивают с дороги. Она откроется, когда ты победишь Колокольного Стража."}, true)
	z.exits.append({"id": "swamp_w", "region": "swamp", "rect": _a(WEST_GATE), "side": "left", "to": [4630, 2205], "label": "Волчий лес · Дальний бор"})
	z.exits.append({"id": "swamp_s", "region": "swamp", "rect": _a(SOUTH_GATE), "side": "bottom", "to": [5180, 3385], "label": "Тихое озеро", "need": SAVED,
		"why": "Тропу затянуло. Её знает дозорный с островка в Чёрной топи."})
	z.exits.append({"id": "lake_e", "region": "lake", "rect": _a(LAKE_GATE), "side": "right", "to": [5940, 2570], "min_level": MIN_LEVEL, "label": "Гнилые топи · короткий путь",
		"need": SAVED, "why": "Тропа уходит в трясину. Её знает дозорный, что пропал в топях."})
	z.roads.append(FOREST_PATH.map(func(v): return [v.x, v.y]))
	z.roads.append(LAKE_PATH.map(func(v): return [v.x, v.y]))
	for c in CAMPS:
		z.camps.append({"kind": c[0], "x": ORIGIN.x + c[1], "y": ORIGIN.y + c[2], "level": c[3], "n": c[4], "r": c[5], "leader": ""})
	for l in LABELS:
		z.labels.append([l[0], ORIGIN.x + l[1], ORIGIN.y + l[2]])
	for n in NODES:
		for at in n[4]:
			z.nodes.append({"id": "swamp_%d_%d" % [at[0], at[1]], "sprite": n[0], "res": n[1], "yield_base": n[2], "label": n[3], "tier": 3, "x": ORIGIN.x + at[0], "y": ORIGIN.y + at[1]})
	for d in DECOR:
		preload("res://scripts/new_lands.gd").place(data, d[0], ORIGIN + Vector2(d[1], d[2]))
	_load()


static func _a(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


static func _load() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/world/terrain.json")).swamp
	_cols = int(RECT.size.x / CELL)
	_mud = PackedByteArray()
	_mud.resize(_cols * int(RECT.size.y / CELL))
	for row in [["mire", 1], ["deep", 2]]:
		for b in raw[row[0]]:
			for y in range(int(b[1] / CELL), int((b[1] + b[3]) / CELL)):
				for x in range(int(b[0] / CELL), int((b[0] + b[2]) / CELL)):
					_mud[y * _cols + x] = row[1]


## Деревья рельефа ставятся позже install: тропы и старый завал расчищаем после них.
static func clear(data: Dictionary) -> void:
	preload("res://scripts/atlas.gd").drop(data, func(p):
		var at := Vector2(p.x, p.y)
		return (at.x > 4600.0 and at.x < 4704.0 and at.y > 2130.0 and at.y < 2262.0 and p.k != "signpost") or (_near_path(at) and (str(p.k).begins_with("pine") or p.k in ["bush", "bush_berry", "rock", "log", "stump", "deadtree", "oak", "birch"])))
	data.rects = data.rects.filter(func(r): return not (r[0] == 4634 and r[1] > 2130 and r[1] < 2240))


static func _near_path(p: Vector2) -> bool:
	for path in [FOREST_PATH, LAKE_PATH]:
		for i in path.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1]).distance_to(p) < 32.0:
				return true
	return false


## Что под ногами: 0 — сухо, 1 — трясина, 2 — топь. Настил через топь держит как суша.
static func mud(at: Vector2) -> int:
	if not RECT.has_point(at) or _mud.is_empty():
		return 0
	var c := Vector2i((at - ORIGIN) / CELL)
	var v := int(_mud[c.y * _cols + c.x])
	if v == 2 and (_on(at, GAT, float(laid) / PLANKS) or (back and _on(at, GAT_BACK, 1.0))):
		return 0
	return v


static func _on(at: Vector2, line: Array, part: float) -> bool:
	if part <= 0.0:
		return false
	var a: Vector2 = line[0]
	return Geometry2D.get_closest_point_to_segment(at, a, a.lerp(line[1], part)).distance_to(at) <= GAT_WIDE


static func in_swamp(at: Vector2) -> bool:
	return RECT.has_point(at)


## Можно ли герою пройти через выход: ворота помнят, что он сделал.
static func allowed(p: Dictionary, e: Dictionary) -> bool:
	return str(e.get("need", "")) == "" or e.need in p.get("firsts", [])


## «Удача наоборот»: критический удар выходит слабым и копит злость, следующий бьёт сильно наверняка.
## Возвращает [критический ли удар, множитель].
static func luck(p: Dictionary, crit: bool) -> Array:
	if not in_swamp(p.pos):
		p.erase("spite")
		return [crit, 1.0]
	if p.get("spite", false):
		p.erase("spite")
		return [true, 1.0]
	if crit:
		p.spite = true
		return [false, BAD]
	return [false, 1.0]
