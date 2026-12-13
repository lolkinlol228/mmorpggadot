extends SceneTree
const OUT="res://art/native-production/sword-polish/"
func _initialize():
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest") and OS.get_cmdline_user_args().has("--day"))
 root.get_node("Sfx").set_process(false) # Silent GIF capture.
 root.get_node("Net").player_name="Motion review"
 var game=load("res://scripts/game.gd").new();root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 game.host.players[1].admin_god=true
 var center=Vector2(650,1100);game.host.talents.travel(1,center)
 await create_timer(0.6).timeout
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 await process_frame
 var compact=OS.get_cmdline_user_args().has("--compact")
 var series=OS.get_cmdline_user_args().has("--series")
 var cuts_only=series or compact or OS.get_cmdline_user_args().has("--cuts-only")
 if not cuts_only:
  game.ui.hud.show_combo("ДКД")
  await process_frame;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OUT+"hud.png")
 game.ui.root.hide();game.interact.hide();game.interact.set_process(false)
 game.set_process_unhandled_input(false);game.set_process(false)
 for child in game.entities.get_children():
  if child.get("npc")==true or child in game.player_views.values():child.hide()
 root.content_scale_size=Vector2i(640,360);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(1280,720)
 game.camera.enabled=false
 var camera=Camera2D.new();game.add_child(camera);camera.position=center;camera.make_current()
 var View=load("res://scripts/player_view.gd");var items=root.get_node("Items")
 var floor_mat=Polygon2D.new()
 floor_mat.polygon=PackedVector2Array([Vector2(-160,-145),Vector2(160,-145),Vector2(160,139),Vector2(-160,139)])
 floor_mat.position=center;floor_mat.z_index=200;floor_mat.color=Color("#354b41");game.add_child(floor_mat)
 var actors=[]
 var pose=load("res://scripts/native_pose.gd")
 var directions=[Vector2.LEFT,Vector2.DOWN,Vector2.UP,Vector2.RIGHT]
 var lanes=[Vector2.LEFT,Vector2(-1,-1),Vector2(1,-1),Vector2.RIGHT, Vector2.LEFT,Vector2(-1,1),Vector2(1,1),Vector2.RIGHT]
 var small=["orc","dwarf","felin","undead","goblin"]
 for i in (20 if compact else 16):
  var race="human" if i<8 else "elf"
  if compact:race=small[int(i/4)]
  if series:race=["human","elf","human","orc"][int(i/4)]
  var actor=View.new();actor.is_me=true;actor.z_index=201
  actor.position=center+Vector2(-120+(i%4)*80,-91+int(i/4)*71);actor.target=actor.position
  if compact:
   actor.position.y=center.y-100+int(i/4)*56
   actor.target=actor.position
  actor.look={"race":race,"sex":"m","hair":"short" if i<8 else "straight","hair_color":"brown","skin":"light"}
  actor.equip={"body":items.make("armor",0,"review",false),"weapon":items.make("sword",0,"review",false)}
  if series:actor.equip.weapon=items.make(["sword","abyss_blade","acid_blade","sword"][int(i/4)], [0,5,3,0][int(i/4)],"review",false)
  game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
  actor.move_dir=directions[i%4];actor.facing=actor.move_dir
  if not series and not compact and int(i/4)%2==0:
   var sheet=ImageTexture.create_from_image(Image.load_from_file(OUT+race+"-baseline.png"))
   actor.sheet=pose.bind_layout(sheet,JSON.parse_string(FileAccess.get_file_as_string(OUT+race+"-baseline.json")))
  actors.append(actor)
 for mode in ["normal","slow","run"]:
  if mode=="run" and cuts_only:break
  if series and mode!="normal":break
  var folder=OUT+("series-" if series else ("compact-" if compact else ""))+mode+"-frames/"
  DirAccess.make_dir_recursive_absolute(folder)
  var seen={}
  var dt=1.0/180 if mode=="slow" else 1.0/60
  var is_run=mode=="run"
  for tick in (90 if series else (58 if is_run else 72)):
   for i in actors.size():
    var a=actors[i]
    if is_run:
     if tick==0:a.sheet=actors[i+4 if int(i/4)%2==0 else i].sheet
     var dir=lanes[i%8].normalized()
     a._last_pos=a.position-dir*186*dt
     a.speed=186
    a._process(dt)
    if is_run:
     assert(a._dir_index()==2 and sign(a.move_dir.x)==sign(lanes[i%8].x))
     assert(a._frame_col() in range(10,18))
    else:
     if series:
      if tick%30==6:a.swing(directions[i%4])
      if tick%30>=22:assert(a._frame_col()<2)
     else:
      if tick==10:a.swing(directions[i%4])
      if tick>=55:assert(a._frame_col()<2)
    if is_run or a.swing_t>0:seen.get_or_add(i,{})[a._frame_col()]=true
    a.queue_redraw()
   await process_frame;await RenderingServer.frame_post_draw
   var shot=root.get_texture().get_image()
   shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
   shot.get_region(Rect2i(320,70,640,568)).save_png(folder+"%03d.png"%tick)
  for i in actors.size():
   if is_run:assert(seen[i].size()==8)
   elif compact:assert(seen[i].size()==6)
   elif mode=="slow" and int(i/4)%2==1:
    assert(seen[i].size()==pose.clip_for(actors[i].sheet,"slash",actors[i]._swing_row).columns.size())
  print("[motion] OK ",mode," ",seen[4].keys()," rear ",seen[6].keys())
 if cuts_only:
  root.get_node("Net").leave();game.queue_free()
  await process_frame;await RenderingServer.frame_post_draw;await process_frame
  quit()
  return
 # Полный круг. Повороты без сброса накопленной длины шага.
 var folder=OUT+"travel-frames/"
 DirAccess.make_dir_recursive_absolute(folder)
 for actor in actors:actor.hide()
 var route=[Vector2(1,-1),Vector2.RIGHT,Vector2(1,1),Vector2(-1,-1),Vector2.LEFT,Vector2(-1,1)]
 for tick in 174:
  var phase=int(tick/29)
  var dir=route[phase].normalized()
  for j in 2:
   var a=actors[4+j*8]
   if tick==0:
    a.position=center+Vector2(-108,-26+j*134)
    a._last_pos=a.position;a.gait=1;a.show()
   a.position+=dir*186.0/60.0
   a._process(1.0/60)
   assert(a._dir_index()==2 and sign(a.move_dir.x)==sign(dir.x))
   assert(a._frame_col() in range(10,18))
  await process_frame;await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image()
  shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
  shot.get_region(Rect2i(320,70,640,568)).save_png(folder+"%03d.png"%tick)
 print("[motion] OK 174 travel frames, all four diagonals and both sides")
 root.get_node("Net").leave();game.queue_free()
 await process_frame;await RenderingServer.frame_post_draw;await process_frame
 quit()
