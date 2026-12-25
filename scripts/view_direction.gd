extends RefCounted
## Мёртвая зона между осями: дробные координаты диагонали не меняют строку каждый кадр.
static func row(direction: Vector2, previous: int = 0) -> int:
	var x := absf(direction.x)
	var y := absf(direction.y)
	if x+y < 0.0001: return previous
	if previous == 2:
		if x*1.35 >= y: return 2
	elif x >= y*1.35:
		return 2
	return 1 if direction.y < 0.0 else 0
