extends SceneTree
const OUT="res://art/native-production/sword-polish/"
func _initialize():call_deferred("run")
func run():
 var baker=load("res://scripts/char_baker.gd")
 var elf=load("res://scripts/native_elf_baker.gd")
 var items=root.get_node("Items")
 var gear={"weapon":items.make("sword",0,"",false),"body":items.make("armor",0,"",false)}
 var file="old" if OS.get_cmdline_user_args().has("--old") else "new"
 var result=Image.create(3*30,5*24,false,Image.FORMAT_RGBA8)
 result.fill(Color("#354b41"))
 for j in 5:
  var look={"race":"elf","sex":"m" if j%2==0 else "f","hair":["straight","braid","short","straight","straight"][j],"skin":["light","pale","mid","light","light"][j]}
  var equip=gear.duplicate()
  if j>=3:equip.head=items.make("hood" if j==3 else "helm",0,"",false)
  var img=baker.bake(equip,look).get_image()
  for row in 3:result.blend_rect(img,Rect2i(25,row*80+12,30,24),Vector2i(row*30,j*24))
 result.resize(540,720,Image.INTERPOLATE_NEAREST)
 result.save_png(OUT+"ears-"+file+".png")
 var legacy=baker.bake(gear,{"race":"orc"}).get_image()
 result=Image.create(6*48,3*48,false,Image.FORMAT_RGBA8)
 result.fill(Color("#354b41"))
 result.blend_rect(legacy,Rect2i(18*48,0,6*48,144),Vector2i.ZERO)
 result.resize(864,432,Image.INTERPOLATE_NEAREST)
 result.save_png(OUT+"orc-"+file+".png")
 quit()
