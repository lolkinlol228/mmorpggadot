extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
const Pose=preload("res://scripts/native_pose.gd")
func pixels(path: String)->Image:
 var im=Image.new();assert(im.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK);return im
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var out="res://art/native-production/native-hammer/"
 assert(pixels(out+"views.png").get_data()==pixels(out+"roundtrip.png").get_data(),"Aseprite changed native hammer pixels")
 var spec=JSON.parse_string(FileAccess.get_file_as_string("res://art/native-production/hammer-views.json"))
 assert(spec.views.size()==8)
 for key in spec.views:
  var view=spec.views[key];var tile=pixels(out+key+".png")
  assert(tile.get_pixel(int(view.grip[0]),int(view.grip[1])).to_html(false) in ["3b302e","614a3d","89684c","b38d61"])
 var items=root.get_node("Items")
 for grade in 6:
  var icon=items.icon(items.make("hammer",grade,"test",false))
  assert(icon.atlas.resource_path.ends_with("hammer_r%d.png"%grade),"Native hammer rarity icon not installed")
 for race in ["human","elf"]:
  for sex in ["m","f"]:
   var equip={"weapon":items.make("hammer",2,"test",false),"body":items.make("jerkin",1,"test",false)}
   var view=load("res://scripts/player_view.gd").new();view.equip=equip;view.look={"race":race,"sex":sex}
   root.add_child(view);view.set_process(false)
   assert(Pose.cell_size(view.sheet)==80)
   var image=view.sheet.get_image()
   for row in 3:
    assert(Pose.has_sweep(view.sheet,"chop",row))
    assert(image.get_region(Rect2i(0,row*80,80,80)).get_data()==image.get_region(Rect2i(29*80,row*80,80,80)).get_data(),"Hammer recovery/idle mismatch")
   for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
    view.swing(direction);assert(view.style=="chop" and is_equal_approx(view.swing_len,0.34))
    for f in 6:
     var times=Pose.timings("chop");var elapsed=0.0
     for i in f:elapsed+=float(times[i])
     view.swing_t=view.swing_len*(1.0-(elapsed+float(times[f])*0.5)/340.0)
     assert(view._frame_col()==24+f)
   view.queue_free()
  for base in ["bell_hammer","mountain_hammer"]:
   assert(Pose.cell_size(Baker.bake({"weapon":items.make(base,2,"test",false)},{"race":race}))==48,"Unfinished relic was silently replaced by the basic hammer")
 print("OK: eight native hammer views/grips and Aseprite RGBA, six live rarity icons, human/elf both appearances, six attack phases/all directions, 340ms timing and exact recovery; unfinished relic variants preserved")
 await process_frame
 quit()
