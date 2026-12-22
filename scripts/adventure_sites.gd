extends RefCounted
## Точки добычи, поселения, пещера и шахта. Точки на поверхности генерирует tools/art/regions.py
## (scripts/world_points.gd); геометрию шахты читает tools/art/mine.py отсюда.

const P := preload("res://scripts/world_points.gd")
const MINE := Rect2(2600, 200, 900, 700)
# Перемычки оставляют по одному проходу между четырьмя выработками.
const MINE_WALLS := [Rect2(2850, 200, 18, 482), Rect2(2850, 758, 18, 142),
	Rect2(3020, 200, 18, 338), Rect2(3020, 614, 18, 286),
	Rect2(3270, 200, 18, 172), Rect2(3270, 448, 18, 452)]
const MINE_GATE := P.MINE_GATE
const MINE_EXIT := Vector2(2650, 815)
const CAVE := P.CAVE
const CAVE_ENTER := P.CAVE_ENTER       # где герой оказывается в пещере
const CAVE_OUT := P.CAVE_OUT           # где герой выходит в лес
const CAMPS := P.CAMPS
const CAMP_NAMES := {"ford": "Пепельный Брод", "east": "Пристань"}
const SOURCES := P.SOURCES
const HAZARDS := P.HAZARDS


## Находит точку вне препятствий карты.
static func mine_wall_between(a: Vector2, b: Vector2) -> bool:
	for wall: Rect2 in MINE_WALLS:
		var top_right := Vector2(wall.end.x, wall.position.y)
		var bottom_left := Vector2(wall.position.x, wall.end.y)
		if Geometry2D.segment_intersects_segment(a, b, wall.position, bottom_left) != null or Geometry2D.segment_intersects_segment(a, b, top_right, wall.end) != null:
			return true
		if Geometry2D.segment_intersects_segment(a, b, wall.position, top_right) != null or Geometry2D.segment_intersects_segment(a, b, bottom_left, wall.end) != null:
			return true
	return false


static func open_point(world, origin: Vector2) -> Vector2:
	if not world.blocked(origin, 9.0):
		return origin
	for radius in [12.0, 24.0, 36.0, 48.0]:
		for i in 12:
			var point: Vector2 = origin + Vector2.from_angle(TAU * i / 12.0) * radius
			if not world.blocked(point, 9.0):
				return point
	return origin


## Единые места взаимодействия для клиента и хоста.
static func spots(world) -> Array:
	var result := []
	for i in SOURCES.size():
		var row: Array = SOURCES[i]
		var pt := open_point(world, row[2])
		result.append({"kind": "adventure", "action": row[0], "label": row[1], "x": pt.x, "y": pt.y,
			"h": 7, "id": str(i), "tier": row[3] if row.size() > 3 else 1})
	return result


## На дороге (полилинии дорог из layout.json) и в Волчьем лесу.
## Автозагрузка World (статические функции не видят её по имени, когда скрипт грузят тесты).
static func _world() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("World")


static func on_road(pos: Vector2) -> bool:
	for road in _world().zones.get("roads", []):
		for i in road.size() - 1:
			var a := Vector2(road[i][0], road[i][1])
			var b := Vector2(road[i + 1][0], road[i + 1][1])
			if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos, a, b)) < 14.0:
				return true
	return false


static func forest(pos: Vector2) -> bool:
	return _world().region_at(pos) == "forest" and not on_road(pos)


static var _water_mask: Image


## Вода — по маске из tools/art/regions.py (доски моста в неё не входят).
static func water(pos: Vector2) -> bool:
	if _water_mask == null:
		_water_mask = (load("res://assets/custom/world/water_mask.png") as Texture2D).get_image()
		if _water_mask.is_compressed():
			_water_mask.decompress()
	var x := clampi(int(pos.x), 0, _water_mask.get_width() - 1)
	var y := clampi(int(pos.y), 0, _water_mask.get_height() - 1)
	return _water_mask.get_pixel(x, y).r > 0.5



static var bout := false           # идёт бой с наёмниками: внутри ограды круга бьют по-настоящему
static var siege := false          # идёт набег на Пристань: причал пока не безопасен


## Стража защищает Брод и рыбацкую пристань.
static func is_safe(world, pos: Vector2, margin: float = 0.0) -> bool:
	if bout and preload("res://scripts/crossroads.gd").in_ring(pos):
		return false
	return world.in_town(pos, margin) or (not siege and pos.distance_to(CAMPS.east) <= 110.0)
