extends RefCounted
## Западный тракт (ур. 15–17): застава, постоялый двор с полем, мост, каменоломня с причалом и дорога по полке над ущельем.
## Земля — art/terrain/layouts.py (tract), постройки — art/buildings/lands.py и edge.py.
## Правило места: засады. Разбойники сидят в кустах у дороги; кто заметил куст первым и ткнул в него, застанет их врасплох (tract_host.gd).

const ORIGIN := Vector2(5520, 2720)
const RECT := Rect2(5520, 2720, 2320, 1000)
const MIN_LEVEL := 14
const BEATEN := "kill:boss_bog_mother"
const TOWN_GATE := Rect2(7800, 3200, 40, 90)
const CROSS_GATE := Rect2(5520, 3146, 40, 88)            # за перевалом Перекрёсток, его ещё строят
const STONE := ORIGIN + Vector2(752, 452)
const BOSS := ORIGIN + Vector2(310, 474)
const PASS := Rect2(5560, 3105, 620, 190)                # полка, на которой дерётся Атаман
# вид, x, y, уровень, сколько, радиус (местные координаты)
const CAMPS := [["shield_bandit", 1640, 430, 15, 2, 40], ["bow_bandit", 1580, 640, 15, 2, 36], ["bow_bandit", 1812, 660, 15, 2, 40], ["shield_bandit", 1260, 540, 15, 2, 46], ["bow_bandit", 1200, 460, 15, 1, 30],
	["shield_bandit", 1110, 300, 16, 3, 60], ["bow_bandit", 1190, 270, 16, 2, 40], ["shield_bandit", 850, 800, 16, 3, 50], ["bow_bandit", 790, 770, 16, 2, 40],
	["bow_bandit", 450, 210, 16, 3, 50], ["shield_bandit", 640, 540, 16, 2, 40], ["bow_bandit", 1700, 540, 15, 1, 30], ["boss_ataman", 310, 474, 17, 1, 20]]
const DECOR := [["toll_booth", 2140, 492], ["toll_bar", 2098, 566], ["signpost", 2208, 492], ["barrel", 2168, 494], ["sacks", 2182, 500],                       # застава
	["inn", 1850, 396], ["haybale", 1972, 402], ["haybale", 1988, 412], ["barrel", 1758, 402], ["barrel", 1746, 410], ["crate", 1770, 408], ["cart", 1760, 474], ["scarecrow", 1817, 742],     # двор и поле
	["fence_long", 1712, 676], ["fence_long", 1752, 676], ["fence_long", 1880, 676], ["fence_long", 1920, 676],
	["quarry_crane", 1090, 226], ["cut_stones", 1172, 232], ["cut_stones", 1030, 330], ["crate", 1206, 322], ["cut_stones", 1372, 306], ["barrel", 1416, 312], ["crate", 1440, 338],     # каменоломня и причал
	["lookout", 420, 196], ["campfire0", 480, 230], ["crate", 452, 178],                                                                                  # дозор на гряде
	["wagon_wreck", 1078, 566], ["wagon_open", 830, 746], ["campfire0", 866, 806], ["sacks", 896, 776], ["crate", 780, 740], ["barrel", 914, 790],              # место засады и стан разбойников
	["wagon", 176, 432], ["wagon", 452, 430], ["wagon_open", 318, 556], ["wagon_wreck", 360, 760], ["barrel", 420, 800], ["wagon_wreck", 200, 850], ["sacks", 300, 772]]  # перевал и ущелье под ним
const JAM := Rect2(58, 912, 56, 110)
const LABELS := [["Застава", 2140, 420], ["Постоялый двор «Колесо»", 1850, 250], ["Каменоломня", 1110, 180], ["Причал", 1440, 285], ["Дозорная вышка", 420, 90], ["Перевал Атамана", 310, 372]]
const BODY := {"inn": [Rect2(-74, -25, 96, 22), Rect2(22, -20, 34, 12)], "toll_booth": [Rect2(-21, -18, 32, 14)], "toll_bar": [Rect2(-25, -8, 8, 5)], "lookout": [Rect2(-23, -20, 38, 15)],
	"quarry_crane": [Rect2(-38, -12, 32, 9)], "wagon": [Rect2(-40, -16, 60, 13)], "wagon_open": [Rect2(-40, -16, 60, 13)], "wagon_wreck": [Rect2(-42, -16, 56, 12)], "cut_stones": [Rect2(-28, -15, 56, 12)]}
# глыбы кобальта в выработке, железное дерево у стана, травы по краям поля
const NODES := [["vein_cobalt", "ore", "cobalt_ore", "Кобальтовая руда", [[1010, 260], [1215, 285], [1150, 190], [735, 210]]], ["old_pine", "wood", "ironwood", "Железное дерево", [[960, 900], [700, 760], [1640, 330]]],
	["herb", "herb", "moonflower", "Луноцвет", [[2060, 720], [1590, 640]]], ["herb", "herb", "frostleaf", "Морозник", [[1330, 420], [560, 160]]]]


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	z.regions.append({"id": "tract", "name": "Западный тракт", "sub": "ур. 15–17 · засады, разбойники, Атаман", "rect": _a(RECT)})
	for e in z.exits:
		if e.id == "town_w":
			e.merge({"locked": false, "to": [7740, 3246], "min_level": MIN_LEVEL, "label": "Западный тракт · ур. 15–17", "need": BEATEN,
				"why": "Стража не выпускает на тракт: там разбойники. Сначала победи Болотную Матку."}, true)
	# завал «ещё строится» поперёк западной дороги: тракт давно открыт
	data.props = data.props.filter(func(p): return p.k == "signpost" or not JAM.has_point(Vector2(p.x, p.y)))
	data.rects = data.rects.filter(func(r): return r[2] > 60 or r[1] > 1000 and r[0] > 90 or not JAM.intersects(Rect2(r[0], r[1], r[2], r[3])))
	z.exits.append({"id": "tract_e", "region": "tract", "rect": _a(TOWN_GATE), "side": "right", "to": [96, 976], "label": "Пепельный Брод"})
	z.exits.append({"id": "tract_w", "region": "tract", "rect": _a(CROSS_GATE), "side": "left", "to": null, "locked": true, "label": "Перекрёсток · ур. 17+ · ещё строится"})
	for c in CAMPS:
		z.camps.append({"kind": c[0], "x": ORIGIN.x + c[1], "y": ORIGIN.y + c[2], "level": c[3], "n": c[4], "r": c[5], "leader": ""})
	for l in LABELS:
		z.labels.append([l[0], ORIGIN.x + l[1], ORIGIN.y + l[2]])
	for n in NODES:
		for at in n[4]:
			z.nodes.append({"id": "tract_%d_%d" % [at[0], at[1]], "sprite": n[0], "res": n[1], "yield_base": n[2], "label": n[3], "tier": 3, "x": ORIGIN.x + at[0], "y": ORIGIN.y + at[1]})
			if n[0] == "old_pine":
				data.circles.append([ORIGIN.x + at[0], ORIGIN.y + at[1], 7])
	for d in DECOR:
		var at := ORIGIN + Vector2(d[1], d[2])
		preload("res://scripts/new_lands.gd").place(data, d[0], at)
		for r: Rect2 in BODY.get(d[0], []):
			data.rects.append([at.x + r.position.x, at.y + r.position.y, r.size.x, r.size.y])


static func _a(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


static func inside(at: Vector2) -> bool:
	return RECT.has_point(at)
