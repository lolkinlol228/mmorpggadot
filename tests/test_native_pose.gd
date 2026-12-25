extends SceneTree
const Pose=preload("res://scripts/native_pose.gd")
func pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():preload("res://scripts/kin_baker.gd").enabled=false;call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var atlas=ImageTexture.create_from_image(pixels("res://art/native-production/elf-master/male.png"))
 var View=load("res://scripts/player_view.gd")
 var view=View.new();view.look={"race":"orc"};root.add_child(view);view.set_process(false)
 assert(Pose.cell_size(view.sheet)==80)
 var legacy=load("res://scripts/char_baker.gd").bake({"offhand":{"base":"test"}},view.look)
 assert(not Pose.authored(legacy));assert(Pose.cell_size(legacy)==48)
 assert(Pose.body_rect(48)==Rect2(-24,-38,48,48))
 assert(Pose.body_rect(64)==Rect2(-32,-46,64,64))
 assert(Pose.portrait_region(legacy)==Rect2(16,9,16,16))
 assert(Pose.portrait_region(atlas)==Rect2(24,17,16,16))
 for race in ["human","elf"]:
  for style in ["slash","chop","stab"]:
   var prefix="elf-" if race=="elf" else ""
   var source=JSON.parse_string(FileAccess.get_file_as_string("res://art/native-production/"+prefix+style+"-right.json"))
   for f in 6:assert(float(Pose.timings(style,race)[f])==float(source.frame_ms[f]),"Native controller and authored source timings diverged")
 view.sheet=atlas
 view.look={"race":"elf"}
 for style in ["slash","chop","stab"]:
  view.equip={"weapon":root.get_node("Items").make({"slash":"sword","chop":"axe","stab":"dagger"}[style],0,"test",false)}
  view.swing(Vector2(1,-1).normalized())
  assert(view.style==style)
  var start=int(view.STYLES[style][0]);var elapsed=0.0
  var duration=0.0
  for ms in Pose.timings(style,"elf"):duration+=float(ms)
  for f in 6:
   var middle=(elapsed+float(Pose.timings(style,"elf")[f])*0.5)/duration
   view.swing_t=view.swing_len*(1.0-middle)
   assert(view._frame_col()==start+f,"Native strike timing not used by PlayerView")
   var locked=view._swing_row
   view.move_dir=Vector2(-1,1).normalized();view._dir_index()
   assert(view._swing_row==locked,"Movement changed attack row")
   elapsed+=float(Pose.timings(style,"elf")[f])
 for direction in [Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1),Vector2(1,1)]:
  view.move_dir=direction.normalized();view._view_row=0
  assert(view._dir_index()==(1 if direction.y<0 else 0))
  view.swing(direction.normalized())
  var locked=view._swing_row
  for jitter in [-0.015,0.015,-0.01,0.01]:
   view.move_dir=(direction+Vector2(jitter,-jitter)).normalized()
   assert(view._dir_index()==(1 if direction.y<0 else 0),"Diagonal direction flickered")
   assert(view._swing_row==locked)
 view.swing_t=0;view.parry_t=0;view.hurt_t=0;view.use_t=0
 view.is_me=true;view.speed=120;view.position=Vector2.ZERO;view._last_pos=Vector2.ZERO
 view._native_phase=0
 view.position=Vector2(6,0);view._process(0.05)         # обычный шаг (120) — цикл ходьбы, а не бег
 assert(view._frame_col()==3,"Walk must advance from travelled distance")
 view.position=Vector2(12,0);view._process(0.05)
 assert(view._frame_col()==4)
 view.speed=200;view._native_phase=0;view._last_pos=Vector2(12,0)
 view.position=Vector2(22,0);view._process(0.05)        # бег (Shift, быстрее 150) — цикл бега
 assert(view._frame_col()==11,"Run must advance from travelled distance")
 view.position=Vector2(32,0);view._process(0.05)
 assert(view._frame_col()==12)
 view.hurt();assert(view._frame_col()==38);view.hurt_t=0.05;assert(view._frame_col()==39)
 view.hurt_t=0;view.use();assert(view._frame_col()==36);view.use_t=0.05;assert(view._frame_col()==37)
 view.use_t=0;view.parry();assert(view._frame_col()==40)
 view.parry_t=root.get_node("Rules").PARRY.window*0.1;assert(view._frame_col()==41)
 view.parry_t=0;view.sheet=legacy;view.swing_t=0;view.moving=false;view.t=0
 assert(view._frame_col()==0,"Legacy controller changed")
 view.queue_free()
 print("OK: actual PlayerView authored timing, distance cadence, diagonal attack lock, hurt/use/block, 48/64px pivots and portrait crops; legacy fallback")
 quit()
