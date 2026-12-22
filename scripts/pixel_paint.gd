extends RefCounted
## Кисти эффектов: всё ложится на целые пиксели мира, без сглаживания и растяжки.
## ci - узел, внутри _draw которого рисуем. Краски идут от светлой к тёмной.

const FLAT := 0.5                # круг на земле виден сбоку сплюснутым
const RAMPS := {
	"fire": ["fff4b2", "ffbe3e", "f06822", "8e2a24"], "ice": ["ecfcff", "9cdef8", "529cdc", "2c589e"],
	"holy": ["fffbe0", "ffe08a", "e8a83c", "8c5a26"], "arcane": ["f6e6ff", "c694ff", "8856dc", "4a2c8c"],
	"blood": ["ffc8b4", "ec544c", "b02834", "641628"], "steel": ["ffffff", "d2e0ea", "8ea2b8", "566278"],
	"earth": ["e8d6b4", "b89a74", "7c6250", "44342e"], "heal": ["f2ffd8", "96ea78", "42a856", "1e6240"],
	"poison": ["f0ffb0", "a6e24a", "5a9c34", "2c5428"], "shadow": ["dcc4f6", "8a68bc", "50387e", "281e42"],
	"wind": ["ffffff", "d8f4dc", "8cc8a8", "4c8478"]}

static var _ramps := {}


static func ramp(name: String) -> Array:
	if not _ramps.has(name):
		_ramps[name] = RAMPS[name].map(func(h): return Color(h))
	return _ramps[name]


static func px(ci: CanvasItem, x: float, y: float, c: Color, w := 1.0, h := 1.0) -> void:
	ci.draw_rect(Rect2(floorf(x), floorf(y), w, h), c)


## Залитый многоугольник построчно. half: -1 - только выше нуля, 1 - только ниже, 0 - весь.
static func poly(ci: CanvasItem, pts: PackedVector2Array, c: Color, half := 0) -> void:
	var top := INF
	var low := -INF
	for p in pts:
		top = minf(top, p.y)
		low = maxf(low, p.y)
	var y := floori(top)
	if half > 0:
		y = maxi(y, 0)
	var end := ceili(low)
	if half < 0:
		end = mini(end, 0)
	var n := pts.size()
	while y < end:
		var line := y + 0.5
		var cuts := PackedFloat32Array()
		for i in n:
			var a := pts[i]
			var b := pts[(i + 1) % n]
			if (a.y <= line) != (b.y <= line):
				cuts.append(a.x + (line - a.y) / (b.y - a.y) * (b.x - a.x))
		cuts.sort()
		for i in range(0, cuts.size() - 1, 2):
			var x0 := roundf(cuts[i])
			var w := roundf(cuts[i + 1]) - x0
			if w > 0.0:
				ci.draw_rect(Rect2(x0, y, w, 1), c)
		y += 1


## Кольцо на земле от ri до ro. keep - какая доля строк видна: так кольцо редеет вместо прозрачности.
static func ring(ci: CanvasItem, at: Vector2, ro: float, ri: float, c: Color, keep := 1.0, flat := FLAT) -> void:
	var ho := maxf(1.0, ro * flat)
	var hi := maxf(0.0, ri * flat)
	for y in range(-ceili(ho), ceili(ho)):
		if keep < 1.0 and fposmod(y * 0.618, 1.0) > keep:
			continue
		var v := y + 0.5
		if absf(v) >= ho:
			continue
		var xo := roundf(sqrt(1.0 - (v / ho) * (v / ho)) * ro)
		var xi := roundf(sqrt(maxf(0.0, 1.0 - (v / hi) * (v / hi))) * ri) if hi > 0.0 and absf(v) < hi else 0.0
		var yy := floorf(at.y) + y
		if xi <= 0.0:
			ci.draw_rect(Rect2(floorf(at.x) - xo, yy, xo * 2.0, 1), c)
		elif xo > xi:
			ci.draw_rect(Rect2(floorf(at.x) - xo, yy, xo - xi, 1), c)
			ci.draw_rect(Rect2(floorf(at.x) + xi, yy, xo - xi, 1), c)


static func disc(ci: CanvasItem, at: Vector2, r: float, c: Color) -> void:
	ring(ci, at, r, 0.0, c, 1.0, 1.0)


## Облако из клубов [место, размер]: слои общие на всё облако, поэтому клубы сливаются, а не лежат шариками.
static func cloud(ci: CanvasItem, puffs: Array, m: Array) -> void:
	for part in [[Vector2.ZERO, 1.0, 2], [Vector2(-0.15, -0.3), 0.78, 1], [Vector2(-0.3, -0.62), 0.36, 0]]:
		for p in puffs:
			var r: float = p[1] * part[1]
			if r >= 0.7 and (part[2] > 0 or p[1] > 3.5):
				disc(ci, p[0] + part[0] * p[1], r, m[part[2]])


