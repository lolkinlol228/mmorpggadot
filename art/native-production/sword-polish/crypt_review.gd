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
 var folder=OUT+"crypt-frames/"
 DirAccess.make_dir_recursive_absolute(folder)
 var roles=load("res://scripts/crypt_roles.gd")
 for i in 3:
  var at=center+Vector2((i-1)*146+30,10)
  game.c_enemy_spawn([900+i,"undead",at,100,100,false,10,roles.ROSTER[i]])
  var a=game.enemy_views[900+i]
  a.z_index=201
  a.set_process(false)
  a.overlay.hide()
 for tick in 184:
  for i in 3:
   var a=game.enemy_views[900+i]
   var aim=Vector2.LEFT if tick<92 else Vector2.RIGHT
   var dur=roles.WINDUP[a.role]
   var t=tick%92
   if t==0:
    a.position=center+Vector2((i-1)*146,10)-aim*30
    a.target=a.position
    a.face=aim.x
   if t==15:a.windup(dur,a.position+aim*(65 if i>0 else 28),"projectile" if i>0 else "cut")
   a._process(1.0/60)
   if t==15+roundi(dur*60) and i>0:
    var id=1000+tick
    game.c_shot_fly(id,a.position,aim,230,103,roles.SHOTS[a.role],900+i)
    var pr=game.client_combat.flying[id]
    pr.z_index=202
    assert(pr.launch_offset.length()>8)
  await process_frame
  await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image()
  shot.get_region(Rect2i(182,257,916,194)).save_png(folder+"%03d.png"%tick)
 print("OK crypt review")
