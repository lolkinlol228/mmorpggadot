extends SceneTree
func _initialize():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("run")

func run():
	var args=OS.get_cmdline_user_args()
	assert(args.has("--autotest"))
	root.get_node("Net").player_name="Странник"
	var game=load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
	await create_timer(0.8).timeout
	var p=game.host.players[1]
	p.admin_god=true
	p.level=5
	p.skill_uses={"smash":43}
	p.stats.spi=12
	p.res=37
	game.host._send_self(1)
	await create_timer(0.5).timeout
	var out="res://art/native-production/run-lab/"+("before" if args.has("--before") else "after")
	for state in ["hud","skills"]:
		if state=="skills": game.ui.skillwin.toggle()
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		im.save_png(out+"-"+state+".png")
		print("[capture] ",state," ",im.get_size()," ",game.me.cls)
	root.get_node("Net").leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
