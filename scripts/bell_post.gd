extends Node2D
## Сигнальный колокол на столбе в зале Стража. Золотой — готов, тусклый — ещё остывает после удара.

var ready_in := 0.0
var swing := 0.0
var t := 0.0


func _process(delta: float) -> void:
	t += delta
	ready_in = maxf(0.0, ready_in - delta)
	swing = maxf(0.0, swing - delta)
	queue_redraw()


func _draw() -> void:
	var dark := Color("2a1d24")
	var wood := Color("7c5436")
	var lit := Color("a97a49")
	draw_set_transform(Vector2(0, 1), 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for x in [-12, 9]:
		draw_rect(Rect2(x, -30, 4, 31), dark)
		draw_rect(Rect2(x + 1, -29, 2, 29), wood)
		draw_rect(Rect2(x + 1, -29, 1, 29), lit)
	draw_rect(Rect2(-15, -33, 31, 5), dark)
	draw_rect(Rect2(-14, -32, 29, 3), wood)
	draw_rect(Rect2(-14, -32, 29, 1), lit)
	var on := ready_in <= 0.0 or swing > 0.0
	var shift := roundf(sin(t * 18.0) * 4.0 * minf(1.0, swing))
	var g := func(a: String, b: String): return Color(a) if on else Color(b)
	var rows := [[-2, 5, 2], [-4, 9, 2], [-5, 11, 4], [-6, 13, 3], [-8, 17, 3]]     # колокол из ступеней: [слева, ширина, высота]
	var y := -27.0
	for r in rows:
		draw_rect(Rect2(r[0] - 1 + shift, y, r[1] + 2, r[2] + 1), dark)
		draw_rect(Rect2(r[0] + shift, y, r[1], r[2]), g.call("d68a38", "5d5560"))
		draw_rect(Rect2(r[0] + shift, y, ceilf(r[1] * 0.55), r[2]), g.call("ffda72", "7d7580"))
		draw_rect(Rect2(r[0] + shift + 1, y, 2, r[2]), g.call("fff5bb", "97909a"))
		y += r[2]
	draw_rect(Rect2(-1 - shift, y, 4, 3), dark)
	draw_rect(Rect2(0 - shift, y, 2, 2), g.call("ffce62", "7d7580"))
	if ready_in <= 0.0 and fmod(t, 1.6) < 0.25:                        # блик: сюда и надо заманить удар
		draw_rect(Rect2(-3, -24, 1, 3), Color.WHITE)
		draw_rect(Rect2(-4, -23, 3, 1), Color.WHITE)
