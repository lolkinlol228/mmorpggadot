extends SceneTree
const Q = preload("res://scripts/quiet_lake.gd")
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
	var folder := OS.get_environment("LAKE_REVIEW_FRAMES")
	assert(folder.is_absolute_path() and DirAccess.dir_exists_absolute(folder))
	var center := Vector2(4250, 3250)
	root.get_node("Net").player_name = "LakeReview"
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
	var result := Image.create(768, 768, false, Image.FORMAT_RGBA8)
	var points := [Q.LIGHT - Vector2(0, 39), Q.ISLANDS[1].mid + Vector2(0, 12), Q.PIER_N.boat, Q.ISLANDS[4].mid + Vector2(0, 12),
		Q.ISLANDS[0].mid + Vector2(0, 19), Q.ISLANDS[2].mid - Vector2(0, 30), Q.PIER_S.boat, Q.ISLANDS[3].mid + Vector2(0, 16)]
	game.land_view.lake.c_state({"aims":[1, 2, 2, 0], "seen":true})
	for child in game.get_children():
		if child.get_script() and "ambience.gd" in child.get_script().resource_path:
			child.set_process(false)
	for i in 16:
		var night := i >= 8
		root.get_node("World").night = 1.0 if night else 0.0
		for child in game.get_children():
			if child is CanvasModulate:
				child.color = Color(0.52, 0.56, 0.82) if night else Color.WHITE
		cam.position = points[i % 8]
		game.my_pos = cam.position
		cam.force_update_scroll()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
		shot.convert(Image.FORMAT_RGBA8)
		result.blit_rect(shot, Rect2i(544,264,192,192), Vector2i(i % 4, i / 4) * 192)
	assert(result.save_png(folder.path_join("props.png")) == OK)
	root.get_node("Net").leave()
	game.queue_free()
	await process_frame
	await process_frame
	print("OK lake props")
	quit()
