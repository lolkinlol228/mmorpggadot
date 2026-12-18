extends RefCounted
## Большие локации: старые земли разложены просторнее (assets/custom/world/atlas.json),
## к ним пристроены новые части. Сгенерированная раскладка (layout.json) остаётся прежней —
## её точки переезжают вместе со своей землёй при загрузке.

const FILE := "res://assets/custom/world/atlas.json"
const SEAM := 104.0             # лес у края старой земли, где теперь проход к новой части
const TREES := ["pine", "pine_big", "pine_small", "pine_burnt", "pine_burnt2"]


static func install(data: Dictionary) -> void:
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	data.size = atlas.size
	var moves := []                                         # [старый прямоугольник, сдвиг]
	var rects := {}                                         # локация -> прямоугольник целиком
	var seams := []                                         # [x шва, y от, y до]
	for id in atlas.parts:
		var part: Dictionary = atlas.parts[id]
		var r := _rect(part.rect)
		rects[part["in"]] = rects[part["in"]].merge(r) if rects.has(part["in"]) else r
		if part.has("old"):
			var old := Vector2(part.old[0], part.old[1])
			moves.append([Rect2(old, r.size), r.position - old])
		elif atlas.parts.values().any(func(o): return o["in"] == part["in"] and o.has("old")):   # шов только там, где новая часть пристроена к старой
			seams.append([r.position.x, r.position.y, r.end.y])
	_move_all(data, moves)
	for region in data.zones.regions:
		if rects.has(region.id):
			var r: Rect2 = rects[region.id]
			region.rect = [r.position.x, r.position.y, r.size.x, r.size.y]
	_open_seams(data, seams)
	preload("res://scripts/new_lands.gd").install(data)


static func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


static func _move_all(data: Dictionary, moves: Array) -> void:
	var by := func(x: float, y: float) -> Vector2:
		for m in moves:
			if m[0].has_point(Vector2(x, y)):
				return m[1]
		return Vector2.ZERO
	var z: Dictionary = data.zones
	for list in [data.props, z.camps, z.interact, z.nodes]:
		for p in list:
			var d: Vector2 = by.call(p.x, p.y)
			p.x += d.x
			p.y += d.y
	for list in [data.circles, z.butterflies, z.chimneys]:
		for c in list:
			_shift(c, 0, by.call(c[0], c[1]))
	for r in data.rects:
		_shift(r, 0, by.call(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5))
	for e in z.exits:
		_shift(e.rect, 0, by.call(e.rect[0] + e.rect[2] * 0.5, e.rect[1] + e.rect[3] * 0.5))
		if e.get("to") != null:
			_shift(e.to, 0, by.call(e.to[0], e.to[1]))
	for l in z.labels:
		_shift(l, 1, by.call(l[1], l[2]))
	for n in z.npcs:
		_shift(n, 2, by.call(n[2], n[3]))
	for road in z.roads:
		var d: Vector2 = by.call((road[0][0] + road[-1][0]) * 0.5, (road[0][1] + road[-1][1]) * 0.5)
		for p in road:
			_shift(p, 0, d)
	_shift(z.slime, 0, by.call(z.slime[0], z.slime[1]))
	for id in z.get("vein_spots", {}):
		for p in z.vein_spots[id]:
			_shift(p, 0, by.call(p[0], p[1]))


static func _shift(a: Array, at: int, d: Vector2) -> void:
	a[at] += d.x
	a[at + 1] += d.y


## Лес у шва редеет: остаются отдельные купы, между ними ходят свободно.
static func _open_seams(data: Dictionary, seams: Array) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.011
	var open := func(p: Dictionary) -> bool:
		for s in seams:
			if p.x > s[0] - SEAM and p.x < s[0] + 6.0 and p.y > s[1] + 40.0 and p.y < s[2] - 24.0:
				return noise.get_noise_2d(p.x, p.y) < 0.2
		return false
	drop(data, func(p): return p.k in TREES and open.call(p))


## Убирает предметы вместе с их столкновениями.
static func drop(data: Dictionary, out: Callable) -> void:
	var gone := {}
	data.props = data.props.filter(func(p):
		if not out.call(p):
			return true
		gone[Vector2i(roundi(p.x), roundi(p.y))] = true
		return false)
	data.circles = data.circles.filter(func(c): return not gone.has(Vector2i(roundi(c[0]), roundi(c[1]) + 3)) and not gone.has(Vector2i(roundi(c[0]), roundi(c[1]))))
	data.rects = data.rects.filter(func(r): return r[2] > 60 or not gone.has(Vector2i(roundi(r[0] + r[2] * 0.5), roundi(r[1] + r[3]))))
