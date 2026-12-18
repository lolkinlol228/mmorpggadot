extends Node2D
const G := preload("res://scripts/whisper_grove.gd")
const CAP := preload("res://assets/custom/props/song_cap.png")
var game
var last := -1


static func spots() -> Array:
	var out := [{"kind":"land", "action":"grove", "id":"grove:bell", "label":"Ударить в гриб-колокол", "x":G.BELL.x, "y":G.BELL.y, "h":22}]
	for i in 2:
		out.append({"kind":"land", "action":"grove", "id":"grove:" + str(i), "label":"Пройти по ночной тропе", "x":G.BLOOMS[i].x, "y":G.BLOOMS[i].y, "h":20})
	return out


func _process(_delta: float) -> void:
	var light := int(World.night * 16)
	if last != light:
		last = light
		queue_redraw()


func _draw() -> void:
	var night: float = World.night
	for at in G.NOTES + G.BLOOMS + [G.BELL]:
		var bell: bool = at == G.BELL
		var tint := Color.GOLD if bell else Color.AQUAMARINE if at in G.NOTES else Color.PLUM
		if night >= 0.5 or bell:
			for i in 4:
				draw_circle(at - Vector2(0, 6), 8 + 5*i, Color(tint, 0.08))
		draw_texture(CAP, at - Vector2(10, 17), tint * (1.45 if night >= 0.5 or bell else 0.7))
	if night >= 0.5:
		for i in 94:
			var pos := G.ORIGIN + Vector2(90 + i * 127 % 1170, 80 + i * i * 13 % 790)
			draw_circle(pos, 6, Color(0.6, 0.45, 1.0, 0.12))
			draw_rect(Rect2(pos, Vector2(2, 2)), Color(1.3, 1.5, 1.8))
