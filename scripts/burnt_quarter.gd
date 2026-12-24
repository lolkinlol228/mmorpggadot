extends RefCounted
## Сгоревший квартал: что где стоит. Дополняет загруженную карту, как north_pass.gd.
## Загадка: в четырёх домах лежат куски семейного портрета, на целом портрете виден знак над дверью дома с погребом.
## Где куски, где погреб и чьё имя на камне, зависит от хозяина мира (layout).

const ORIGIN := Vector2(1900, 3000)
const RECT := Rect2(1900, 3000, 1200, 680)
const TOWN_GATE := Rect2(1316, 1380, 74, 40)            # выход из Брода к кварталу
const MIN_LEVEL := 3
const HOUSES := [Vector2(2230, 3250), Vector2(2420, 3215), Vector2(2625, 3250), Vector2(2220, 3520), Vector2(2475, 3565), Vector2(2660, 3540)]
const ART := ["ruin_a", "ruin_forge", "ruin_b", "ruin_c", "ruin_a", "ruin_b"]
const SIGNS := ["подкова", "ключ", "рыба", "колос", "подсолнух", "колокольчик"]   # знак над дверью дома i
const FRAME := Vector2(2160, 3345)
const STONE := Vector2(2165, 3092)                       # у входа: там, куда приходят, никто не нападает
const WELL := Vector2(2530, 3345)
const YARD := Vector2(2900, 3370)
const YARD_R := 150.0
const BARRELS := [Vector2(2808, 3278), Vector2(3010, 3300), Vector2(2905, 3502)]
const FIRES := [Vector2(2290, 3330), Vector2(2360, 3420), Vector2(2450, 3340), Vector2(2560, 3430), Vector2(2650, 3340), Vector2(2390, 3500), Vector2(2560, 3520), Vector2(2650, 3455)]
# имя на камне и сосед: кого искать в Броде
const MASTERS := ["Ульф", "Берта", "Осмунд"]
const NEIGHBORS := ["Горн, кузнец", "Лина", "Старый Ив"]
const HINTS := ["сосед кузнеца, стена к стене", "друг той, что рисует карты", "сосед старика у таверны"]


