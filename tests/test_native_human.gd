extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
const Native=preload("res://scripts/native_human_baker.gd")
const Pose=preload("res://scripts/native_pose.gd")
func _initialize():preload("res://scripts/kin_baker.gd").enabled=false;call_deferred("run")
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
 for pair in [["axe","chop"],["dagger","stab"],["shadow_fang","stab"]]:
  var weapon=pair[0];var style=pair[1]
  var equip={"weapon":items.make(weapon,2,"test",false)}
  var view=load("res://scripts/player_view.gd").new();view.equip=equip
  root.add_child(view);view.set_process(false)
  assert(Pose.cell_size(view.sheet)==80,"Melee weapon reverted the native appearance")
  for direction in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
   view.swing(direction);assert(view.style==style)
   var expected=0.34 if style=="chop" else 0.16
   assert(is_equal_approx(view.swing_len,expected))
   view.swing_t=view.swing_len*0.5
   assert(view._frame_col()>=24 and view._frame_col()<36)
  var pixels=view.sheet.get_image()
  for row in 3:
   var last=29 if style=="chop" else 35
   assert(pixels.get_region(Rect2i(0,row*80,80,80)).get_data()==pixels.get_region(Rect2i(last*80,row*80,80,80)).get_data(),"Melee recovery snapped to another guard")
  view.queue_free()
 for race in ["dwarf","orc","undead","felin","goblin"]:
  var look=Baker.sanitize_look({"race":race})
  var fitted=Baker.bake({},look)
  assert(Native.supported({},look) and Pose.cell_size(fitted)==80)
  assert(fitted.get_meta("native_layout").race==race)
  var legacy=Baker.bake({"offhand":{"base":"test"}},look)
  assert(Pose.cell_size(legacy)==48)
 for race in Baker.RACE_NAMES:
  var hero={"race":race}
  var gear={"weapon":items.make("sword",0,"test",false)}
  var bare=Baker.bake(gear,hero)
  gear.offhand=items.make("shield",2,"test",false)
  var armored=Baker.bake(gear,hero)
  assert(Pose.cell_size(armored)==80 and armored.has_meta("sword_finish") and armored.has_meta("attack_stride"))
  var back=Rect2i(33,110,14,15)
  assert(armored.get_image().get_region(back).get_data()!=bare.get_image().get_region(back).get_data())
  gear.erase("offhand")
  assert(Baker.bake(gear,hero)==bare)
 for weapon in ["bow","moon_bow"]:
  var equip={"weapon":items.make(weapon,0,"test",false)}
  for race in Baker.RACE_NAMES:
   var fitted=Baker.bake(equip,{"race":race})
   assert(Pose.cell_size(fitted)==80)
   for row in 3:
    var shot=Pose.clip_for(fitted,"shot",row)
    assert(shot.columns==[30,31,32,33,34,35])
    assert(shot.frame_ms.reduce(func(a,b):return a+b)==220)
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
 print("OK: production CharBaker/PlayerView, ",count," outfits/sex cases, rear 12 keys, four attack directions, idle return, every human appearance category, gear slots, unchanged combat duration and native races, both bows and offhand fallback")
 await process_frame
 quit()
