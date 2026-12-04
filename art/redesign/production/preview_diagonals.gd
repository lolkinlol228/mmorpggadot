extends SceneTree
const OUT="D:/Projects/Actual/Player/qa/redesign-all-enemies/diagonals"
func _initialize(): call_deferred("run")
func run():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	await process_frame
	await process_frame
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,640)
	root.content_scale_size=Vector2i(640,320)
	DirAccess.make_dir_recursive_absolute(OUT)
	var View=load("res://scripts/player_view.gd")
	var bg:=ColorRect.new()
	bg.color=Color("#30473b")
	bg.size=Vector2(640,320)
	root.add_child(bg)
	var views: Array[Node2D]=[]
	for i in 8:
		var holder:=Node2D.new()
		root.add_child(holder)
		var view: Node2D=View.new()
		view.look={"race":"orc" if i>=4 else "human","sex":"f" if i>=4 else "m"}
		view.is_me=i<4
		view.equip={"body":root.get_node("Items").make("armor",2,"",false)}
		holder.add_child(view)
		view.set_process(false)
		view.overlay.hide()
		views.append(view)
	for frame in 120:
		for i in 8:
			var view: Node2D=views[i]
			var jitter:=0.003 if frame%2 else -0.003
			var direction:=Vector2((-1 if i%2==0 else 1)*(1.0+jitter),(-1 if i%4<2 else 1)*(1.0-jitter)).normalized()
			var step:=direction*(90.0 if frame<60 else 190.0)/30.0
			if view.is_me: view.position+=step
			view.target+=step
			view._process(1.0/30.0)
			view.get_parent().position=Vector2(80+(i%4)*160,100+(i/4)*150)-view.position
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT+"/frame%03d.png"%frame)
	print("[art] Диагонали: 4 направления, свой герой и удалённый, ходьба и бег")
	quit()
