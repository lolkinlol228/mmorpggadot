extends SceneTree
const ROOT="D:/Projects/Actual/Player/qa/redesign-all-enemies/work"
func _initialize(): call_deferred("run")
func run():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	await process_frame
	await process_frame
	var View=load("res://scripts/player_view.gd")
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,640)
	root.content_scale_size=Vector2i(640,320)
	DirAccess.make_dir_recursive_absolute(ROOT)
	var stage:=Node2D.new()
	root.add_child(stage)
	var bg:=ColorRect.new()
	bg.size=Vector2(640,320)
	bg.color=Color("#30473b")
	stage.add_child(bg)
	var views: Array[Node2D]=[]
	for row in 4:
		for column in 6:
			var view: Node2D=View.new()
			view.look={"race":"orc" if row%2 else "human","sex":"f" if row>1 else "m"}
			view.position=Vector2(54+column*106,65+row*76)
			view.target=view.position
			stage.add_child(view)
			view.work(["wood","ore","hide","fish","cloth","craft"][column],100,view.position+Vector2(30,0),row+1)
			view.set_process(false)
			view.overlay.hide()
			views.append(view)
	for tick in 72:
		for view in views:
			view.work_t=tick/30.0
			view.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ROOT+"/frame%03d.png"%tick)
	print("[art] Инструменты: 6 видов × 4 тира, работа людей и орков")
	quit()
