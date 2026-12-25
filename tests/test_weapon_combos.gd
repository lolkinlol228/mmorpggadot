extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
const Combo=preload("res://scripts/sword_combo.gd")
const Book=Combo.Book
const Fx=preload("res://scripts/combo_fx.gd")
var events=[]
var game
var host
var hero
var target
var capture:=false

func _initialize():call_deferred("run")

func fire(key:String,dir:=Vector2.RIGHT):
	var now:=Time.get_ticks_msec()
	var prefix=game.ui.hud.chain
	hero.atk_at=now-1000
	Combo.press(hero,now-{"К":60,"Д":305,"З":720}[key])
	game.h_sword(false,dir)
	if Combo.family(hero) in ["staff","bow","wand"]:
		assert(game.ui.hud.chain==prefix,"Flight counted as contact")
		host.shots.tick(1.0)

func equip(base:String):
	hero.equip.weapon=root.get_node("Items").make(base,0,"qa",false)
	host._after_equip(1)
	game.ui.hud.show_combo("")

func run():
	var args=OS.get_cmdline_user_args()
	assert(args.has("--autotest"))
	capture=args.has("--combo-preview") and DisplayServer.get_name()!="headless"
	root.get_node("Net").player_name="ComboQA"
	game=load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
	await create_timer(0.3).timeout
	host=game.host
	host.set_process(false)
	host.skills.set_process(false)
	game.set_process(false)
	hero=host.players[1]
	hero.admin_god=true
	hero.gifts=[]
	host.enemies.clear()
	var eid=host.host_enemies.spawn_at("slime",hero.pos+Vector2(44,0))
	target=host.enemies[eid]
	target.max_hp=100000;target.hp=100000
	game.entities.child_entered_tree.connect(func(n):
		if n.get_script()==Fx:events.append([n.family,n.form])
	)
	var count:=0
	var win=game.ui.skillwin
	win.toggle()
	for kind in Book.SETS:
		equip(kind)
		win._show_combos()
		await process_frame
		await process_frame
		var grid=win.rows.get_child(1)
		if grid is HBoxContainer:grid=grid.get_child(0)      # рядом герой показывает серию
		assert(win.viewed==kind and grid.get_child_count()==36)
		assert(win.panel.get_rect().end.y<=360 and win.panel.size.x<=540)
		if capture and kind in ["bow","staff","wand"]:
			await RenderingServer.frame_post_draw
			var shot=root.get_texture().get_image()
			shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
			shot.get_region(Rect2i(10,14,692,692)).save_png("res://art/native-production/sword-polish/combos-"+kind+".png")
		for code in Book.SETS[kind]:
			# Каждая раса пользуется приёмами из общей книги.
			hero.look.race=Baker.RACE_NAMES.keys()[count%7]
			hero.hp=hero.max_hp/2
			hero.res=0
			target.erase("slow_until");target.erase("sunder");target.erase("stun_until")
			var seq:=""
			for key in code:
				var hp=target.hp
				fire(key)
				seq+=key
				assert(game.ui.hud.chain==seq,kind+" "+seq+" got "+game.ui.hud.chain)
				assert(game.ui.hud.cue.code==seq and game.ui.hud.cue.broken==0)
				assert(target.hp<hp,kind+" no hit")
				assert(events.size()==count+int(seq.length()==3),"Unexpected effect for "+kind+" "+seq)
			assert(events.back()==[kind,Fx.FORMS[kind][Fx.CODES.find(code)]])
			assert(not hero.has("_sword_chain"))
			var effect=Book.SETS[kind][code]
			if effect.has("res"):assert(hero.res>=effect.res)
			if effect.has("mend"):assert(hero.hp>hero.max_hp/2)
			if effect.has("slow"):assert(target.get("slow_until",0)>0)
			if effect.has("sunder"):assert(target.sunder[0]==effect.sunder)
			if effect.has("stun"):assert(target.get("stun_until",0)>0)
			count+=1
		fire("К")
		fire("Д",Vector2.LEFT)
		assert(game.ui.hud.chain=="" and not hero.has("_sword_chain"),"Miss "+kind)
		assert(events.size()==count)
		assert(game.ui.hud.cue.broken>0)
		win.select_slot(0)
		assert(win.rows.get_child_count()==4)
	assert(count==84)
	for base in ["moon_bow","soul_lantern","dawn_scepter","shadow_fang","acid_blade","abyss_blade","mountain_hammer","bell_hammer"]:
		equip(base)
		assert(Combo.weapon(hero)!="")
		var before=events.size()
		fire("К");fire("К");fire("З")
		assert(game.ui.hud.chain=="ККЗ" and events.size()==before+1)
	var other=host.host_enemies.spawn_at("slime",hero.pos+Vector2(70,0))
	var extra=host.enemies[other]
	equip("bow")
	var prev=extra.hp
	var before_aoe=events.size()
	fire("К");fire("К");fire("Д")
	assert(extra.hp<prev and game.ui.hud.chain=="ККД" and not hero.has("_sword_chain"))
	assert(events.size()==before_aoe+1)
	equip("staff")
	extra.pos=hero.pos+Vector2(44,24)
	prev=extra.hp
	fire("К");fire("Д");fire("З")
	assert(extra.hp<prev and extra.has("slow_until") and game.ui.hud.chain=="КДЗ")
	hero.atk_at=0
	host.skills.basic_attack(1,Vector2.RIGHT,"Д")
	equip("wand")
	host.shots.tick(1.0)
	assert(game.ui.hud.chain=="" and not hero.has("_sword_chain"))
	assert(events.size()==before_aoe+2)
	check_feedback()
	print("OK 84 finishers and their effects, 8 relics, HUD, skill tabs, melee and projectile misses, pierce, blast, stale flight")
	await create_timer(1.2).timeout
	root.get_node("Net").leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()

func check_feedback():
	var hud=game.ui.hud
	var cue=hud.cue
	equip("sword")
	fire("К")
	host.skills.basic_attack(1,Vector2.RIGHT,"К")
	assert(cue.blocked>0 and hud.chain=="К" and hero._sword_chain.keys_so_far=="К")
	cue.update_cue(0.3,620,400)
	assert(cue.preview=="Д" and cue.blocked==0)
	fire("Д")
	for ms in [259,260,619,620]:
		cue.update_cue(0.01,ms,200)
		assert(cue.preview=={259:"К",260:"Д",619:"Д",620:"З"}[ms])
		assert(cue.code=="КД")
	fire("З")
	assert(cue.code=="КДЗ" and cue.visible and cue.broken==0)
	cue.update_cue(0.7,-1,400)
	assert(not cue.visible)
	fire("Д")
	hud.chain_until=Time.get_ticks_msec()-1
	hud._update_combo(0.01)
	assert(hud.chain=="" and cue.broken>0 and cue.visible)
	hud._update_combo(0.5)
	assert(not cue.visible and game.player_views[1].label.visible)
	fire("К")
	fire("К",Vector2.LEFT)
	hud._update_combo(0.01)
	assert(cue.broken>0 and hud.chain=="")
	hud._update_combo(0.5)
	assert(not cue.visible and cue.code=="")
	print("OK input preview, early release, hit, timeout, miss and recovery")
