extends Node2D
## Одна часть картины умения: волна, трещины, пламя, кристаллы, столп света и так далее.
## Живёт dur секунд и убирает себя. Размер r - настоящий радиус удара.

const P := preload("res://scripts/pixel_paint.gd")
const GROUND := ["wave", "crack", "rune", "scorch", "mark"]        # лежит под ногами
const STANDS := ["beam", "flames", "crystals", "smoke"]              # стоит на земле: герой может быть и спереди, и сзади

var kind := ""
var r := 30.0
var dur := 0.5
var wait := 0.0
var dir := Vector2.RIGHT
var m: Array = []
var opt := {}
var t := 0.0
var half := 0
var rng := RandomNumberGenerator.new()
var bits: Array = []


static func play(game, kind_: String, at: Vector2, r_: float, dur_: float, ramp: String, opt_ := {}) -> Node2D:
	if kind_ in ["flames", "crystals"] and not opt_.has("half"):       # дальняя половина за героем, ближняя перед ним
		var back: Dictionary = opt_.duplicate()
		back.half = -1
		play(game, kind_, at, r_, dur_, ramp, back)
		opt_ = opt_.duplicate()
		opt_.half = 1
	var n = load("res://scripts/skill_paint.gd").new()
	n.kind = kind_
	n.r = r_
	n.dur = dur_
	n.m = P.ramp(ramp)
	n.opt = opt_
	n.wait = float(opt_.get("wait", 0.0))
	n.dir = opt_.get("dir", Vector2.RIGHT)
	n.half = int(opt_.get("half", 0))
	n.position = at.round()
	n.z_index = int(opt_.get("z", -1 if kind_ in GROUND else (0 if kind_ in STANDS else 4)))
	n.rng.seed = int(at.x * 7.0 + at.y * 13.0) + kind_.hash()
	n._prepare()
	if kind_ in ["flames", "crystals"]:
		n.bits = n.bits.filter(func(b): return (b[0].y > 0.0) == (n.half > 0))
		n.position.y += n.half
	(game if kind_ in GROUND else game.entities).add_child(n)
	return n


func _prepare() -> void:
	match kind:
		"crack":
			var rays := clampi(roundi(r / 5.0), 5, 11)
			for i in rays:
				var a := (i + rng.randf_range(-0.3, 0.3)) * TAU / rays
				var pts := [Vector2.ZERO]
				var far := r * rng.randf_range(0.6, 1.0)
				for j in range(1, 6):
					a += rng.randf_range(-0.35, 0.35)
					pts.append(Vector2(cos(a), sin(a) * P.FLAT) * far * j / 5.0)
				bits.append(pts)
		"chunks":
			for i in clampi(roundi(r / 4.0), 6, 14):
				var a := rng.randf() * TAU
				bits.append([Vector2(cos(a), sin(a) * P.FLAT) * r * rng.randf_range(0.1, 0.5), Vector2(cos(a), sin(a) * P.FLAT) * r * rng.randf_range(0.5, 1.3),
					rng.randf_range(12.0, 34.0), rng.randi_range(2, 4)])
		"flames", "crystals":
			var ring: bool = opt.get("ring", false)
			var n := clampi(roundi(r / (3.6 if ring else 4.0)), 6, 20)
			for i in n:
				var a := i * TAU / n + rng.randf_range(-0.2, 0.2)
				var far := r * (rng.randf_range(0.82, 0.98) if ring else sqrt((i + 0.5) / n) * 0.92)
				if not ring:
					a = i * 2.4
				bits.append([Vector2(cos(a), sin(a) * P.FLAT) * far, rng.randf_range(0.7, 1.15), far / r * (0.1 if ring else 0.22) + rng.randf() * 0.05, rng.randf() * TAU])
			bits.sort_custom(func(a, b): return a[0].y < b[0].y)
		"motes":
			for i in int(opt.get("n", 12)):
				bits.append([rng.randf_range(-r, r), rng.randf_range(-6.0, 6.0), rng.randf_range(0.0, 0.5), rng.randf_range(20.0, 44.0)])
		"smoke":
			for i in int(opt.get("n", 10)):
				var a := rng.randf() * TAU
				bits.append([Vector2(cos(a), sin(a) * 0.6) * r * rng.randf_range(0.2, 1.0), rng.randf_range(3.5, 6.5), rng.randf() * 0.2])
		"rain":
			var n := clampi(roundi(r / 3.2), 9, 20)
			for i in n:
				var a := i * 2.4
				var far := r * sqrt((i + 0.5) / n) * 0.94
				bits.append([Vector2(cos(a), sin(a) * P.FLAT) * far, rng.randf_range(-0.12, 0.1)])
			bits.sort_custom(func(a, b): return a[0].y < b[0].y)
		"streaks":
			for i in 12:
				bits.append([rng.randf_range(-13.0, 7.0), rng.randf(), rng.randf_range(10.0, 26.0)])


