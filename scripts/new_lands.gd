extends RefCounted
## Что живёт и стоит в новых частях локаций: Межевые холмы (луга), Дальний бор (лес),
## Седые пики (перевал) и Сгоревший сад (квартал). Координаты местные: угол части = 0, 0.

const AT := {"hills": Vector2(1600, 4000), "deepwood": Vector2(3500, 1600), "peaks": Vector2(4560, 200), "orchard": Vector2(3100, 3000)}
const BOG := Rect2(225, 4080, 600, 405)
const CAVE_YARD := Rect2(3140, 2700, 320, 136)              # площадка перед Пещерой эха: здесь стояла старая скала
const NAMES := {"meadow": ["1–4", "1–6"], "forest": ["5–8", "5–9"], "burnt": ["3–5", "3–6"], "highlands": ["8–12", "8–13"]}
# вид, x, y, уровень, сколько, радиус
const CAMPS := {
	"hills": [["boar", 200, 350, 4, 3, 90], ["slime", 560, 630, 3, 4, 90], ["looter", 470, 250, 5, 4, 90], ["wasp", 960, 560, 4, 4, 70], ["boar", 1130, 640, 4, 3, 80],
		["wolf", 1200, 350, 5, 4, 90], ["bear", 1320, 225, 6, 1, 50], ["wolf", 1350, 960, 6, 3, 90], ["boar", 1010, 925, 5, 2, 50], ["slime", 400, 950, 3, 3, 70],
		["wasp", 1620, 960, 5, 3, 70], ["boar", 130, 850, 4, 3, 70], ["slime", 1600, 600, 4, 3, 80]],
	"deepwood": [["wolf", 600, 300, 8, 4, 80], ["bear", 720, 160, 9, 1, 50], ["spider", 170, 300, 8, 4, 70], ["spider", 850, 980, 9, 5, 100], ["wolf", 1010, 440, 8, 3, 50],
		["bat", 420, 760, 7, 3, 60], ["boar", 900, 710, 7, 3, 80], ["wolf", 160, 720, 7, 3, 80], ["bear", 480, 1130, 8, 1, 70], ["spider", 1080, 1140, 8, 3, 60], ["boar", 700, 1150, 7, 3, 70]],
	"peaks": [["bear", 250, 550, 11, 2, 60], ["wolf", 380, 140, 12, 4, 70], ["bat", 520, 590, 11, 4, 60], ["wolf", 170, 1000, 10, 3, 60], ["wolf", 560, 420, 11, 3, 70],
		["boar", 560, 740, 11, 3, 60], ["bat", 310, 910, 10, 3, 60]],
	"orchard": [["looter", 280, 130, 4, 3, 60], ["looter", 320, 300, 4, 3, 70], ["ember_dog", 430, 535, 5, 4, 80], ["ember_dog", 560, 380, 4, 3, 70], ["looter", 660, 220, 5, 3, 60],
		["ember_dog", 110, 550, 4, 3, 70]]}
# спрайт, ресурс, редкость, точки
const NODES := {
	"hills": [["vein_iron", "ore", 1, [[640, 425], [1010, 430], [1560, 470], [1180, 985]]], ["vein_coal", "coal", 1, [[300, 420], [1660, 420], [40, 1010]]],
		["birch", "wood", 1, [[700, 180], [120, 560], [900, 330], [620, 1010], [1690, 650], [1160, 900]]],
		["herb", "herb", 1, [[610, 560], [990, 600], [330, 180], [1480, 1000]]], ["flax", "cloth", 1, [[560, 280], [600, 220], [1080, 660], [390, 700], [1500, 700]]]],
	"deepwood": [["vein_iron", "ore", 1, [[380, 400], [920, 420]]], ["vein_rich", "ore", 2, [[700, 290], [1040, 1100], [80, 1180]]], ["vein_coal", "coal", 1, [[250, 440], [900, 1130]]],
		["old_pine", "wood", 2, [[320, 720], [760, 420], [1100, 700], [480, 1200]]], ["herb", "herb", 1, [[470, 960], [80, 880], [700, 620], [1100, 320]]],
		["cocoon", "cloth", 2, [[920, 1020], [130, 240], [1120, 1080]]]],
	"peaks": [["vein_rich", "ore", 2, [[120, 400], [640, 420], [60, 780], [620, 700]]], ["vein_coal", "coal", 1, [[640, 860], [470, 380]]], ["herb", "herb", 1, [[330, 850], [600, 980], [200, 460]]]],
	"orchard": [["vein_coal", "coal", 1, [[90, 260], [740, 560], [480, 80]]]]}
