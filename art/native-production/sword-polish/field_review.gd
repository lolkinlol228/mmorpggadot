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
 var folder=OUT+"field-frames/"
 DirAccess.make_dir_recursive_absolute(folder)
 var combat=load("res://scripts/enemy_combat.gd")
 for i in 9:
  var a=Enemy.new()
  var at=center+Vector2((i%3-1)*205+38,(int(i/3)-1)*104-4)
  a.setup(["wolf","bear","boar","slime","wasp","bat","undead","spider","golem"][i],at,100,100,"necromancer")
  if i==5:at=center+Vector2(238,-30);a.position=at;a.target=at
  if i==8:at=center+Vector2(190,70);a.position=at;a.target=at
  a.z_index=201
  game.entities.add_child(a)
  a.set_process(false)
  a.overlay.hide()
  a.face=-1
  actors.append([a,at])
 for tick in 208:
  for pair in actors:
   var a=pair[0]
   var at=pair[1]
   var duration=0.90 if a.kind=="undead" else combat.WINDUP[a.kind]
   var mode=combat.Patterns.mode({"kind":a.kind,"role":a.role},90)
   var dist=75.0 if mode=="projectile" else (a.data.speed*combat.CHARGE_SPEED*combat.CHARGE_TIME if mode=="charge" else combat.LUNGE.get(a.kind,64))
   if a.kind=="slime":dist=combat.Patterns.HOP_RANGE
   if tick==20:a.windup(duration,at+Vector2.LEFT*dist,mode)
   var progress=clampf((tick-20-duration*60)/21,0,1)
   if tick>=20+roundi(duration*60) and mode in ["charge","melee"]:
    a.target=at+Vector2.LEFT*dist*(progress if mode=="charge" else 1)
   if a.kind=="slime" and tick>=20:a.target=at+Vector2.LEFT*dist*combat.Patterns.flight((tick-20)/(60.0*duration))
   if a.kind=="wasp" and tick>55:a.target=at+Vector2.RIGHT*minf(40,(tick-55)*140/60.0)
   if a.kind=="undead" and tick==74:
    game.enemy_views[900]=a
    game.c_shot_fly(990,at,Vector2.LEFT,230,135,"arcane",900)
    game.client_combat.flying[990].z_index=202
   if a.kind=="golem" and tick==102:a.windup(duration,at+Vector2.LEFT*48,"quake")
   a._process(1.0/60)
  await process_frame
  await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image()
  shot.save_png(folder+"%03d.png"%tick)
 print("OK field review")
