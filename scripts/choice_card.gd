extends RefCounted
## Карточка выбора: название, рисунок, что получишь (зелёным) и чем заплатишь (рыжим). Для судьбы колокола и решений героя.

const Kit := preload("res://scripts/ui_kit.gd")
const GAIN := Color("#9fdc8c")
const PRICE := Color("#f0a060")


## Возвращает [кнопка, колонка внутри]: в колонку можно дописать своё.
static func make(title: String, pic: String, text: String, gain: String, price: String, act: Callable, wide := 176.0, tall := 196.0) -> Array:
	var b := Kit.card(Kit.button("", act))
	b.custom_minimum_size = Vector2(wide, tall)
	b.tooltip_text = "Выбрать\nРешение нужно ещё подтвердить."
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	_line(v, title, 18 if title.length() < 16 else 11, Kit.GOLD, wide)
	if pic != "":
		var t := TextureRect.new()
		t.texture = load("res://assets/custom/props/%s.png" % pic)
		t.custom_minimum_size = Vector2(0, 74)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t)
	if text != "":
		_line(v, text, 9, Kit.TEXT, wide)
	_line(v, gain, 9, GAIN, wide)
	_line(v, price, 9, PRICE, wide)
	return [b, v]


static func _line(v: VBoxContainer, text: String, size: int, color: Color, wide: float) -> void:
	var l := Kit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = wide - 18.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
