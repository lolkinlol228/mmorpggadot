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
 var aims=[Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]
 var weapons=["sword","sword","sword","sword","axe","dagger","staff","wand","bow","sword","hammer","sword"]
 var races=["human","elf","human","elf","elf","human","elf","human","human","orc","dwarf","felin"]
 for i in 4:
  var a=View.new();a.is_me=true;a.z_index=201
  a.look={"race":races[i],"sex":"m","hair":"short","hair_color":"brown","skin":"light"}
  a.equip={"body":items.make("robe" if i in [6,7] else "armor",0,"review",false),"weapon":items.make(weapons[i],0,"review",false)}
  game.entities.add_child(a);a.set_process(false);a.overlay.hide()
  if i==0:
   a.sheet.get_meta("attack_stride").legs.get_image().save_png(OUT+"sample-stride.png")
  actors.append(a)
 for mode in ["normal","slow"]:
  var folder=OUT+"footing-"+mode+"-frames/"
  DirAccess.make_dir_recursive_absolute(folder)
  var dt=1.0/180 if mode=="slow" else 1.0/60
  for tick in (66 if mode=="slow" else 84):
   for i in actors.size():
    var a=actors[i]
    var dir=aims[i%2]
    a.facing=dir
    var time=tick*dt
    var base=center+Vector2(-240+(i%2)*160,-93+int(i/2)*95)
    var d=Vector2.LEFT if time<0.475 or time>=1.425 else Vector2.RIGHT
    if i%2==1:d=-d
    a.gait=int(i%4 in [1,3])
    var speed=186 if a.gait else 120
    var pos=base+Vector2.RIGHT*speed*(abs(time-0.475)-0.475 if time<1.425 else 1.9-time)
    if i%2==1:pos=2*base-pos
    if tick==0:
     a._last_pos=pos-d*speed*dt;a._support_phase=0;a._native_phase=0;a.swing_t=0
    a.position=pos;a.target=pos
    a._process(dt)
    if i<2 and tick in ([21,104] if mode=="slow" else [7,35,65,92]):
     a.swing(dir,1 if i<2 and tick in [7,21] else (2 if i<2 and tick in [35,104] else 3))
     if i<4 and tick==65:a.finish_swing("sword","ДДЗ")
    assert(a.position==pos)
    a.queue_redraw()
   await process_frame;await RenderingServer.frame_post_draw
   var shot=root.get_texture().get_image()
   shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
   shot.get_region(Rect2i(0,64,640,352)).save_png(folder+"%03d.png"%tick)
  print("[stride] OK ",mode)