func _process(delta: float) -> void:
	t += delta
	if t >= wait + dur:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if t < wait:
		return
	call("_" + kind, clampf((t - wait) / dur, 0.0, 1.0))


# ---------- на земле
func _wave(k: float) -> void:
	var far := r * (1.0 - pow(1.0 - k, 2.4))
	var fat := maxf(1.0, (1.0 - k) * float(opt.get("fat", 7.0)))
	var keep := 1.0 if k < 0.55 else 1.0 - (k - 0.55) / 0.45
	P.ring(self, Vector2.ZERO, far, far - fat * 1.7, m[2], keep * 0.7)
	P.ring(self, Vector2.ZERO, far, far - fat, m[1], keep)
	P.ring(self, Vector2.ZERO, far, far - maxf(1.0, fat * 0.4), m[0], keep)


func _crack(k: float) -> void:
	var grow := minf(1.0, k / 0.14)
	var fade := clampf((k - 0.6) / 0.4, 0.0, 1.0)
	for side in 2:
		for pts in bits:
			for j in 5:
				if j / 5.0 >= grow or j / 5.0 >= 1.0 - fade:
					break
				var w := 3.0 if j < 2 else (2.0 if j < 4 else 1.0)
				if side == 0:
					P.line(self, pts[j] + Vector2(0, 1), pts[j + 1] + Vector2(0, 1), m[1], w)
				else:
					P.line(self, pts[j], pts[j + 1], Color("1e1618"), w)
	if opt.has("hot") and k < 0.7:                          # в трещинах светится
		var hot: Array = P.ramp(opt.hot)
		for pts in bits:
			for j in 3:
				if j / 3.0 < 1.0 - k / 0.7:
					P.line(self, pts[j], pts[j + 1], hot[1 if j else 0])


func _scorch(k: float) -> void:
	P.ring(self, Vector2.ZERO, r, 0.0, Color(0.1, 0.07, 0.08, 0.5 if k < 0.6 else 0.5 * (1.0 - (k - 0.6) / 0.4)))
	P.ring(self, Vector2.ZERO, r * 0.7, 0.0, Color(0.06, 0.04, 0.05, 0.5 * (1.0 - k)))


## Куда упадёт: кольцо сжимается к точке удара.
func _mark(k: float) -> void:
	P.ring(self, Vector2.ZERO, r, r - 2.0, m[2])
	P.ring(self, Vector2.ZERO, r - 1.0, r - 2.0, m[1])
	var q := r * (1.0 - k)
	P.ring(self, Vector2.ZERO, q, q - 2.0, m[1])
	P.ring(self, Vector2.ZERO, r * k * 0.6, 0.0, Color(0.05, 0.03, 0.06, 0.45))


