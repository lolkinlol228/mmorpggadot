extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
const Native=preload("res://scripts/native_human_baker.gd")
const Pose=preload("res://scripts/native_pose.gd")
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var items=root.get_node("Items")
 var count=0
 for sex in ["m","f"]:
  for garment in ["","armor","jerkin","robe"]:
   var equip={"weapon":items.make("sword",0,"test",false)}
   if garment!="":equip.body=items.make(garment,2,"test",false)
   var look=Baker.sanitize_look({"sex":sex,"skin":"dark","hair":"braid","hair_color":"red","eyes":"blue","marks":"scar"})
   var sheet=Baker.bake(equip,look)
   assert(Pose.cell_size(sheet)==80 and Pose.authored(sheet))
   assert(Pose.clip_for(sheet,"slash",1).columns.size()==12)
   var without_ids=equip.duplicate(true);without_ids.weapon.uid="other"
   assert(Baker.bake(without_ids,look)==sheet,"Nonvisual item fields changed cache key")
   var View=load("res://scripts/player_view.gd")
   var actor=View.new();actor.look=look;actor.equip=equip;root.add_child(actor);actor.set_process(false)
   assert(actor.sheet==sheet,"Production PlayerView bypassed the native baker")
   for direction in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
    actor.swing(direction)
    assert(is_equal_approx(actor.swing_len,0.24))
    actor.swing_t=actor.swing_len*0.5
    assert(actor._frame_col()>=18)
   actor.swing(Vector2.UP);actor.swing_t=actor.swing_len*0.35
   actor.t=0;actor.move_dir=Vector2.RIGHT;actor.dash();actor._process(0.0)
   assert(actor.trail[-1][2]==1,"Dash trail used a movement row for an extended rear attack column")
   actor.swing_t=0;actor.dash_t=0;actor.t=0;assert(actor._frame_col()==0)
   actor.queue_free();count+=1
 for race in ["elf","dwarf","orc","undead","felin","goblin"]:
  var look=Baker.sanitize_look({"race":race})
  assert(not Native.supported({},look))
  assert(Pose.cell_size(Baker.bake({},look))==48,"Incomplete race silently substituted")
 for weapon in ["axe","dagger","bow","staff","hammer"]:
  var equip={"weapon":items.make(weapon,0,"test",false)}
  assert(not Native.supported(equip,Baker.sanitize_look({})))
  assert(Pose.cell_size(Baker.bake(equip,{}))==48)
 # A fitted headgear preview must never freeze a whole body over the action.
 var sword={"weapon":items.make("sword",0,"test",false)}
 var naked_head=Baker.bake(sword,{}).get_image()
 for hat in ["helm","hood","dawn_crown"]:
  var dressed=sword.duplicate();dressed.head=items.make(hat,0,"test",false)
  var img=Baker.bake(dressed,{}).get_image()
  for row in 3:
   for col in 48:
    var rect=Rect2i(col*80,row*80+44,80,36)
    assert(img.get_region(rect).get_data()==naked_head.get_region(rect).get_data(),"Headgear changed the lower action body")
 var sword_pixels=naked_head.get_data()
 for relic in ["acid_blade","abyss_blade"]:
  assert(Baker.bake({"weapon":items.make(relic,0,"test",false)},{}).get_image().get_data()!=sword_pixels,"Relic art alias lost")
 # Appearance and equipment must change the image, not merely the cache signature.
 var plain=Baker.bake({},{}).get_image().get_data()
 for pair in [["skin","mid"],["hair","bald"],["hair_color","blond"],["eyes","blue"],["beard","full"],["marks","freckles"]]:
  assert(Baker.bake({},{pair[0]:pair[1]}).get_image().get_data()!=plain,"Invisible look option: "+pair[0])
 for slot in ["body","feet","head","weapon"]:
  var base={"body":"jerkin","feet":"boots","head":"helm","weapon":"sword"}[slot]
  assert(Baker.bake({slot:items.make(base,2,"test",false)},{}).get_image().get_data()!=plain,"Invisible gear slot: "+slot)
 for category in ["tones","hair","eyes","marks","beards"]:
  var look_key={"tones":"skin","hair":"hair","eyes":"eyes","marks":"marks","beards":"beard"}[category]
  for value in Baker.options("human",category):
   for sex in ["m","f"]:
    var choice={"sex":sex,look_key:value}
    assert(Pose.cell_size(Baker.bake({},choice))==80)
 for slot in ["body","feet","head","weapon"]:
  var base={"body":"armor","feet":"boots","head":"helm","weapon":"sword"}[slot]
  var common=Baker.bake({slot:items.make(base,0,"test",false)},{}).get_image().get_data()
  for grade in range(1,6):
   assert(Baker.bake({slot:items.make(base,grade,"test",false)},{}).get_image().get_data()!=common,"Rarity lost in "+slot)
 print("OK: production CharBaker/PlayerView, ",count," outfits/sex cases, rear 12 keys, four attack directions, idle return, every human appearance category, gear slots, unchanged combat duration and explicit unsupported-race/weapon fallback")
 await process_frame
 quit()
