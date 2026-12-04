extends SceneTree
const OUT="res://art/native-production/human-face-options/"
func _initialize():call_deferred("run")
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 root.get_node("Net").player_name="Face option review"
 var game=load("res://scripts/game.gd").new();root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 game.host.players[1].admin_god=true
 var center=Vector2(1020,1005);game.host.talents.travel(1,center)
 await create_timer(0.6).timeout
 game.ui.root.hide();game.interact.hide();game.interact.set_process(false)
 for child in game.entities.get_children():
  if child.get("npc")==true or child in game.player_views.values():child.hide()
 root.content_scale_size=Vector2i(640,360);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(1280,720)
 game.camera.enabled=false
 var camera=Camera2D.new();game.add_child(camera);camera.position=center;camera.make_current()
 var sprites=[]
 for row in 6:
  var sprite=Sprite2D.new();sprite.centered=false;sprite.offset=Vector2(-32,-46)
  sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
  sprite.position=center+Vector2((row%3-1)*64,-16+(row/3)*60)
  game.entities.add_child(sprite);sprites.append(sprite)
 var cases=JSON.parse_string(FileAccess.get_file_as_string(OUT+"cases.json"))
 for data in cases:
  var atlases=[]
  for sex in ["male","female"]:atlases.append(ImageTexture.create_from_image(read_pixels(OUT+sex+"-"+data.id+".png")))
  var folder=OUT+"town-"+data.id+"/";DirAccess.make_dir_recursive_absolute(folder)
  for f in 42:
   for row in 6:
    var texture=AtlasTexture.new();texture.atlas=atlases[int(row/3)];texture.region=Rect2(f*64,(row%3)*64,64,64);sprites[row].texture=texture
   await RenderingServer.frame_post_draw
   if f in [0,3,11,20,26,32,38,41]:
    var image=root.get_texture().get_image();image.resize(640,360,Image.INTERPOLATE_NEAREST);image.save_png(folder+"%02d.png"%f)
  print("[art] Face option ",data.id,": 42 poses in six views rendered at 640x360; eight key screenshots saved")
 print("OK: all ",cases.size()," face option previews rendered in actual Godot town")
 quit()