## Круг с лучами и знаками, поворачивается.
func _rune(k: float) -> void:
	var open := minf(1.0, k / 0.18)
	var keep := 1.0 if k < 0.6 else 1.0 - (k - 0.6) / 0.4
	var q := r * (0.5 + 0.5 * open)
	P.ring(self, Vector2.ZERO, q, q - 2.0, m[1], keep)
	P.ring(self, Vector2.ZERO, q * 0.78, q * 0.78 - 1.0, m[2], keep)
	for i in 6:
		var a := i * TAU / 6.0 + k * 1.6
		var b := a + TAU / 3.0
		if keep > i / 6.0:
			P.line(self, Vector2(cos(a), sin(a) * P.FLAT) * q * 0.76, Vector2(cos(b), sin(b) * P.FLAT) * q * 0.76, m[2])
			var e := Vector2(cos(a), sin(a) * P.FLAT) * q
			P.px(self, e.x - 1, e.y - 1, m[0], 3, 2)


# ---------- удары
func _arc(k: float) -> void:
	var span := float(opt.get("span", 2.8))
	var way := float(opt.get("way", 1.0))
	var head := 1.0 - pow(1.0 - minf(1.0, k / 0.45), 2.0)
	var tail := clampf((k - 0.3) / 0.7, 0.0, 1.0)
	var a := dir.angle()
	P.crescent(self, dir * float(opt.get("off", 4.0)), r, a + way * (tail - 0.5) * span, a + way * (head - 0.5) * span,
		float(opt.get("fat", 9.0)) * (1.0 - tail * 0.6), m, float(opt.get("flat", 0.7)))


## Вращение: два клинка-полумесяца идут по кругу, задняя половина рисуется за героем.
func _whirl(k: float) -> void:
	var a := dir.angle() + (1.0 - pow(1.0 - k, 1.5)) * TAU * float(opt.get("turns", 1.6))
	var grow := minf(1.0, k / 0.2)
	var fade := clampf((k - 0.65) / 0.35, 0.0, 1.0)
	var n := int(opt.get("n", 2))
	for i in n:
		var head := a + i * TAU / n
		P.crescent(self, Vector2.ZERO, r * (0.6 + 0.4 * grow), head - (TAU / n * 0.85) * grow * (1.0 - fade), head, float(opt.get("fat", 10.0)) * (1.0 - fade * 0.7), m, P.FLAT + 0.08, half)


## Выпад: светлый клин вдоль удара.
func _lunge(k: float) -> void:
	var head := minf(1.0, k / 0.3) * r
	var tail := clampf((k - 0.25) / 0.75, 0.0, 1.0) * r
	var s := dir.orthogonal()
	var w := float(opt.get("fat", 4.0)) * (1.0 - k)
	for part in [[1.0, 2], [0.6, 1], [0.25, 0]]:
		P.poly(self, PackedVector2Array([dir * tail, dir * lerpf(tail, head, 0.7) + s * w * part[0], dir * head, dir * lerpf(tail, head, 0.7) - s * w * part[0]]), m[part[1]])


func _spark(k: float) -> void:
	if k < 0.45:
		P.burst(self, Vector2.ZERO, r * (0.6 + k), m, dir.angle(), int(opt.get("rays", 8)))
	for i in 7:
		var a := dir.angle() + i * TAU / 7.0
		var q := r * (0.5 + k * 1.1)
		P.line(self, Vector2.from_angle(a) * q, Vector2.from_angle(a) * (q + r * 0.4 * (1.0 - k)), m[0 if k < 0.5 else 1])


func _chunks(k: float) -> void:
	for b in bits:
		var at: Vector2 = b[0].lerp(b[1], k) - Vector2(0, sin(minf(1.0, k * 1.25) * PI) * b[2])
		var s: float = b[3] if k < 0.75 else b[3] - 1.0
		if s < 1.0:
			continue
		P.px(self, at.x - 1, at.y - 1, m[3], s + 2, s + 2)
		P.px(self, at.x, at.y, m[1], s, s)
		P.px(self, at.x, at.y, m[0], s, 1)
	var dust := []                                           # пыль по краю
	for i in 9:
		var a := i * TAU / 9.0 + 0.4
		dust.append([Vector2(cos(a), sin(a) * P.FLAT) * r * (0.35 + k * 0.65) - Vector2(0, k * 6.0), (1.0 - k) * (4.0 + i % 3)])
	P.cloud(self, dust, [m[0], m[0].lerp(m[1], 0.4), m[1]])


