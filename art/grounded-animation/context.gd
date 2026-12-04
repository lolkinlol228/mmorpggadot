extends SceneTree
const OUT="res://art/grounded-animation/native/"
func _initialize(): call_deferred("run")
func run():
 if not OS.get_cmdline_user_args().has("--autotest"):
  quit(1)
  return
 root.get_node("Net").player_name="Art preview"
 var game=load("res://scripts/game.gd").new()
 root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path: child.queue_free()
 game.host.players[1].admin_god=true
 var center=Vector2(1020,1005)
 game.host.talents.travel(1,center)
 await create_timer(0.5).timeout
 game.ui.root.hide()
 game.interact.hide()
 game.interact.set_process(false)
 for child in game.entities.get_children():
  if child.get("npc")==true or child in game.player_views.values(): child.hide()
 var body=ImageTexture.create_from_image(Image.load_from_file(OUT+"heroes.png"))
 var sword=ImageTexture.create_from_image(Image.load_from_file(OUT+"sword-poses.png"))
 var sprites=[]
 for sex in 2:
  for layer in 2:
   var sprite=Sprite2D.new()
   sprite.position=center+Vector2(-30+sex*60,0)
   sprite.centered=false
   sprite.offset=Vector2(-24,-38)
   sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
   game.entities.add_child(sprite)
   sprites.append(sprite)
 for direction in 3:
  for f in 8:
   for i in 4:
    var tex=AtlasTexture.new()
    tex.atlas=body if i%2==0 else sword
    tex.region=Rect2((f+2)*48,(i/2*3+direction)*48,48,48)
    sprites[i].texture=tex
   await RenderingServer.frame_post_draw
   if f==0:
    var image=root.get_texture().get_image()
    image.get_region(Rect2i(image.get_size()/2-Vector2i(320,180),Vector2i(640,360))).save_png(OUT+"town-%d.png"%direction)
   await create_timer(0.1).timeout
 print("[art] Both animated characters captured in town, three directions")
 quit()
