extends SceneTree

func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	# Только на время записи, без изменения файла пользовательских настроек.
	var settings = root.get_node_or_null("Settings")
	if settings:
		settings.data.mode = 0
		settings.data.vsync = false
		settings.data.view = 0
	call_deferred("run")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	assert(args.has("--autotest") and args.has("--day"))
	var folder := OS.get_environment("MINE_REVIEW_FRAMES")
	assert(folder.is_absolute_path() and DirAccess.dir_exists_absolute(folder))
	var center := Vector2(2850, 447)
	root.get_node("Net").player_name = "MineProps"
	root.get_node("Sfx").set_process(false)
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	game.host.players[1].admin_god = true
	game.host.talents.travel(1, center)
	game.host.set_process(false)
	game.host.skills.set_process(false)
	game.set_process_unhandled_input(false)
	game.set_process(false)
	game.my_pos = center
	game.ui.root.hide()
	game.interact.hide()
	for child in game.get_children():
		if child.get_script() and child.get_script().resource_path == "res://scripts/aim_overlay.gd":
			child.hide()
	game.interact.set_process(false)
	for child in game.entities.get_children():
		if not child is Sprite2D:
			child.hide()
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i(-20000, -20000)
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(1280, 720)
	game.camera.enabled = false
	var cam := Camera2D.new()
	game.add_child(cam)
	cam.position = center
	cam.make_current()
	await create_timer(0.35).timeout
	var Q = load("res://scripts/mine_riddles.gd")
	var mine = game.land_view.riddles.mine
	mine.set_process(false)
	mine.water = {"water":Q.START, "flows":Q.FLOWS}
	for tick in 132:
		if tick in [10, 22, 34, 46, 58]:
			mine.ring({"i":(tick - 10) / 12, "mute":tick == 34})
		if tick in [36, 66, 96]:
			mine.water.water = Q.flow(mine.water.water, Q.FLOWS[1 if tick != 66 else 2])
			assert(mine.water.water.size() == 3)
		mine._process(1.0 / 60.0)
		await process_frame
		if tick % 2 == 0:
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
			assert(shot.get_region(Rect2i(276, 181, 728, 358)).save_png(folder.path_join("%03d.png" % (tick / 2))) == OK)
	assert(mine.water.water[1] == 0)
	root.get_node("Net").leave()
	game.queue_free()
	await process_frame
	await process_frame
	print("OK mine review")
	quit()