# ---------- стихии
func _flames(k: float) -> void:
	var tall := float(opt.get("tall", 22.0))
	for b in bits:
		var u: float = clampf((k - b[2]) / (1.0 - b[2]), 0.0, 1.0)
		if u <= 0.0:
			continue
		var h: float = tall * b[1] * minf(1.0, u / 0.15) * (1.0 - pow(u, 2.5))
		P.flame(self, b[0], h, t * 22.0 + b[3], m)
		if u > 0.5:                                         # искры уходят вверх
			P.px(self, b[0].x + sin(b[3] + u * 6.0) * 3.0, b[0].y - tall * u * 1.4, m[1 if u < 0.8 else 2])


## Взрыв: шар огня, потом чёрный дым.
func _boom(k: float) -> void:
	if k > 0.25:
		var u := (k - 0.25) / 0.75
		var smoke := []
		for i in 9:
			var a := i * TAU / 9.0 + 0.3
			smoke.append([Vector2(cos(a), sin(a) * 0.6) * r * (0.4 + u * 0.4) - Vector2(0, u * r * 0.8), r * (0.3 + i % 3 * 0.06) * (1.0 - u)])
		P.cloud(self, smoke, [Color("8c7a78"), Color("5c4e54"), Color("38303a")])
	if k < 0.5:
		var u := k / 0.5
		P.burst(self, Vector2.ZERO, r * (0.7 + u * 0.6), [m[1], m[2], m[3]], 0.3, 11)
		P.disc(self, Vector2.ZERO, r * (0.5 + u * 0.3) * (1.0 - u * 0.5), m[1])
		P.disc(self, Vector2(0, -r * 0.1), r * 0.42 * (1.0 - u), m[0])


func _crystals(k: float) -> void:
	var tall := float(opt.get("tall", 17.0))
	for b in bits:
		var u: float = clampf((k - b[2] * 0.7) / (1.0 - b[2] * 0.7), 0.0, 1.0)
		if u <= 0.0:
			continue
		var out: Vector2 = Vector2(b[0].x / r * 0.7, -1.0).normalized()
		if u < 0.72:
			P.crystal(self, b[0], out, tall * b[1] * (1.0 - pow(1.0 - minf(1.0, u / 0.14), 2.0)), 3.0, m)
		else:                                               # раскололся
			var v: float = (u - 0.72) / 0.28
			for i in 4:
				var q: Vector2 = b[0] + out * tall * b[1] * i / 4.0 + Vector2((i - 1.5) * 5.0 * v + b[0].x / r * 5.0 * v, v * v * 9.0 - v * 4.0)
				P.px(self, q.x, q.y, m[0 if i % 2 else 1], 2.0 if v < 0.6 else 1.0, 2.0 if v < 0.6 else 1.0)


## Столп света: распахивается и сужается в нить.
func _beam(k: float) -> void:
	var tall := float(opt.get("tall", 190.0))
	var w := r * (minf(1.0, k / 0.12) if k < 0.12 else pow(1.0 - (k - 0.12) / 0.88, 0.8))
	for part in [[1.0, 2], [0.72, 1], [0.4, 0]]:
		var q: float = maxf(0.5, roundf(w * part[0]))
		draw_rect(Rect2(-q, -tall, q * 2.0, tall), Color(m[part[1]], 0.75 if part[1] == 2 else 1.0))
		P.ring(self, Vector2.ZERO, q * 1.7, 0.0, m[part[1]])
	for i in 9:                                             # края дрожат, искры вверх
		var y := -fposmod(i * 23.0 + t * 90.0, tall * 0.6)
		var x := (w + 3.0) * (1 if i % 2 else -1) + sin(i * 2.0 + t * 9.0) * 2.0
		P.px(self, x, y, m[0 if i % 3 else 1], 1, 3)


