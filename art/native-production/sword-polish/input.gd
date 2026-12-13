extends SceneTree
const OUT="res://art/native-production/sword-polish/"
func _initialize():
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest") and OS.get_cmdline_user_args().has("--day"))
 root.get_node("Net").player_name="Motion review"
 var game=load("res://scripts/game.gd").new();root.add_child(game)
 for child in game.get_children():
  if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.queue_free()
 game.host.players[1].admin_god=true

 seed(21)
 var keys=[KEY_A,KEY_D,KEY_W,KEY_S]
 var items=root.get_node("Items")
 var world=root.get_node("World")
 game.set_process(false)
 game.host.set_process(false)
 game.host.skills.set_process(false)
 var hero=game.player_views[1]
 hero.set_process(false)
 var remote=load("res://scripts/player_view.gd").new()
 game.player_views[123456]=remote
 remote.position=game.my_pos;remote.target=remote.position
 game.entities.add_child(remote);remote.set_process(false)
 key(KEY_SHIFT,true)
 for race in ["human","elf"]:
  for v in [hero,remote]:
   v.look={"race":race}
   v.set_equip({"weapon":items.make("sword",0,"",false)})
  for x in [-1,1]:
   for y in [-1,0,1]:
    var horizontal=keys[0 if x<0 else 1]
    var vertical=keys[2 if y<0 else 3]
    key(horizontal,true)
    if y!=0:key(vertical,true)
    var dir=Vector2(x,y).normalized()
    var pos=world.spawn
    for i in 3000:
     pos=Vector2(randi_range(320,2000),randi_range(220,1400))
     var ok=true
     for j in 45:
      if world.blocked(pos+dir*j*3.1,8):ok=false;break
     if ok and world.region_at(pos)==world.region_at(pos+dir*140):break
    game.my_pos=pos
    game.stamina=100
    for v in [hero,remote]:
     v.position=pos;v._last_pos=pos;v.target=pos;v.speed=186
    var seen={}
    for f in 42:
     if f==22:
      for v in [hero,remote]:
       v.swing(Vector2(-x,0))
       v.finish_swing("sword","КДД")
     game.client_input._move_local(1.0/60.0)
     hero._process(1.0/60.0)
     if f%3==2:game.c_state([[123456,game.my_pos,game.my_facing,game.client_input.sprinting]],[])
     remote._process(1.0/60.0)
     for v in [hero,remote]:
      if v==remote and f<2:continue
      assert(v._dir_index()==2 and sign(v.move_dir.x)==x and sign(v.move_dir.y)==y,"Direction "+str(dir)+" got "+str(v.move_dir))
      if v.swing_t>0:
       assert(v._swing_row==2 and sign(v.swing_dir.x)==-x and v.finish_move==0)
       assert(v._gait_col() in range(10,18))
      else:assert(v._frame_col() in range(10,18),"Incorrect gait "+str(v.speed))
      seen.get_or_add(v,{})[v._gait_col()]=true
    assert(seen[hero].size()==8 and seen[remote].size()==8)
    key(KEY_SHIFT,false)
    game.client_input._move_local(1.0/60.0)
    hero._process(1.0/60.0)
    game.c_state([[123456,game.my_pos,game.my_facing,game.client_input.sprinting]],[])
    remote._process(1.0/60.0)
    assert(hero._frame_col() in range(2,10) and remote._frame_col() in range(2,10))
    key(KEY_SHIFT,true)
    key(horizontal,false)
    if y!=0:key(vertical,false)
    print("OK ",race," direction ",x,",",y," local + 20Hz remote")
 key(KEY_SHIFT,false)
 root.get_node("Net").leave()
 game.queue_free()
 await process_frame
 await process_frame
 quit()

func key(code,down):
 var ev=InputEventKey.new()
 ev.physical_keycode=code;ev.keycode=code;ev.pressed=down
 Input.parse_input_event(ev)
 Input.flush_buffered_events()
