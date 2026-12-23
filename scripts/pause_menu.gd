extends RefCounted
## Меню игры (Esc): продолжить, управление, настройки, выход. Список клавиш живёт здесь же.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const KEYS := [
	["Движение", [["WASD", "идти"], ["Shift", "бежать"], ["Пробел", "рывок"]]],
	["Бой", [["ЛКМ", "удар оружием"], ["ПКМ", "парирование"], ["F", "парирование"], ["X", "другой набор умений"], ["1–5", "умения, зажми для прицела"], ["Q", "выпить зелье"], ["R", "поднять друга"]]],
	["Мир", [["E", "говорить, собирать, открывать"], ["T", "обмен с игроком рядом"], ["J", "дела"], ["Enter", "написать друзьям"]]],
	["Окна", [["I", "снаряжение"], ["C", "герой"], ["K", "умения"], ["B", "книга врагов"], ["M", "карта"], ["N", "вид карты в углу"], ["Esc", "закрыть окно, меню"], ["F1", "админка, если мир твой"]]]]


static func build(ui) -> PanelContainer:
	var w := Kit.window("Меню", ui.toggle_menu)
	var menu: PanelContainer = w[0]
	Kit.place(menu, Rect2(230, 80, 180, 0))
	menu.visible = false
	ui.root.add_child(menu)
	var keys := _keys(ui)
	var settings: Control = preload("res://scripts/settings_panel.gd").build(ui.root)
	settings.visibility_changed.connect(func():
		if not settings.visible and not menu.visible:
			menu.show())
	menu.set_meta("parts", [keys, settings])
	var rows := [["Продолжить", Kit.glyph("hero"), ui.toggle_menu],
		["Управление", Kit.glyph("book"), func():
			menu.hide()
			keys.show()],
		["Настройки", Kit.glyph("menu"), func():
			menu.hide()
			settings.show()],
		["Выйти в главное меню", Items.icon_at(Icons.PORTAL), func(): ui.game.leave_game()]]
	for r in rows:
		var b := Icons.button(r[1], r[0], "", r[2], true, 16)
		b.custom_minimum_size.y = 24
		w[1].add_child(Kit.primary(b) if r == rows[0] else b)
	return menu


static func _keys(ui) -> PanelContainer:
	var w := Kit.window("Управление", ui.toggle_menu)
	var panel: PanelContainer = w[0]
	Kit.place(panel, Kit.PAGE)
	panel.visible = false
	ui.root.add_child(panel)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 6)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	w[1].add_child(cols)
	for pair in [[KEYS[0], KEYS[1]], [KEYS[2]], [KEYS[3]]]:
		var well := Kit.well(8)
		well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(well)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		well.add_child(v)
		for group in pair:
			if v.get_child_count() > 0:
				v.add_child(Kit.divider())
			v.add_child(Kit.label(group[0], 11, Kit.GOLD))
			for row in group[1]:
				var h := HBoxContainer.new()
				h.add_theme_constant_override("separation", 5)
				var cap := HBoxContainer.new()                 # клавиши в столбик, чтобы пояснения стояли ровно
				cap.custom_minimum_size.x = 38
				cap.alignment = BoxContainer.ALIGNMENT_END
				cap.add_child(Kit.key(row[0]))
				h.add_child(cap)
				var text := Kit.label(row[1], 9)
				text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				h.add_child(text)
				v.add_child(h)
	return panel