## Молния сверху: ломаная с ветками, меняет форму каждые 50 мс.
func _bolt(k: float) -> void:
	if k > 0.8 or int(k * 12.0) % 4 == 3:
		return
	rng.seed = int(t / 0.05)
	var at := Vector2.ZERO
	while at.y > -float(opt.get("tall", 170.0)):
		var to := at + Vector2(rng.randf_range(-9, 9), rng.randf_range(-20, -10))
		P.line(self, at + Vector2(-1, 0), to + Vector2(-1, 0), m[2], 3.0)
		P.line(self, at, to, m[0], 1.0)
		if rng.randf() < 0.3:
			P.line(self, at, at + Vector2(rng.randf_range(-16, 16), rng.randf_range(2, 12)), m[1])
		at = to


## Падают с неба и бьют точно в срок: stuff - arrow, fire, ice. Стрелы остаются торчать.
func _rain(_k: float) -> void:
	var land := float(opt.get("land", 0.35))
	var now := t - wait
	var way := Vector2(0.24, 1.0).normalized()
	for b in bits:
		var u: float = now - land - b[1]
		var to: Vector2 = b[0]
		if u < 0.0:
			if u < -0.26:
				continue
			var at: Vector2 = to + way * u * 620.0
			match str(opt.stuff):
				"ice":
					P.crystal(self, at - way * 12.0, way, 13.0, 2.4, m)
				_:
					_arrow(at, way, opt.stuff == "fire")
		else:
			var left := clampf(1.0 - u / maxf(0.05, dur - land - b[1]), 0.0, 1.0)
			if u < 0.09:
				P.burst(self, to, 5.0, m if opt.stuff != "arrow" else P.ramp("earth"), 0.4, 6)
			if opt.stuff == "arrow" and left > 0.25:
				P.line(self, to - way * 12.0 + Vector2(1, 0), to + Vector2(1, 0), Color("3a2620"))
				P.line(self, to - way * 12.0, to, Color("d09a60"))
				P.px(self, to.x - 5, to.y - 15, Color("a4dc86"), 5, 2)
				P.px(self, to.x - 4, to.y - 13, Color("5c9450"), 4, 2)
			elif opt.stuff == "fire":
				P.flame(self, to, 13.0 * left, t * 20.0 + to.x, m)
			elif opt.stuff == "ice" and u < 0.3:
				P.crystal(self, to, Vector2(to.x / r * 0.6, -1).normalized(), 9.0 * minf(1.0, u / 0.05), 2.0, m)


func _arrow(at: Vector2, way: Vector2, lit: bool) -> void:
	P.line(self, at - way * 26.0, at - way * 14.0, Color(1, 1, 1, 0.3))
	P.line(self, at - way * 13.0 + Vector2(1, 0), at + Vector2(1, 0), Color("4a3026"))
	P.line(self, at - way * 13.0, at, Color("d09a60"))
	P.px(self, at.x - way.x * 13.0 - 2, at.y - 15, Color("a4dc86"), 5, 4)
	if lit:
		P.line(self, at - way * 22.0, at, m[2], 3.0)
		P.line(self, at - way * 12.0, at, m[1], 2.0)
	P.px(self, at.x - 1, at.y - 2, m[0] if lit else Color("eef2f4"), 2, 3)


