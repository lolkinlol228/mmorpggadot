extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
const Pose=preload("res://scripts/native_pose.gd")
func pixels(path: String)->Image:
 var image=Image.new();assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK);return image
func _initialize():preload("res://scripts/kin_baker.gd").enabled=false;call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 const OUT="res://art/native-production/native-wand/dawn_scepter/"
 assert(pixels(OUT+"views.png").get_data()==pixels(OUT+"roundtrip.png").get_data())
 var items=root.get_node("Items")
 var spec=JSON.parse_string(FileAccess.get_file_as_string("res://art/native-production/dawn-scepter-views.json"))
 for key in spec.views:
  var v=spec.views[key];var tile=pixels(OUT+key+".png")
  assert(tile.get_pixel(int(v.grip[0]),int(v.grip[1])).to_html(false) in ["3b302e","614a3d","89684c","b38d61"])
  assert(tile.get_data()!=pixels("res://art/native-production/native-wand/"+key+".png").get_data(),"Basic wand substituted for relic")
 for grade in 6:
  var icon=items.icon(items.make("dawn_scepter",grade,"test",false))
  assert(icon.atlas.resource_path.ends_with("dawn_scepter_r%d.png"%grade))
  var actual=icon.atlas.get_image();var expected=pixels("res://assets/custom/redesign/items/dawn_scepter_r0.png")
  actual.convert(Image.FORMAT_RGBA8);expected.convert(Image.FORMAT_RGBA8)
  for y in 32:
   for x in 32:
    var a=actual.get_pixel(x,y);var e=expected.get_pixel(x,y)
    assert(a.a==e.a and (e.a==0 or a==e),"Visible relic icon palette changed")
 for race in ["human","elf"]:
  for sex in ["m","f"]:
   var look={"race":race,"sex":sex}
   var equip={"weapon":items.make("dawn_scepter",2,"test",false),"body":items.make("robe",1,"test",false)}
   var view=load("res://scripts/player_view.gd").new();view.look=look;view.equip=equip
   root.add_child(view);view.set_process(false);assert(Pose.cell_size(view.sheet)==80)
   var image=view.sheet.get_image()
   for row in 3:assert(image.get_region(Rect2i(0,row*80,80,80)).get_data()==image.get_region(Rect2i(35*80,row*80,80,80)).get_data())
   var fixed=equip.duplicate(true);fixed.weapon=items.make("dawn_scepter",5,"test",false)
   assert(image.get_data()==Baker.bake(fixed,look).get_image().get_data(),"Relic weapon palette tinted by rarity")
   var basic= equip.duplicate(true);basic.weapon=items.make("wand",2,"test",false)
   assert(image.get_data()!=Baker.bake(basic,look).get_image().get_data())
   for direction in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
    view.swing(direction);assert(view.style=="bolt" and is_equal_approx(view.swing_len,0.22))
    var elapsed=0.0;var times=Pose.timings("stab")
    for f in 6:
     view.swing_t=view.swing_len*(1.0-(elapsed+float(times[f])*0.5)/160.0)
     assert(view._frame_col()==30+f);elapsed+=float(times[f])
   view.queue_free()
 print("OK: existing dawn_scepter eight native views/Aseprite, distinct gold/amber relic identity and six icon paths; human/elf both appearances, four directions/six keys, 220ms and recovery")
 await process_frame;quit()
