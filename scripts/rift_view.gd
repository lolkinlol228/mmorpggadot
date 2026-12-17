extends Node2D
## Разлом на земле: трещина в середине, край круга и знак правила. Рисуется под героями.
const Rift := preload("res://scripts/rift_host.gd")
const SIZE := 224
const EDGE := Color(0.72, 0.55, 1.0)

var view                        # event_view.gd
var cracks: Array = []
var seen := Vector2.INF


func _process(_delta: float) -> void:
	visible = view.state.get("kind", "") == "rift"
	if visible:
		queue_redraw()


## Трещины расходятся от середины ломаными и каждый раз ложатся по-новому. Рисунок складывается
## один раз по точкам земли: к концам трещина тоньше, по верхнему краю — тёмный скол, внутри свет.
func _grow(p: Vector2) -> void:
	seen = p
	cracks = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(p)
	for reach in [0.45, 1.0]:
		var rock := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var glow := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var dots := []
		rng.seed = hash(p)
		for i in 8:
			var a := TAU * i / 8.0 + rng.randf_range(-0.3, 0.3)
			_crack(dots, rng, Vector2.ZERO, a, rng.randf_range(62.0, 104.0) * reach, 3.6, true)
		for lay in [[2.0, Color("140a22"), rock], [1.0, Color("3c1f6e"), rock], [0.0, Color("8a5ae0"), glow], [-1.2, Color("e6d4ff"), glow]]:
			for d in dots:
				var w: float = d[1] + lay[0]
				if w >= 0.8:
					var side := maxi(1, roundi(w))
					var at := Vector2i(d[0] + Vector2.ONE * (SIZE / 2.0 - side / 2.0) + (Vector2(0, -1) if lay[0] >= 2.0 else Vector2.ZERO))
					lay[2].fill_rect(Rect2i(at, Vector2i(side, side)), lay[1])
		cracks.append([ImageTexture.create_from_image(rock), ImageTexture.create_from_image(glow)])


func _crack(dots: Array, rng: RandomNumberGenerator, from: Vector2, a: float, length: float, width: float, fork: bool) -> void:
	var at := from
	var went := 0.0
	var turn := a
	while went < length:
		if int(went) % 11 == 0:
			turn = a + rng.randf_range(-0.85, 0.85)
		at += Vector2(cos(turn), sin(turn) * 0.7)
		went += 1.0
		dots.append([at, width * (1.0 - went / length)])
		if fork and int(went) in [24, 46] and rng.randf() < 0.75:
			_crack(dots, rng, at, a + (0.9 if rng.randf() < 0.5 else -0.9), (length - went) * 0.6, width * (1.0 - went / length) * 0.8, false)


func _draw() -> void:
	var s: Dictionary = view.state
	if s.get("kind", "") != "rift":
		return
	var p: Vector2 = s.pos
	var t: float = view.t
	if p != seen:
		_grow(p)
	var open := int(s.phase) > 0
	var pulse := 0.5 + 0.5 * sin(t * 3.0)
	draw_set_transform(p, 0, Vector2.ONE)
	var k := 1.0 if open else 0.45
	var corner := -Vector2.ONE * SIZE / 2.0
	draw_texture(cracks[int(open)][0], corner)
	draw_texture(cracks[int(open)][1], corner, Color(1, 1, 1, 0.65 + 0.35 * pulse))
	if open:
		var r := Rift.R
		draw_circle(Vector2.ZERO, r, Color(0.35, 0.18, 0.6, 0.07))
		for i in 48:                                     # край: рваные штрихи медленно плывут
			var a := TAU * i / 48.0 + t * 0.05
			draw_arc(Vector2.ZERO, r + (i % 3) * 2.0 - 2.0, a, a + 0.085, 3, Color(EDGE, 0.75 if i % 2 else 0.4), 2.0 if i % 4 == 0 else 1.0)
		for i in 26:                                     # осколки у края поднимаются
			var u := fmod(t * 0.35 + i * 0.137, 1.0)
			var at := Vector2.from_angle(i * 2.39) * (r - 3.0) + Vector2(0, -u * 30.0)
			draw_rect(Rect2(at.round(), Vector2(2, 3 if i % 2 else 2)), Color(EDGE, 1.0 - u))
	# столб: узкая щель в воздухе, видно издалека
	var h := 62.0 + pulse * 5.0 if not open else 26.0
	var w := (9.0 if not open else 5.0) * (0.85 + 0.15 * pulse)
	for lay in [[1.6, Color(0.1, 0.05, 0.18, 0.75)], [1.15, Color(0.45, 0.24, 0.85, 0.95)], [0.6, Color(0.9, 0.8, 1.0)]]:
		var ww: float = w * lay[0]
		var hh: float = h * (0.9 + 0.1 * lay[0])
		draw_colored_polygon(PackedVector2Array([Vector2(0, 3), Vector2(-ww * 0.7, -hh * 0.3), Vector2(-ww * 0.35, -hh * 0.55), Vector2(-ww * 0.55, -hh * 0.75),
			Vector2(1, -hh), Vector2(ww * 0.45, -hh * 0.66), Vector2(ww * 0.75, -hh * 0.42), Vector2(ww * 0.4, -hh * 0.18)]), lay[1])
	if not open:
		draw_arc(Vector2.ZERO, Rift.DOOR, 0, TAU, 48, Color(EDGE, 0.25 + 0.4 * pulse), 1.0)
	for i in int(10 * k):
		var u := fmod(t * 0.5 + i * 0.21, 1.0)
		draw_rect(Rect2(Vector2(sin(i * 1.9 + t) * 16.0, -8.0 - u * 60.0).round(), Vector2(2, 2)), Color(EDGE, 1.0 - u))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
