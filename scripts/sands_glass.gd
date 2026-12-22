extends Node2D
## Живые отражения в листах стекла: герои, враги, стена с дверью и камень, которого наверху не видно.
## Лежит на земле под всеми фигурами. Маску листов пишет art/terrain/terrain.py.

const Sands := preload("res://scripts/sands.gd")
const PlayerView := preload("res://scripts/player_view.gd")
const Stones := preload("res://scripts/way_stones.gd")
const MASK := preload("res://assets/custom/world/sands_glass.png")
const ARCH := preload("res://assets/custom/props/sand_arch.png")
const STONE := preload("res://assets/custom/props/way_stone_lit.png")
const CELL := Vector2(44, 56)
const FAR := 420.0

static var mask: Image

var game
var door := -1
var paint := ShaderMaterial.new()
var heroes := {}                     # pid -> перевёрнутый двойник героя


static func on_glass(at: Vector2) -> bool:
	if not Sands.RECT.has_point(at):
		return false
	if mask == null:
		mask = MASK.get_image()
		if mask.is_compressed():
			mask.decompress()
	return mask.get_pixelv(Vector2i(at - Sands.O)).r > 0.5


func _ready() -> void:
	paint.shader = preload("res://shaders/glass.gdshader")
	paint.set_shader_parameter("sheets", MASK)
	paint.set_shader_parameter("origin", Sands.O)
	paint.set_shader_parameter("area", Sands.RECT.size)
	material = paint


func _process(_delta: float) -> void:
	visible = Sands.inside(game.my_pos)
	if not visible:
		if not heroes.is_empty():
			_drop(heroes.keys())
		return
	queue_redraw()
	for pid in game.player_views:
		var v = game.player_views[pid]
		if v.hp > 0 and v.position.distance_to(game.my_pos) < FAR and _near_glass(v.position):
			_hero(pid, v)
		elif heroes.has(pid):
			_drop([pid])
	_drop(heroes.keys().filter(func(pid): return not game.player_views.has(pid)))


func _near_glass(at: Vector2) -> bool:
	return on_glass(at + Vector2(0, 4)) or on_glass(at + Vector2(0, 26)) or on_glass(at + Vector2(-14, 14)) or on_glass(at + Vector2(14, 14))


func _drop(who: Array) -> void:
	for pid in who:
		heroes[pid].queue_free()
		heroes.erase(pid)


func _hero(pid: int, v) -> void:
	if not heroes.has(pid):
		var twin = PlayerView.new()
		twin.npc = true
		twin.look = v.look
		twin.equip = v.equip.duplicate(true)
		twin.position = v.position
		twin.target = v.position
		twin.scale = Vector2(1, -1)
		twin.material = paint
		twin.set_meta("swing", 0.0)
		add_child(twin)
		heroes[pid] = twin
	var twin = heroes[pid]
	if twin.equip.hash() != v.equip.hash():
		twin.set_equip(v.equip.duplicate(true))
	twin.facing = v.facing
	twin.target = v.target
	twin.position = v.position
	if v.swing_t > float(twin.get_meta("swing")) + 0.01:
		twin.swing(v.swing_dir)
	twin.set_meta("swing", v.swing_t)


func _draw() -> void:
	for v in game.enemy_views.values():
		if v.dying or v.last_source.size.x <= 0.0 or v.position.distance_to(game.my_pos) > FAR:
			continue
		var foot: float = v.last_dest.end.y
		draw_set_transform(v.position + Vector2(0, foot * 2.0 - 8.0), 0, Vector2(-1.0 if v.last_flip else 1.0, -1.0))
		draw_texture_rect_region(v.art_sheet, v.last_dest, v.last_source)
	for i in Sands.ARCHES.size():                                # стена вся в арках, а дверь есть только в отражении
		draw_set_transform(Sands.ARCHES[i] + Vector2(0, 8), 0, Vector2(1, -1))
		draw_texture_rect_region(ARCH, Rect2(Vector2(-CELL.x * 0.5, -CELL.y), CELL), Rect2(CELL.x * _arch(i), 0, CELL.x, CELL.y))
	draw_set_transform(Sands.STONE + Vector2(0, 2), 0, Vector2(1, -1))
	draw_texture(STONE, Vector2(-14, -41))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _arch(i: int) -> int:
	return 0 if i != door else 2 if "secret:first_master" in game.me.get("firsts", []) else 1
