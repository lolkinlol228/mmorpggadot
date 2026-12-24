extends Node
## Крепостная стена Пепельного Брода (рисунки — art/buildings/walls.py). Преграды — BODY.
## Высокие стены, башни и ворота становятся прозрачными, пока за ними стоит свой герой.

const DIR := "res://assets/custom/props/"
const AREA := Rect2(310, 250, 950, 950)
const PAD := 4                       # пустых строк под основанием
const TALL := 26                     # высота прохода над землёй
const STEP := 16                     # боковая стена режется на куски, чтобы герой был то перед ней, то за ней
const GHOST := 0.4
# вид, середина основания
const PIECES := [["town_wall_nw", Vector2(580, 270)], ["town_wall_ne", Vector2(1085, 270)], ["town_wall_s", Vector2(785, 1184)],
	["tower", Vector2(324, 274)], ["town_gate", Vector2(880, 272)], ["town_tower_flag", Vector2(836, 274)], ["town_tower_flag", Vector2(924, 274)], ["tower", Vector2(1246, 274)],
	["town_bastion", Vector2(1246, 972)], ["town_bastion", Vector2(1246, 1064)], ["town_bastion", Vector2(324, 932)], ["town_bastion", Vector2(324, 1024)],
	["tower", Vector2(324, 1187)], ["tower", Vector2(1246, 1187)]]
const SIDES := [["town_wall_w1", Vector2(324, 922)], ["town_wall_w2", Vector2(324, 1178)], ["town_wall_e1", Vector2(1246, 962)], ["town_wall_e2", Vector2(1246, 1178)]]
# где сквозь камень не пройти
const BODY := [Rect2(330, 258, 514, 12), Rect2(916, 258, 324, 12), Rect2(330, 1170, 910, 14), Rect2(318, 258, 12, 676), Rect2(318, 1006, 12, 178), Rect2(1240, 258, 12, 716), Rect2(1240, 1046, 12, 138),
	Rect2(826, 262, 20, 12), Rect2(914, 262, 20, 12), Rect2(314, 262, 20, 12), Rect2(1236, 262, 20, 12), Rect2(314, 920, 20, 12), Rect2(314, 1012, 20, 12),
	Rect2(1236, 960, 20, 12), Rect2(1236, 1052, 20, 12), Rect2(314, 1174, 20, 12), Rect2(1236, 1174, 20, 12)]
const FADES := ["town_wall_nw", "town_wall_ne", "tower", "town_tower_flag", "town_gate", "town_bastion"]

var game
var _tall := []


func populate(sorted_parent: Node2D, shadow_parent: Node2D) -> void:
	for piece in PIECES:
		var s := _sprite(piece[0], piece[1], sorted_parent, shadow_parent)
		if piece[0] in FADES:
			_tall.append(s)
	for piece in SIDES:
		var tex: Texture2D = load(DIR + piece[0] + ".png")
		var h := tex.get_height()
		var bottom := h
		var k := 0
		while bottom > 0:
			var top := maxi(0, h - PAD - TALL - STEP * (k + 1))
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = false
			s.region_enabled = true
			s.region_rect = Rect2(0, top, tex.get_width(), bottom - top)
			s.position = piece[1] - Vector2(0, STEP * k)
			s.offset = Vector2(-tex.get_width() / 2.0, top - h + PAD + STEP * k)
			sorted_parent.add_child(s)
			bottom = top
			k += 1
		_shade(piece[0], tex, piece[1], shadow_parent)


func _sprite(kind: String, at: Vector2, parent: Node2D, shadows: Node2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(DIR + kind + ".png")
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height() + PAD)
	s.position = at
	parent.add_child(s)
	_shade(kind, s.texture, at, shadows)
	return s


func _shade(kind: String, tex: Texture2D, at: Vector2, parent: Node2D) -> void:
	var sh := Sprite2D.new()
	sh.texture = load(DIR + kind + "_shadow.png")
	sh.centered = false
	sh.offset = Vector2(-tex.get_width() / 2.0, -sh.texture.get_height() + PAD)
	sh.position = at
	parent.add_child(sh)


func _process(delta: float) -> void:
	if game == null:
		return
	var body := Rect2(game.my_pos - Vector2(7, 34), Vector2(14, 34))
	for s: Sprite2D in _tall:
		var cover := Rect2(s.position + s.offset, s.texture.get_size()).grow_side(SIDE_BOTTOM, -PAD)
		var hidden: bool = game.my_pos.y < s.position.y and cover.intersects(body)
		s.modulate.a = move_toward(s.modulate.a, GHOST if hidden else 1.0, delta * 4.0)
