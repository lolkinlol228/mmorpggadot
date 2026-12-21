extends SceneTree
const Combo=preload("res://scripts/sword_combo.gd")
const Finish=preload("res://scripts/sword_finish.gd")
const Baker=preload("res://scripts/char_baker.gd")
const Pose=preload("res://scripts/native_pose.gd")
var game
var actor
var hero
var enemy

func _initialize():preload("res://scripts/kin_baker.gd").enabled=false;call_deferred("run")

func key(code:int,down:bool):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func route(origin:Vector2,code:String)->PackedVector2Array:
	game.my_pos=origin
	actor.target=origin
	actor.position=origin
	actor._last_pos=origin
	actor.swing_t=0
	game.stamina=100
	var path:=PackedVector2Array()
	Combo.clear(hero)
	var phases={}
	for i in 90:
		match i:
			10:key(KEY_A,true)
			23:key(KEY_SHIFT,true)
			27:key(KEY_W,true)
			33:key(KEY_A,false)
			37:key(KEY_W,false)
			39:key(KEY_SHIFT,false)
			57:key(KEY_A,true)
			61:key(KEY_S,true)
			65:key(KEY_A,false)
			69:key(KEY_S,false)
		game.client_input._move_local(1.0/60)
		game.host.host_players.sync_local()
		if code!="" and i in [0,24,54]:
			enemy.pos=hero.pos+Vector2.RIGHT*28
			hero.atk_at=Time.get_ticks_msec()-1000
			var index=[0,24,54].find(i)
			Combo.press(hero,Time.get_ticks_msec()-{"К":80,"Д":310,"З":700}[code[index]])
			game.h_sword(false,Vector2.RIGHT)
			assert(game.ui.hud.chain==code.left(index+1))
			if i==54:assert(actor.finish_move==Finish.MOVES[code])
		actor._process(1.0/60)
		assert(hero.pos==game.my_pos and actor.position==game.my_pos)
		if code!="" and i==54:assert(actor.combat_gait and not actor.moving)
		if actor.swing_t>0 and actor.moving:
			assert(actor._swing_row==2 and actor.swing_dir==Vector2.RIGHT)
			phases[actor._gait_col()]=true
		path.append(game.my_pos)
	if code!="":
		assert(phases.size()>=6 and actor.swing_t==0 and actor.finish_column()==-1)
	assert(path[0]==origin and path[9]==origin and path[12].x<origin.x)
	assert(path[54]==path[56] and path[60].x<path[56].x and path[68].y>path[60].y)
	assert(path[69]==path[-1])
	return path

func check_reversals():
	actor.moving=true
	for gait in [0,1]:
		actor.gait=gait
		var unit:float=(36.0 if gait==0 else 60.0)/8.0
		for aim in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				actor._support_phase=0.3125
				actor.swing(aim,1)
				assert(actor.guard_time>=Combo.GAP/1000.0)
				actor._stride_distance(axis*unit)
				var first:int=actor._support_col()
				actor.swing(aim,2)
				assert(actor._support_col()==first)
				actor._stride_distance(-axis*unit)
				assert(is_equal_approx(actor._support_phase,0.3125))
	print("OK 16 reversals between combo hits, walk and sprint")

func check_contact():
	assert(not actor.ARC_SWING)
	actor.moving=true
	for fps in [24,30,60,144]:
		for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			for tag in ["К","КК","КДД","ККК","ДДЗ"]:
				actor.swing(dir,tag.length())
				actor.schedule_contact(0.05)
				actor.schedule_contact(0.05)
				if tag.length()==3:actor.finish_swing("sword",tag)
				var expected:int=73 if tag.length()==1 else 81
				if tag.length()==3:expected=53+Finish.MOVES[tag]*6
				var held:=false
				for i in fps:
					actor._advance_swing(1.0/fps)
					if actor.hitstop_t>0:
						assert(actor._combat_col(0)==expected)
						held=true
					if i>fps*0.31:assert(actor.swing_t==0)
				assert(held)
	print("OK 80 moving contacts at 24/30/60/144 fps")

func check_layers(items):
	var count:=0
	for race in Baker.RACE_NAMES:
		for weapon in ["sword","axe","hammer","dagger","bow","staff","wand"]:
			var gear={"weapon":items.make(weapon,0,"qa",false),"body":items.make("robe" if weapon=="staff" else "armor",0,"qa",false)}
			var sheet=Baker.bake(gear,{"race":race})
			var stride=sheet.get_meta("attack_stride")
			var legs=stride.legs.get_image()
			var top=stride.attacks.get_image()
			for row in 3:
				for step in range(24 if stride.cell==80 else 16)+[24]:
					assert(not legs.get_region(Rect2i(step*40,row*20,40,20)).is_invisible())
				if stride.cell==80:
					var keys:=[]
					for i in range(16,24):
						var pixels=legs.get_region(Rect2i(i*40,row*20,40,20)).get_data()
						assert(not keys.has(pixels),"Repeated lateral step on "+race)
						keys.append(pixels)
				var style=items.style_of(gear.weapon)
				var cols=Pose.clip_for(sheet,style,row).get("columns",[])
				if cols.is_empty():
					var start={"slash":18,"chop":24,"stab":30,"shot":30,"bolt":30}[style]
					cols=range(start,start+6)
				else:cols=cols.duplicate()
				if sheet.has_meta("sword_finish"):
					cols.append_array([0]+range(stride.EXTRA,stride.EXTRA+18)+range(70,86))
					for seam in [[77,78],[85,50],[85,56],[85,62]]:
						var from=Rect2i(stride.slots[seam[0]]*80,row*80,80,80)
						var to=Rect2i(stride.slots[seam[1]]*80,row*80,80,80)
						assert(top.get_region(from).get_data()==top.get_region(to).get_data())
				if sheet.has_meta("compact_slash"):cols.append_array(range(78,84))
				for col in cols:
					var rect=Rect2i(stride.slots[int(col)]*stride.cell,row*stride.height,stride.cell,stride.height)
					assert(not top.get_region(rect).is_invisible(),"Missing %s %s %d %d"%[race,weapon,row,col])
			count+=1
	print("OK ",count," appearances, all attack and gait layers")

func run():
	assert(OS.get_cmdline_user_args().has("--autotest"))
	var items=root.get_node("Items")
	root.get_node("Net").player_name="StrideQA"
	game=load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
	game.set_process(false)
	game.host.set_process(false)
	game.host.skills.set_process(false)
	actor=game.player_views[1]
	actor.set_process(false)
	hero=game.host.players[1]
	hero.gifts=[]
	hero.admin_god=true
	hero.equip={"weapon":items.make("sword",0,"qa",false)}
	actor.look={"race":"human"}
	game.host._after_equip(1)
	var origin=Vector2(650,1100)
	var eid=game.host.host_enemies.spawn_at("slime",origin+Vector2.RIGHT*28)
	enemy=game.host.enemies[eid]
	enemy.max_hp=10000
	enemy.hp=10000
	var base=route(origin,"")
	for code in ["КДД","ККК","ДДЗ"]:
		var path=route(origin,code)
		assert(path==base,"Combo changed movement "+code)
		print("OK ",code," 90 frames, 0 px deviation from no attacks")
	check_reversals()
	check_contact()
	check_layers(items)
	root.get_node("Net").leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
