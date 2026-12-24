extends RefCounted
## Общий стиль интерфейса: дерево, железо и пергамент из art/ui/kit.py, шрифт Silver (9 / 18 px в базе 640×360).

const SMALL := 10                  # в 9 буквы слипаются; старые вызовы с 9 получают этот размер
const DIR := "res://assets/custom/ui/"
const FONT := "res://assets/fonts/silver_ui.tres"
const BIG := "res://assets/fonts/silver_big.tres"      # строка на пиксель ниже: крупные буквы иначе сидят выше середины
const TEXT := Color("#ece2cf")
const DIM := Color("#bdb2a4")
const OK := Color("#93d97f")
const GOLD := Color("#f0c878")
const RED := Color("#f07a68")
const INK := Color("#3a2517")           # чернила на пергаменте
const INK_DIM := Color("#6d4c2f")
const MARGINS := {
	"panel": [12, 12, 12, 12], "small": [8, 8, 8, 8], "title": [5, 5, 5, 5], "paper": [6, 6, 6, 6], "face": [10, 10, 10, 10],
	"button": [5, 4, 5, 4], "button_hover": [5, 4, 5, 4], "button_pressed": [5, 4, 5, 4], "button_off": [5, 4, 5, 4],
	"main": [5, 4, 5, 4], "main_hover": [5, 4, 5, 4], "tab": [5, 5, 5, 1], "tab_on": [5, 5, 5, 1],
	"slot": [4, 4, 4, 4], "slot_hover": [4, 4, 4, 4], "tooltip": [4, 4, 4, 4], "bar_frame": [3, 3, 3, 3], "key": [3, 3, 3, 3],
}
const TILED := ["panel", "small", "paper", "button", "button_hover", "button_pressed", "button_off", "main", "main_hover", "tab", "tab_on"]   # волокна повторяются, а не тянутся
const GLYPHS := ["bag", "hero", "skills", "book", "map", "trade", "chat", "menu", "dash", "parry", "acts"]
## Место большого окна с вкладками: над нижней панелью, чтобы здоровье и умения были видны.
const PAGE := Rect2(50, 24, 540, 276)
const LEFT := Rect2(8, 24, 380, 276)     # окно рядом с узкой сумкой: лавка, хранилище, обмен

static var _cache := {}


static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load(DIR + name + ".png")
	return _cache[name]


