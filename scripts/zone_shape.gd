extends RefCounted
## Фигуры опасных зон. Одна геометрия для урона на хосте и для предупреждения на экране.
## Зона: {shape, pos, dir, r, inner, half, width}. circle — круг, ring — кольцо, cone — сектор, line — полоса.

const HERO := 4.0        # запас на ступни героя у полосы


static func hits(z: Dictionary, point: Vector2) -> bool:
	var v: Vector2 = point - z.pos
	var r := float(z.r)
	if z.shape == "line":
		var dir: Vector2 = z.dir
		var along := v.dot(dir)
		return along >= 0.0 and along <= r and absf(v.cross(dir)) <= float(z.width)
	if v.length() > r:
		return false
	if z.shape == "ring":
		return v.length() >= float(z.inner)
	if z.shape == "cone":
		return v.is_zero_approx() or Vector2(z.dir).dot(v.normalized()) >= cos(float(z.half))
	return true
