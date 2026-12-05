extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"elf-master/"
const CLIPS=[["idle",0,2],["walk",2,8],["run",10,8],["slash",18,6],["chop",24,6],["stab",30,6],["hurt",38,2],["use",36,2],["block",40,2]]
func pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 root.get_node("Net").player_name="Elf controller review"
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
 var look_case=""
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--look-case="):look_case=arg.trim_prefix("--look-case=")
 var frame_folder="controller-frames" if look_case=="" else "controller-"+look_case
 var View=load("res://scripts/player_view.gd")
 var actors=[];var sheets=[]
 for sex in ["male","female"]:
  var sheet=pixels(OUT+sex+".png")
  for clip in [["slash",18,6],["chop",24,6],["stab",30,6],["block",40,2]]:
   var equipped=pixels(ROOT+"elf-"+clip[0]+"/equipped.png")
   for row in 3:
    sheet.blit_rect(equipped,Rect2i(0,((0 if sex=="male" else 3)+row)*64,clip[2]*64,64),Vector2i(clip[1]*64,row*64))
  if look_case!="":sheet=pixels(ROOT+"elf-looks/sheets/"+sex+"-"+look_case+".png")
  sheets.append(ImageTexture.create_from_image(sheet))
 for row in 6:
  var actor=View.new();actor.is_me=true
  actor.look={"race":"elf","sex":"m" if row<3 else "f","skin":"light","hair":"straight","hair_color":"brown","eyes":"green"}
  actor.position=center+Vector2(row%3*64-64,-12+(row/3)*64)
  game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
  actor.sheet=sheets[0 if row<3 else 1]
  actor.move_dir=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT][row%3]
  actors.append(actor)
 DirAccess.make_dir_recursive_absolute(OUT+frame_folder)
 var total=0
 for clip in CLIPS:
  for row in 6:
   var actor=actors[row]
   actor.swing_t=0;actor.hurt_t=0;actor.use_t=0;actor.parry_t=0;actor.moving=false;actor.dash_t=0
   actor.move_dir=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT][row%3]
   if clip[0] in ["slash","chop","stab"]:
    actor.equip={"weapon":root.get_node("Items").make({"slash":"sword","chop":"axe","stab":"dagger"}[clip[0]],0,"review",false)}
    actor.swing(actor.move_dir)
   elif clip[0]=="hurt":actor.hurt()
   elif clip[0]=="use":actor.use()
   elif clip[0]=="block":actor.parry()
  var source=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"elf-"+clip[0]+"-right.json"))
  var timing=source.get("frame_ms",source.get("duration_ms",[]))
  var elapsed=0.0;var duration=0.0
  for ms in timing:duration+=float(ms)
  for f in clip[2]:
   var progress=(elapsed+float(timing[f])*0.5)/duration
   for actor in actors:
    if clip[0] in ["slash","chop","stab"]:actor.swing_t=actor.swing_len*(1.0-progress)
    elif clip[0]=="hurt":actor.hurt_t=0.22*(1.0-progress)
    elif clip[0]=="use":actor.use_t=0.35*(1.0-progress)
    elif clip[0]=="block":actor.parry_t=root.get_node("Rules").PARRY.window*(1.0-progress)
    elif clip[0] in ["walk","run"]:
     actor.moving=true;actor.speed=120.0 if clip[0]=="run" else 25.0;actor._native_phase=(f+0.5)/8.0
    else:actor.t=(f+0.5)*0.5
    assert(actor._frame_col()==clip[1]+f)
    actor.queue_redraw()
   await process_frame
   await RenderingServer.frame_post_draw
   var image=root.get_texture().get_image();image.resize(640,360,Image.INTERPOLATE_NEAREST)
   image.save_png(OUT+frame_folder+"/%s-%02d.png"%[clip[0],f])
   elapsed+=float(timing[f]);total+=1
 print("[art] PlayerView rendered ",total," authored keys x six elf views in actual Godot town; frame selection asserted")
 print("[art] QA injects reviewed sheets; production customization/equipment baker is still pending")
 root.get_node("Net").leave()
 actors.clear();sheets.clear()
 game.queue_free()
 await process_frame
 await create_timer(0.15).timeout
 quit()
