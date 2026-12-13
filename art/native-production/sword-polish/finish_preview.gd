extends SceneTree
const OUT="res://art/native-production/sword-polish/"
func _initialize():
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest") and OS.get_cmdline_user_args().has("--day"))
 root.get_node("Sfx").set_process(false) # Silent GIF capture.
 root.get_node("Net").player_name="Motion review"
 var game=load("res://scripts/game.gd").new();root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 game.host.players[1].admin_god=true
 var center=Vector2(650,1100);game.host.talents.travel(1,center)
 await create_timer(0.6).timeout
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 await process_frame
 game.ui.root.hide();game.interact.hide();game.interact.set_process(false)
 game.set_process_unhandled_input(false);game.set_process(false)
 if OS.get_cmdline_user_args().has("--live"):
  await live(game)
  root.get_node("Net").leave()
  game.queue_free()
  await process_frame;await process_frame
  quit()
  return
 for child in game.entities.get_children():
  if child.get("npc")==true or child in game.player_views.values():child.hide()
 root.content_scale_size=Vector2i(640,360);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(1280,720)
 game.camera.enabled=false
 var camera=Camera2D.new();game.add_child(camera);camera.position=center;camera.make_current()
 var View=load("res://scripts/player_view.gd");var items=root.get_node("Items")
 game.host.set_process(false);game.host.skills.set_process(false)
 var floor_mat=Polygon2D.new()
 floor_mat.polygon=PackedVector2Array([Vector2(-320,-180),Vector2(320,-180),Vector2(320,180),Vector2(-320,180)])
 floor_mat.position=center;floor_mat.z_index=200;floor_mat.color=Color("#354b41");game.add_child(floor_mat)
 var actors=[]
 var directions=[Vector2.RIGHT,Vector2.DOWN,Vector2.UP,Vector2.LEFT]
 var ids=["КДД","ККК","ДДЗ"]
 var Fx=preload("res://scripts/combo_fx.gd")
 for i in 12:
  var actor=View.new();actor.is_me=true;actor.z_index=201
  actor.position=center+Vector2(-216+(i%4)*144,-94+int(i/4)*112)-directions[i%4]*12
  actor.target=actor.position
  actor.look={"race":"human" if i%4<2 else "elf","sex":"m","hair":"short","hair_color":"brown","skin":"light"}
  actor.equip={"body":items.make("armor",0,"review",false),"weapon":items.make("sword",0,"review",false)}
  game.entities.add_child(actor);actor.set_process(false);actor.overlay.hide()
  actor.move_dir=directions[i%4];actor.facing=actor.move_dir
  actors.append(actor)
  game.player_views[100+i]=actor
 for mode in ["normal","slow","gallery"]:
  var folder=OUT+"finish-"+mode+"-frames/"
  DirAccess.make_dir_recursive_absolute(folder)
  var effects=[]
  var dt=1.0/180 if mode=="slow" else 1.0/60
  if mode=="gallery":
   root.content_scale_size=Vector2i(960,560)
   root.size=Vector2i(1920,1120)
   floor_mat.scale=Vector2(1.6,1.6)
   await process_frame
   for actor in actors:actor.hide()
   actors.clear()
   for j in Fx.FORMS.size():
    for i in Fx.CODES.size():
     var fx=Fx.play(game.entities,Fx.FORMS.keys()[j],Fx.CODES[i],center+Vector2(-440+i*80,-227+j*80),Vector2.RIGHT)
     fx.z_index=202;fx.set_process(false);effects.append(fx)
  for tick in {"normal":62,"slow":130,"gallery":42}[mode]:
   for i in actors.size():
    var a=actors[i]
    a._process(dt)
    if tick==8:
     var dir=directions[i%4]
     a.swing(dir)
     game.client_combat.c_finisher(100+i,"sword",ids[int(i/4)],a.position+dir*35)
     var fx=game.entities.get_child(-1)
     assert(fx.get_script()==Fx and a.finish_move==int(i/4))
     fx.z_index=202;fx.set_process(false);effects.append(fx)
    if tick>8+0.25/dt:assert(a._frame_col()<2 and a.finish_column()<0)
    a.queue_redraw()
   for fx in effects:
    if is_instance_valid(fx) and (tick>8 or mode=="gallery"):fx._process(dt)
   await process_frame;await RenderingServer.frame_post_draw
   var shot=root.get_texture().get_image()
   shot.resize(root.size.x,root.size.y,Image.INTERPOLATE_NEAREST)
   shot.save_png(folder+"%03d.png"%tick)
  print("[finish] ",mode," OK ",effects.size())
 root.get_node("Net").leave()
 game.queue_free()
 await process_frame;await process_frame
 quit()

