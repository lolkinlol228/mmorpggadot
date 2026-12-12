extends SceneTree
const OUT="res://art/native-production/sole-audit/stance-trial/"
func _initialize():
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest") and OS.get_cmdline_user_args().has("--day"))
 root.get_node("Net").player_name="Stance study"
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
 var View=load("res://scripts/player_view.gd");var Trial=load("res://art/native-production/sole-audit/stance_trial_view.gd");var items=root.get_node("Items")
 var meta=JSON.parse_string(FileAccess.get_file_as_string(OUT+"poses.json"))
 var pixels=Image.new();assert(pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(OUT+"trial-sheet.png"))==OK)
 var bank=ImageTexture.create_from_image(pixels);bank.set_meta("native_layout",{"cell":80,"frames":18,"trial_only":true})
 var actors=[];var trace=[];var seen=[{},{}]
 for slot in 2:
  var actor=View.new() if slot==0 else Trial.new();actor.is_me=true
  # Keep both sole landmarks in clear gaps between existing farm props.
  actor.position=center+Vector2(-50+slot*110,-120);actor.target=actor.position
  actor.look={"race":"human","sex":"m","hair":"short","hair_color":"brown","skin":"light"}
  actor.equip={"body":items.make("armor",0,"trial",false)}
  game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
  if slot==1:actor.sheet=bank
  actor.move_dir=Vector2.DOWN;actor._view_row=0
  actors.append({"actor":actor,"origin":actor.position})
 var folder=OUT+"playback-frames/";DirAccess.make_dir_recursive_absolute(folder)
 for tick in 96:
  for slot in 2:
   var actor=actors[slot].actor
   actor.position=actors[slot].origin+Vector2.DOWN*maxi(0,tick-11)*2.0
   actor._process(1.0/60.0);actor.queue_redraw()
   var index=clampi(actor._frame_col()-2,0,7 if slot==0 else 15)
   if tick>=12:seen[slot][index]=true
   var points=meta.outsole_corners
   var near_index=index*2 if slot==0 else index
   var far_index=(near_index+8)%16
   var sheet=actor.sheet.get_image()
   for foot in 2:
    var p=points[near_index if foot==0 else far_index]
    var local=Vector2(p[0]+(0 if foot==0 else 7),p[1])
    var world=actor.position+local-Vector2(40,54)
    var contact=tick>=12 and (actor._native_phase<0.5 if foot==0 else actor._native_phase>=0.5)
    if contact:
     var color=sheet.get_pixel(actor._frame_col()*80+int(local.x),int(local.y))
     assert(color.a>0.9 and color.r<0.3 and color.g<0.3,"Outsole corner missing in actual trial texture")
    trace.append({"tick":tick,"variant":"a6db294" if slot==0 else "trial16","slot":slot,"foot":foot,"phase":actor._native_phase,"pose":index,"actor_x":actor.position.x,"actor_y":actor.position.y,"sole_x":world.x,"sole_y":world.y,"local_x":local.x,"local_y":local.y,"contact":contact})
  await process_frame;await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image();shot.resize(640,360,Image.INTERPOLATE_NEAREST);shot.save_png(folder+"%03d.png"%tick)
 assert(seen[0].size()==8 and seen[1].size()==16,"Full walk cycle not displayed")
 FileAccess.open(OUT+"trace.json",FileAccess.WRITE).store_string(JSON.stringify(trace))
 print("[stance-trial] Ordinary game comparison: a6db294 8 poses vs isolated 16 poses; human front, both feet, 120px/s, unchanged 36px cycle; 168px travel, all keys, more than four cycles; not installed")
 root.get_node("Net").leave();game.queue_free()
 await process_frame;await RenderingServer.frame_post_draw;await process_frame;await create_timer(0.15).timeout
 quit()
