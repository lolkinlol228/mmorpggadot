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
 var Enemy=load("res://scripts/enemy_view.gd")
 var actors=[]
 var folder=OUT+"mine-frames/"
 DirAccess.make_dir_recursive_absolute(folder)
 for i in 3:
  var a=Enemy.new()
  a.setup(["shell","warden","ringer"][i],center+Vector2((i-1)*92,16),80,100)
  a.z_index=201
  game.entities.add_child(a)
  a.set_process(false)
  a.heading=Vector2.LEFT
  a.face=-1
  actors.append(a)
 for tick in 216:
  for a in actors:
   if a.kind=="ringer":
    if tick==9:a.phase="ring"
    if tick==189:a.phase=""
   else:
    if tick==9:a.phase="windup"
    if tick==58:a.phase="open"
    if tick==148:a.phase=""
    if tick==162 and a.kind=="warden":a.phase="ring"
   a._process(1.0/60)
  await process_frame
  await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image()
  shot.get_region(Rect2i(350,242,580,270)).save_png(folder+"%03d.png"%tick)
 print("OK mine review")
