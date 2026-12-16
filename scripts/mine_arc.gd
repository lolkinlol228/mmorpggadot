extends RefCounted
## Одна геометрия для проверки удара на хосте и подсветки на клиенте.
const REACH := 26.0
const STRIKE_DOT := 0.35
const ARMOR_DOT := 0.55

static func hits(origin: Vector2, facing: Vector2, radius: float, point: Vector2) -> bool:
	return origin.distance_to(point) <= radius + REACH and facing.dot(origin.direction_to(point)) >= STRIKE_DOT

static func sector(angle: float, radius: float) -> PackedVector2Array:
	var half := acos(STRIKE_DOT)
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 25:
		points.append(Vector2.from_angle(angle + half * (i / 12.0 - 1.0)) * (radius + REACH))
	return points
