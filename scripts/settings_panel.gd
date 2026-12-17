extends RefCounted
## Окно настроек: одно и то же в главном меню и в меню игры (Esc). Каждое изменение сразу применяется
## и сохраняется (Settings — автозагрузка scripts/settings.gd).

const Kit := preload("res://scripts/ui_kit.gd")


## Собирает окно настроек и возвращает его (скрытым). parent — куда добавить.
static func build(parent: Control) -> Control:
	var panel: Array = []
	var w := Kit.window("Настройки", func(): panel[0].visible = false)
	panel.append(w[0])
	var win: Control = w[0]
	var body: VBoxContainer = w[1]
	win.set_anchors_preset(Control.PRESET_CENTER)
	win.offset_left = -130
	win.offset_right = 130
	win.offset_top = -172
	win.visible = false
	parent.add_child(win)
	body.add_theme_constant_override("separation", 3)
	_choice(body, "Режим", Settings.MODES, "mode")
	var res := PackedStringArray()
	for r in Settings.RESOLUTIONS:
		res.append("%d × %d" % [r.x, r.y])
	_choice(body, "Разрешение окна", res, "resolution")
	var views := PackedStringArray()
	for v in Settings.VIEWS:
		views.append(v[0])
	_choice(body, "Сколько мира видно", views, "view")
	_choice(body, "Сообщения на экране", Settings.CHATS, "chat")
	_choice(body, "Карта в углу [N]", Settings.MAPS, "map")
	_toggle(body, "Чёткие пиксели (целый масштаб)", "pixel_perfect", "Снимешь — картинка растянется на весь экран без чёрных полос, но станет чуть мягче.")
	_toggle(body, "Вертикальная синхронизация", "vsync")
	for s in [["Общая громкость", "master"], ["Эффекты", "sfx"], ["Фон локаций", "ambient"], ["Интерфейс", "ui"]]:
		_slider(body, s[0], s[1])
	return win


static func _row(body: Control, title: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l := Kit.label(title, 9)
	l.custom_minimum_size = Vector2(110, 0)
	h.add_child(l)
	body.add_child(h)
	return h


static func _choice(body: Control, title: String, options: PackedStringArray, key: String) -> void:
	var h := _row(body, title)
	var b := OptionButton.new()
	b.add_theme_font_size_override("font_size", 9)
	b.custom_minimum_size = Vector2(130, 0)
	for o in options:
		b.add_item(o)
	b.select(clampi(int(Settings.data[key]), 0, options.size() - 1))
	b.visibility_changed.connect(func(): b.select(clampi(int(Settings.data[key]), 0, options.size() - 1)))   # вид карты меняют и клавишей
	b.item_selected.connect(func(i: int): Settings.set_value(key, i))
	h.add_child(b)


static func _toggle(body: Control, title: String, key: String, tip := "") -> void:
	var c := CheckBox.new()
	c.text = title
	c.tooltip_text = tip
	c.add_theme_font_size_override("font_size", 9)
	c.button_pressed = bool(Settings.data[key])
	c.toggled.connect(func(on: bool): Settings.set_value(key, on))
	body.add_child(c)


static func _slider(body: Control, title: String, key: String) -> void:
	var h := _row(body, title)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.value = float(Settings.data[key])
	s.custom_minimum_size = Vector2(100, 12)
	var val := Kit.label("%d" % int(s.value), 9)
	s.value_changed.connect(func(v: float):
		val.text = "%d" % int(v)
		Settings.set_value(key, int(v)))
	h.add_child(s)
	h.add_child(val)
