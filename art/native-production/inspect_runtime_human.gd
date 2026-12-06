extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var items=root.get_node("Items")
 var output=Image.create(12*80,6*80,false,Image.FORMAT_RGBA8);output.fill(Color("233e33"))
 var keys=[0,18,20,21,42,47]
 for costume in 4:
  var gear=["","armor","jerkin","robe"][costume]
  for sex in 2:
   var equip={"weapon":items.make("sword",0,"review",false)}
   if gear!="":equip.body=items.make(gear,0,"review",false)
   var look={"sex":"m" if sex==0 else "f","hair":"short","skin":"light","hair_color":"brown"}
   var image=Baker.bake(equip,look).get_image()
   for i in keys.size():
    var row=1
    output.blend_rect(image,Rect2i(keys[i]*80,row*80,80,80),Vector2i((sex*6+i)*80,costume*80))
 for row in 2:
  var image=Baker.bake({"weapon":items.make("sword",0,"review",false)},{}).get_image()
  for i in 6:output.blend_rect(image,Rect2i((18+i)*80,(0 if row==0 else 2)*80,80,80),Vector2i(i*80,(4+row)*80))
 output.resize(1920,960,Image.INTERPOLATE_NEAREST)
 output.save_png("res://art/native-production/runtime-human/costume-keys.png")
 print("OK: production costume/face integration contact")
 quit()
