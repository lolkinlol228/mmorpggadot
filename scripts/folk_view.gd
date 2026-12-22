extends Node2D
## Житель: стоит на месте и занят своим делом. Ленту кадров и порядок показа собирает art/kin/folk.py.

const Pose := preload("res://scripts/native_pose.gd")
const DIR := "res://assets/custom/kin/folk/"
const CELL := 64
const NEAR := 90.0                # ближе видно должность

static var data := {}

var folk := ""
var pname := ""
var role := ""
var shadow := true                # отражение из стекла тени не отбрасывает
var flip := false                 # смотрит влево
var sheet: Texture2D
var label: Label
var frame := 0
var _step := 0
var _left := 0.0                  # сколько ещё держится кадр, мс


static func info(id: String) -> Dictionary:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string(DIR + "folk.json"))
	return data.get(id, {})


func _ready() -> void:
	sheet = load(DIR + folk + ".png")
	var steps: Array = info(folk).steps
	_step = randi() % steps.size()                # соседи не двигаются в такт
	_show(steps)
	label = Label.new()
	label.z_index = 50                             # имя поверх зданий и деревьев
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(120, 10)
	label.position = Vector2(-60, -57 + int(info(folk).lower))
	label.add_theme_color_override("font_color", Color(0.6, 0.82, 1.0))
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.text = pname
	add_child(label)


func _show(steps: Array) -> void:
	frame = int(steps[_step][0])
	_left += float(steps[_step][1])
	queue_redraw()


func _process(delta: float) -> void:
	_left -= minf(delta, 0.25) * 1000.0
	var steps: Array = info(folk).steps
	while _left <= 0.0:
		_step = (_step + 1) % steps.size()
		_show(steps)
	if role != "" and Engine.get_process_frames() % 15 == 0:
		var game = get_tree().current_scene
		var near: bool = game != null and game.get("my_pos") is Vector2 and position.distance_to(game.my_pos) < NEAR
		label.text = "%s · %s" % [pname, role] if near else pname


func _draw() -> void:
	var side := -1.0 if flip else 1.0
	var rect := Pose.body_rect(CELL)
	# длинная тень вправо, как у домов и героев
	if shadow:
		draw_set_transform_matrix(Transform2D(Vector2(side, 0), Vector2(-0.85, 0.22), Vector2(0, -1)))
		draw_texture_rect_region(sheet, rect, Rect2(0, 0, CELL, CELL), Color(0.05, 0.08, 0.1, 0.36))
	draw_set_transform(Vector2.ZERO, 0, Vector2(side, 1))
	draw_texture_rect_region(sheet, rect, Rect2(frame * CELL, 0, CELL, CELL))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
