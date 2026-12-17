extends Node2D
## Темнота за краем локации: камера у границы заглядывает наружу, а соседние земли видны быть не должны.

const DARK := Color(0.05, 0.06, 0.06)
const OUT := 420.0
const SHADE := [0.5, 0.34, 0.2, 0.1]      # ступеньки тени у самого края земли

var game
var rect := Rect2()


func _ready() -> void:
	z_index = 38


func _process(_delta: float) -> void:
	var now: Rect2 = World.region_rect(game.my_pos)
	if now != rect:
		rect = now
		queue_redraw()


func _draw() -> void:
	var a := rect.position
	var b := rect.end
	draw_rect(Rect2(a.x - OUT, a.y - OUT, rect.size.x + OUT * 2.0, OUT), DARK)
	draw_rect(Rect2(a.x - OUT, b.y, rect.size.x + OUT * 2.0, OUT), DARK)
	draw_rect(Rect2(a.x - OUT, a.y, OUT, rect.size.y), DARK)
	draw_rect(Rect2(b.x, a.y, OUT, rect.size.y), DARK)
	for i in SHADE.size():
		draw_rect(rect.grow(-1.0 - i * 2.0), Color(DARK, SHADE[i]), false, 2.0)
