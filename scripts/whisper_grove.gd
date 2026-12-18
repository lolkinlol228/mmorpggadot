extends RefCounted
## Шепчущая роща (ур. 6–8): старый тёмный лес, грибная лощина в середине. Ночью грибы светятся.
## Отсюда второй путь к Кругу Голема — от Межевых холмов, мимо леса. Земля — art/terrain/layouts.py (grove).

const ORIGIN := Vector2(3450, 4100)
const RECT := Rect2(3450, 4100, 1350, 950)
const MIN_LEVEL := 6
const TOP_GATE := Rect2(4610, 4100, 80, 40)
const WEST_GATE := Rect2(3450, 4660, 40, 80)
const HILLS_GATE := Rect2(3312, 4640, 40, 80)            # правый край Межевых холмов, рядом с выходом в лес
const HILLS_PATH := [Vector2(3230, 4765), Vector2(3280, 4715), Vector2(3332, 4684)]
const SOUTH_GATE := Rect2(3710, 5010, 80, 40)
const RING_GATE := Rect2(760, 3220, 40, 80)              # восточный край Круга Голема
const RING_PATH := [Vector2(640, 3265), Vector2(720, 3265), Vector2(800, 3265)]   # тропа прорисована на земле Круга
const BELL := Vector2(4110, 4545)
const STONE := Vector2(3820, 4700)
const NOTES := [Vector2(3610, 4690), Vector2(3680, 4640), Vector2(3760, 4680)]
const BLOOMS := [Vector2(3910, 4730), Vector2(4510, 4390)]
const CAMPS := [["mushroomer", 3800, 4390, 6, 3], ["firefly", 4310, 4280, 6, 3],
	["firefly", 4260, 4790, 7, 2], ["mushroomer", 4320, 4810, 7, 2],
	["mushroomer", 3670, 4860, 6, 2], ["boss_mushroom", 4110, 4500, 8, 1]]
const LABELS := [["Шепчущая роща", 4100, 4170], ["Грибная лощина", 4110, 4440]]


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	for c in CAMPS:
		z.camps.append({"kind": c[0], "x": c[1], "y": c[2], "level": c[3], "n": c[4], "r": 46 if c[4] > 1 else 20, "leader": ""})
	z.regions.append({"id": "grove", "name": "Шепчущая роща", "sub": "ур. 6–8 · грибники, светлячки, ночью всё светится",
		"rect": [RECT.position.x, RECT.position.y, RECT.size.x, RECT.size.y]})
	z.exits.append({"id": "grove_n", "region": "grove", "rect": _a(TOP_GATE), "side": "top", "to": [4640, 3930], "label": "Тихое озеро"})
	z.exits.append({"id": "grove_w", "region": "grove", "rect": _a(WEST_GATE), "side": "left", "to": [3285, 4705], "label": "Тихие луга · Межевые холмы"})
	z.exits.append({"id": "hills_e", "region": "meadow", "rect": _a(HILLS_GATE), "side": "right", "to": [3495, 4700], "min_level": MIN_LEVEL - 1,
		"label": "Шепчущая роща · ур. 6–8"})
	z.exits.append({"id": "grove_s", "region": "grove", "rect": _a(SOUTH_GATE), "side": "bottom", "to": [725, 3260], "label": "Круг Голема · босс"})
	z.exits.append({"id": "ring_e", "region": "arena", "rect": _a(RING_GATE), "side": "right", "to": [3750, 4995], "label": "Шепчущая роща"})
	z.roads.append(HILLS_PATH.map(func(v): return [v.x, v.y]))
	z.roads.append(RING_PATH.map(func(v): return [v.x, v.y]))
	for l in LABELS:
		z.labels.append(l)


## Деревья рельефа ставятся позже install: тропу с холмов расчищаем после них.
static func clear(data: Dictionary) -> void:
	preload("res://scripts/atlas.gd").drop(data, func(p): return _near_path(Vector2(p.x, p.y)) and (str(p.k).begins_with("pine") or p.k in ["bush", "rock", "log", "stump", "oak", "birch", "deadtree"]))
	data.circles = data.circles.filter(func(c): return not (c[0] > 690.0 and c[0] < 820.0 and c[1] > 3226.0 and c[1] < 3304.0))   # скала Круга на тропе


## Рядом с тропой от дороги холмов к роще: здесь деревья убраны.
static func _near_path(p: Vector2) -> bool:
	for path in [HILLS_PATH, RING_PATH]:
		for i in path.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1]).distance_to(p) < 30.0:
				return true
	return false


static func _a(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]
