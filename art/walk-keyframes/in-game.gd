extends SceneTree
const DIR="res://art/walk-keyframes/native/"
func _initialize(): call_deferred("run")
func run():
 if not OS.get_cmdline_user_args().has("--autotest"):
  quit(1)
  return
 root.get_node("Net").player_name="Native walk review"
 var game=load("res://scripts/game.gd").new()
 root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path: child.queue_free()
 game.host.players[1].admin_god=true
 var center=Vector2(1020,1005)
 game.host.talents.travel(1,center)
 await create_timer(0.6).timeout
 game.ui.root.hide()
 game.interact.hide()
 game.interact.set_process(false)
 for child in game.entities.get_children():
  if child.get("npc")==true or child in game.player_views.values(): child.hide()
 root.content_scale_size=Vector2i(640,360)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 root.size=Vector2i(1280,720)
 var sheet=ImageTexture.create_from_image(load_pixels(DIR+"walk.png"))
 var reference=ImageTexture.create_from_image(load_pixels("res://art/walk-keyframes/source/approved-base.png"))
 var moving=Sprite2D.new()
 var standing=Sprite2D.new()
 for sprite in [moving,standing]:
  sprite.centered=false
  sprite.offset=Vector2(-24,-38)
  sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
  game.entities.add_child(sprite)
 standing.position=center+Vector2(-40,0)
 var still=AtlasTexture.new()
 still.atlas=reference;still.region=Rect2(96,0,48,48)
 standing.texture=still
 DirAccess.make_dir_recursive_absolute(DIR+"town-frames")
 for f in 8:
  var tex=AtlasTexture.new()
  tex.atlas=sheet;tex.region=Rect2(f*48,0,48,48)
  moving.texture=tex
  moving.position=center+Vector2(30+f*1.75,0)
  await create_timer(0.1).timeout
  await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image()
  # Display capture only: reduce the integer 2x window to the game's logical 640x360.
  image.resize(640,360,Image.INTERPOLATE_NEAREST)
  image.save_png(DIR+"town-frames/%02d.png"%f)
  if f==4: image.save_png(DIR+"in-game.png")
 if OS.get_cmdline_user_args().has("--inventory-preview"):
  var items=root.get_node("Items")
  game.me.inv.append(items.make("sword",2,"",false))
  game.ui.root.show()
  game.ui.hud.hide()
  game.ui.toggle_inventory()
  await create_timer(0.2).timeout
  await RenderingServer.frame_post_draw
  var inventory_image=root.get_texture().get_image()
  inventory_image.resize(640,360,Image.INTERPOLATE_NEAREST)
  inventory_image.save_png(DIR+"sword-in-inventory.png")
 print("[art] Authored walk: eight phases captured at 640x360 in the actual town; source standing figure retained beside it")
 quit()

func load_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
