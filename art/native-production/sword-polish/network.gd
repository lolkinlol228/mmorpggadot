extends SceneTree
const Fx=preload("res://scripts/combo_fx.gd")
var events=[]
const PORT=17955
const CASES={"sword":"ДКД","bow":"ККД","staff":"КДЗ","wand":"ККЗ"}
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
	game.entities.child_entered_tree.connect(func(n):
		if n.get_script()==Fx:events.append([n.family,n.form])
	)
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
		for kind in CASES:
			while game.me.equip.weapon.base!=kind:await process_frame
			await create_timer(0.12).timeout
			var seq=""
			for key in CASES[kind]:
				var ev=InputEventMouseButton.new()
				ev.button_index=MOUSE_BUTTON_LEFT
				ev.pressed=true
				game._unhandled_input(ev)
				await create_timer({"К":0.08,"Д":0.335,"З":0.68}[key]).timeout
				ev.pressed=false
				game._input(ev)
				seq+=key
				await create_timer(0.245).timeout
				print("[guest] ",kind," ",game.ui.hud.cue.code)
				assert(game.ui.hud.chain==seq)
		print("[guest] OK four combos")
	else:
		var h=game.host
		while h.players.size()<2:await process_frame
		var pid=h.players.keys().filter(func(id):return id!=1)[0]
		var p=h.players[pid]
		p.equip.weapon=root.get_node("Items").make("sword",0,"combo",false)
		# Свободная диагональ для бега и союзник в радиусе лечения.
		h.talents.travel(1,Vector2(620,1100))
		h.talents.travel(pid,Vector2(650,1100))
		h._after_equip(pid)
		while not p.get("sprinting",false):await process_frame
		await create_timer(0.08).timeout
		var view=game.player_views[pid]
		print("gait ",view.gait," dir ",view.move_dir," pos ",p.pos," target ",view.target)
		assert(view.gait==1 and view._dir_index()==2 and view.move_dir.x<0 and view.move_dir.y<0)
		while p.get("sprinting",false):await process_frame
		print("[host] OK Shift+W+A, guest side run and Shift release")
		var id=h.host_enemies.spawn_at("slime",p.pos+Vector2(20,0))
		var e=h.enemies[id]
		e.hp=10000;e.max_hp=10000;e.stun_until=Time.get_ticks_msec()+25000
		var last=10000
		for kind in CASES:
			if kind!="sword":
				p.equip.weapon=root.get_node("Items").make(kind,0,"combo",false)
				h._after_equip(pid)
			for i in 3:
				if i==2 and kind=="wand":
					h.players[1].hp=10
					h.players[1].hurt_at=Time.get_ticks_msec()
				while e.hp==last:await process_frame
				last=e.hp
				assert((i<2)==p.has("_sword_chain"))
				assert(not h.players[1].has("_sword_chain"))
			if kind=="wand":
				assert(h.players[1].hp>10)
				print("[host] ally healed 10 -> ",h.players[1].hp)
			print("[host] OK 3 confirmed guest hits ",kind)
			await create_timer(0.45).timeout
	assert(events.size()==CASES.size())
	for i in CASES.size():
		var kind=CASES.keys()[i]
		assert(events[i]==[kind,Fx.FORMS[kind][Fx.CODES.find(CASES[kind])]])
	print("[finish] OK ",events)
	net.leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
