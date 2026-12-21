extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
const Pose=preload("res://scripts/native_pose.gd")
const HAMMERS=["hammer","bell_hammer","mountain_hammer"]
func pixels(path: String)->Image:
 var im=Image.new();assert(im.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK);return im
func _initialize():preload("res://scripts/kin_baker.gd").enabled=false;call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var out="res://art/native-production/native-hammer/"
 var spec=JSON.parse_string(FileAccess.get_file_as_string("res://art/native-production/hammer-views.json"))
 assert(spec.views.size()==8)
 for base in HAMMERS:
  var folder=out+(base+"/" if base!="hammer" else "")
  assert(pixels(folder+"views.png").get_data()==pixels(folder+"roundtrip.png").get_data(),"Aseprite changed native hammer pixels")
  for key in spec.views:
   var view=spec.views[key];var tile=pixels(folder+key+".png")
   assert(tile.get_pixel(int(view.grip[0]),int(view.grip[1])).to_html(false) in ["3b302e","614a3d","89684c","b38d61"])
 var items=root.get_node("Items")
 var normal=items.icon(items.make("hammer",0,"test",false)).atlas.get_image()
 assert(normal.get_data()==load("res://assets/custom/redesign/items/hammer.png").get_image().get_data())
 for grade in 6:
  var icon=items.icon(items.make("hammer",grade,"test",false))
  assert(icon.atlas.resource_path.ends_with("hammer_r%d.png"%grade))
  var actual=icon.atlas.get_image()
  for y in 32:
   for x in 32:
    if normal.get_pixel(x,y).to_html(false) in ["3b302e","614a3d","89684c","b38d61"]:assert(actual.get_pixel(x,y)==normal.get_pixel(x,y),"Rarity incorrectly recolored wood")
 for race in ["human","elf"]:
  for sex in ["m","f"]:
   var identities=[]
   for base in HAMMERS:
    var equip={"weapon":items.make(base,2,"test",false),"body":items.make("jerkin",1,"test",false)}
    var view=load("res://scripts/player_view.gd").new();view.equip=equip;view.look={"race":race,"sex":sex}
    root.add_child(view);view.set_process(false);assert(Pose.cell_size(view.sheet)==80)
    var image=view.sheet.get_image();identities.append(image.get_data().hex_encode().sha256_text())
    for row in 3:
     assert(Pose.has_sweep(view.sheet,"chop",row))
     assert(image.get_region(Rect2i(0,row*80,80,80)).get_data()==image.get_region(Rect2i(29*80,row*80,80,80)).get_data())
    for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
     view.swing(direction);assert(view.style=="chop" and is_equal_approx(view.swing_len,0.34))
     for f in 6:
      var times=Pose.timings("chop");var elapsed=0.0
      for i in f:elapsed+=float(times[i])
      view.swing_t=view.swing_len*(1.0-(elapsed+float(times[f])*0.5)/340.0)
      assert(view._frame_col()==24+f)
    view.queue_free()
   assert(identities[0]!=identities[1] and identities[1]!=identities[2] and identities[0]!=identities[2],"Relic hammer identity lost")
 for base in HAMMERS:
  var icon=items.icon(items.make(base,2,"test",false));assert(icon!=null and icon.get_size()==Vector2(32,32))
 print("OK: 24 native hammer/relic views, Aseprite RGBA, wood-preserving rarity icons, distinct item identities, human/elf both appearances, all directions/phases, unchanged 340ms and exact recovery")
 await process_frame
 quit()
