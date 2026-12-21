extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
const Pose=preload("res://scripts/native_pose.gd")
func pixels(path: String)->Image:
 var im=Image.new();assert(im.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK);return im
func _initialize():preload("res://scripts/kin_baker.gd").enabled=false;call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var items=root.get_node("Items");var checked=0
 for race in ["human","elf"]:
  for sex in ["m","f"]:
   var sheet=Baker.bake({"body":items.make("armor",0,"test",false)},{"race":race,"sex":sex})
   var actual=sheet.get_image();var source=pixels("res://art/native-production/"+race+"-master/"+("male" if sex=="m" else "female")+".png")
   var hip=42 if race=="human" else 41
   for row in 3:
    for col in range(2,18):
     var expected=Image.create(80,80,false,Image.FORMAT_RGBA8)
     expected.blit_rect(source,Rect2i(col*64,row*64,64,64),Vector2i(8,8))
     var got=actual.get_region(Rect2i(col*80,row*80,80,80))
     for y in range(hip,80):
      for x in 80:
       var a=got.get_pixel(x,y);var b=expected.get_pixel(x,y)
       assert(absf(a.a-b.a)<=4.01/255.0 and maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))<=2.01/255.0,"Authored lower-leg geometry changed: "+race+str(row)+str(col))
     checked+=1
   var armed=Baker.bake({"weapon":items.make("sword",0,"test",false)},{"race":race,"sex":sex})
   var grip_data=armed.get_meta("native_layout").grips
   for col in [40,41]:
    var parry=armed.get_image().get_region(Rect2i(col*80,160,80,80))
    var grip=grip_data["%s:2:%d"%["male" if sex=="m" else "female",col]]
    var color=parry.get_pixel(int(grip[0]),int(grip[1]))
    assert(color.a>0.99 and color.r>color.b,"Parry covered the gripping hand")
    for y in range(14,31 if col==40 else 30): # first dark guard row is 31 / 30
     var exposed=false
     for x in range(49,62):
      var c=parry.get_pixel(x,y)
      if c.a>0.99 and c.r>0.65 and c.g>0.65 and c.b>0.65:exposed=true
     assert(exposed,"Side guard disappeared behind the head")
   var contacts=[]
   for f in 3:
    var leg=pixels("res://art/native-production/"+race+"-run/layers/r%d-f%d-near_leg.png"%[(0 if sex=="m" else 3)+2,f])
    var toe=-1
    for x in 64:
     if leg.get_pixel(x,45).a>0:toe=x
    assert(toe>=0,"Run support lost ground registration")
    contacts.append(float(toe)+float(f)*7.5)
   assert(contacts.max()-contacts.min()<=0.51,"Support key points drift at the unchanged 60px cycle")
   var view=load("res://scripts/player_view.gd").new();view.is_me=true;view.look={"race":race,"sex":sex};view.equip={"body":items.make("armor",0,"test",false)}
   root.add_child(view);view.set_process(false);view.position=Vector2.ZERO;view._last_pos=Vector2.ZERO;view.speed=120;view._native_phase=0
   view.position.x=36;view._process(0.3);assert(is_zero_approx(view._native_phase) and view._frame_col()==2,"Normal walk/36px stride changed")
   view.position.x=54;view._process(0.15);assert(is_equal_approx(view._native_phase,0.5) and view._frame_col()==6)
   view.speed=180;view.position.x=114;view._process(1.0/3.0);assert(is_equal_approx(view._native_phase,0.5) and view._frame_col()==14,"Run/60px stride changed")
   view.queue_free()
 print("OK: ",checked," authored lower-leg cells preserved under body bob, both races/appearances; sword guard clear of face; side run support keys within 0.5px at 60px stride; production controller keeps 36px walk/60px run and normal walk selection")
 await process_frame;quit()