# Полная серия через хост на неподвижной цели. Время нажатий задаёт запись,
# поскольку при --fixed-fps часы ОС и длительность кадра различаются.
func live(game):
 var host=game.host
 var actor=game.player_views[1]
 var hero=host.players[1]
 var items=root.get_node("Items")
 var combo=preload("res://scripts/sword_combo.gd")
 root.content_scale_size=Vector2i(640,360);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(1280,720)
 game.camera.enabled=false
 var camera=Camera2D.new();game.add_child(camera);camera.position=hero.pos;camera.make_current()
 actor.position=hero.pos;actor.target=hero.pos
 host.set_process(false);host.skills.set_process(false)
 hero.gifts=[]
 actor.look={"race":"human","sex":"m","hair":"short","hair_color":"brown","skin":"light"}
 hero.equip={"body":items.make("armor",0,"review",false),"weapon":items.make("sword",0,"review",false)}
 host._after_equip(1)
 actor.facing=Vector2.RIGHT;actor.move_dir=Vector2.RIGHT
 var enemy=host.host_enemies.spawn_at("slime",hero.pos+Vector2(34,0))
 host.enemies[enemy].hp=1000;host.enemies[enemy].max_hp=1000
 game.enemy_views[enemy].max_hp=1000;game.enemy_views[enemy].hp=1000
 var retreat=OS.get_cmdline_user_args().has("--retreat")
 var folder=OUT+("retreat-frames/" if retreat else "finish-live-frames/")
 if retreat:game.client_input.aim_override=Vector2.RIGHT*50
 DirAccess.make_dir_recursive_absolute(folder)
 var tick=0
 for code in ["КДД","ККК","ДДЗ"]:
  var elapsed=0
  var hit=0
  var next=10
  while elapsed<next+48:
   if elapsed==next and hit<3:
    var now=Time.get_ticks_msec()
    hero.atk_at=now-1000
    if hero.has("_sword_chain"):hero._sword_chain.at=now-500
    combo.press(hero,now-{"К":80,"Д":320,"З":705}[code[hit]])
    game.h_sword(false,Vector2.RIGHT)
    assert(game.ui.hud.chain==code.left(hit+1))
    hit+=1
    if hit<3:next+= {"К":24,"Д":30,"З":47}[code[hit]]
    else:assert(actor.finish_move==["КДД","ККК","ДДЗ"].find(code))
   if retreat and hit==3:
    # Отступить в момент третьего удара и вернуться между сериями.
    var age=elapsed-next
    if age in [0,18,23,41]:
     var ev=InputEventKey.new()
     ev.keycode=KEY_A if age<20 else KEY_D
     ev.physical_keycode=ev.keycode
     ev.pressed=age in [0,23]
     Input.parse_input_event(ev)
     Input.flush_buffered_events()
    game.client_input._move_local(1.0/60)
    host.host_players.sync_local()
   await process_frame;await RenderingServer.frame_post_draw
   var shot=root.get_texture().get_image()
   shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
   shot.get_region(Rect2i(450,200,450,264)).save_png(folder+"%03d.png"%tick)
   tick+=1;elapsed+=1
  print("[finish] live ",code," ",tick)
