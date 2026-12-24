extends RefCounted
## Рельеф локаций (art/terrain/terrain.py → terrain.json): уступы, подъёмы, вода новых земель,
## заросли, валуны и лазы. Уступ не стена, а выбор: снизу обходи по подъёму, сверху прыгай рывком.

const FILE := "res://assets/custom/world/terrain.json"
const Lands := preload("res://scripts/new_lands.gd")
const Atlas := preload("res://scripts/atlas.gd")
const CELL := 8.0
const JUMP := 96.0               # дальше этого от кромки не перепрыгнуть
const FREE := 0
const WALL := 1
const RAMP := 2
const WATER := 3
const STAY := ["house", "forge", "tavern", "ruin_a", "ruin_b", "ruin_c", "ruin_forge", "well", "wall_h", "wall_v", "photo_frame", "board", "chest"]
const GROWS := ["pine", "pine_big", "pine_small", "pine_burnt", "pine_burnt2", "oak", "bush", "bush_berry", "log", "stump", "mushrooms", "ash_pile", "ash_hot", "deadtree", "rock", "saxaul", "glass_spikes"]

const CUTS := "res://assets/custom/world/cuts.json"     # просеки: art/terrain/cuts.gd нашёл, где деревья заперли проход
const SOFT := ["pine", "pine_big", "pine_small", "pine_burnt", "pine_burnt2", "bush", "bush_berry", "log", "stump", "rock", "saxaul", "glass_spikes"]

static var bare := false         # только для cuts.gd: мир совсем без деревьев
static var dead := {}            # куда прыгать нельзя: карман между скалой и водой
static var lands: Array = []     # {"id", "rect": Rect2, "cols", "cells": PackedByteArray, "level": Array[String]}
static var thickets: Array = []  # {"id", "pos", "size"}
static var boulders: Array = []  # {"id", "pos", "dir", "end"}
static var glades: Array = []    # {"id", "pos", "size"}


static func install(data: Dictionary) -> void:
	lands = []
	thickets = []
	boulders = []
	glades = []
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for region in data.zones.regions:
		if raw.has(region.id):
			_land(data, region, raw[region.id])
	var keep := func(p) -> bool:
		return p.k in STAY or str(p.k).begins_with("mine_")
	Atlas.drop(data, func(p): return not keep.call(p) and p.k in GROWS and (_near(Vector2(p.x, p.y), 5.0) or _on_lane(raw, p)))
	data.circles = data.circles.filter(func(c): return cell(Vector2(c[0], c[1])) != RAMP)
	data.rects = data.rects.filter(func(r): return r[2] > 44 or r[3] > 44 or cell(Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)) != RAMP)
	for id in raw:                                           # новые деревья и кусты — уже проверены генератором
		var o := _origin(id)
		for p in raw[id].props:
			var at := o + Vector2(p[1], p[2])
			if not data.zones.camps.any(func(c): return Vector2(c.x, c.y).distance_to(at) < 34.0) and not data.zones.nodes.any(func(n): return Vector2(n.x, n.y).distance_to(at) < 26.0):
				Lands.place(data, p[0], at)
	_clearings(data)
	Atlas.drop(data, func(p): return p.k in GROWS and p.k != "rock" and _on_path(raw, Vector2(p.x, p.y)))
	for list in [data.zones.nodes, data.zones.camps]:
		for n in list:
			var at := clear_spot(Vector2(n.x, n.y), 26.0 if list == data.zones.camps else 10.0)   # стае нужно место
			if at != Vector2(n.x, n.y):
				for c in data.circles:                       # ствол уходит вместе с деревом, а не остаётся невидимым
					if Vector2(c[0], c[1]).distance_to(Vector2(n.x, n.y)) < 6.0:
						c[0] += at.x - n.x
						c[1] += at.y - n.y
			n.x = at.x
			n.y = at.y
	for l in lands:
		for r in raw[l.id].walls + raw[l.id].water:
			data.rects.append([l.rect.position.x + r[0], l.rect.position.y + r[1], r[2], r[3]])


