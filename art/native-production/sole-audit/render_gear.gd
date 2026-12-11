extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var items=root.get_node("Items")
 for race in ["human","elf"]:
  for sex in ["m","f"]:
   var contact=Image.create(640,640,false,Image.FORMAT_RGBA8)
   contact.fill(Color("#30473b"))
   for outfit in 4:
    var gear={} if outfit==3 else {"body":items.make(["armor","jerkin","robe"][outfit],0,"review",false)}
    var sheet=Baker.bake(gear,{"race":race,"sex":sex}).get_image()
    for row in 2:
     for frame in 8:
      contact.blend_rect(sheet,Rect2i((frame+2)*80,row*80,80,80),Vector2i(frame*80,(outfit*2+row)*80))
   contact.save_png("res://art/native-production/sole-audit/"+race+"-"+sex+"-gear.png")
 print("[sole] Native baker gear review: human/elf, both appearances, four outfits, down/up, all 8 walk keys")
 quit()
