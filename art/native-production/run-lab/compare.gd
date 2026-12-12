extends SceneTree
const OUT="res://art/native-production/run-lab/"
func _initialize():
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest") and OS.get_cmdline_user_args().has("--day"))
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
 var actors=[]
 var raw=Image.load_from_file(OUT+"stride.png")
 var native=load("res://scripts/native_pose.gd")
 var folder=OUT+"frames/"
 DirAccess.make_dir_recursive_absolute(folder)
 for i in 6:
  var row=i%3
  var actor=View.new();actor.is_me=true
  actor.position=center+Vector2(-50+row*68,-50 if i<3 else 19);actor.target=actor.position
  actor.look={"race":"human","sex":"m","hair":"short","hair_color":"brown","skin":"light"}
  actor.equip={"body":items.make("armor",0,"review",false)}
  game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
  actor.move_dir=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT][row];actor._view_row=row
  if i>=3:
   var atlas=actor.sheet.get_image()
   atlas.blit_rect(raw,Rect2i(0,0,640,240),Vector2i(800,0))
   actor.sheet=native.bind_layout(ImageTexture.create_from_image(atlas),actor.sheet.get_meta("native_layout"))
  actors.append(actor)
 for i in 4:
  var actor=View.new();actor.is_me=true
  actor.position=center+Vector2([-100,-18,43,103][i],93);actor.target=actor.position
  actor.look={"race":"human" if i<2 else "elf","sex":"m" if i%2==0 else "f","hair":"short" if i<2 else "straight","hair_color":"brown","skin":"light"}
  actor.equip={"body":items.make("armor",0,"review",false),"weapon":items.make("sword",0,"review",false)}
  game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
  actor.move_dir=Vector2.RIGHT if i%2==0 else Vector2.LEFT;actor._view_row=2;actor.facing=actor.move_dir
  actors.append(actor)
 var seen={}
 for tick in 120:
  for i in actors.size():
   var a=actors[i]
   if i<6:
    # Present in place by advancing only the displacement sample in each lane.
    a._last_pos=a.position-a.move_dir*3.0
    a.speed=180.0
    a._process(1.0/60)
    assert(a._frame_col() in range(10,18))
    seen[a._frame_col()]=true
   else:
    if tick%60==10:a.parry()
    a._process(1.0/60)
    if tick%60==15:assert(a._frame_col()==40)
    if tick%60==24:assert(a._frame_col()==41)
    if tick%60==38:assert(a._frame_col()<2)
   a.queue_redraw()
  await process_frame;await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image()
  shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
  shot.get_region(Rect2i(370,170,540,412)).save_png(folder+"%03d.png"%tick)
 assert(seen.size()==8)
 print("[lab] OK Godot production + Blender, 6 cycles, 3 views; 4 side guards, both keys and idle twice")
 root.get_node("Net").leave();game.queue_free()
 await process_frame;await RenderingServer.frame_post_draw;await process_frame
 quit()