const DECOR := {
	"hills": [["house", 470, 215], ["haybale", 535, 225], ["haybale", 555, 238], ["cart", 570, 270], ["sacks", 430, 236],
		["pillar", 1290, 885], ["pillar_broken", 1318, 863], ["pillar", 1382, 863], ["pillar_broken", 1410, 885], ["pillar", 1300, 940], ["pillar_broken", 1400, 940], ["pillar_broken", 1350, 957],
		["signpost", 462, 800], ["tower", 1260, 190], ["campfire0", 470, 290],
		["haybale", 1040, 250], ["haybale", 1120, 250], ["haybale", 1200, 262], ["haybale", 1330, 250], ["haybale", 1410, 250], ["haybale", 1490, 250],
		["haybale", 1040, 330], ["haybale", 1120, 330], ["haybale", 1330, 330], ["haybale", 1410, 330], ["haybale", 1490, 330], ["cart", 1296, 344],     # дальний покос: волки согнали косарей, сено так и стоит
		["haybale", 1040, 410], ["haybale", 1240, 410], ["haybale", 1330, 410], ["haybale", 1410, 410]],
	"deepwood": [["cave_mouth", -175, 1136], ["signpost", 545, 660], ["deadtree", 800, 960], ["deadtree", 905, 1005], ["pillar_broken", 700, 130], ["pillar", 740, 130], ["log", 600, 610], ["log", 340, 690]],
	"peaks": [["signpost", 420, 720], ["pillar_broken", 350, 120], ["pillar", 410, 120], ["pillar_broken", 490, 570]],
	"orchard": [["cart", 596, 330], ["crate", 604, 196], ["crate", 618, 204], ["sacks", 700, 200], ["barrel", 650, 200], ["crate", 690, 262], ["bench", 616, 250], ["fence_long", 150, 415], ["fence_long", 200, 415], ["fence_long", 260, 415], ["campfire0", 660, 235]]}
const LABELS := [["hills", "Старая мельница", 470, 130], ["hills", "Каменный круг", 1350, 838], ["hills", "Межевое озеро", 800, 425], ["hills", "Дальний покос", 1260, 112], ["deepwood", "Дальний бор", 520, 600],
	["deepwood", "Чёрная лощина", 850, 1060], ["peaks", "Седые пики", 400, 90], ["orchard", "Сгоревший сад", 320, 425]]
const BODY := {"cave_mouth": Rect2(-56, -26, 112, 26), "house": Rect2(-36, -36, 72, 36), "haybale": Rect2(-9, -5, 18, 5), "fence_long": Rect2(-19, -4, 38, 4), "cart": Rect2(-18, -8, 36, 8), "scarecrow": Rect2(-3, -3, 6, 3),
	"sacks": Rect2(-9, -5, 18, 5), "pillar": Rect2(-7, -5, 14, 5), "pillar_broken": Rect2(-7, -5, 14, 5), "signpost": Rect2(-3, -3, 6, 3), "tower": Rect2(-10, -12, 20, 12),
	"campfire0": Rect2(-7, -6, 14, 6), "crate": Rect2(-6, -6, 12, 6), "barrel": Rect2(-6, -6, 12, 6), "bush": Rect2(-8, -5, 16, 5), "bush_berry": Rect2(-8, -5, 16, 5), "rock": Rect2(-9, -5, 18, 5), "glass_spikes": Rect2(-14, -7, 28, 7)}
const FOREST_GATE := [Vector2(1870, 1590), Vector2(1876, 1850), Vector2(1872, 2240)]   # тропа от нового входа к лесной дороге


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	for r in z.regions:
		if NAMES.has(r.id):
			r.sub = str(r.sub).replace(NAMES[r.id][0], NAMES[r.id][1])
	for part in AT:
		var o: Vector2 = AT[part]
		for c in CAMPS[part]:
			z.camps.append({"kind": c[0], "x": o.x + c[1], "y": o.y + c[2], "level": c[3], "n": c[4], "r": c[5], "leader": ""})
		for n in NODES[part]:
			for at in n[3]:
				z.nodes.append({"id": "%s_%d_%d" % [part, at[0], at[1]], "sprite": n[0], "res": n[1], "tier": n[2], "x": o.x + at[0], "y": o.y + at[1]})
				if n[0] in ["birch", "old_pine"]:
					data.circles.append([o.x + at[0], o.y + at[1], 7])
		for d in DECOR[part]:
			place(data, d[0], o + Vector2(d[1], d[2]))
	_farm(data)
	for l in LABELS:
		z.labels.append([l[1], AT[l[0]].x + l[2], AT[l[0]].y + l[3]])
	_gates(data)


