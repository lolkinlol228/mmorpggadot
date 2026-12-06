extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var items=root.get_node("Items")
 var output=Image.create(960,240,false,Image.FORMAT_RGBA8);output.fill(Color("233e33"))
 for family in 2:
  var gear={"weapon":items.make("axe" if family==0 else "dagger",0,"review",false)}
  var image=Baker.bake(gear,{}).get_image()
  for row in 3:
   for f in 6:output.blend_rect(image,Rect2i(((24 if family==0 else 30)+f)*80,row*80,80,80),Vector2i((family*6+f)*80,row*80))
 output.resize(1920,480,Image.INTERPOLATE_NEAREST)
 output.save_png("res://art/native-production/runtime-human/melee-keys.png")
 print("OK: production native axe/dagger action contact, all three views")
 quit()