static func box(name: String, pad := -1.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex(name)
	var m: Array = MARGINS.get(name, [4, 4, 4, 4])
	sb.texture_margin_left = m[0]
	sb.texture_margin_top = m[1]
	sb.texture_margin_right = m[2]
	sb.texture_margin_bottom = m[3]
	if name in TILED:
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	var p := pad if pad >= 0.0 else (10.0 if name == "panel" else float(m[0]) + 2.0)
	sb.set_content_margin_all(p)
	return sb


static func make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = SMALL
	th.set_color("font_color", "Label", TEXT)
	th.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.85))
	th.set_constant("shadow_offset_x", "Label", 1)
	th.set_constant("shadow_offset_y", "Label", 1)
	th.set_constant("line_spacing", "Label", 0)
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		var name: String = {"hover": "button_hover", "pressed": "button_pressed", "disabled": "button_off"}.get(s, "button")
		for type in ["Button", "OptionButton"]:
			th.set_stylebox(s, type, _button_box(name) if s != "focus" else StyleBoxEmpty.new())
	th.set_color("font_color", "Button", TEXT)
	th.set_color("font_disabled_color", "Button", Color("#a79fa6"))
	th.set_color("font_hover_color", "Button", GOLD)
	th.set_color("font_pressed_color", "Button", GOLD)
	th.set_color("font_hover_pressed_color", "Button", GOLD)
	for type in ["VScrollBar", "HScrollBar"]:
		th.set_stylebox("scroll", type, box("well", 3))
		th.set_stylebox("grabber", type, box("button", 0))
		th.set_stylebox("grabber_highlight", type, box("button_hover", 0))
		th.set_stylebox("grabber_pressed", type, box("button_hover", 0))
	for type in ["CheckBox"]:
		for s in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			th.set_stylebox(s, type, StyleBoxEmpty.new())
		th.set_icon("unchecked", type, tex("check"))
		th.set_icon("checked", type, tex("check_on"))
		th.set_color("font_color", type, TEXT)
		th.set_color("font_hover_color", type, GOLD)
		th.set_color("font_pressed_color", type, TEXT)
		th.set_color("font_hover_pressed_color", type, GOLD)
	th.set_icon("arrow", "OptionButton", tex("arrow"))
	th.set_stylebox("slider", "HSlider", box("well", 3))
	th.set_stylebox("grabber_area", "HSlider", box("main", 2))
	th.set_stylebox("grabber_area_highlight", "HSlider", box("main_hover", 2))
	for s in ["grabber", "grabber_highlight", "grabber_disabled"]:
		th.set_icon(s, "HSlider", tex("knob"))
	th.set_stylebox("panel", "PopupMenu", box("tooltip", 4))
	th.set_stylebox("hover", "PopupMenu", box("card_on", 1))
	th.set_color("font_color", "PopupMenu", TEXT)
	th.set_color("font_hover_color", "PopupMenu", GOLD)
	th.set_stylebox("panel", "AcceptDialog", box("panel"))
	th.set_stylebox("normal", "LineEdit", box("chat", 3))
	th.set_stylebox("focus", "LineEdit", box("chat", 3))
	th.set_color("font_color", "LineEdit", TEXT)
	th.set_stylebox("panel", "TooltipPanel", box("tooltip", 4))
	th.set_color("font_color", "TooltipLabel", TEXT)
	th.set_font_size("font_size", "TooltipLabel", SMALL)
	th.set_stylebox("panel", "PanelContainer", box("panel"))
	return th


static func _button_box(name: String) -> StyleBoxTexture:
	var sb := box(name)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


