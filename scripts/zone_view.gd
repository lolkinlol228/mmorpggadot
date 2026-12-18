extends Node2D
## Опасная зона на земле: заполняется, пока враг замахивается, вспыхивает при ударе
## и остаётся лежать, если это лужа, валун или каменная стена.

const Shape := preload("res://scripts/zone_shape.gd")
const RED := Color(0.95, 0.31, 0.17, 0.86)
const INK := {"hit": "ff9060", "goo": "73daa1", "web": "ceb6e5", "bone": "ded6b4", "sound": "ffce77", "chain": "c9d2dc",
	"rock": "d0b48c", "blood": "ff6c6c", "arrow": "ffdb68", "wolf": "e8e2d2", "frost": "a8e4ff", "spark": "8fd3ff", "rise": "9ad9a0", "fire": "ffab52", "ash": "b9b2ae", "shade": "c39bff", "water": "7fc8f0"}
const ROCK_PAL := {"k": "2c2b33", "s": "50505a", "m": "74747c", "l": "9a988f", "i": "bdb7a0", "g": "4d6a4c"}
const ROCK := [
	"......kkkk........",
	"....kkliilkk......",
	"...kliiillmmk.....",
	"..klillllmmmsk....",
	".kmlllmmmkmmssk...",
	".kmmmmmmksmmssk...",
	"kgmmmmmksmmmsssk..",
	"kggmmsmmmmmsssssk.",
	"kgsmmmmmmmssssssk.",
	"ksgsmmmsmssssksskk",
	".ksssmmsssssksssk.",
	"..kksssssskkssk...",
	"....kkkkkk.kkk...."]
static var rock_tex: Texture2D

var z := {}
var t := 0.0
var fade := 0.0
var game


func _ready() -> void:
	position = z.pos


func _process(delta: float) -> void:
	t += delta
	if z.get("look", "") == "guard":
		var v = game.enemy_views.get(int(z.eid)) if game else null
		if v == null or not is_instance_valid(v):
			queue_free()
			return
		position = v.position
	if t >= float(z.warn) + float(z.get("stay", 0.0)) + 0.22:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var look: String = z.get("look", "hit")
	var warn := float(z.warn)
	if look == "guard":
		_guard()
		return
	var ink := Color(str(INK.get(look, INK.hit)))
	var edge := Shape.outline(z)
	if t < warn:
		_warning(edge, ink, clampf(t / maxf(0.01, warn), 0.0, 1.0))
		if z.get("bud", false):
			draw_texture(preload("res://assets/custom/props/song_cap.png"),Vector2(-10,-14),Color.PLUM)
		if z.get("fin", false):
			draw_colored_polygon(PackedVector2Array([Vector2(-10,2),Vector2(6,-12),Vector2(9,2)]),Color.DARK_OLIVE_GREEN)
		if z.get("pulse",false) and z.shape == "ring":
			draw_arc(Vector2.ZERO,z.inner,0,TAU,40,Color.AQUAMARINE,2)
		return
	var since := t - warn
	if since < 0.22:
		_fill(edge, Color(ink, 0.42 * (1.0 - since / 0.22)))
		_rim(edge, Color(ink, 1.0 - since / 0.22), 2.0)
	var stay := float(z.get("stay", 0.0))
	if stay <= 0.0 or since >= stay:
		return
	var alpha := minf(1.0, (stay - since) / 0.35)
	if look == "goo":
		_fill(edge, Color(0.2, 0.46, 0.35, 0.42 * alpha))
		_rim(edge, Color(0.45, 0.85, 0.63, 0.7 * alpha), 1.0)
		for i in 5:
			var bubble := Vector2.from_angle(i * 2.4) * float(z.r) * (0.25 + 0.12 * i)
			draw_rect(Rect2(bubble.round(), Vector2(2, 2 if fmod(t * 1.7 + i * 0.4, 1.0) < 0.6 else 1)), Color(0.73, 0.89, 0.68, alpha))
	elif look == "fire":
		_fill(edge, Color(0.3, 0.08, 0.04, 0.45 * alpha))
		_rim(edge, Color(1.0, 0.5, 0.2, 0.8 * alpha), 1.0)
		preload("res://scripts/burnt_art.gd").flames(self, Vector2.ZERO, float(z.r), t + float(z.id), alpha)
	elif look == "ash":
		for i in 9:
			var at := Vector2.from_angle(i * 2.4 + t * 0.4) * float(z.r) * (0.15 + 0.09 * i)
			draw_circle(at.round(), float(z.r) * 0.3, Color(0.55, 0.52, 0.52, 0.3 * alpha))
	elif look in ["web", "frost"]:                                   # нити и стылая земля лежат тихо, но видно, куда не ступать
		_fill(edge, Color(ink, 0.2 * alpha))
		_rim(edge, Color(ink, 0.75 * alpha), 1.0)
		for i in 7:
			var at := Vector2.from_angle(i * 2.4) * float(z.r) * (0.2 + 0.1 * i)
			if z.shape == "line":
				at = Vector2(z.dir) * float(z.r) * (i + 0.5) / 7.0
			draw_line(at - Vector2(3, 2), at + Vector2(3, 2), Color(ink, 0.8 * alpha), 1.0)
			draw_line(at - Vector2(3, -2), at + Vector2(3, -2), Color(ink, 0.8 * alpha), 1.0)
	elif look == "rock":
		_boulder(minf(1.0, since / 0.12), alpha)


