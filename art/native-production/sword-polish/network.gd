extends SceneTree
const PORT=17955
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	assert(args.has("--autotest"))
	var net=root.get_node("Net")
	var guest=args.has("--guest")
	net.player_name="ComboGuest" if guest else "ComboHost"
	if guest:
		assert(net.join("127.0.0.1",PORT)==OK)
		await root.multiplayer.connected_to_server
	else:
		assert(net.host(PORT)==OK)
	var game=load("res://scripts/game.gd").new()
	game.name="ComboGame"
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
	if guest:
		while game.me.get("equip",{}).get("weapon",{}).get("finder")!="combo":await process_frame
		await create_timer(0.4).timeout
		for down in [true,false]:
			for code in [KEY_SHIFT,KEY_A,KEY_W]:
				var k=InputEventKey.new()
				k.keycode=code;k.physical_keycode=code;k.pressed=down
				Input.parse_input_event(k)
			Input.flush_buffered_events()
			await create_timer(0.24).timeout
		game.client_input.aim_override=Vector2(50,0)
		game.interact.focused=-1
		var seq=""
		for hold in [0.34,0.06,0.34]:
			var ev=InputEventMouseButton.new()
			ev.button_index=MOUSE_BUTTON_LEFT
			ev.pressed=true
			game._unhandled_input(ev)
			await create_timer(hold).timeout
			ev.pressed=false
			game._input(ev)
			seq+="К" if hold<0.26 else "Д"
			await create_timer(0.32).timeout
			print("[guest] ",game.ui.hud.chain_label.text)
			assert(game.ui.hud.chain==seq)
		print("[guest] OK ДКД")
	else:
		var h=game.host
		while h.players.size()<2:await process_frame
		var pid=h.players.keys().filter(func(id):return id!=1)[0]
		var p=h.players[pid]
		p.equip.weapon=root.get_node("Items").make("sword",0,"combo",false)
		h._after_equip(pid)
		while not p.get("sprinting",false):await process_frame
		await create_timer(0.08).timeout
		var view=game.player_views[pid]
		assert(view.gait==1 and view._dir_index()==2 and view.move_dir.x<0 and view.move_dir.y<0)
		while p.get("sprinting",false):await process_frame
		print("[host] OK Shift+W+A, guest side run and Shift release")
		var id=h.host_enemies.spawn_at("slime",p.pos+Vector2(20,0))
		var e=h.enemies[id]
		e.hp=10000;e.max_hp=10000;e.stun_until=Time.get_ticks_msec()+10000
		var last=10000
		for i in 3:
			while e.hp==last:await process_frame
			last=e.hp
			print("[host] ",i+1," hp=",last," chain=",p.get("_sword_chain",{}))
			assert((i<2)==p.has("_sword_chain"))
			assert(not h.players[1].has("_sword_chain"))
		print("[host] OK 3 confirmed guest hits")
		await create_timer(0.8).timeout
	net.leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
