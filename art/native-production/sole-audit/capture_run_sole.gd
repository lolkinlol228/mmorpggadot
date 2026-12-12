extends SceneTree
const OUT="res://art/native-production/sole-audit/run-review/"
func _initialize():
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest") and OS.get_cmdline_user_args().has("--day"))
 var stage="before"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--run-stage="):stage=arg.trim_prefix("--run-stage=")
 assert(stage in ["before","after","after2"] and not FileAccess.file_exists(OUT+stage+"-trace.json"))
 var points=JSON.parse_string(FileAccess.get_file_as_string(OUT+stage+"-landmarks.json"))
 root.get_node("Net").player_name="Run support review"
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
 for race in ["human","elf"]:
  for row in 2:
   var key=race+"-"+["down","up"][row]
   var actor=View.new();actor.is_me=true
   actor.position=center+Vector2((-50 if race=="human" else 60)+row*40,-120 if row==0 else 110);actor.target=actor.position
   actor.look={"race":race,"sex":"m","hair":"short","hair_color":"brown","skin":"light"}
   actor.equip={"body":items.make("armor",0,"review",false)}
   game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
   actor.move_dir=Vector2.DOWN if row==0 else Vector2.UP;actor._view_row=row
   actors.append({"actor":actor,"key":key,"origin":actor.position,"row":row});seen[key]={}
 var folder=OUT+stage+"-frames/";DirAccess.make_dir_recursive_absolute(folder)
 for tick in 72:
  for e in actors:
   var actor=e.actor
   if tick==12:actor.speed=180.0 # Steady run measurement, after the idle lead-in.
   actor.position=e.origin+(Vector2.DOWN if e.row==0 else Vector2.UP)*maxi(0,tick-11)*3.0
   actor._process(1.0/60.0);actor.queue_redraw()
   var pose=clampi(actor._frame_col()-10,0,7)
   if tick>=12:
    assert(actor._frame_col()>=10 and actor._frame_col()<=17 and is_equal_approx(actor.speed,180.0))
    seen[e.key][pose]=true
   var texture=actor.sheet.get_image()
   for foot in ["near","far"]:
    var p=points[e.key][foot][pose];var local=Vector2(p[0],p[1]);var world=actor.position+local-Vector2(40,54)
    var contact=tick>=12 and (pose<=2 if foot=="near" else pose>=4 and pose<=6)
    if contact:
     var c=texture.get_pixel(actor._frame_col()*80+int(local.x),e.row*80+int(local.y))
     assert(c.a>0.9 and c.r<0.3 and c.g<0.3,"Actual run outsole corner absent")
    trace.append({"tick":tick,"key":e.key,"foot":foot,"pose":pose,"phase":actor._native_phase,"actor_x":actor.position.x,"actor_y":actor.position.y,"sole_x":world.x,"sole_y":world.y,"contact":contact})
  await process_frame;await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image();shot.resize(640,360,Image.INTERPOLATE_NEAREST);shot.save_png(folder+"%03d.png"%tick)
 for key in seen:assert(seen[key].size()==8,"Missing run keys: "+key)
 FileAccess.open(OUT+stage+"-trace.json",FileAccess.WRITE).store_string(JSON.stringify(trace))
 print("[run-support] Ordinary game: human/elf down/up, both feet, steady 180px/s, unchanged 60px run cycle; 180px travel, 3 cycles, all eight production keys; ",stage)
 root.get_node("Net").leave();game.queue_free()
 await process_frame;await RenderingServer.frame_post_draw;await process_frame;await create_timer(0.15).timeout
 quit()