## Полумесяц: хвост from, голова to (радианы), толщина растёт к голове.
static func crescent(ci: CanvasItem, at: Vector2, r: float, from: float, to: float, thick: float, m: Array, flat := 0.7, half := 0) -> void:
	if absf(to - from) < 0.08:
		return
	for tone in [[2, 1.0], [1, 0.72], [0, 0.34]]:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 21:
			var u := i / 20.0
			var a := lerpf(from, to, u)
			var d := Vector2(cos(a), sin(a) * flat)
			outer.append(at + d * r)
			inner.append(at + d * (r - thick * sin(pow(u, 1.6) * PI * 0.86) * float(tone[1])))
		inner.reverse()
		outer.append_array(inner)
		poly(ci, outer, m[tone[0]], half)


## Язык пламени: at - низ, h - высота, beat - дрожание.
static func flame(ci: CanvasItem, at: Vector2, h: float, beat: float, m: Array) -> void:
	if h < 2.0:
		return
	var lean := sin(beat) * h * 0.12
	for part in [[1.0, 2], [0.7, 1], [0.38, 0]]:
		var q: float = h * part[0]
		var w := q * 0.32
		poly(ci, PackedVector2Array([at + Vector2(-w * 0.7, 0), at + Vector2(-w, -q * 0.28), at + Vector2(-w * 0.5, -q * 0.55), at + Vector2(lean - w * 0.1, -q),
			at + Vector2(lean * 0.4 + w * 0.6, -q * 0.6), at + Vector2(w, -q * 0.26), at + Vector2(w * 0.7, 0)]), m[part[1]])


## Кристалл из земли: at - основание, d - куда смотрит остриё, h - длина.
static func crystal(ci: CanvasItem, at: Vector2, d: Vector2, h: float, w: float, m: Array) -> void:
	if h < 2.0:
		return
	var s := d.orthogonal() * w
	var neck := at + d * h * 0.62
	poly(ci, PackedVector2Array([at - s * 0.6 - d, neck - s - d, at + d * (h + 1.5), neck + s - d, at + s * 0.6 - d]), m[3])
	poly(ci, PackedVector2Array([at - s * 0.5, neck - s * 0.7, at + d * h, neck + s * 0.7, at + s * 0.5]), m[1])
	poly(ci, PackedVector2Array([at, at + d * h, neck + s * 0.7, at + s * 0.5]), m[2])
	line(ci, at - s * 0.3 + d * h * 0.2, at + d * h * 0.9, m[0])


static func line(ci: CanvasItem, a: Vector2, b: Vector2, c: Color, w := 1.0) -> void:
	var n := maxi(1, ceili(maxf(absf(b.x - a.x), absf(b.y - a.y))))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		px(ci, p.x, p.y, c, w, w)


## Острая звезда удара: короткие и длинные лучи.
static func burst(ci: CanvasItem, at: Vector2, r: float, m: Array, turn := 0.0, rays := 8) -> void:
	for part in [[1.0, 2], [0.78, 1], [0.5, 0]]:
		var pts := PackedVector2Array()
		for i in rays * 2:
			var a := turn + i * PI / rays
			pts.append(at + Vector2.from_angle(a) * r * part[0] * (0.26 if i % 2 else (1.0 if i % 4 == 0 else 0.62)))
		poly(ci, pts, m[part[1]])


## Знак из точек: plus, up, leaf, spark, drop.
static func sign(ci: CanvasItem, kind: String, at: Vector2, m: Array) -> void:
	match kind:
		"plus":
			px(ci, at.x - 2, at.y - 1, m[2], 5, 3)
			px(ci, at.x - 1, at.y - 2, m[2], 3, 5)
			px(ci, at.x - 2, at.y, m[0], 5, 1)
			px(ci, at.x, at.y - 2, m[0], 1, 5)
		"up":
			for i in 3:
				px(ci, at.x - i, at.y + i, m[1])
				px(ci, at.x + i, at.y + i, m[1])
				px(ci, at.x - i, at.y + i + 2, m[2])
				px(ci, at.x + i, at.y + i + 2, m[2])
		"leaf":
			px(ci, at.x - 1, at.y - 1, m[2], 3, 2)
			px(ci, at.x, at.y - 2, m[1], 2, 2)
			px(ci, at.x + 1, at.y - 2, m[0])
		"drop":
			px(ci, at.x, at.y - 2, m[1], 1, 2)
			px(ci, at.x - 1, at.y, m[1], 3, 2)
			px(ci, at.x - 1, at.y, m[0])
		_:
			px(ci, at.x - 1, at.y, m[1], 3, 1)
			px(ci, at.x, at.y - 1, m[1], 1, 3)
			px(ci, at.x, at.y, m[0])
