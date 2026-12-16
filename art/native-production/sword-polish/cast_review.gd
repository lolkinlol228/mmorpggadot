extends "res://art/native-production/sword-polish/finish_preview.gd"
# Запускается с --live. Все движения задаются в координатах мира.
func live(game):
 var center=Vector2(650,1100)
 game.host.set_process(false);game.host.skills.set_process(false)
 for child in game.entities.get_children():child.hide()
 root.content_scale_size=Vector2i(640,360);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(1280,720)
 game.camera.enabled=false
 var camera=Camera2D.new();game.add_child(camera);camera.position=center;camera.make_current()
 var floor_mat=Polygon2D.new()
 floor_mat.polygon=PackedVector2Array([Vector2(-320,-180),Vector2(320,-180),Vector2(320,180),Vector2(-320,180)])
 floor_mat.position=center;floor_mat.z_index=200;floor_mat.color=Color("#354b41");game.add_child(floor_mat)
 var View=load("res://scripts/player_view.gd")
 var items=root.get_node("Items")
 var actors=[]
 var args=OS.get_cmdline_user_args()
 var mode="enemies" if args.has("--enemies") else ("tools" if args.has("--tools") else "heroes")
 if args.has("--shields"):mode="shields"
 var folder=OUT+mode+"-frames/"
 DirAccess.make_dir_recursive_absolute(folder)
 var cast=["dwarf","orc","undead","felin","goblin","human","elf"]
 var enemy=load("res://scripts/enemy_view.gd")
 var tools=["wood","ore","hide","fish","herb","craft"]
 var count=14 if mode in ["heroes","shields"] else 12
 var cols=7 if mode in ["heroes","shields"] else 6
 for i in count:
  var base=center+Vector2((i%cols-(cols-1)*0.5)*86,-37+int(i/cols)*88)
  var a
  if mode=="enemies":
   a=enemy.new()
   a.setup(enemy.Motion.KINDS[i],base,100,100)
  else:
   a=View.new()
   a.is_me=true
   a.look={"race":cast[i%7],"sex":"m" if i<cols else "f","skin":"light","hair_color":["brown","red","white","blond","black"][i%5]}
   a.equip={"body":items.make("jerkin" if i>=cols else "armor",0,"review",false)}
   if mode=="heroes":
    a.equip.weapon=items.make(["axe","hammer","wand","staff","dagger","bow","moon_bow"][i%7] if i<7 else ("moon_bow" if i%2 else "bow"),1,"review",false)
   if mode=="shields":
    a.equip.weapon=items.make("sword",0,"review",false)
    a.equip.offhand=items.make("shield",i%6,"review",false)
   a.position=base
   a.target=base
   a._last_pos=base
  a.z_index=201
  game.entities.add_child(a)
  a.set_process(false)
  a.overlay.hide()
  if mode=="tools":
   a.work(tools[i%6],30,base+Vector2(24,0),1 if i<6 else 4)
   a.work_side=1
  actors.append([a,base])
 for tick in 150:
  for i in count:
   var a=actors[i][0]
   var base=actors[i][1]
   if mode in ["heroes","shields"]:
    var dir=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP][int(tick/50)]
    a.facing=dir
    var t=tick%50
    a.position=base+Vector2.RIGHT*sin(t*TAU/50.0)*10
    if t==0:a._last_pos=a.position
    a.target=a.position
    a._process(1.0/60)
    if t in [5,26]:a.swing(dir,1)
   elif mode=="tools":
    a._process(1.0/60)
   else:
    a.t=tick/60.0
    a.gait_clock=clampf(tick-27,0,41)/maxf(1.0,float(a.data.get("speed",60)))
    a.idle_clock=3.4+tick/30.0
    a.moving=tick>26 and tick<69
    a.position=base-Vector2.RIGHT*clampf(tick-48,-21,20)
    a.windup_dur=0.5
    a.windup_t=(99-tick)/60.0 if tick>=69 and tick<99 else 0
    a.lunge_dir=Vector2.LEFT
    a.lunge_t=maxf(0.0,0.16-(tick-99)/60.0) if tick>=99 else 0
    a.phase=("open" if a.kind=="shell" else "ring") if tick>110 else ""
    a.phase_elapsed=maxf(0.0,(tick-110)/60.0)
   a.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image()
  shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
  shot.get_region(Rect2i(0,145,1280,410)).save_png(folder+"%03d.png"%tick)
 print("OK ",mode," ",count)
