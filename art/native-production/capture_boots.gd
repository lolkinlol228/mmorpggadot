extends SceneTree
var action="boots"
var rarity=0
var OUT: String
func _initialize(): call_deferred("run")
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func run():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--action="):action=arg.trim_prefix("--action=")
 assert(action=="boots")
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--rarity="):rarity=int(arg.trim_prefix("--rarity="))
 assert(rarity>=0 and rarity<=5)
 OUT="res://art/native-production/human-"+action+"/"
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
 var armed=true
 var atlases=[ImageTexture.create_from_image(read_pixels(OUT+"male-r%d.png"%rarity)),ImageTexture.create_from_image(read_pixels(OUT+"female-r%d.png"%rarity))]
 var frame_dir="town-frames-r%d"%rarity
 var sprites=[]
 for row in 6:
  var sprite=Sprite2D.new()
  sprite.centered=false;sprite.offset=Vector2(-32,-46)
  sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
  sprite.position=center+Vector2((row%3-1)*64,-16+(row/3)*60)
  game.entities.add_child(sprite);sprites.append(sprite)
 DirAccess.make_dir_recursive_absolute(OUT+frame_dir)
 for f in 42:
  for row in 6:
   var texture=AtlasTexture.new();texture.atlas=atlases[int(row/3)]
   texture.region=Rect2(f*64,(row%3)*64,64,64)
   sprites[row].texture=texture
  await create_timer(0.08).timeout
  await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image()
  image.resize(640,360,Image.INTERPOLATE_NEAREST)
  image.save_png(OUT+frame_dir+"/%02d.png"%f)
  if f==1:image.save_png(OUT+"r%d-in-game.png"%rarity)
 if OS.get_cmdline_user_args().has("--inventory-preview"):
  var items=root.get_node("Items")
  for r in 6:game.me.inv.append(items.make("boots",r,"",false))
  game.ui.root.show();game.ui.hud.hide();game.ui.toggle_inventory()
  await create_timer(0.2).timeout
  await RenderingServer.frame_post_draw
  var inventory=root.get_texture().get_image()
  inventory.resize(640,360,Image.INTERPOLATE_NEAREST)
  inventory.save_png(OUT+"inventory.png")
 print("[art] Six human views, all 42 footwear frames: captured in actual Godot town at 640x360")
 quit()
