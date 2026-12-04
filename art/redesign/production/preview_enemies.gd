extends SceneTree
const OUT := "D:/Projects/Actual/Player/qa/redesign-all-enemies"
func _initialize(): call_deferred("run")
func run():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUT)
	var Enemy = load("res://scripts/enemy_view.gd")
	var items = root.get_node("Items")
	var stage := Node2D.new()
	root.add_child(stage)
	var bg := ColorRect.new()
	bg.color = Color("#30473b")
	bg.size = Vector2(640,360)
	stage.add_child(bg)
	var title := Label.new()
	title.position = Vector2(70,8)
	title.text = "Все12врагов · новые позы, включая шахту"
	stage.add_child(title)
	var kinds := ["slime","wolf","golem","boar","bear","bat","wasp","spider","undead","shell","ringer","warden"]
	var views: Array[Node2D] = []
	for i in kinds.size():
		var view: Node2D = Enemy.new()
		view.setup(kinds[i],Vector2(80+(i%4)*160,108+(i/4)*106),100,100)
		view.target = view.position
		view.scale = Vector2.ONE*1.2
		stage.add_child(view)
		view.overlay.hide()
		view.set_process(false)
		views.append(view)
		var name := Label.new()
		name.text = items.ENEMIES[kinds[i]].name
		name.position = view.position+Vector2(-78,20)
		name.size.x = 156
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.add_theme_font_size_override("font_size",12)
		stage.add_child(name)
	for tick in 150:
		var t := tick/30.0
		for view in views:
			view.t = t
			view.moving = true
			view.windup_t = maxf(0.0,2.0-t) if t >= 1.2 and t < 2.0 else 0.0
			view.windup_dur = 0.8
			view.lunge_t = maxf(0.0,2.16-t) if t >= 2.0 and t < 2.16 else 0.0
			view.lunge_dir = Vector2.LEFT
			view.hit_t = maxf(0.0,2.62-t) if t >= 2.5 and t < 2.62 else 0.0
			view.phase = ("open" if view.kind == "shell" else "ring") if t >= 2.8 and t < 3.8 and view.kind in ["shell","ringer","warden"] else ""
			view.phase_elapsed = maxf(0.0,t-2.8)
			view.dying = t >= 4.0
			view.death_t = maxf(0.0,t-4.0)
			view.queue_redraw()
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.resize(1280,720,Image.INTERPOLATE_NEAREST)
		image.save_png(OUT+"/frame%03d.png"%tick)
		if tick == 20: image.save_png(OUT+"/all-enemies.png")
	print("[art] Все12EnemyView: ходьба, замах, удар, звон, уязвимость, смерть")
	quit()
