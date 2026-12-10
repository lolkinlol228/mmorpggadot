extends SceneTree
const Pose=preload("res://scripts/native_pose.gd")
const OUT="res://art/native-production/correction-audit/"
func _initialize():
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var race="elf" if OS.get_cmdline_user_args().has("--elf") else "human"
 var swap=OS.get_cmdline_user_args().has("--swap")
 var before=OS.get_cmdline_user_args().has("--before")
 var item="sword"
 root.get_node("Net").player_name="Character correction review"
 var game=load("res://scripts/game.gd").new();root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 game.host.players[1].admin_god=true
 var center=Vector2(650,1100);game.host.talents.travel(1,center)
 await create_timer(0.6).timeout
 # Registration may attach the normal autotest after the initial setup.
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
 var actors=[];var seen={};var wraps={};var last_phase={};var trace=[]
 for slot in 2:
  var sex=1-slot if swap else slot
  for row in 3:
   var actor=View.new();actor.is_me=slot==0
   actor.position=center+Vector2(row*60-90,slot*100+[-140,40,-50][row]);actor.target=actor.position
   actor.look={"race":race,"sex":"m" if sex==0 else "f","skin":(["light","pale","mid"] if race=="elf" else ["light","mid","dark"])[row],"hair":["straight","braid","tail"][row],"hair_color":["brown","red","blond"][row],"eyes":"green","marks":"leafmark" if row==2 and race=="elf" else "none"}
   actor.equip={"weapon":items.make(item,row,"review",false),"body":items.make(["armor","jerkin","robe"][row],row,"review",false),"feet":items.make("boots",row,"review",false)}
   if slot==1:actor.equip.erase("weapon")
   if sex==1:actor.equip.head=items.make(["helm","hood","dawn_crown"][row],row,"review",false)
   game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
   assert(Pose.cell_size(actor.sheet)==80)
   actor.move_dir=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT][row];actor._view_row=row
   actors.append({"view":actor,"slot":slot,"sex":sex,"row":row,"origin":actor.position,"travel":0.0})
 var folder=OUT+("before-" if before else "after-")+race+("-swap-frames/" if swap else "-frames/");DirAccess.make_dir_recursive_absolute(folder)
 for tick in 240:
  for entry in actors:
   if tick==81:
    entry.travel=0.0;entry.view.position=entry.origin;entry.view.target=entry.origin;entry.view._last_pos=entry.origin;entry.view.speed=0.0;entry.view._native_phase=0.0
   var actor=entry.view;var direction=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT][entry.row]
   var velocity=120.0 if tick>=21 and tick<81 else (180.0 if tick>=101 and tick<161 else 0.0)
   entry.travel+=velocity/60.0
   var goal=entry.origin+direction*entry.travel
   if actor.is_me:actor.position=goal
   else:actor.target=goal
   actor._process(1.0/60.0);actor.queue_redraw()
   var action="attack" if actor.swing_t>0 else ("run" if actor.moving and actor.speed>View.RUN_SPEED else ("walk" if actor.moving else "idle"))
   var key="%d:%d:%s"%[entry.slot,entry.row,action]
   if not seen.has(key):seen[key]={}
   seen[key][actor._frame_col()]=true
   trace.append({"tick":tick,"slot":entry.slot,"row":entry.row,"x":actor.position.x,"y":actor.position.y,"column":actor._frame_col(),"phase":actor._native_phase,"speed":actor.speed})
   if action in ["walk","run"]:
    if last_phase.has(key) and actor._native_phase<float(last_phase[key]):wraps[key]=int(wraps.get(key,0))+1
    last_phase[key]=actor._native_phase
  await process_frame;await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image();image.resize(640,360,Image.INTERPOLATE_NEAREST);image.save_png(folder+"%03d.png"%tick)
 for entry in actors:
  for action in ["walk","run"]:
   var key="%d:%d:%s"%[entry.slot,entry.row,action]
   assert(int(wraps.get(key,0))>=2,"Fewer than two complete real controller cycles: "+key+" "+str(wraps))
   assert(seen[key].size()==(6 if action=="attack" else 8),"Missing actual controller phases: "+key+" "+str(seen[key].keys()))
  assert(entry.view.swing_t==0 and entry.view._frame_col() in [0,1],"Did not return to idle")
 FileAccess.open(folder+"trace.json",FileAccess.WRITE).store_string(JSON.stringify(trace))
 print("[art] Early walk/idle correction ordinary-scene playback: ",race,", both appearances, all three views; all 8 walk / 8 run keys, at least two wraps each; sword/bare, 120/180 movement, unchanged 36/60 stride; swapped ",swap)
 print("[art] Production CharBaker used; native existing body poses, skin/hair/clothes/boots/headgear; no texture override")
 root.get_node("Net").leave();actors.clear();game.queue_free()
 await process_frame;await RenderingServer.frame_post_draw;await process_frame;await create_timer(0.15).timeout
 quit()