func _warning(edge: PackedVector2Array, ink: Color, k: float) -> void:
	_fill(edge, Color(ink, 0.11 + 0.12 * k))
	_rim(edge, RED, 1.0)
	# светлая линия доходит до конца ровно в момент удара
	match str(z.shape):
		"line":
			var dir: Vector2 = z.dir
			var side := dir.orthogonal() * float(z.width)
			for s in [side, -side]:
				draw_line(s, s + dir * float(z.r) * k, ink, 2.0)
		"cone":
			var at := Vector2(z.dir).angle()
			draw_arc(Vector2.ZERO, float(z.r), at - float(z.half), at - float(z.half) + 2.0 * float(z.half) * maxf(0.001, k), 32, ink, 2.0)
		_:
			draw_arc(Vector2.ZERO, float(z.r), -PI / 2, -PI / 2 + TAU * maxf(0.001, k), 48, ink, 2.0)


func _fill(edge: PackedVector2Array, color: Color) -> void:
	if z.shape != "ring":
		draw_colored_polygon(edge, color)
		return
	var part := float(z.inner) / float(z.r)
	var points := PackedVector2Array()
	var order := PackedInt32Array()
	var n := edge.size()
	for p in edge:
		points.append(p * part)
		points.append(p)
	for i in n:
		var a := i * 2
		var b := (a + 2) % (n * 2)
		order.append_array(PackedInt32Array([a, a + 1, b, b, a + 1, b + 1]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, points, PackedColorArray([color]))


func _rim(edge: PackedVector2Array, color: Color, width: float) -> void:
	var closed := edge.duplicate()
	closed.append(edge[0])
	draw_polyline(closed, color, width)
	if z.shape == "ring":
		draw_arc(Vector2.ZERO, float(z.inner), 0, TAU, 40, color, width)


## Каменная защита: стальная дуга закрывает сторону, в сторону золотой точки можно бить.
func _guard() -> void:
	var left := float(z.warn) - t
	if left <= 0.0:
		return
	var a := minf(1.0, left / 0.3)
	var r := float(z.r)
	var at := Vector2(z.dir).angle()
	var half := float(z.half)
	draw_arc(Vector2.ZERO, r, at - half, at + half, 40, Color(0.2, 0.2, 0.26, a), 5.0)
	draw_arc(Vector2.ZERO, r, at - half, at + half, 40, Color(0.74, 0.8, 0.88, a), 3.0)
	if half < PI:
		var back := -Vector2(z.dir) * (r + 3.0 + sin(t * 8.0) * 2.0)
		draw_circle(back, 4.0, Color(0.16, 0.12, 0.1, a))
		draw_circle(back, 2.5, Color(1.0, 0.82, 0.35, a))


func _boulder(up: float, alpha: float) -> void:
	if rock_tex == null:
		var img := Image.create(18, 13, false, Image.FORMAT_RGBA8)
		for y in ROCK.size():
			for x in ROCK[y].length():
				if ROCK[y][x] != ".":
					img.set_pixel(x, y, Color(str(ROCK_PAL[ROCK[y][x]])))
		rock_tex = ImageTexture.create_from_image(img)
	draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.3 * alpha))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_texture(rock_tex, Vector2(-9, -9 + roundf(8.0 * (1.0 - up))), Color(1, 1, 1, alpha))
