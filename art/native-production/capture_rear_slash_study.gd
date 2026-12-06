extends SceneTree
const OUT="res://art/native-production/rear-slash-study/"
func pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 root.get_node("Net").player_name="Whole-pose study"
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
 var camera=Camera2D.new();game.add_child(camera);camera.position=center
 camera.position_smoothing_enabled=false;camera.make_current()
 var source=JSON.parse_string(FileAccess.get_file_as_string(OUT+"poses.json"))
 var duration=float(source.frame_ms.reduce(func(a,b):return a+b,0))/1000.0
 var clean=OS.get_cmdline_user_args().has("--no-smear")
 var frame_dir="town-no-smear-frames" if clean else "town-frames"
 var texture=ImageTexture.create_from_image(pixels(OUT+("attack-no-smear.png" if clean else "attack.png")))
 var sprites=[];var clocks=[];var seen=[{},{}]
 for mode in 2:
  for sex in 2:
   var actor=Node2D.new();actor.position=center+Vector2(mode*86-43,sex*60-15)
   game.entities.add_child(actor)
   var shadow=Polygon2D.new();shadow.color=Color(0,0,0,0.3)
   shadow.polygon=PackedVector2Array([Vector2(-7,0),Vector2(-5,-2),Vector2(5,-2),Vector2(7,0),Vector2(5,2),Vector2(-5,2)])
   shadow.position=Vector2(0.5,-2)
   actor.add_child(shadow)
   var frames=SpriteFrames.new();frames.add_animation("cut")
   frames.set_animation_loop("cut",false);frames.set_animation_speed("cut",50.0)
   for f in 12:
    var cell=AtlasTexture.new();cell.atlas=texture;cell.region=Rect2(f*80,sex*80,80,80)
    frames.add_frame("cut",cell,float(source.frame_ms[f])/20.0)
   var sprite=AnimatedSprite2D.new();sprite.sprite_frames=frames
   sprite.centered=false;sprite.offset=Vector2(-40,-54)
   sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
   sprite.speed_scale=1.0 if mode==0 else 1.0/3.0
   actor.add_child(sprite);sprite.play("cut")
   sprites.append(sprite);clocks.append(0.0)
 DirAccess.make_dir_recursive_absolute(OUT+frame_dir)
 var started=Time.get_ticks_msec();var previous=started
 while Time.get_ticks_msec()-started<4200:
  await process_frame
  var now=Time.get_ticks_msec();var delta=(now-previous)/1000.0;previous=now
  var new_frame=-1
  for i in sprites.size():
   var mode=int(i/2);clocks[i]+=delta
   var cycle=duration+0.8 if mode==0 else duration*3.0+0.8
   if clocks[i]>=cycle:
    clocks[i]=0.0;sprites[i].play("cut")
   if i%2==0:
    var f=sprites[i].frame
    if not seen[mode].has(f):
     seen[mode][f]=true
     if mode==1:new_frame=f
  if new_frame>=0:
   await RenderingServer.frame_post_draw
   var image=root.get_texture().get_image();image.resize(640,360,Image.INTERPOLATE_NEAREST)
   image.save_png(OUT+frame_dir+"/%02d.png"%new_frame)
 assert(seen[1].size()==12,"Slow playback did not display all twelve study keys")
 print("[art] Actual Godot AnimatedSprite2D study: 12 keys, 400ms normal / 1200ms slow, both appearances; observed keys ",seen[0].size(),"/",seen[1].size(),"; native body scale, stable lead support and rear heel roll")
 print("[art] Standalone rear-view study; not a replacement for the production character controller/baker")
 root.get_node("Net").leave();sprites.clear();texture=null
 game.queue_free();await process_frame
 await RenderingServer.frame_post_draw
 await process_frame
 await create_timer(0.15).timeout
 quit()
