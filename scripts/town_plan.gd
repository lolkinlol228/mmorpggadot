extends RefCounted
## Расстановка в Пепельном Броде по плану улиц (art/terrain/town_plan.py): фонари по углам площади,
## скамьи по бокам колодца, вход в дома и улицы ничем не заставлены. Координаты местные.

const HOME := Vector2(480, 600)
# вид, где стоял, куда встал
const MOVE := [["lamp", Vector2(450, 340), Vector2(462, 388)], ["lamp", Vector2(630, 470), Vector2(620, 506)],
	["bench", Vector2(485, 492), Vector2(494, 512)], ["bench", Vector2(598, 492), Vector2(586, 512)],
	["bush_berry", Vector2(620, 525), Vector2(612, 542)],
	["cart", Vector2(734, 335), Vector2(744, 344)], ["fence_long", Vector2(358, 492), Vector2(358, 506)],
	["lamp", Vector2(470, 660), Vector2(484, 652)], ["lamp", Vector2(650, 660), Vector2(622, 652)],
	["bench", Vector2(430, 690), Vector2(520, 652)], ["bench", Vector2(690, 690), Vector2(586, 652)]]
const ADD := [["lamp", Vector2(460, 506)], ["lamp", Vector2(846, 392)], ["lamp", Vector2(846, 622)]]
const DROP := [Vector2(600, 545)]                         # ёлка посреди прохода к домам
const LANE := [[Vector2(874, 420), Vector2(874, 820)], [Vector2(490, 636), Vector2(870, 636)], [Vector2(540, 0), Vector2(540, 250)]]


static func install(data: Dictionary) -> void:
	preload("res://scripts/atlas.gd").drop(data, func(p): return _in_way(p))
	preload("res://scripts/town_walls.gd").install(data)
	for m in MOVE:
		_shift(data, m[0], HOME + m[1], HOME + m[2])
	for a in ADD:
		data.props.append({"k": a[0], "x": HOME.x + a[1].x, "y": HOME.y + a[1].y})
		data.circles.append([HOME.x + a[1].x, HOME.y + a[1].y - 2, 3])


static func _in_way(p: Dictionary) -> bool:
	var at := Vector2(p.x, p.y) - HOME
	if at.x < 0 or at.y < 0 or at.x > 1000 or at.y > 820 or not (str(p.k).begins_with("pine") or p.k in ["bush", "rock", "log", "stump", "birch"]):
		return false
	for d in DROP:
		if at.distance_to(d) < 3.0:
			return true
	for l in LANE:
		if Geometry2D.get_closest_point_to_segment(at, l[0], l[1]).distance_to(at) < 22.0:
			return true
	return false


## Предмет переезжает вместе со своей преградой.
static func _shift(data: Dictionary, kind: String, from: Vector2, to: Vector2) -> void:
	for p in data.props:
		if p.k == kind and Vector2(p.x, p.y).distance_to(from) < 2.0:
			p.x = to.x
			p.y = to.y
			for r in data.rects:
				if Rect2(r[0], r[1], r[2], r[3]).grow(2.0).has_point(from - Vector2(0, 2)) and r[2] < 60:
					r[0] += to.x - from.x
					r[1] += to.y - from.y
			for c in data.circles:
				if Vector2(c[0], c[1]).distance_to(from - Vector2(0, 2)) < 5.0:
					c[0] += to.x - from.x
					c[1] += to.y - from.y
			return
	push_error("Нет на плане города: %s %s" % [kind, from])
