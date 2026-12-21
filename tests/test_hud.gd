extends SceneTree
## Экран: сообщения гаснут и остаются в истории, чат открывается и закрывается, виды карты рисуются в каждой локации.
var n := 0
var bad := 0


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		root.push_input(e)


func run() -> void:
	var world: Node = root.get_node("World")
	var settings: Node = root.get_node("Settings")
	root.get_node("Net").player_name = "Экран"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	settings.data.chat = 0
	settings.data.map = 0
	var hud = game.ui.hud
	var chat = hud.chat
	# чат
	check(not chat.panel.visible and not hud.is_typing(), "чат закрыт с начала")
	for i in 9:
		hud.add_line("строка %d [b]" % i, Color.WHITE)
	check(chat.recent.get_child_count() == 5, "на экране пять строк")
	chat._process(60.0)
	check(chat.recent.get_children().all(func(l): return l.modulate.a == 0.0), "строки погасли")
	settings.data.chat = 1
	chat._process(0.01)
	check(chat.recent.get_children().all(func(l): return l.modulate.a == 1.0), "видны всегда")
	settings.data.chat = 2
	chat._process(0.01)
	check(not chat.recent.visible, "скрыты")
	settings.data.chat = 0
	check("строка 0 (b]" in chat.chat_log.get_parsed_text() and "строка 8" in chat.chat_log.get_parsed_text(), "история хранит погасшее")
	key(KEY_ENTER)
	await process_frame
	check(chat.panel.visible and hud.is_typing(), "Enter открывает чат")
	chat.input.text = "привет"
	key(KEY_ESCAPE)
	await process_frame
	check(not chat.panel.visible and not hud.is_typing() and not game.ui.menu_panel.visible, "Esc закрывает чат, а не открывает меню")
	check(chat.input.text == "привет", "набранное не пропало")
	chat.open()
	chat._submit("привет всем")
	await create_timer(0.1).timeout
	check(not chat.panel.visible and "привет всем" in chat.chat_log.get_parsed_text(), "сообщение отправлено, чат закрыт")
	for i in 230:
		hud.add_line("много", Color.WHITE)
	check(chat.chat_log.get_paragraph_count() <= chat.KEEP + 1, "история не растёт без конца")
	# полоски
	game.me.hp = 1
	game.me.level = 100
	hud.refresh(game.me)
	check(hud.hp_fill.size.x < 3.0 and hud.lvl_label.text.begins_with("100"), "полоска и уровень")
	check(hud.hp_text.get_parent().size.y <= 12.0, "полоска тонкая")
	# карта
	var was: int = settings.data.map
	for i in settings.MAPS.size():
		hud.next_map()
	check(int(settings.data.map) == was, "виды карты идут по кругу")
	hud.toggle_map()
	check(hud.big_map.visible, "большая карта открыта")
	game.ui.close_panels()
	check(not hud.big_map.visible and not game.ui.menu_panel.visible, "Esc закрывает карту")
	# большая карта закрывает угловую, поэтому каждую проверяем отдельно
	for big in [false, true]:
		hud.big_map.visible = big
		var m = hud.big_map if big else hud.map
		check(m.is_visible_in_tree(), "карта видна")
		for id in world.regions:
			var rect: Rect2 = world.regions[id].rect
			for at in [rect.get_center(), rect.position + Vector2(20, 20), rect.end - Vector2(20, 20)]:
				game.my_pos = at
				for known in [[], [id]]:
					game.me.maps = known
					for mode in (1 if big else 3):
						settings.data.map = mode
						m.queue_redraw()
						await process_frame
						check(m.src.has_point(at) and Rect2(Vector2.ZERO, m.size).grow(0.5).encloses(m.dst), "%s: герой на карте, вид %d" % [id, mode])
						check(absf(m.dst.size.x / m.src.size.x - m.dst.size.y / m.src.size.y) < 0.001, id + ": без растяжения")
	# большое окно: открыта одна вкладка, здоровье видно, карта и цель уступают место
	hud.big_map.visible = false
	var ui = game.ui
	for id in ui.pages.list:
		ui.pages.list[id].toggle.call()
		check(ui.pages.current == id and ui.pages.list.values().filter(func(t): return t.panel.visible).size() == 1, "открыта только вкладка " + id)
		check(hud.dock.visible and not hud.menu_box.visible, id + ": нижняя панель на месте")
		await process_frame
		check(ui.pages.list[id].panel.get_rect().end.y <= hud.dock.get_rect().position.y + 1.0, id + ": окно не закрывает здоровье")
	ui.close_panels()
	check(ui.pages.current == "" and hud.menu_box.visible, "Esc закрывает окно")
	print("OK hud: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)
