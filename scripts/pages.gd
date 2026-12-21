extends Control
## Одно большое окно с вкладками: снаряжение, герой, умения, книга, карта. Открыта всегда одна вкладка.
## Сами страницы живут в своих файлах; здесь только вкладки, крестик и правило «открылась одна — закрылась другая».

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const TAB := Vector2(88, 23)

var game
var ui
var list := {}                 # id -> {panel, button, toggle}
var current := ""
var map_frame: Panel
var strip: Control
var veil: ColorRect
var busy := false
var town := false                # открыто окно лавки, мастерской, обмена или меню


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil = ColorRect.new()                                # мир позади темнее, но бой видно
	veil.color = Color(0.05, 0.03, 0.05, 0.45)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	strip = Control.new()
	strip.position = Kit.PAGE.position + Vector2(10, -20)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	map_frame = Kit.plate("panel")
	map_frame.position = Kit.PAGE.position
	map_frame.size = Kit.PAGE.size
	add_child(map_frame)
	_tab("bag", "Снаряжение", "I", ui.inv_panel, ui.toggle_inventory)
	_tab("hero", "Герой", "C", ui.charwin.panel, ui.charwin.toggle)
	_tab("skills", "Умения", "K", ui.skillwin.panel, ui.skillwin.toggle)
	_tab("book", "Книга", "B", ui.bookwin.panel, ui.bookwin.toggle)
	_tab("map", "Карта", "M", ui.hud.big_map, ui.hud.toggle_map)
	var x := TextureButton.new()
	x.texture_normal = Kit.tex("close")
	x.focus_mode = Control.FOCUS_NONE
	x.tooltip_text = "Закрыть [Esc]"
	x.position = Vector2(Kit.PAGE.size.x - 32, 0)
	x.pressed.connect(func(): list[current].toggle.call())
	strip.add_child(x)
	update_tabs()


func _tab(id: String, title: String, key: String, panel: Control, toggle: Callable) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(list.size() * (TAB.x + 2), 0)
	b.size = TAB
	b.mouse_entered.connect(func(): Sfx.play("hover"))
	b.pressed.connect(func():
		if current != id:
			toggle.call())
	strip.add_child(b)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 5
	h.offset_right = -5
	h.offset_top = 2
	h.add_theme_constant_override("separation", 3)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.add_child(Icons.picture(Kit.glyph(id), 16))
	var name := Kit.label(title, 9)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(name)
	h.add_child(Kit.key(key))
	list[id] = {"panel": panel, "button": b, "name": name, "toggle": toggle}
	panel.visibility_changed.connect(_changed.bind(id))


func clear() -> void:
	for id in list:
		list[id].panel.hide()


func _changed(id: String) -> void:
	if busy:
		return
	busy = true
	if list[id].panel.visible and not beside(id):
		if ui.trading and id != "bag":
			list[id].panel.hide()                          # обмен сначала надо закончить
			ui.add_feed("Сначала закончи обмен.", Kit.GOLD)
		else:
			if id != "bag" and ui.shop.mode != "":
				ui.shop.close_all()
				ui.inv_panel.hide()
			ui.adventure_panel.close()
			for other in list:
				if other != id:
					list[other].panel.hide()
	busy = false
	update_tabs()


## Сумка рядом с лавкой, хранилищем, рынком или обменом — узкая и без вкладок.
func beside(id := "bag") -> bool:
	return id == "bag" and (ui.trading or (ui.shop != null and ui.shop.mode in ["bank", "shop"]))


## Окна города и меню: мир позади тоже темнеет, карта и кнопки прячутся.
func _town() -> bool:
	return ui.trading or ui.menu_open() or (ui.shop != null and (ui.shop.mode not in ["", "talk"] or ui.shop.wide_talk())) \
		or (ui.adventure_panel.panel != null and ui.adventure_panel.panel.visible)


func update_tabs() -> void:
	current = ""
	for id in list:
		if list[id].panel.visible and not beside(id):
			current = id
	strip.visible = current != ""
	town = _town()
	veil.visible = current != "" or town
	map_frame.visible = current == "map"
	for id in list:
		var on: bool = id == current
		for state in ["normal", "hover", "pressed"]:
			list[id].button.add_theme_stylebox_override(state, Kit.box("tab_on" if on else "tab", 2))
		list[id].name.add_theme_color_override("font_color", Kit.GOLD if on else Kit.DIM)
	ui.hud.set_page(current != "" or town)


func _process(_delta: float) -> void:
	if town != _town():
		update_tabs()
	if map_frame.visible:
		map_frame.modulate.a = ui.hud.big_map.modulate.a   # в бою карта бледнеет вместе с рамой
