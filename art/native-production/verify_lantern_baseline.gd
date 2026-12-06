extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var items=root.get_node("Items");var count=0
 for race in ["human","elf"]:
  var old=load("res://art/native-production/native-staff/baseline_"+race+".gd")
  for sex in ["m","f"]:
   for weapon in ["sword","axe","dagger","abyss_blade","acid_blade","shadow_fang","hammer","bell_hammer","mountain_hammer","wand","dawn_scepter","staff"]:
    var look=Baker.sanitize_look({"race":race,"sex":sex,"hair":"braid","skin":"mid","hair_color":"red","eyes":"green"})
    var equip={"weapon":items.make(weapon,2,"test",false),"body":items.make("robe",1,"test",false),"feet":items.make("boots",3,"test",false)}
    var before=old.bake(equip,look).get_image().get_data()
    var after=Baker.bake(equip,look).get_image().get_data()
    assert(before==after,"Existing character/weapon pixels changed: "+race+sex+weapon)
    count+=1
 print("OK: ",count," human/elf existing fitted appearance sheets remain byte-identical to 7abc5af")
 quit()
