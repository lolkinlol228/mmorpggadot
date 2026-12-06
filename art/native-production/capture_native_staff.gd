extends SceneTree
const Pose=preload("res://scripts/native_pose.gd")
const OUT="res://art/native-production/native-staff/"
func _initialize():
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var race="elf" if OS.get_cmdline_user_args().has("--elf") else "human"
 var swap=OS.get_cmdline_user_args().has("--swap")
 var lantern=OS.get_cmdline_user_args().has("--lantern")
 var item="soul_lantern" if lantern else "staff"
 root.get_node("Net").player_name="Staff review"
 var game=load("res://scripts/game.gd").new();root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 game.host.players[1].admin_god=true
 var center=Vector2(650,1100);game.host.talents.travel(1,center)
 await create_timer(0.6).timeout
 game.ui.root.hide();game.interact.hide();game.interact.set_process(false)
 game.set_process_unhandled_input(false);game.set_process(false)
 for child in game.entities.get_children():
  if child.get("npc")==true or child in game.player_views.values():child.hide()
 root.content_scale_size=Vector2i(640,360);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(1280,720)
 game.camera.enabled=false
 var camera=Camera2D.new();game.add_child(camera);camera.position=center;camera.make_current()
 var View=load("res://scripts/player_view.gd");var items=root.get_node("Items")
 var actors=[];var seen={}
 for slot in 2:
  var sex=1-slot if swap else slot
  for row in 3:
   var actor=View.new();actor.is_me=slot==0
   actor.position=center+Vector2(row*60-90,slot*100-50);actor.target=actor.position
   actor.look={"race":race,"sex":"m" if sex==0 else "f","skin":(["light","pale","mid"] if race=="elf" else ["light","mid","dark"])[row],"hair":["straight","braid","tail"][row],"hair_color":["brown","red","blond"][row],"eyes":"green","marks":"leafmark" if row==2 and race=="elf" else "none"}
   actor.equip={"weapon":items.make(item,row,"review",false),"body":items.make(["armor","jerkin","robe"][row],row,"review",false),"feet":items.make("boots",row,"review",false)}
   if sex==1:actor.equip.head=items.make(["helm","hood","dawn_crown"][row],row,"review",false)
   game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
   assert(Pose.cell_size(actor.sheet)==80)
   actor.move_dir=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT][row];actor._view_row=row
   actors.append({"view":actor,"slot":slot,"sex":sex,"row":row,"origin":actor.position,"travel":0.0})
 var folder=OUT+("soul_lantern/" if lantern else "")+race+("-swap-frames/" if swap else "-frames/");DirAccess.make_dir_recursive_absolute(folder)
 var real_shot=false
 game.host.players[1].equip.weapon=items.make(item,0,"QA",false)
 for tick in 216:
  if tick==129:
   var hero=game.host.players[1];hero.pos=actors[2].view.position;hero.atk_at=0
   var previous=int(game.host.shots._next)
   game.host.skills.basic_attack(1,Vector2.RIGHT)
   var id=int(game.host.shots._next)
   assert(id==previous+1 and game.host.shots.shots[id].look=="arcane")
   assert(is_equal_approx(float(game.host.shots.shots[id].speed),380.0))
   assert(game.client_combat.flying.has(id),"Real host projectile did not reach the ordinary client renderer")
   real_shot=true
  for entry in actors:
   var actor=entry.view;var direction=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT][entry.row]
   var velocity=25.0 if tick>=21 and tick<69 else (100.0 if tick>=69 and tick<105 else 0.0)
   entry.travel+=velocity/60.0
   var goal=entry.origin+direction*entry.travel
   if actor.is_me:actor.position=goal
   else:actor.target=goal
   if tick==129:
    actor.swing(direction)
    if entry.slot==1:actor.swing_len*=3.0;actor.swing_t=actor.swing_len
   actor._process(1.0/60.0);actor.queue_redraw()
   var action="attack" if actor.swing_t>0 else ("run" if actor.moving and actor.speed>=40 else ("walk" if actor.moving else "idle"))
   var key="%d:%d:%s"%[entry.slot,entry.row,action]
   if not seen.has(key):seen[key]={}
   seen[key][actor._frame_col()]=true
  await process_frame;await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image();image.resize(640,360,Image.INTERPOLATE_NEAREST);image.save_png(folder+"%03d.png"%tick)
 for entry in actors:
  for action in ["walk","run","attack"]:
   var key="%d:%d:%s"%[entry.slot,entry.row,action]
   assert(seen[key].size()==(6 if action=="attack" else 8),"Missing actual controller phases: "+key+" "+str(seen[key].keys()))
  assert(entry.view.swing_t==0 and entry.view._frame_col() in [0,1],"Did not return to idle")
 assert(real_shot)
 print("[art] Native staff ordinary-scene playback: ",race,", both appearances, all three views; all 8 walk / 8 run / 6 strike keys; unchanged 220ms attack / slow review and guard return; swapped ",swap)
 print("[art] Real host basic attack via c_shot_fly: ",item,", existing ","arcane/380")
 print("[art] Production CharBaker used; native existing body poses, skin/hair/clothes/boots/headgear; no texture override")
 root.get_node("Net").leave();actors.clear();game.queue_free()
 await process_frame;await RenderingServer.frame_post_draw;await process_frame;await create_timer(0.15).timeout
 quit()
