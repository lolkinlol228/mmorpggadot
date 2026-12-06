extends SceneTree
const Pose=preload("res://scripts/native_pose.gd")
const OUT="res://art/native-production/runtime-human/"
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
 var center=Vector2(800,1120);game.host.talents.travel(1,center)
 await create_timer(0.6).timeout
 game.ui.root.hide();game.interact.hide();game.interact.set_process(false)
 for child in game.entities.get_children():
  if child.get("npc")==true or child in game.player_views.values():child.hide()
 root.content_scale_size=Vector2i(640,360)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 root.size=Vector2i(1280,720)
 game.camera.enabled=false
 var camera=Camera2D.new();game.add_child(camera);camera.position=center;camera.make_current()
 var melee=OS.get_cmdline_user_args().has("--melee")
 var View=load("res://scripts/player_view.gd")
 var actors=[];var seen={}
 for mode in 2:
  for sex in 2:
   for row in 3:
    var actor=View.new();actor.is_me=true
    actor.position=center+Vector2(row*80-200,mode*100+sex*48-80)
    actor.look={"sex":"m" if sex==0 else "f","skin":["light","mid","dark"][row],"hair":["short","braid","tail"][row],"hair_color":["brown","red","blond"][row],"eyes":"green"}
    var items=root.get_node("Items")
    actor.equip={"weapon":items.make(("axe" if sex==0 else "dagger") if melee else ["sword","abyss_blade","acid_blade"][row],row,"review",false),"feet":items.make("boots",row,"review",false)}
    actor.equip.body=items.make(["armor","jerkin","robe"][row],row,"review",false)
    if sex==1:actor.equip.head=items.make(["helm","hood","dawn_crown"][row],row,"review",false)
    game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
    assert(Pose.cell_size(actor.sheet)==80,"Production baker did not install native human")
    actor.move_dir=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT][row]
    actor._view_row=row
    actors.append({"view":actor,"mode":mode,"row":row,"origin":actor.position,"sex":sex})
 var folder=OUT+("melee-frames/" if melee else "controller-frames/")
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
    var key="%d:%d:%d"%[entry.mode,entry.row,entry.sex]
    if not seen.has(key):seen[key]={}
    seen[key][actor._frame_col()]=true
   actor.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image();image.resize(640,360,Image.INTERPOLATE_NEAREST)
  image.save_png(folder+"%03d.png"%tick)
 for mode in 2:
  for sex in 2:
   assert(seen["%d:1:%d"%[mode,sex]].size()==(6 if melee else 12),"Controller did not display all rear keys")
 if melee:print("[art] Production melee playback: axe 340ms / dagger 160ms, all 6 rear keys per weapon and appearance, three directions, guard return; 156 rendered frames")
 else:print("[art] Production PlayerView field playback: male/female x front/rear/side, normal gameplay 240ms and slow 720ms; all 12 rear keys observed; guard -> cut -> guard; 156 rendered frames")
 print("[art] Production CharBaker used directly; customized skin/hair/eyes, armor/jerkin/robe, boots, helmets/hood/crown, sword/relic aliases; no sheet override")
 root.get_node("Net").leave();actors.clear();game.queue_free()
 await process_frame;await RenderingServer.frame_post_draw;await process_frame
 await create_timer(0.15).timeout
 quit()
