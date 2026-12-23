extends PanelContainer
## Сцена сюжета на экране: листок сверху с заголовком и двумя фразами. Не останавливает игру:
## сам уходит, когда прочитан, щелчок убирает сразу. Всё показанное остаётся в журнале истории.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const WIDTH := 300.0
const TOP := 48.0                    # под полосой босса и строкой события

var ui
var queue: Array = []
var title: Label
var body: Label
var more: Label
var left := 0.0
var full := 0.0


func build() -> void:
	add_theme_stylebox_override("panel", Kit.box("paper", 9))
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Сцена истории\nЩелчок убирает листок. Перечитать можно в книге [B], журнал истории."
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	title = Kit.ink("", 11)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	body = Kit.ink("", 10)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = WIDTH
	v.add_child(body)
	more = Kit.ink("", 9, Kit.INK_DIM)
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(more)
	for l in [title, body, more]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.resized.connect(func(): _fit.call_deferred())       # высота переноса известна только после раскладки
	hide()


func _fit() -> void:
	reset_size()
	offset_top = TOP


func push(head: String, text: String) -> void:
	queue.append([head, text])
	if not visible:
		_next()
	else:
		_count()


func _next() -> void:
	if queue.is_empty():
		hide()
		return
	var row: Array = queue.pop_front()
	title.text = row[0]
	body.text = row[1]
	full = 4.0 + str(row[1]).length() * 0.065
	left = full
	_count()
	show()
	_fit()
	_fit.call_deferred()
	Sfx.play("open")


func _count() -> void:
	more.text = "дальше ›" if not queue.is_empty() else "щелчок убирает"


func _process(delta: float) -> void:
	if not visible:
		return
	if ui.pages != null and ui.hud.big_map.visible:
		return
	if size.y > get_combined_minimum_size().y + 1.0:         # перенос посчитан позже раскладки
		_fit()
	left -= delta
	modulate.a = clampf(minf(left / 0.4, (full - left) / 0.25), 0.0, 1.0)
	if left <= 0.0:
		_next()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_next()
