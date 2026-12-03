extends SceneTree
## Проверка настоящих сцен. Запуск только с --autotest, чтобы не затрагивать героев игрока.
func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if not OS.get_cmdline_user_args().has("--autotest") or not OS.is_debug_build():
		printerr("Для съёмки нужен debug-запуск с --autotest")
		quit(1)
		return
	var output := "user://autotest/art"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--art-shots="):
			output = arg.trim_prefix("--art-shots=")
	DirAccess.make_dir_recursive_absolute(output)
	root.get_node("Net").player_name = "Проверка стиля"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	game.host.players[1].admin_god = true
	var world = root.get_node("World")
	var points := {"town":Vector2(1020,1005), "meadow":Vector2(1100,2130),
		"forest":Vector2(2050,1910), "highlands":Vector2(1850,1210),
		"arena":world.regions.arena.rect.get_center(), "cave":world.regions.cave.rect.get_center(),
		"mine":Vector2(3000,650)}
	game.host.mine.opened = true
	game.host._send_self(1)
	for id in points:
		game.host.talents.travel(1, points[id])
		await create_timer(0.65).timeout
		await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_png(output.path_join(id + ".png"))
		if result != OK:
			printerr("Не удалось записать кадр ", id)
			quit(1)
			return
	if OS.get_cmdline_user_args().has("--art-menu"):
		game.host.talents.travel(1, Vector2(1020,1005))
		game.ui.root.hide()
		game.interact.set_process(false)
		game.interact.hide()
		_hide_labels(game)
		for view in game.player_views.values():
			view.hide()
		await create_timer(0.3).timeout
		_hide_labels(game)
		await RenderingServer.frame_post_draw
		var background := root.get_texture().get_image()
		background.resize(640,360,Image.INTERPOLATE_NEAREST)
		if background.save_png("res://assets/custom/world/menu_bg.png") != OK:
			quit(1)
			return
	print("[art] Сняты семь игровых областей в ", output)
	quit()


func _hide_labels(node: Node) -> void:
	if node is Label:
		node.hide()
	for child in node.get_children():
		_hide_labels(child)