## Главное действие окна: рыжая доска, заметная сразу.
static func primary(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", _button_box("main"))
	b.add_theme_stylebox_override("hover", _button_box("main_hover"))
	b.add_theme_color_override("font_color", Color("#fff3d8"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b


## Кнопка с узкими полями: когда места мало, а подпись убирать нельзя.
static func tight(b: Button) -> Button:
	var names := {"normal": "button", "hover": "button_hover", "pressed": "button_pressed", "disabled": "button_off"}
	for state in names:
		var sb := _button_box(names[state])
		sb.content_margin_left = 3
		sb.content_margin_right = 3
		b.add_theme_stylebox_override(state, sb)
	return b


## Кнопка-карточка: спокойная рамка, выбранная — латунная.
static func card(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", box("card", 3))
	b.add_theme_stylebox_override("hover", box("card_hover", 3))
	for s in ["pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(s, box("card_on", 3))
	return b


## Рамка-подложка из девяти частей.
static func plate(name: String) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box(name, 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Утопленное поле внутри окна.
static func well(pad := 6.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box("well", pad))
	return p


## Нарисованный значок меню 16×16.
static func glyph(name: String) -> AtlasTexture:
	if not _cache.has("glyph:" + name):
		var t := AtlasTexture.new()
		t.atlas = tex("icons")
		t.region = Rect2(GLYPHS.find(name) * 16, 0, 16, 16)
		_cache["glyph:" + name] = t
	return _cache["glyph:" + name]


## Клавиша: светлая кнопка с буквой.
static func key(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box("key", 0)
	sb.content_margin_left = 3
	sb.content_margin_right = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := label(text, 9, INK)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	l.add_theme_constant_override("line_spacing", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.y = 8
	l.clip_text = false
	p.add_child(l)
	return p


## Шрифт для размера: у 11, 16 и 18 буквы опущены до середины строки.
static func font_of(size: int) -> Font:
	return load(BIG if size in [11, 16, 18] else FONT)


## Середина заглавных букв и цифр от верха строки: по ней надпись и ставится в элемент.
static func caps(font: Font, size: int) -> float:
	size = maxi(size, SMALL)
	return font.get_ascent(size) - size * 0.235


## Ставит надпись ровно посередине высоты элемента. Вручную надписи поверх полосок и ячеек не двигать.
static func middle(l: Label, size: int, box: Vector2, left := 0.0) -> void:
	var font := font_of(size)
	l.position = Vector2(left, roundf(box.y * 0.5 - caps(font, size)))
	l.size = Vector2(box.x, font.get_height(maxi(size, SMALL)))


## Полоска. Возвращает [рамка, шкала, полная ширина шкалы]; доля задаётся через fill.size.x.
static func bar(width: float, height: float, color: Color) -> Array:
	var frame := plate("bar_frame")
	frame.custom_minimum_size = Vector2(width, height)
	frame.size = Vector2(width, height)
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	var fill := TextureRect.new()
	fill.texture = tex("bar_fill")
	fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill.position = Vector2(2, 2)
	fill.size = Vector2(width - 4.0, height - 4.0)
	fill.modulate = color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(fill)
	return [frame, fill, width - 4.0]


## Большое окно с вкладками (вкладки рисует pages.gd). Возвращает [окно, содержимое].
static func page() -> Array:
	var p := PanelContainer.new()
	p.position = PAGE.position
	p.custom_minimum_size = PAGE.size
	p.size = PAGE.size
	p.visible = false
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	p.add_child(body)
	return [p, body]


static func label(text: String, size := 9, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	if size != 9:
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_font_override("font", font_of(size))
	l.add_theme_color_override("font_color", color)
	return l


## Переносит надпись по словам, если она шире max_w. Меряем шрифтом темы: вне дерева у Label другой размер.
static func wrap(l: Label, size: int, max_w: float) -> void:
	var font := l.get_theme_font("font")
	var wide := 0.0
	for line in l.text.split("\n"):
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	if wide > max_w:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = max_w


static func button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func(): Sfx.play("hover"))
	b.pressed.connect(func():
		Sfx.play("click")
		cb.call())
	return b


static func icon(cell: Vector2i, size := 16) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Items.icon_at(cell)
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Латунная черта с ромбом посередине.
static func divider() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 5)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var mid := floorf(c.size.x * 0.5)
		c.draw_rect(Rect2(0, 2, c.size.x, 1), Color("#5e4527"))
		c.draw_rect(Rect2(mid - 30, 2, 60, 1), Color("#94652c"))
		for i in 3:
			c.draw_rect(Rect2(mid - i, i, 1 + i * 2, 5 - i * 2), Color("#cb9746") if i < 2 else Color("#f1cd7c")))
	return c


## Ставит окно ровно в заданное место: над нижней панелью ничего не прыгает и не перекрывается.
static func place(p: PanelContainer, rect: Rect2) -> void:
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.position = rect.position
	p.custom_minimum_size = rect.size
	p.size = rect.size


## Лист пергамента и чернильная надпись на нём.
static func paper(pad := 8.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box("paper", pad))
	return p


static func ink(text: String, size := 9, color := INK) -> Label:
	var l := label(text, size, color)
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Окно: рамка + строка заголовка с крестиком. Возвращает [окно, контейнер содержимого].
static func window(title: String, on_close: Callable) -> Array:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", box("title", 4))
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 3)
	v.add_child(hb)
	hb.add_child(head)
	var t := label(title, 18, GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(t)
	if on_close.is_valid():
		var x := TextureButton.new()
		x.texture_normal = tex("close")
		x.tooltip_text = "Закрыть [Esc]"
		x.focus_mode = Control.FOCUS_NONE
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		x.pressed.connect(func():
			Sfx.play("close")
			on_close.call())
		hb.add_child(x)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	return [p, body, t]