static func _clearings(data: Dictionary) -> void:
	if bare:
		Atlas.drop(data, func(p): return p.k in SOFT)
		return
	if not FileAccess.file_exists(CUTS):
		return
	var cut := {}
	var found: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CUTS))
	dead = {}
	for c in found.dead:
		dead[Vector2i(int(c[0]), int(c[1]))] = true
	for c in found.cut:
		cut[Vector2i(int(c[0]), int(c[1]))] = true
	Atlas.drop(data, func(p): return p.k in SOFT and cut.has(Vector2i(roundi(p.x), roundi(p.y))))


static func _origin(id: String) -> Vector2:
	for l in lands:
		if l.id == id:
			return l.rect.position
	return Vector2.ZERO


static func _land(data: Dictionary, region: Dictionary, src: Dictionary) -> void:
	var r := Rect2(region.rect[0], region.rect[1], region.rect[2], region.rect[3])
	var cols := int(r.size.x / CELL)
	var cells := PackedByteArray()
	cells.resize(cols * int(r.size.y / CELL))
	for row in [["walls", WALL], ["ramps", RAMP], ["water", WATER]]:
		for b in src[row[0]]:
			for y in range(int(b[1] / CELL), int((b[1] + b[3]) / CELL)):
				for x in range(int(b[0] / CELL), int((b[0] + b[2]) / CELL)):
					cells[y * cols + x] = row[1]
	var o := r.position
	lands.append({"id": region.id, "rect": r, "cols": cols, "cells": cells, "level": src.level})
	for road in src.new_roads:
		data.zones.roads.append(road.map(func(p): return [p[0] + o.x, p[1] + o.y]))
	for i in src.thickets.size():
		var t: Array = src.thickets[i]
		thickets.append({"id": "%s:%d" % [region.id, i], "pos": o + Vector2(t[0], t[1]), "size": Vector2(t[2], t[3])})
	for i in src.glades.size():
		var g: Dictionary = src.glades[i]
		glades.append({"id": "%s:%d" % [region.id, i], "pos": o + Vector2(g.glade[0], g.glade[1]), "size": Vector2(g.glade[2], g.glade[3])})
		thickets.append({"id": "%s:g%d" % [region.id, i], "pos": o + Vector2(g.path[0][0], g.path[0][1]), "size": Vector2(26, 17)})
	for i in src.boulders.size():
		var b: Array = src.boulders[i]
		var at := edge(o + Vector2(b[0], b[1]), Vector2(b[2], b[3]).normalized())
		if not at.is_empty():
			boulders.append({"id": "%s:%d" % [region.id, i], "pos": at[0], "dir": Vector2(b[2], b[3]).normalized(), "end": at[1]})


## Новые тропы и места, куда ходят люди, не зарастают.
static func _on_path(raw: Dictionary, at: Vector2) -> bool:
	for l in lands:
		if not l.rect.has_point(at):
			continue
		var local: Vector2 = at - l.rect.position
		for o in raw[l.id].get("open", []):
			if ((local - Vector2(o[0], o[1])) / Vector2(o[2], o[3])).length() < 1.0:
				return true
		for road in raw[l.id].new_roads:
			for i in road.size() - 1:
				if Geometry2D.get_closest_point_to_segment(local, Vector2(road[i][0], road[i][1]), Vector2(road[i + 1][0], road[i + 1][1])).distance_to(local) < 20.0:
					return true
	return false


