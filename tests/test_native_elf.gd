extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
const Elf=preload("res://scripts/native_elf_baker.gd")
const Pose=preload("res://scripts/native_pose.gd")
func pixels(path: String)->Image:
 var out=Image.new();assert(out.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK);return out
# Сравниваем исходники во всех пикселях за исключением заменённого слоя ушей.
func check_ears(expected:Image,got:Image,row:int):
 var offset=Vector2i(8,7)
 var old=Elf.static_part("ears-light",row,0,true)
 var ear=Elf.ears("light",row)
 for y in range(14,23):
  for x in range(22,43):
   var p=offset+Vector2i(x,y)
   if ear.get_pixel(x,y).a>0:
    assert(got.get_pixelv(p)==ear.get_pixel(x,y))
   elif old.get_pixel(x,y).a==0 and not (row==1 and y in [19,20] and x in [26,27,37]) and not (row==0 and y>=19 and (x in range(25,28) or x in range(37,40))):
    continue
   expected.set_pixelv(p,got.get_pixelv(p))
func _initialize():preload("res://scripts/kin_baker.gd").enabled=false;call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var items=root.get_node("Items");var checked=0
 for sex in ["m","f"]:
  var look=Baker.sanitize_look({"race":"elf","sex":sex,"skin":"light","hair":"straight","hair_color":"brown","eyes":"green"})
  var naked_weapon={"body":items.make("armor",0,"test",false)}
  var sheet=Baker.bake(naked_weapon,look);assert(Pose.cell_size(sheet)==80)
  var original=pixels("res://art/native-production/elf-master/"+("male" if sex=="m" else "female")+".png")
  var image=sheet.get_image()
  for row in 3:
   for f in 42:
    var expected=Image.create(80,80,false,Image.FORMAT_RGBA8)
    expected.blit_rect(original,Rect2i(f*64,row*64,64,64),Vector2i(8,8))
    var got=image.get_region(Rect2i(f*80,row*80,80,80))
    if Pose.bob(f)==0 and Pose.bob_lag(f)==0:
     check_ears(expected,got,row)
     assert(expected.get_data()==got.get_data(),"Original elf pose/head geometry changed at %s:%d:%d"%[sex,row,f])
    else:                                       # пружинка: ноги как в исходнике, голова сдвинута ровно на шаг
     var u=expected.get_used_rect();var legs=Rect2i(u.position.x,u.end.y-9,u.size.x,9)
     assert(expected.get_region(legs).get_data()==got.get_region(legs).get_data(),"Elf legs moved with body bob at %s:%d:%d"%[sex,row,f])
     assert(got.get_used_rect().position.y==u.position.y+Pose.bob(f),"Elf head did not follow body bob at %s:%d:%d"%[sex,row,f])
    checked+=1
  var meta=sheet.get_meta("native_layout")
  for col in [24,25,26,27,28,29,36]:
   var grip=meta.grips["%s:2:%d"%[("male" if sex=="m" else "female"),col]]
   assert(image.get_pixel(col*80+int(grip[0]),160+int(grip[1])).to_html(false) in ["bf8e72","e4b192","f3c6a6","986d55","bd9071","d7aa85"],"Native profession grip missed the bare elf hand")
  var equip=naked_weapon.duplicate();equip.weapon=items.make("sword",0,"test",false)
  var view=load("res://scripts/player_view.gd").new();view.look=look;view.equip=equip
  root.add_child(view);view.set_process(false)
  assert(Pose.cell_size(view.sheet)==80)
  var armed=view.sheet.get_image()
  var source_run=pixels("res://art/native-production/elf-run/equipped-run.png")
  var source_slash=pixels("res://art/native-production/elf-slash/equipped.png")
  for row in 3:
   for f in 8:
    var expected=Image.create(80,80,false,Image.FORMAT_RGBA8)
    expected.blit_rect(source_run,Rect2i(f*64,(row+(0 if sex=="m" else 3))*64,64,64),Vector2i(8,8))
    var got=armed.get_region(Rect2i((f+10)*80,row*80,80,80))
    # Register the leg check from authored legs, not from the whole figure:
    # projected support can expose a bobbing weapon below the old figure bounds.
    var source_row=row+(0 if sex=="m" else 3)
    var near=pixels("res://art/native-production/elf-run/layers/r%d-f%d-near_leg.png"%[source_row,f]).get_used_rect()
    var far=pixels("res://art/native-production/elf-run/layers/r%d-f%d-far_leg.png"%[source_row,f]).get_used_rect()
    var bounds=near.merge(far);bounds.position+=Vector2i(8,8)
    var top=maxi(41,bounds.end.y-9)
    var legs=Rect2i(bounds.position.x,top,bounds.size.x,bounds.end.y-top)
    assert(expected.get_region(legs).get_data()==got.get_region(legs).get_data(),"Equipped elf run legs changed")   # корпус пружинит, ноги — как в исходнике
   for f in 6:
    var expected=Image.create(80,80,false,Image.FORMAT_RGBA8)
    expected.blit_rect(source_slash,Rect2i(f*64,(row+(0 if sex=="m" else 3))*64,64,64),Vector2i(8,8))
    var got=armed.get_region(Rect2i((f+18)*80,row*80,80,80))
    if row==1 and f in [0,5]:
     assert(got.get_data()==armed.get_region(Rect2i(0,80,80,80)).get_data(),"Rear sword must join the new guard")
    else:
     check_ears(expected,got,row)
     assert(expected.get_data()==got.get_data(),"Equipped elf sword source changed")
  var layout=view.sheet.get_meta("native_layout")
  var shades=["bf8e72","e4b192","f3c6a6","986d55","bd9071","d7aa85"]
  for row in 3:
   for col in range(2,24):
    var grip=layout.grips["%s:%d:%d"%[("male" if sex=="m" else "female"),row,col]]
    assert(armed.get_pixel(col*80+int(grip[0]),row*80+int(grip[1])).to_html(false) in shades,"Held weapon hid or missed the elf's fingers")
   assert(armed.get_region(Rect2i(0,row*80,80,80)).get_data()==armed.get_region(Rect2i(23*80,row*80,80,80)).get_data(),"Elf recovery did not match guard")
  for direction in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
   view.swing(direction);assert(is_equal_approx(view.swing_len,0.24))
   var locked=view._swing_row
   var clip=Pose.clip_for(view.sheet,"slash",locked)
   assert(clip.columns==[18,42,43,44,45,46,47,48,49,23] and clip.embedded_sweep)
   var elapsed=0.0
   for f in clip.columns.size():
    view.swing_t=view.swing_len*(1.0-(elapsed+float(clip.frame_ms[f])*0.5)/240.0)
    assert(view._frame_col()==clip.columns[f])
    elapsed+=float(clip.frame_ms[f])
    view.move_dir=-direction;view._dir_index();assert(view._swing_row==locked)
   assert(elapsed==240)
   view.swing_t=0;view.moving=false;view.t=0;assert(view._frame_col()==0)
  view.swing_t=0;view.moving=true
  for f in 8:
   view._native_phase=(f+0.1)/8.0;view.speed=120;assert(view._frame_col()==2+f)   # обычный шаг — ходьба
   view.speed=200;assert(view._frame_col()==10+f)                                    # с Shift — бег
  view.queue_free()
 for sex in ["m","f"]:
  for pair in [["axe","chop",24],["dagger","stab",30]]:
   var equip={"weapon":items.make(pair[0],0,"test",false),"body":items.make("armor",0,"test",false)}
   var sheet=Baker.bake(equip,{"race":"elf","sex":sex});var actual=sheet.get_image()
   var original=pixels("res://art/native-production/elf-"+pair[1]+"/equipped.png")
   for row in 3:
    assert(Pose.has_sweep(sheet,pair[1],row),"Procedural ground arc doubled native weapon motion")
    for f in 6:
     var expected=Image.create(80,80,false,Image.FORMAT_RGBA8)
     expected.blit_rect(original,Rect2i(f*64,(row+(0 if sex=="m" else 3))*64,64,64),Vector2i(8,8))
     var got=actual.get_region(Rect2i((int(pair[2])+f)*80,row*80,80,80))
     check_ears(expected,got,row)
     assert(expected.get_data()==got.get_data(),"Native elf melee source changed")
 var baseline=Baker.bake({}, {"race":"elf"}).get_image().get_data()
 for category in ["tones","hair","eyes","marks"]:
  var look_key={"tones":"skin","hair":"hair","eyes":"eyes","marks":"marks"}[category]
  for value in Baker.options("elf",category):
   for sex in ["m","f"]:
    assert(Pose.cell_size(Baker.bake({}, {"race":"elf","sex":sex,look_key:value}))==80)
 for color in Baker.meta.hair_colors:
  for sex in ["m","f"]:assert(Pose.cell_size(Baker.bake({}, {"race":"elf","sex":sex,"hair_color":color}))==80)
 for haircut in Baker.options("elf","hair"):
  for color in Baker.meta.hair_colors:
   for layer in ["hair","back"]:assert(ResourceLoader.exists("res://assets/custom/native_human/%s/%s-%s.png"%[layer,haircut,color]),"Missing shared elf hairstyle variant")
 for outfit in ["armor","jerkin","robe"]:
  for grade in 6:
   var gear={"body":items.make(outfit,grade,"test",false),"feet":items.make("boots",grade,"test",false)}
   assert(Baker.bake(gear,{"race":"elf","skin":"pale"}).get_image().get_data()!=baseline)
 for hat in ["helm","hood","dawn_crown"]:
  var bare=Baker.bake({}, {"race":"elf"}).get_image()
  var dressed=Baker.bake({"head":items.make(hat,2,"test",false)}, {"race":"elf"}).get_image()
  for row in 3:
   for f in 42:
    var rect=Rect2i(f*80,row*80+44,80,36)
    assert(bare.get_region(rect).get_data()==dressed.get_region(rect).get_data(),"Elf headwear froze the body")
 for pair in [["axe","chop",29,0.34],["dagger","stab",35,0.16],["shadow_fang","stab",35,0.16]]:
  var equip={"weapon":items.make(pair[0],2,"test",false)}
  var view=load("res://scripts/player_view.gd").new();view.look={"race":"elf"};view.equip=equip
  root.add_child(view);view.set_process(false)
  assert(view.sheet.get_meta("native_layout").race=="elf","Equipping melee changed elf appearance to legacy")
  var image=view.sheet.get_image()
  for row in 3:
   assert(image.get_region(Rect2i(0,row*80,80,80)).get_data()==image.get_region(Rect2i(int(pair[2])*80,row*80,80,80)).get_data(),"Elf melee recovery snapped to another stance")
  for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
   view.swing(direction);assert(view.style==pair[1] and is_equal_approx(view.swing_len,pair[3]))
  view.queue_free()
 print("OK: production elf baker; ",checked," original cells with revised ears, equipped run/sword/melee sources, all directions, walk/run/guard transitions, existing look IDs, pale skin, four outfits, rarity/boots/headgear; combat timing unchanged")
 await process_frame
 quit()
