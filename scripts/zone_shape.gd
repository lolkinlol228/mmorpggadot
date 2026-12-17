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


## Контур фигуры относительно её точки. Кольцо отдаёт два круга подряд.
static func outline(z: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var r := float(z.r)
	match str(z.shape):
		"line":
			var dir: Vector2 = z.dir
			var side := dir.orthogonal() * float(z.width)
			return PackedVector2Array([-side, side, dir * r + side, dir * r - side])
		"cone":
			var at := Vector2(z.dir).angle()
			out.append(Vector2.ZERO)
			for i in 25:
				out.append(Vector2.from_angle(at + float(z.half) * (i / 12.0 - 1.0)) * r)
		_:
			for i in 40:
				out.append(Vector2.from_angle(i * TAU / 40.0) * r)
	return out