## Метеор: глыба с огненным хвостом, приходит в точку за dur.
func _rock(k: float) -> void:
	var way := Vector2(0.5, 0.86)
	var at := -way * 230.0 * (1.0 - k * k)
	for i in range(9, -1, -1):
		var q := at - way * i * 6.0 + Vector2(sin(t * 30.0 + i) * 2.0, 0)
		P.disc(self, q, maxf(1.0, r * (1.15 - i * 0.1)), m[3 if i > 6 else (2 if i > 2 else 1)])
	P.disc(self, at, r, Color("3a2c2e"))
	P.disc(self, at, r - 1.0, Color("6e5850"))
	P.disc(self, at - Vector2(r * 0.25, r * 0.3), r * 0.55, Color("94786a"))
	for i in 4:
		var a := i * 1.7 + t * 6.0
		P.px(self, at.x + cos(a) * r * 0.5, at.y + sin(a) * r * 0.5, m[1], 2, 2)


## Молот света падает сверху.
func _maul(k: float) -> void:
	var y := -150.0 * (1.0 - k * k * k)
	draw_rect(Rect2(-2, y - 44, 4, 30), m[3])
	draw_rect(Rect2(-1, y - 44, 1, 30), m[2])
	draw_rect(Rect2(-r - 1, y - 19, r * 2 + 2, 20), m[3])
	draw_rect(Rect2(-r, y - 18, r * 2, 18), m[1])
	draw_rect(Rect2(-r, y - 18, r * 2, 3), m[0])
	draw_rect(Rect2(-r, y - 5, r * 2, 5), m[2])
	for i in 6:
		P.px(self, -r + i * r * 0.4, y - 48 - i % 3 * 8, m[1], 1, 7)


# ---------- вокруг героя
## Знаки поднимаются: plus - лечение, up - скорость, leaf, spark, drop.
func _motes(k: float) -> void:
	for b in bits:
		var u: float = (k - b[2]) / 0.5
		if u <= 0.0 or u >= 1.0:
			continue
		var way := -1.0 if not opt.get("fall", false) else 1.0
		var at := Vector2(b[0] + sin(u * 5.0 + b[0]) * 1.5, b[1] + way * u * b[3] - (0.0 if way < 0.0 else b[3]))
		P.sign(self, str(opt.get("sign", "spark")) if u < 0.8 else "spark", at, m)


func _smoke(k: float) -> void:
	var puffs := []
	for b in bits:
		var u: float = clampf((k - b[2]) / 0.75, 0.0, 1.0)
		if u > 0.0 and u < 1.0:
			puffs.append([b[0] * Vector2(0.6 + u * 0.8, 0.5) - Vector2(0, 2.0 + u * 27.0 * b[1] / 6.5), b[1] * (0.6 + u) * (1.0 - u * u)])
	P.cloud(self, puffs, [m[1], m[2], m[3]])


## Крик: дуги расходятся по обе стороны от головы.
func _shout(k: float) -> void:
	for i in 3:
		var u := k * 1.5 - i * 0.2
		if u <= 0.0 or u >= 1.0:
			continue
		var q := 8.0 + u * r
		for s in [0.0, PI]:
			P.crescent(self, Vector2.ZERO, q, s - 0.65, s + 0.65, 5.0 * (1.0 - u), m, 0.9)


## Полосы скорости от прежнего места к новому: dir - весь путь.
func _streaks(k: float) -> void:
	var way := dir.normalized()
	var s := way.orthogonal()
	for b in bits:
		var u: float = b[1] * 0.7 + k * 0.5
		if u > 1.0:
			continue
		var at: Vector2 = -dir * (1.0 - u) + s * b[0] * 0.8 + Vector2(0, -10)
		P.line(self, at, at - way * b[2] * (1.0 - k), m[0 if b[1] > 0.5 else 1])


## Собирается к руке перед заклинанием.
func _gather(k: float) -> void:
	for i in 8:
		var a := i * TAU / 8.0 + k * 3.0
		var q := r * (1.0 - k)
		P.px(self, cos(a) * q, sin(a) * q, m[1 if i % 2 else 0], 2, 2)
	P.disc(self, Vector2.ZERO, 1.0 + k * 3.0, m[1])
	P.disc(self, Vector2.ZERO, k * 2.0, m[0])
