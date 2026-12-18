extends SceneTree
## Постановка у Тихого озера. Механику урона и ИИ здесь не проверяем.
const KINDS := ["crab", "water_snake"]
const START := 900001
const TOTAL := 736
const STEP := 1.0 / 60.0
const ATTACKS := {
	210: ["", ""],
	294: ["crab_side", "snake_lunge"],
	378: ["crab_guard", "snake_spit"],
	528: ["-", "snake_dive"],
}
const EXPECTED := [[4, 8, 6, 6, 6, 5], [8, 8, 8, 6, 6, 5]]
var seen := [{}, {}]


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	# Только на время записи, без изменения файла пользовательских настроек.
	var settings = root.get_node_or_null("Settings")
	if settings:
		settings.data.mode = 0
		settings.data.vsync = false
		settings.data.view = 0
	call_deferred("run")


func advance(game, i: int, tick: int) -> void:
	var actor = game.enemy_views[START + i]
	var side := Vector2.LEFT if tick < 294 or (378 <= tick and tick < 528) else Vector2.RIGHT
	if tick >= 90 and tick < 198:
		# Пройденный путь задаёт gait_clock в настоящем EnemyView.
		var dir := Vector2.LEFT if tick < 117 or tick >= 171 else Vector2.RIGHT
		actor.target = actor.position + dir * float(actor.data.speed) / 10.0
	else:
		actor.target = actor.position
	if ATTACKS.has(tick):
		var id: String = ATTACKS[tick][i]
		if id != "-":
			var row := 0
			var duration: float = load("res://scripts/enemy_combat.gd").WINDUP[actor.kind]
			if id != "":
				var move: Dictionary = load("res://scripts/lake_moves.gd").MOVES[id]
				row = move.row
				duration = move.get("pose", move.cast)
			game.c_enemy_windup(START + i, duration, actor.position + side * 48, "cast:%d" % row)
	if tick == 636:
		actor.flash()
	if tick == 654:
		actor.die()
	actor._process(STEP)
	if tick % 2 == 0 and actor.Sheet.known(actor.sheet_rows):
		var cell = actor.Sheet.pose({"kind": actor.kind, "rows": actor.sheet_rows, "moving": actor.moving,
			"gait": actor.gait_clock, "idle": actor.idle_clock, "dying": actor.dying, "death": actor.death_t,
			"windup": actor.windup_t, "windup_dur": actor.windup_dur, "after": actor.after_t,
			"row": actor.cast_row, "hit": actor.hit_t, "roar": actor.roar_t})
		seen[i][cell] = true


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
	for i in KINDS.size():
		var at := center + Vector2((i - 0.5) * 94, 12)
		game.c_enemy_spawn([START + i, KINDS[i], at, 100, 100, false, 4])
		var actor = game.enemy_views[START + i]
		actor.set_process(false)
		actor.overlay.hide()
		actor.idle_clock = 0
		actor.face = -1
		print(KINDS[i], " sheet ", actor.sheet_rows)
		if not args.has("--legacy"):
			assert(actor.sheet_rows == EXPECTED[i].size())
	for tick in TOTAL:
		for i in KINDS.size():
			advance(game, i, tick)
		await process_frame
		if tick % 2 == 0:
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			if tick == 0:
				print("Viewport ", root.size, " captured image ", shot.get_size(), " size ", root.content_scale_size, " scale ", root.get_final_transform())
			if shot.get_size() != Vector2i(1280, 720):
				shot.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			assert(shot.get_size() == Vector2i(1280, 720))
			var error := shot.get_region(Rect2i(360, 288, 560, 144)).save_png(folder.path_join("%03d.png" % (tick / 2)))
			assert(error == OK)
	for i in KINDS.size():
		game.enemy_views.erase(START + i)
		print(KINDS[i], " distinct cells sampled ", seen[i].size())
		if not args.has("--legacy"):
			for y in EXPECTED[i].size():
				for x in EXPECTED[i][y]:
					assert(seen[i].has(Vector2i(x, y)), "%s missing %d,%d" % [KINDS[i], x, y])
	root.get_node("Net").leave()
	game.queue_free()
	await process_frame
	await process_frame
	print("OK lake review")
	quit()
