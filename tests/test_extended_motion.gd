extends SceneTree
const Pose=preload("res://scripts/native_pose.gd")
const OUT="res://art/native-production/human-motion/"
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var layout=JSON.parse_string(FileAccess.get_file_as_string(OUT+"animation.json"))
 var View=load("res://scripts/player_view.gd")
 var items=root.get_node("Items")
 for sex in ["male","female"]:
  var image=Image.new()
  assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(OUT+sex+".png"))==OK)
  var sheet=Pose.bind_layout(ImageTexture.create_from_image(image),layout)
  assert(Pose.cell_size(sheet)==80 and Pose.authored(sheet))
  assert(Pose.body_rect(80)==Rect2(-40,-54,80,80))
  assert(Pose.portrait_region(sheet)==Rect2(32,25,16,16))
  var rear=Image.new()
  assert(rear.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/native-production/rear-slash-study/attack.png"))==OK)
  var view=View.new();root.add_child(view);view.set_process(false)
  view.sheet=sheet;view.equip={"weapon":items.make("sword",0,"test",false)}
  var combat_length=0.24
  for row in 3:
   view.swing([Vector2.DOWN,Vector2.UP,Vector2.RIGHT][row])
   assert(is_equal_approx(view.swing_len,combat_length),"Art changed gameplay swing duration")
   var clip=layout.attacks["slash:%d"%row];var elapsed=0.0
   var total=0.0
   for ms in clip.frame_ms:total+=float(ms)
   for f in clip.columns.size():
    view.swing_t=view.swing_len*(1.0-(elapsed+float(clip.frame_ms[f])*0.5)/total)
    assert(view._frame_col()==int(clip.columns[f]),"PlayerView skipped or misindexed extended key")
    view.move_dir=Vector2.LEFT;view._dir_index()
    assert(view._swing_row==row,"Movement changed attack direction")
    elapsed+=float(clip.frame_ms[f])
    if row==1:
     var actual=image.get_region(Rect2i(int(clip.columns[f])*80,80,80,80))
     var expected=rear.get_region(Rect2i(f*80,0 if sex=="male" else 80,80,80))
     assert(actual.get_data()==expected.get_data(),"Rear source pixels changed in master")
   assert(Pose.has_sweep(sheet,"slash",row))
  for style in ["chop","stab","bolt","shot"]:
   assert(not Pose.has_sweep(sheet,style,1))
   assert(Pose.attack_column(sheet,style,1,0.5)==({"chop":24,"stab":30,"bolt":30,"shot":30}[style]+Pose.attack(style,0.5)))
  view.queue_free()
 print("OK: extended master + actual PlayerView: both appearances, 12 rear keys, front/side clips, locked directions, source RGBA, pivots, no duplicate sweep, unchanged combat duration")
 await process_frame
 quit()
