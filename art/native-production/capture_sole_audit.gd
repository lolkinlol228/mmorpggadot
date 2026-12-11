extends SceneTree
const Pose=preload("res://scripts/native_pose.gd")
const OUT="res://art/native-production/sole-audit/"
func _initialize():
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var stage="before"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--sole-stage="):stage=arg.trim_prefix("--sole-stage=")
 assert(stage.is_valid_filename())
 assert(not FileAccess.file_exists(OUT+stage+"-trace.json"),"Keep existing captures; choose another stage name")
 var sex="f" if OS.get_cmdline_user_args().has("--sole-female") else "m"
 var landmarks=JSON.parse_string(FileAccess.get_file_as_string(OUT+("before" if stage=="before" else "after")+"-landmarks.json"))
 FileAccess.open(OUT+stage+"-landmarks.json",FileAccess.WRITE).store_string(JSON.stringify(landmarks))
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
 var actors=[];var trace=[]
 for ri in 2:
  var race=["human","elf"][ri]
  for row in 2:
   var actor=View.new();actor.is_me=true
   actor.position=center+Vector2(-120+ri*180+row*60,-120 if row==0 else 90);actor.target=actor.position
   actor.look={"race":race,"sex":sex,"hair":"short","hair_color":"brown","skin":"light"}
   actor.equip={"body":items.make("armor",0,"sole review",false)}
   game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide();actor.move_dir=Vector2.DOWN if row==0 else Vector2.UP;actor._view_row=row
   actors.append({"view":actor,"race":race,"row":row,"origin":actor.position})
 var folder=OUT+stage+"-frames/";DirAccess.make_dir_recursive_absolute(folder)
 for tick in 96:
  for e in actors:
   var actor=e.view;var direction=Vector2.DOWN if e.row==0 else Vector2.UP
   var dist=maxi(0,tick-11)*2.0
   actor.position=e.origin+direction*dist
   actor._process(1.0/60.0);actor.queue_redraw()
   var col=actor._frame_col();var contact=(col>=2 and col<=5) if e.row==0 else (col>=6 and col<=9)
   # The same middle outsole pixel of the near leg, derived from the actual imported sheet.
   # Its fixed X is inside the near boot, outside the far boot; use the bottom opaque texel.
   var tex=actor.sheet.get_image();var px=37;var py=-1
   for y in range(44,64):
    if tex.get_pixel(col*80+px,e.row*80+y).a>0.9:py=y
   assert(py>=0,"Near outsole pixel absent")
   var world=actor.position+Vector2(px-40,py-54)
   var point=Vector2(landmarks[e.race+"-"+["down","up"][e.row]][clampi(col-2,0,7)][0],landmarks[e.race+"-"+["down","up"][e.row]][clampi(col-2,0,7)][1])
   var corner=tex.get_pixel(col*80+int(point.x),e.row*80+int(point.y))
   if contact and tick>=12:
    assert(corner.a>0.9 and corner.r<0.3 and corner.g<0.3,"Registered outsole corner is absent")
    assert(tex.get_pixel(col*80+int(point.x)+1,e.row*80+int(point.y)).a>0.9,"Outsole edge beside corner is absent")
    assert(tex.get_pixel(col*80+int(point.x),e.row*80+int(point.y)-1).a>0.9,"Boot above registered corner is absent")
   var registered=actor.position+point-Vector2(40,54)
   trace.append({"tick":tick,"race":e.race,"row":e.row,"column":col,"phase":actor._native_phase,"actor_x":actor.position.x,"actor_y":actor.position.y,"sole_x":world.x,"sole_y":world.y,"sole_local_y":py,"contact":contact and tick>=12,"landmark_x":registered.x,"landmark_y":registered.y,"landmark_local_x":point.x,"landmark_local_y":point.y,"landmark":"outer corner of authored outsole edge"})
  await process_frame;await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image();shot.resize(640,360,Image.INTERPOLATE_NEAREST);shot.save_png(folder+"%03d.png"%tick)
 FileAccess.open(OUT+stage+"-trace.json",FileAccess.WRITE).store_string(JSON.stringify(trace))
 print("[sole] Ordinary game: human/elf, down/up, sex=",sex,", fixed 120px/s, unchanged 36px walk cycle; registered authored outsole corner checked in imported sheet, more than two cycles; stage=",stage)
 root.get_node("Net").leave();actors.clear();game.queue_free()
 await process_frame;await RenderingServer.frame_post_draw;await process_frame;await create_timer(0.15).timeout
 quit()
