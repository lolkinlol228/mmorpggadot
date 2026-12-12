extends SceneTree
const OUT="res://art/native-production/sole-audit/early-states/"
func _initialize():
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest") and OS.get_cmdline_user_args().has("--day"))
 var race="elf" if OS.get_cmdline_user_args().has("--elf") else "human"
 var guard_only=OS.get_cmdline_user_args().has("--guard-return-only")
 var suffix="-guard-return" if guard_only else ""
 root.get_node("Net").player_name="Early state review"
 var game=load("res://scripts/game.gd").new();root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 game.host.players[1].admin_god=true
 var center=Vector2(650,1100);game.host.talents.travel(1,center)
 await create_timer(0.6).timeout
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 await process_frame
 game.ui.root.hide();game.interact.hide();game.interact.set_process(false)
 game.set_process_unhandled_input(false);game.set_process(false)
 for child in game.entities.get_children():
  if child.get("npc")==true or child in game.player_views.values():child.hide()
 root.content_scale_size=Vector2i(640,360);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(1280,720)
 game.camera.enabled=false
 var camera=Camera2D.new();game.add_child(camera);camera.position=center;camera.make_current()
 var View=load("res://scripts/player_view.gd");var items=root.get_node("Items")
 var actors=[];var trace=[];var seen={}
 for slot in 2:
  for row in 3:
   var actor=View.new();actor.is_me=true
   actor.position=center+Vector2(-50+row*70,-120 if slot==0 else 50);actor.target=actor.position
   actor.look={"race":race,"sex":"m" if slot==0 else "f","hair":"straight" if race=="elf" else "short","hair_color":"brown","skin":"light"}
   actor.equip={"body":items.make("armor",0,"review",false),"weapon":items.make("sword",0,"review",false)}
   game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
   actor.move_dir=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT if slot==0 else Vector2.LEFT][row];actor._view_row=row;actor.facing=actor.move_dir
   actors.append({"actor":actor,"slot":slot,"row":row})
 var folder=OUT+race+suffix+"-frames/";DirAccess.make_dir_recursive_absolute(folder)
 for tick in (120 if guard_only else 204):
  for e in actors:
   var actor=e.actor
   if tick==12:actor.parry()
   if tick==60 and not guard_only:actor.use()
   if tick==132 and not guard_only:actor.hurt()
   actor._process(1.0/(60.0 if e.slot==0 else 180.0));actor.queue_redraw()
   var action="parry" if actor.parry_t>0 else ("use" if actor.use_t>0 else ("hurt" if actor.hurt_t>0 else "idle"))
   var key="%d:%d:%s"%[e.slot,e.row,action]
   if not seen.has(key):seen[key]={}
   seen[key][actor._frame_col()]=true
   trace.append({"tick":tick,"slot":e.slot,"row":e.row,"state":action,"column":actor._frame_col(),"x":actor.position.x,"y":actor.position.y})
  await process_frame;await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image();shot.resize(640,360,Image.INTERPOLATE_NEAREST);shot.save_png(folder+"%03d.png"%tick)
 for e in actors:
  for action in (["parry","idle"] if guard_only else ["parry","use","hurt","idle"]):
   var key="%d:%d:%s"%[e.slot,e.row,action]
   assert(seen[key].size()==2,"Missing state poses: "+key)
  assert(e.actor.parry_t==0 and e.actor.use_t==0 and e.actor.hurt_t==0 and e.actor._frame_col() in [0,1],"Did not return to idle")
 DirAccess.make_dir_recursive_absolute(OUT)
 FileAccess.open(OUT+race+suffix+"-trace.json",FileAccess.WRITE).store_string(JSON.stringify(trace))
 print("[early-states] Ordinary production scene: ",race,", both appearances, down/up/right-left; ","supplemental direct parry-to-idle" if guard_only else "parry/use/hurt",", every two-key state and idle return; normal and x3 slow pose timing; no source changes or texture override")
 root.get_node("Net").leave();game.queue_free()
 await process_frame;await RenderingServer.frame_post_draw;await process_frame;await create_timer(0.15).timeout
 quit()