## Старая ферма и родник: к двери ведёт тропа от дороги, забор держит кабанов с юга, у воды открытый подход.
static func _farm(data: Dictionary) -> void:
	var o := Vector2(0, 4000)
	var out := [Vector2(551, 966), Vector2(584, 971), Vector2(523, 979), Vector2(190, 820), Vector2(230, 826), Vector2(760, 975), Vector2(880, 990), Vector2(690, 1000)]
	preload("res://scripts/atlas.gd").drop(data, func(p):
		var at := Vector2(p.x, p.y) - o
		return (str(p.k).begins_with("pine") and Rect2(165, 540, 290, 285).has_point(at)) or (str(p.k).begins_with("pine") and Rect2(3140, -1310, 320, 145).has_point(at)) or (p.k == "bush" and Rect2(560, 230, 220, 120).has_point(at)) or (p.k == "fence_long" and Rect2(170, 590, 260, 20).has_point(at)) or (p.k in ["rock", "haybale", "scarecrow"] and out.any(func(q): return q.distance_to(at) < 3.0)))
	var trunks := {}                                         # пруды топи нарисованы заново: старые преграды уходят, стволы остаются
	for p in data.props + data.zones.nodes:
		trunks[Vector2i(int(p.x) / 8, int(p.y) / 8)] = true
	data.circles = data.circles.filter(func(c):
		var at := Vector2(c[0], c[1])
		return not (BOG.has_point(at) or CAVE_YARD.has_point(at)) or range(-1, 2).any(func(i): return range(-1, 2).any(func(j): return trunks.has(Vector2i(at) / 8 + Vector2i(i, j)))))
	for x in range(190, 430, 38):
		place(data, "fence_long", o + Vector2(x, 806))
	for d in [["haybale", 324, 574], ["haybale", 346, 580], ["bench", 626, 978], ["cart", 1392, 526], ["crate", 1420, 520], ["log", 1310, 700]]:   # двор; лавка у родника; рудокопы бросили телегу
		place(data, d[0], o + Vector2(d[1], d[2]))


static func place(data: Dictionary, kind: String, at: Vector2) -> void:
	data.props.append({"k": kind, "x": at.x, "y": at.y})
	if BODY.has(kind):
		var b: Rect2 = BODY[kind]
		data.rects.append([at.x + b.position.x, at.y + b.position.y, b.size.x, b.size.y])
	elif kind.begins_with("pine") or kind in ["oak", "deadtree", "saxaul"]:
		data.circles.append([at.x, at.y - 3, 5 if "burnt" in kind else 7])


## Второй путь между лугами и лесом и завал, который теперь стоит у дальнего края бора.
static func _gates(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	var near := func(x: float, y: float) -> bool:
		for i in FOREST_GATE.size() - 1:
			if Geometry2D.get_closest_point_to_segment(Vector2(x, y), FOREST_GATE[i], FOREST_GATE[i + 1]).distance_to(Vector2(x, y)) < 30.0:
				return true
		return false
	preload("res://scripts/atlas.gd").drop(data, func(p): return near.call(p.x, p.y) and (str(p.k).begins_with("pine") or p.k in ["bush", "rock", "log", "stump"]))
	for n in z.nodes:
		if near.call(n.x, n.y):
			n.x -= 60
	z.exits.append({"id": "meadow_e", "region": "meadow", "rect": [3312, 4740, 40, 80], "side": "right", "to": [1874, 1680], "label": "Волчий лес · ур. 5–9"})
	z.exits.append({"id": "forest_nw", "region": "forest", "rect": [1830, 1600, 80, 40], "side": "top", "to": [3280, 4780], "label": "Тихие луга · Межевые холмы"})
	z.roads.append(FOREST_GATE.map(func(v): return [v.x, v.y]))
	for e in z.exits:
		if e.id == "forest_e":
			e.rect = [4660, 2160, 40, 80]
	for p in data.props:
		if absf(p.x - 3442.0) < 2.0 and p.y > 2170 and p.y < 2270:
			p.x += 1200
			p.y -= 25
	for r in data.rects:
		if r[0] == 3434 and r[1] > 2160 and r[1] < 2260:
			r[0] += 1200
			r[1] -= 25
