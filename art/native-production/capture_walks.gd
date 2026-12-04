extends SceneTree
const OUT="res://art/native-production/human-walk/"
func _initialize(): call_deferred("run")
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func run():
 if not OS.get_cmdline_user_args().has("--autotest"):
  quit(1)
  return
 root.get_node("Net").player_name="Walk direction review"
 var game=load("res://scripts/game.gd").new()
 root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 game.host.players[1].admin_god=true
 var center=Vector2(1020,1005)
 game.host.talents.travel(1,center)
 await create_timer(0.6).timeout
 game.ui.root.hide();game.interact.hide();game.interact.set_process(false)
 for child in game.entities.get_children():
  if child.get("npc")==true or child in game.player_views.values():child.hide()
 root.content_scale_size=Vector2i(640,360)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 root.size=Vector2i(1280,720)
 var armed=OS.get_cmdline_user_args().has("--sword-preview")
 var atlas=ImageTexture.create_from_image(read_pixels(OUT+("equipped-walks.png" if armed else "walks.png")))
 var frame_dir="town-sword-frames" if armed else "town-frames"
 var sprites=[]
 for row in 6:
  var sprite=Sprite2D.new()
  sprite.centered=false;sprite.offset=Vector2(-24,-38)
  sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
  sprite.position=center+Vector2((row%3-1)*52,-12+(row/3)*52)
  game.entities.add_child(sprite);sprites.append(sprite)
 DirAccess.make_dir_recursive_absolute(OUT+frame_dir)
 for f in 8:
  for row in 6:
   var texture=AtlasTexture.new();texture.atlas=atlas
   texture.region=Rect2(f*48,row*48,48,48)
   sprites[row].texture=texture
  await create_timer(0.1).timeout
  await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image()
  image.resize(640,360,Image.INTERPOLATE_NEAREST)
  image.save_png(OUT+frame_dir+"/%02d.png"%f)
  if f==2:image.save_png(OUT+("sword-in-game.png" if armed else "in-game.png"))
 print("[art] Six human walk views, eight phases each: captured in actual Godot town at 640x360")
 quit()
