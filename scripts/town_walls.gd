extends Node
## Крепостная стена Пепельного Брода (рисунки — art/buildings/walls.py). Преграды — BODY.
## Высокие стены, башни и ворота становятся прозрачными, пока за ними стоит свой герой.

const DIR := "res://assets/custom/props/"
const AREA := Rect2(310, 250, 1860, 1030)
const PAD := 4                       # пустых строк под основанием
const TALL := 26                     # высота прохода над землёй
const STEP := 16                     # боковая стена режется на куски, чтобы герой был то перед ней, то за ней
const GHOST := 0.4
# вид, середина основания
const PIECES := [["town_wall_n0", Vector2(442, 470)], ["town_wall_nw", Vector2(700, 270)], ["town_wall_ne", Vector2(1220, 270)], ["town_wall_sw", Vector2(540, 1250)], ["town_wall_s", Vector2(1036, 1184)], ["town_wall_se", Vector2(1434, 1184)],
	["tower", Vector2(324, 474)], ["tower", Vector2(560, 274)], ["town_gate", Vector2(880, 272)], ["town_tower_flag", Vector2(836, 274)], ["town_tower_flag", Vector2(924, 274)], ["tower", Vector2(1530, 274)],
	["town_bastion", Vector2(324, 932)], ["town_bastion", Vector2(324, 1024)], ["tower", Vector2(324, 1253)], ["tower", Vector2(760, 1253)],
	["town_gate", Vector2(1344, 1186)], ["town_bastion", Vector2(1492, 1188)],
	["town_wall_far_n", Vector2(1911, 270)], ["town_wall_far_s", Vector2(1911, 1262)], ["tower", Vector2(1672, 274)], ["tower", Vector2(2150, 274)], ["tower", Vector2(1672, 1266)], ["tower", Vector2(2150, 1266)],     # за рекой
	["town_bastion", Vector2(2150, 966)], ["town_bastion", Vector2(2150, 1058)]]
const SIDES := [["town_wall_w1", Vector2(324, 922)], ["town_wall_w2", Vector2(324, 1244)], ["town_wall_w3", Vector2(560, 462)], ["town_wall_e1", Vector2(760, 1244)], ["town_wall_far_e1", Vector2(2150, 956)], ["town_wall_far_e2", Vector2(2150, 1256)]]
# где сквозь камень не пройти
const BODY := [Rect2(330, 458, 236, 12), Rect2(554, 258, 12, 212), Rect2(560, 258, 284, 12), Rect2(916, 258, 614, 12), Rect2(330, 1236, 436, 14), Rect2(754, 1170, 12, 80), Rect2(760, 1170, 559, 14), Rect2(1369, 1170, 123, 14),
	Rect2(318, 458, 12, 476), Rect2(318, 1006, 12, 244), Rect2(826, 262, 20, 12), Rect2(914, 262, 20, 12), Rect2(314, 462, 20, 12), Rect2(550, 262, 20, 12), Rect2(314, 920, 20, 12), Rect2(314, 1012, 20, 12),
	Rect2(314, 1240, 20, 12), Rect2(750, 1240, 20, 12), Rect2(1482, 1176, 20, 12)]
# за рекой: ставится вместе с посадом, после scripts/atlas.gd
const FAR := [Rect2(1520, 262, 20, 12), Rect2(1662, 258, 498, 16), Rect2(1662, 1248, 498, 18), Rect2(2144, 258, 12, 706), Rect2(2144, 1040, 12, 226), Rect2(2140, 954, 20, 12), Rect2(2140, 1046, 20, 12)]
const FADES := ["town_wall_n0", "town_wall_nw", "town_wall_ne", "town_wall_far_n", "tower", "town_tower_flag", "town_gate", "town_bastion"]
const HOUSES := ["home_red", "home_straw", "home_slate", "home_moss", "home_wash", "gable_red", "gable_slate", "gable_moss", "gable_straw", "tall_red", "tall_slate", "shed", "bakery", "carpenter", "barracks", "town_stable", "forge", "tavern", "house_b", "house_c", "house", "loom", "watermill_anim"]

var game
var _tall := []


func populate(sorted_parent: Node2D, shadow_parent: Node2D) -> void:
	for s in sorted_parent.get_children():                       # дома тоже просвечивают, когда герой за ними
		if s is Sprite2D and s.texture != null and s.texture.resource_path.get_file().get_basename() in HOUSES:
			_tall.append(s)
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
		var cover := Rect2(s.position + s.get_rect().position, s.get_rect().size).grow_side(SIDE_BOTTOM, -PAD)
		var hidden: bool = game.my_pos.y < s.position.y and cover.intersects(body)
		s.modulate.a = move_toward(s.modulate.a, GHOST if hidden else 1.0, delta * 4.0)
