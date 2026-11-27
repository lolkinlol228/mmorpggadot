extends Node2D
## Метки над всем, с чем можно взаимодействовать (хранилище, торговка, доска, жители):
## покачивающийся значок, кольцо на земле и подсказка «[E] …», когда подходишь или наводишь мышь.
## Всё без значка — декорация.

const Sites := preload("res://scripts/adventure_sites.gd")
const Kit := preload("res://scripts/ui_kit.gd")
const MINE_GATE := preload("res://assets/custom/world/mine_gate.png")
const WOLF := preload("res://assets/custom/wolf.png")   # туша: первый кадр волка, лежит на боку
const SKIN_RANGE := 60.0                                 # host_professions.field разделывает в 64 px
const RANGE := 40.0
const ICONS := {"market": Vector2i(13, 12),"bank": "coin", "shop": Vector2i(0, 10), "board": "!", "talk": Vector2i(1, 4)}

var game
var spots: Array = []
var focused := -1
var prompt: Label
var t := 0.0


func _ready() -> void:
	z_index = 40
	spots = World.zones.get("interact", []).duplicate() + Sites.spots(World)
	prompt = Kit.label("", 9, Color(1, 0.92, 0.6))
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.size = Vector2(140, 12)
	prompt.visible = false
	add_child(prompt)


func spot(i: int) -> Dictionary:
	return spots[i]


func _process(delta: float) -> void:
	t += delta
	var best := -1
	var best_d := RANGE
	var mouse := get_global_mouse_position()
	for i in spots.size():
		if not spot_visible(spots[i]):
			continue
		var p := Vector2(spots[i].x, spots[i].y)
		var d := p.distance_to(game.my_pos)
		var hover := mouse.distance_to(p - Vector2(0, float(spots[i].h) * 0.5)) < 14.0 and d < 140.0
		if hover:
			d = 0.0
		if d < best_d:
			best_d = d
			best = i
	focused = best
	var carcass := _near_carcass()
	if focused >= 0:
		var s: Dictionary = spots[focused]
		prompt.text = "[E] " + s.label
		prompt.position = Vector2(s.x - 70, s.y - float(s.h) - 26)
		prompt.visible = true
	elif carcass != Vector2.INF:                               # E без цели рядом — разделать тушу
		prompt.text = "[E] Снять шкуру"
		prompt.position = carcass + Vector2(-70, -30)
		prompt.visible = true
	else:
		prompt.visible = false
	queue_redraw()


## Ближайшая туша волка в досягаемости или Vector2.INF.
func _near_carcass() -> Vector2:
	var best := Vector2.INF
	for id in game.adventure_marks:
		var p: Vector2 = game.adventure_marks[id]
		if str(id).begins_with("hide_") and p.distance_to(game.my_pos) <= SKIN_RANGE and p.distance_to(game.my_pos) < best.distance_to(game.my_pos):
			best = p
	return best


func _draw() -> void:
	var gate := Rect2(Sites.MINE_GATE - Vector2(22, 26), Vector2(44, 34))   # tools/art/mine.py: затоплен | открыт
	draw_texture_rect_region(MINE_GATE, gate, Rect2(44 if World.mine_open else 0, 0, 44, 34))
	draw_rect(Sites.CAVE, Color(0.13, 0.10, 0.20, 0.25))
	draw_rect(Sites.CAVE, Color(0.46, 0.32, 0.58, 0.48), false, 2.0)
	for id in game.adventure_marks:
		var p: Vector2 = game.adventure_marks[id]
		var pet := str(id).begins_with("pet_")
		if pet:
			draw_circle(p, 7.0, Color.AQUAMARINE)
			draw_circle(p, 3.0, Color.BISQUE)
			continue
		# туша волка: тёмное пятно под ней и сам волк кверху лапами, приглушённый
		draw_set_transform(p + Vector2(0, 2), 0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 15.0, Color(0.32, 0.08, 0.08, 0.45))
		draw_set_transform(p + Vector2(0, -6), 0, Vector2(1, -1))
		draw_texture_rect_region(WOLF, Rect2(-20, -13, 40, 26), Rect2(0, 0, 40, 26), Color(0.62, 0.55, 0.55))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if Rules.Gifts.has_flag(game.me, "see_traps"):
		for hazard in Sites.HAZARDS:
			if hazard[0] == "trap":
				draw_arc(hazard[1], 38.0, 0.0, TAU, 32, Color.TOMATO, 2.0)
	for i in spots.size():
		var s: Dictionary = spots[i]
		if not spot_visible(s):
			continue
		var base := Vector2(s.x, s.y)
		var top := base - Vector2(0, float(s.h) + 8 + sin(t * 3.0 + i) * 2.0)
		var on := i == focused
		if on:                                                    # кольцо на земле под целью
			draw_set_transform(base + Vector2(0, 1), 0, Vector2(1, 0.4))
			draw_arc(Vector2.ZERO, 13.0 + sin(t * 5.0), 0, TAU, 24, Color(1, 0.9, 0.5, 0.8), 1.5)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		if s.kind == "market":
			draw_rect(Rect2(base + Vector2(-7, -21), Vector2(14, 14)), Color(0.26, 0.18, 0.12))
			draw_rect(Rect2(base + Vector2(-7, -21), Vector2(14, 14)), Color(0.80, 0.65, 0.37), false)
			draw_line(base + Vector2(0, -7), base + Vector2(0, 1), Color(0.36, 0.24, 0.15), 3)
		var a := 1.0 if on else 0.8
		if s.get("action", "") == "ore" and Rules.Gifts.has_flag(game.me, "see_ore"):
			draw_circle(base, 16.0, Color(0.38, 0.78, 1.0, 0.30))
		draw_circle(top, 6.5, Color(0.08, 0.07, 0.11, 0.75 * a))
		draw_arc(top, 6.5, 0, TAU, 16, Color(1, 0.85, 0.45, a), 1.0)
		var ic = ICONS.get(s.kind, "!")
		if ic is Vector2i:
			draw_texture_rect(Items.icon_at(ic), Rect2(top - Vector2(5, 5), Vector2(10, 10)), false, Color(1, 1, 1, a))
		elif ic == "coin":
			draw_texture_rect(Items.coin_icon(1), Rect2(top - Vector2(5, 5), Vector2(10, 10)), false, Color(1, 1, 1, a))
		else:
			draw_rect(Rect2(top + Vector2(-1, -4), Vector2(2, 5)), Color(1, 0.85, 0.3, a))
			draw_rect(Rect2(top + Vector2(-1, 2), Vector2(2, 2)), Color(1, 0.85, 0.3, a))


## Скрывает подсказку тайника до подхода вплотную.
func spot_visible(s: Dictionary) -> bool:
	return s.get("action", "") != "chest" or game.my_pos.distance_to(Vector2(s.x, s.y)) <= 36.0
