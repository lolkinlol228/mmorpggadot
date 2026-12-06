extends SceneTree
const Pose=preload("res://scripts/native_pose.gd")
const OUT="res://art/native-production/human-motion/"
func pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 root.get_node("Net").player_name="Motion review"
 var game=load("res://scripts/game.gd").new();root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 game.host.players[1].admin_god=true
 var center=Vector2(1020,1005);game.host.talents.travel(1,center)
 await create_timer(0.6).timeout
 game.ui.root.hide();game.interact.hide();game.interact.set_process(false)
 for child in game.entities.get_children():
  if child.get("npc")==true or child in game.player_views.values():child.hide()
 root.content_scale_size=Vector2i(640,360)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 root.size=Vector2i(1280,720)
 game.camera.enabled=false
 var camera=Camera2D.new();game.add_child(camera);camera.position=center;camera.make_current()
 var stage=Polygon2D.new();stage.z_index=80
 stage.polygon=PackedVector2Array([center+Vector2(-320,-180),center+Vector2(320,-180),center+Vector2(320,180),center+Vector2(-320,180)])
 stage.color=Color("233e33");game.entities.add_child(stage)
 var View=load("res://scripts/player_view.gd")
 var layout=JSON.parse_string(FileAccess.get_file_as_string(OUT+"animation.json"))
 var actors=[];var seen={}
 for mode in 2:
  for sex in 2:
   var atlas=Pose.bind_layout(ImageTexture.create_from_image(pixels(OUT+["male","female"][sex]+".png")),layout)
   for row in 3:
    var actor=View.new();actor.is_me=true;actor.z_index=81
    actor.position=center+Vector2((row-1)*95,mode*140+sex*56-110)
    actor.equip={"weapon":root.get_node("Items").make("sword",0,"review",false)}
    game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
    actor.sheet=atlas;actor.move_dir=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT][row]
    actor._view_row=row
    actors.append({"view":actor,"mode":mode,"row":row,"origin":actor.position})
 var folder=OUT+"controller-frames/"
 DirAccess.make_dir_recursive_absolute(folder)
 # Deterministic capture calls the actual controller at 60Hz; GIF preserves that clock.
 for tick in 156:
  for entry in actors:
   var actor=entry.view
   if tick==18:
    actor.swing([Vector2.DOWN,Vector2.UP,Vector2.RIGHT][entry.row])
    if entry.mode==1:actor.swing_len*=3.0;actor.swing_t=actor.swing_len
   actor._process(1.0/60.0)
   if actor.swing_t>0:
    var key="%d:%d"%[entry.mode,entry.row]
    if not seen.has(key):seen[key]={}
    seen[key][actor._frame_col()]=true
   actor.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image();image.resize(640,360,Image.INTERPOLATE_NEAREST)
  image.save_png(folder+"%03d.png"%tick)
 for mode in 2:
  assert(seen["%d:1"%mode].size()==12,"Controller did not display all rear keys")
 print("[art] PlayerView town playback: male/female x front/rear/side, normal gameplay 240ms and slow 720ms; all 12 rear keys observed; guard -> cut -> guard; 156 rendered frames")
 print("[art] Extended source atlas assigned for review; production CharBaker customization integration remains pending")
 root.get_node("Net").leave();actors.clear();game.queue_free()
 await process_frame;await RenderingServer.frame_post_draw;await process_frame
 await create_timer(0.15).timeout
 quit()