static func _on_lane(raw: Dictionary, p: Dictionary) -> bool:
	var at := Vector2(p.x, p.y)
	for l in lands:
		if not l.rect.has_point(at):
			continue
		for g in raw[l.id].glades:
			var local: Vector2 = at - l.rect.position
			if ((local - Vector2(g.glade[0], g.glade[1])) / Vector2(g.glade[2] + 6, g.glade[3] + 8)).length() < 1.0:
				return true
			for i in g.path.size() - 1:
				var a := Vector2(g.path[i][0], g.path[i][1])
				var b := Vector2(g.path[i + 1][0], g.path[i + 1][1])
				if Geometry2D.get_closest_point_to_segment(local, a, b).distance_to(local) < 17.0:
					return true
	return false


# ---------- вопросы к земле ----------

static func _at(p: Vector2) -> Dictionary:
	for l in lands:
		if l.rect.has_point(p):
			return l
	return {}


static func cell(p: Vector2) -> int:
	var l := _at(p)
	if l.is_empty():
		return FREE
	var i := int((p.y - l.rect.position.y) / CELL) * int(l.cols) + int((p.x - l.rect.position.x) / CELL)
	return l.cells[i] if i < l.cells.size() else FREE


## Высота: 0 — дно впадины или низ, дальше по ступеням вверх.
static func level(p: Vector2) -> int:
	var l := _at(p)
	if l.is_empty():
		return 0
	var y := int((p.y - l.rect.position.y) / CELL)
	var x := int((p.x - l.rect.position.x) / CELL)
	return int(l.level[y][x]) if y < l.level.size() and x < l.level[y].length() else 0


static func _near(p: Vector2, r: float) -> bool:
	for d in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if cell(p + d) != FREE:
			return true
	for i in 16:                                             # у лестницы — свободная площадка
		if cell(p + Vector2.from_angle(TAU * i / 8.0) * (16.0 if i < 8 else 32.0)) == RAMP:
			return true
	return false


## Ближайшее место без уступа, воды и ступеней.
static func clear_spot(p: Vector2, r := 10.0) -> Vector2:
	if not _near(p, r):
		return p
	for ring in range(1, 16):
		for i in 16:
			var q := p + Vector2.from_angle(TAU * i / 16.0) * ring * 8.0
			if not _near(q, r + 2.0) and not _at(q).is_empty():
				return q
	return p


static func key(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor())


## Куда приземлится прыжок с уступа из p в сторону dir, или INF: обрыва впереди нет.
static func jump(world, p: Vector2, dir: Vector2) -> Vector2:
	var high := level(p)
	if high == 0 or dir == Vector2.ZERO or cell(p) == WALL:
		return Vector2.INF
	var over := false
	var d := 4.0
	while d <= JUMP:
		var q := p + dir * d
		var c := cell(q)
		if c == WALL:
			over = true
		elif over:
			if level(q) < high and not world.blocked(q, 6.0):
				var to := q + dir * 5.0 if level(q + dir * 5.0) < high and not world.blocked(q + dir * 5.0, 6.0) else q
				return to if not dead.has(key(to)) else Vector2.INF
		elif c == RAMP or world.blocked(q, 2.0) or d > 30.0:
			return Vector2.INF                              # спуск рядом, дерево на пути или до кромки далеко
		d += 4.0
	return Vector2.INF


## Кромка для валуна рядом с точкой: [где стоит, где остановится] или [].
static func edge(p: Vector2, dir: Vector2) -> Array:
	for back in range(0, 18):
		for side in [1.0, -1.0]:
			var q: Vector2 = p + dir * back * 5.0 * side
			if cell(q) == FREE and level(q) > 0 and cell(q + dir * 9.0) == WALL and level(q + dir * 70.0) < level(q):
				var end := q
				var past := false
				for step in range(1, 26):
					var n: Vector2 = q + dir * step * 9.0
					if cell(n) == WALL:
						if past:
							break
					elif cell(n) == WATER:
						break
					else:
						past = true
					end = n
				return [q, end]
	return []


static func thicket(p: Vector2) -> Dictionary:
	for t in thickets:
		if ((p - t.pos) / t.size).length() < 1.0:
			return t
	return {}
