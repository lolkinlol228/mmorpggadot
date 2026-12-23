extends Node2D
## Опасная зона на земле: заполняется, пока враг замахивается, вспыхивает при ударе
## и остаётся лежать, если это лужа, валун или каменная стена.

const Danger := preload("res://scripts/danger.gd")
const INK := {"hit": "ff9060", "goo": "73daa1", "web": "ceb6e5", "bone": "ded6b4", "sound": "ffce77", "chain": "c9d2dc",
	"rock": "d0b48c", "blood": "ff6c6c", "arrow": "ffdb68", "wolf": "e8e2d2", "frost": "a8e4ff", "spark": "8fd3ff", "rise": "9ad9a0", "fire": "ffab52", "ash": "b9b2ae", "shade": "c39bff", "water": "7fc8f0", "wind": "d8f2ff", "melt": "ffb040", "steam": "dfe6ea", "chalk": "f2eee0", "mold": "c98a62", "storm": "8fdcff"}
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
var mark: Node2D             # вид зоны на земле


func _ready() -> void:
	position = z.pos
	mark = Danger.new()
	mark.show_behind_parent = true
	add_child(mark)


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
	if t < warn:
		mark.lay(z, ink, look, Danger.SWING, t / maxf(0.01, warn), t)
		if z.has("sign"):
			_chalk(int(z.sign), ink)
		if z.get("bud", false):
			draw_texture(preload("res://assets/custom/props/song_cap.png"),Vector2(-10,-14),Color.PLUM)
		if z.get("fin", false):
			draw_colored_polygon(PackedVector2Array([Vector2(-10,2),Vector2(6,-12),Vector2(9,2)]),Color.DARK_OLIVE_GREEN)
		return
	var since := t - warn
	var stay := float(z.get("stay", 0.0))
	var lies := since < stay
	var alpha := minf(1.0, (stay - since) / 0.35)
	mark.visible = false
	if since < 0.22:
		mark.lay(z, ink, look, Danger.HIT, since / 0.22, t)
	elif lies and look in ["goo", "fire", "web", "frost"]:             # лежит тихо, но видно, куда не ступать
		mark.lay(z, ink, look, Danger.LIE, 1.0, t, alpha)
	if not lies:
		return
	if look == "fire":
		preload("res://scripts/burnt_art.gd").flames(self, Vector2.ZERO, float(z.r), t + float(z.id), alpha)
	elif look == "ash":
		for i in 9:
			var at := Vector2.from_angle(i * 2.4 + t * 0.4) * float(z.r) * (0.15 + 0.09 * i)
			draw_circle(at.round(), float(z.r) * 0.3, Color(0.55, 0.52, 0.52, 0.3 * alpha))
	elif look == "rock":
		_boulder(minf(1.0, since / 0.12), alpha)


## Каменная защита: стальная дуга закрывает сторону, в сторону золотой точки можно бить.
func _guard() -> void:
	var left := float(z.warn) - t
	mark.visible = false
	if left <= 0.0:
		return
	var a := minf(1.0, left / 0.3)
	mark.lay(z, Color.WHITE, "guard", Danger.SHIELD, 0.0, t, a)
	if float(z.half) < PI:
		var back := (-Vector2(z.dir) * (float(z.r) + 3.0 + sin(t * 8.0) * 2.0)).round()
		draw_rect(Rect2(back - Vector2(4, 4), Vector2(8, 8)), Color(0.16, 0.12, 0.1, a))
		draw_rect(Rect2(back - Vector2(3, 3), Vector2(6, 6)), Color(1.0, 0.82, 0.35, a))


## Знак мелом: треугольник, крест или круг литейщиков. Пишется по штриху, дописан — взорвётся.
func _chalk(i: int, ink: Color) -> void:
	var line: Array = [[Vector2(0, -9), Vector2(9, 6), Vector2(-9, 6), Vector2(0, -9)], [Vector2(-8, -7), Vector2(8, 7), Vector2(0, 0), Vector2(8, -7), Vector2(-8, 7)], [Vector2(0, -9), Vector2(8, -3), Vector2(6, 7), Vector2(-6, 7), Vector2(-8, -3), Vector2(0, -9)]][i]
	var part := clampf(t / (float(z.warn) * 0.7), 0.0, 1.0) * (line.size() - 1)
	for k in line.size() - 1:
		if part > k:
			var to: Vector2 = line[k].lerp(line[k + 1], minf(1.0, part - k))
			draw_line(line[k] + Vector2(1, 1), to + Vector2(1, 1), Color(0.1, 0.08, 0.1, 0.7), 3.0)
			draw_line(line[k], to, ink, 2.0)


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