static func layout(seed_text: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("квартал:" + seed_text)
	var order := [0, 1, 2, 3, 4, 5]
	for i in range(5, 0, -1):
		var j := rng.randi_range(0, i)
		var held: int = order[i]
		order[i] = order[j]
		order[j] = held
	return {"shards": order.slice(0, 4), "cellar": rng.randi_range(0, 5), "name": rng.randi_range(0, 2), "neighbor": rng.randi_range(0, 2)}


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	z.regions.append({"id": "burnt", "name": "Сгоревший квартал", "sub": "ур. 3–6 · мародёры, тлеющие псы, тайна портрета",
		"rect": [RECT.position.x, RECT.position.y, RECT.size.x, RECT.size.y]})
	_town_gate(data)
	z.exits.append({"id": "town_s", "region": "town", "rect": [TOWN_GATE.position.x, TOWN_GATE.position.y, TOWN_GATE.size.x, TOWN_GATE.size.y],
		"side": "bottom", "to": [2100, 3075], "min_level": MIN_LEVEL, "label": "Сгоревший квартал · ур. 3–6"})
	z.exits.append({"id": "burnt_n", "region": "burnt", "rect": [2055, 3000, 90, 40], "side": "top", "to": [TOWN_GATE.get_center().x, 1350], "label": "Пепельный Брод"})
	z.labels.append(["Двор старосты", YARD.x, 3146])
	for road in [[[2100, 3000], [2100, 3596]], [[2100, 3390], [2760, 3390]], [[2100, 3283], [2760, 3283]], [[2350, 3283], [2350, 3596]],
			[[2100, 3596], [2830, 3596], [2830, 3500]]]:
		z.roads.append(road)
	for c in [["looter", 2340, 3330, 85, 4, 3], ["looter", 2110, 3590, 75, 3, 3], ["looter", 2590, 3470, 75, 3, 4],
			["ember_dog", 2520, 3180, 80, 3, 4], ["ember_dog", 2850, 3610, 70, 3, 4]]:
		z.camps.append({"kind": c[0], "x": c[1], "y": c[2], "r": c[3], "n": c[4], "level": c[5], "leader": ""})
	z.camps.append({"kind": "arsonist", "x": YARD.x, "y": YARD.y, "r": 40, "n": 1, "level": 3, "leader": "Поджигатель"})
	for i in HOUSES.size():
		_prop(data, ART[i], HOUSES[i], Rect2(-36, -38, 72, 36))
		_spot(z, "house", str(i), "Обыскать дом", HOUSES[i] + Vector2(-6, 10), 54)
	_prop(data, "photo_frame", FRAME, Rect2(-9, -5, 18, 5))
	_spot(z, "frame", "", "Портрет", FRAME + Vector2(0, 8), 40)
	_prop(data, "well", WELL, Rect2(-14, -12, 28, 12))
	_spot(z, "well", "", "Набрать воды", WELL + Vector2(0, 10), 48)
	for i in BARRELS.size():
		_prop(data, "barrel", BARRELS[i], Rect2(-8, -9, 16, 9))
		_spot(z, "barrel", str(i), "Опрокинуть бочку", BARRELS[i] + Vector2(0, 8), 26)
	for i in FIRES.size():
		_spot(z, "fire", str(i), "Залить огонь", FIRES[i], 20)
	for at in [[1970, 3160], [1985, 3440], [2040, 3625], [3040, 3140], [2690, 3120], [3040, 3590]]:
		z.nodes.append({"id": "burnt%d" % (int(at[0]) + int(at[1])), "sprite": "vein_coal", "res": "coal", "tier": 1, "x": at[0], "y": at[1]})
	_prop(data, "ruin_b", Vector2(YARD.x, 3236), Rect2(-36, -38, 72, 36))        # дом старосты: окнами на свой двор
	_scenery(data)


static func _spot(z: Dictionary, action: String, id: String, label: String, at: Vector2, h: int) -> void:
	z.interact.append({"kind": "burnt", "action": action, "id": id, "label": label, "x": at.x, "y": at.y, "h": h})


## В Броде: просека от восточной дороги к южному краю.
static func _town_gate(data: Dictionary) -> void:
	var way := [Vector2(1320, 1010), Vector2(1324, 1090), Vector2(1334, 1140), Vector2(1350, 1210), Vector2(1354, 1290), Vector2(1353, 1440)]
	var clear := func(x: float, y: float) -> bool:
		for i in way.size() - 1:
			var at := Vector2(x, y)
			if y > 1040.0 and Geometry2D.get_closest_point_to_segment(at, way[i], way[i + 1]).distance_to(at) < 34.0:
				return true
		return false
	data.props = data.props.filter(func(p): return not clear.call(p.x, p.y))
	data.circles = data.circles.filter(func(c): return not clear.call(c[0], c[1]))
	data.rects = data.rects.filter(func(r): return r[2] > 20 or not clear.call(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5))
	for n in data.zones.nodes:
		if clear.call(n.x, n.y):
			n.x -= 50                                        # дерево с тропы на обочину
	_prop(data, "signpost", Vector2(1368, 1040), Rect2(-3, -4, 6, 4))
	data.zones.roads.append(way.map(func(v): return [v.x, v.y]))


static func _prop(data: Dictionary, kind: String, at: Vector2, body := Rect2()) -> void:
	data.props.append({"k": kind, "x": at.x, "y": at.y})
	if body.size != Vector2.ZERO:
		data.rects.append([at.x + body.position.x, at.y + body.position.y, body.size.x, body.size.y])


## Обгорелые стволы по краям, кучи золы и обломки между домами.
static func _scenery(data: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1841
	var busy: Array = HOUSES + BARRELS + FIRES + [FRAME, STONE, WELL]
	for i in 900:
		var x := rng.randf_range(8, RECT.size.x - 8)
		var y := rng.randf_range(12, RECT.size.y)
		var edge := minf(minf(x, RECT.size.x - x), minf(y, RECT.size.y - y))
		if edge > (46.0 if y < 600.0 or x > 960.0 else 22.0) or (y < 120.0 and absf(x - 200.0) < 64.0):
			continue
		_tree(data, rng, ORIGIN + Vector2(x, y))
	for i in 60:
		var at := ORIGIN + Vector2(rng.randf_range(60, RECT.size.x - 60), rng.randf_range(80, RECT.size.y - 60))
		if at.distance_to(YARD) < YARD_R + 20.0 or _on_road(data, at, 34.0) or busy.any(func(b): return b.distance_to(at) < 62.0) \
				or data.zones.nodes.any(func(n): return Vector2(n.x, n.y).distance_to(at) < 40.0):
			continue
		if i % 3 == 0:
			_tree(data, rng, at)
		else:
			data.props.append({"k": "ash_hot" if i % 5 == 0 else "ash_pile", "x": roundf(at.x), "y": roundf(at.y)})
	for c in [[2300, 3255, "crate"], [2575, 3250, "cart"], [2170, 3545, "barrel"], [2715, 3555, "sacks"], [2756, 3250, "pillar_broken"],
			[3044, 3250, "pillar_broken"], [3044, 3496, "pillar_broken"], [2756, 3496, "pillar_broken"]]:
		_prop(data, c[2], Vector2(c[0], c[1]), Rect2(-8, -7, 16, 7))


static func _tree(data: Dictionary, rng: RandomNumberGenerator, at: Vector2) -> void:
	data.props.append({"k": "pine_burnt" if rng.randf() < 0.6 else "pine_burnt2", "x": roundf(at.x), "y": roundf(at.y)})
	data.circles.append([at.x, at.y - 3, 5])


static func _on_road(data: Dictionary, at: Vector2, gap: float) -> bool:
	for road in data.zones.roads:
		for i in road.size() - 1:
			var a := Vector2(road[i][0], road[i][1])
			var b := Vector2(road[i + 1][0], road[i + 1][1])
			if RECT.has_point(a) and Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < gap:
				return true
	return false
