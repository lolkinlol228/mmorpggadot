extends Control
## Сообщения и чат. Новые строки видны без рамки и сами гаснут; Enter открывает всю историю и строку ввода.
## Настройка "chat": 0 — гаснут, 1 — видны всегда, 2 — скрыты до Enter.

const Kit := preload("res://scripts/ui_kit.gd")
const WIDTH := 226.0
const SHOWN := 5                 # строк на экране, пока чат закрыт
const FADE := 1.5
const KEEP := 200                # строк в истории

var game
var ui
var recent: VBoxContainer
var panel: PanelContainer
var chat_log: RichTextLabel
var input: LineEdit
var count := 0


func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = 6
	offset_right = 6 + WIDTH
	offset_top = -176
	offset_bottom = -42
	recent = VBoxContainer.new()
	recent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	recent.alignment = BoxContainer.ALIGNMENT_END
	recent.add_theme_constant_override("separation", 0)
	recent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(recent)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.06, 0.82)
	bg.border_color = Color(0.45, 0.4, 0.3, 0.8)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)
	bg.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", bg)
	panel.visible = false
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	chat_log = _text()
	chat_log.scroll_following = true
	chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_log.mouse_filter = Control.MOUSE_FILTER_STOP             # история листается колесом
	v.add_child(chat_log)
	input = LineEdit.new()
	input.placeholder_text = "Сообщение · Enter — отправить · Esc — закрыть"
	input.max_length = 120
	input.add_theme_font_size_override("font_size", 11)
	input.custom_minimum_size = Vector2(0, 15)
	input.text_submitted.connect(_submit)
	v.add_child(input)


func _text() -> RichTextLabel:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_theme_font_size_override("normal_font_size", 11)
	t.add_theme_constant_override("line_separation", 0)
	t.add_theme_constant_override("outline_size", 4)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	return t


## Строка с готовой разметкой: в историю и, если чат закрыт, на экран.
func add(code: String, plain: String) -> void:
	count += 1
	chat_log.append_text(code + "\n")
	if count > KEEP:
		chat_log.remove_paragraph(0)
	var line := _text()
	line.fit_content = true
	line.scroll_active = false
	line.custom_minimum_size.x = WIDTH
	line.append_text(code)
	line.set_meta("left", 6.0 + plain.length() * 0.05)            # длинную строку дольше читать
	recent.add_child(line)
	while recent.get_child_count() > SHOWN:
		var old := recent.get_child(0)
		recent.remove_child(old)
		old.queue_free()


func _process(delta: float) -> void:
	var mode := int(Settings.data.chat)
	recent.visible = not panel.visible and mode != 2 and not ui.hud.big_map.visible
	if ui.hud.big_map.visible:
		return                                                   # под большой картой строки ждут своей очереди
	for line in recent.get_children():
		var left := float(line.get_meta("left")) - delta
		line.set_meta("left", left)
		line.modulate.a = 1.0 if mode == 1 else clampf(left / FADE, 0.0, 1.0)


func is_typing() -> bool:
	return panel.visible and input.has_focus()


func open() -> void:
	panel.show()
	input.grab_focus()


func close() -> void:
	input.release_focus()
	panel.hide()


func toggle() -> void:
	if panel.visible:
		close()
	else:
		open()


func _submit(text: String) -> void:
	var t := text.strip_edges()
	input.clear()
	close()
	if t != "":
		game.send_chat(t)


## Esc и щелчок мимо окна закрывают чат. Набранное остаётся в строке.
func _input(event: InputEvent) -> void:
	if not panel.visible:
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and not panel.get_global_rect().has_point(event.position):
		close.call_deferred()
