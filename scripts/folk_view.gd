extends Node2D
## Житель: стоит на месте и занят своим делом. Ленту кадров и порядок показа собирает art/kin/folk.py.

const Pose := preload("res://scripts/native_pose.gd")
const DIR := "res://assets/custom/kin/folk/"
const CELL := 64
const Far := preload("res://scripts/far_talk.gd")
const Kit := preload("res://scripts/ui_kit.gd")
const NEAR := 90.0                # ближе видно должность
const HEAR := [58.0, 190.0]       # ближе уже говорят с героем, дальше не слышно
const LINE := 3400                # мс на реплику
const PAUSE := 9000               # до следующей реплики у кого угодно

static var data := {}
static var hush := 0              # до этого времени все молчат, чтобы не говорили хором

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
var bubble: Label
var _said := -1
var _until := 0
var _rest := 0                    # сам договорил, пусть теперь скажет сосед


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
	if Far.ALOUD.has(folk):
		_said = randi() % Far.ALOUD[folk].size()
		bubble = paper()
		add_child(bubble)


## Листок для слов вслух.
static func paper() -> Label:
	var out := Label.new()
	out.z_index = 60
	out.add_theme_stylebox_override("normal", Kit.box("paper", 4))
	out.add_theme_color_override("font_color", Kit.INK)
	out.add_theme_font_override("font", load(Kit.FONT))
	out.add_theme_font_size_override("font_size", Kit.SMALL)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	out.hide()
	return out


## Показать слова над головой; foot — где у листка низ.
static func say(out: Label, text: String, foot: float) -> void:
	if out.text != text:
		out.text = text
		out.custom_minimum_size.x = minf(out.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.SMALL).x + 12.0, 150.0)
	out.size = Vector2.ZERO                       # высоту надпись находит сама, когда ширина уже известна
	out.position = Vector2(-out.size.x / 2.0, foot - out.size.y) * out.scale
	out.show()


func _aloud(now: int) -> void:
	var game = get_tree().current_scene
	if game == null or not game.get("my_pos") is Vector2:
		return
	var d := position.distance_to(game.my_pos)
	var heard: bool = d > HEAR[0] and d < HEAR[1]
	if bubble.visible:
		if heard and now < _until:
			say(bubble, bubble.text, -62.0)
		else:
			bubble.hide()
	elif heard and now >= hush and now >= _rest and is_visible_in_tree():
		_said = (_said + 1) % Far.ALOUD[folk].size()
		say(bubble, Far.ALOUD[folk][_said], -62.0)
		_until = now + LINE
		hush = now + PAUSE
		_rest = now + PAUSE * 2


func _show(steps: Array) -> void:
	frame = int(steps[_step][0])
	_left += float(steps[_step][1])
	queue_redraw()


func _process(delta: float) -> void:
	if bubble:
		_aloud(Time.get_ticks_msec())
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
