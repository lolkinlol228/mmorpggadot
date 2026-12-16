extends "res://art/native-production/sword-polish/finish_preview.gd"

# Реальные обработчики попаданий. Часы ввода задаются отдельно для --fixed-fps.
func live(game):
 var host=game.host
 host.set_process(false);host.skills.set_process(false)
 var hero=host.players[1]
 var a=game.player_views[1]
 var items=root.get_node("Items")
 var combo=preload("res://scripts/sword_combo.gd")
 hero.gifts=[]
 hero.equip={"body":items.make("armor",0,"review",false),"weapon":items.make("sword",0,"review",false)}
 a.look={"race":"human","sex":"m","hair":"short","hair_color":"brown","skin":"light"}
 host._after_equip(1)
 var hud=game.ui.hud
 game.ui.root.show()
 hud.set_process(false)
 root.content_scale_size=Vector2i(640,360);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(1280,720)
 game.camera.enabled=false
 var center=hero.pos+Vector2(52,0)
 var camera=Camera2D.new();game.add_child(camera);camera.position=center;camera.make_current()
 var eid=host.host_enemies.spawn_at("golem",center)
 var e=host.enemies[eid]
 e.hp=1000;e.max_hp=1000
 a.pname="Рин";a._update_label()
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OUT+"sample-hud-new.png")
 game.ui.skillwin.toggle()
 game.ui.skillwin._show_combos()
 await process_frame;await process_frame;await RenderingServer.frame_post_draw
 var menu=root.get_texture().get_image()
 menu.resize(1280,720,Image.INTERPOLATE_NEAREST)
 menu.get_region(Rect2i(0,0,710,720)).save_png(OUT+"combo-guide.png")
 game.ui.skillwin.toggle()
 for child in hud.get_children():
  if child!=hud.cue:child.hide()
 a.set_process(false)
 var slow=OS.get_cmdline_user_args().has("--slow")
 var scale=3 if slow else 1
 var folder=OUT+("link-slow-frames/" if slow else "link-normal-frames/")
 DirAccess.make_dir_recursive_absolute(folder)
 var delta=1.0/(60*scale)
 Engine.time_scale=1.0/scale
 var keys=[12,38,83,122,151,178,211,240]
 var kinds="КДЗККККД"
 var last=-200
 for tick in (scale*(115 if slow else 282)):
  var t=tick/float(scale)
  # Обход цели, затем шаг назад в момент удара.
  var angle=PI+0.033*t
  var radius=52.0+8.0*sin(t*0.118)
  var pos=(center+Vector2(cos(angle)*radius,sin(angle)*radius*0.82))
  game.my_pos=pos;hero.pos=pos;a.position=pos;a.target=pos
  var dir=pos.direction_to(center)
  a.facing=dir
  a._process(delta)
  # Сравнения кода и момента попадания делаются по одним часам.
  var held=-1
  for i in keys.size():
   var ms={"К":82,"Д":310,"З":670}[kinds[i]]
   var before=roundi((keys[i]-t)*1000/60)
   if before>0 and before<ms:held=ms-before
   if tick==keys[i]*scale:
    var now=Time.get_ticks_msec()
    hero.atk_at=now-1000
    if hero.has("_sword_chain"):hero._sword_chain.at=now-roundi((t-last)*1000/60)
    combo.press(hero,now-ms)
    game.h_sword(false,-dir if i==7 else dir)
    print("[link] ",i," ",hud.chain," at ",pos)
    last=keys[i]
  hud.cue.update_cue(delta,held,1100-roundi((t-last)*1000/60))
  hud.cue.follow(a)
  await process_frame;await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image()
  shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
  shot.get_region(Rect2i(346,66,588,496)).save_png(folder+"%03d.png"%tick)
 print("[link] OK ",folder)
