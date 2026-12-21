extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
const Pose=preload("res://scripts/native_pose.gd")
func pixels(path: String)->Image:
 var image=Image.new();assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK);return image
func _initialize():preload("res://scripts/kin_baker.gd").enabled=false;call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 const OUT="res://art/native-production/native-wand/"
 assert(pixels(OUT+"views.png").get_data()==pixels(OUT+"roundtrip.png").get_data(),"Aseprite changed wand pixels")
 var spec=JSON.parse_string(FileAccess.get_file_as_string("res://art/native-production/wand-views.json"))
 for key in spec.views:
  var v=spec.views[key];assert(pixels(OUT+key+".png").get_pixel(int(v.grip[0]),int(v.grip[1])).to_html(false) in ["3b302e","614a3d","89684c","b38d61"])
 var items=root.get_node("Items")
 var normal=pixels("res://assets/custom/redesign/items/wand_r0.png")
 for grade in 6:
  var icon=items.icon(items.make("wand",grade,"test",false))
  assert(icon.atlas.resource_path.ends_with("wand_r%d.png"%grade))
  var actual=icon.atlas.get_image()
  for y in 32:
   for x in 32:
    if normal.get_pixel(x,y).to_html(false) in ["3b302e","614a3d","89684c","b38d61"]:assert(actual.get_pixel(x,y)==normal.get_pixel(x,y))
 for race in ["human","elf"]:
  for sex in ["m","f"]:
   var equip={"weapon":items.make("wand",2,"test",false),"body":items.make("robe",1,"test",false)}
   var view=load("res://scripts/player_view.gd").new();view.look={"race":race,"sex":sex};view.equip=equip
   root.add_child(view);view.set_process(false);assert(Pose.cell_size(view.sheet)==80)
   var image=view.sheet.get_image()
   for row in 3:assert(image.get_region(Rect2i(0,row*80,80,80)).get_data()==image.get_region(Rect2i(35*80,row*80,80,80)).get_data(),"Wand recovery/ready snap")
   for direction in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
    view.swing(direction);assert(view.style=="bolt" and is_equal_approx(view.swing_len,0.22))
    var locked=view._swing_row
    for f in 6:
     var times=Pose.timings("stab");var elapsed=0.0
     for i in f:elapsed+=float(times[i])
     view.swing_t=view.swing_len*(1.0-(elapsed+float(times[f])*0.5)/160.0)
     assert(view._frame_col()==30+f)
     view.move_dir=-direction;view._dir_index();assert(view._swing_row==locked)
   view.queue_free()
  assert(Pose.cell_size(Baker.bake({"weapon":items.make("dawn_scepter",2,"test",false)},{"race":race}))==80,"Named relic lost its own native support")
 print("OK: eight native wand views/Aseprite RGBA, six live rarity icons with preserved wood; human/elf both appearances, bolt six pointing phases/all directions, fixed 220ms, locked direction and exact ready return; named relic preserved")
 await process_frame;quit()
