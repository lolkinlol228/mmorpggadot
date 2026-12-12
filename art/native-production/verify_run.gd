extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-run/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var bare=read_pixels(OUT+"run.png")
 var equipped=read_pixels(OUT+"equipped-run.png")
 var meta=JSON.parse_string(FileAccess.get_file_as_string(OUT+"animation.json"))
 assert(bare.get_size()==Vector2i(512,384) and equipped.get_size()==bare.get_size())
 assert(int(meta.runtime_frame_start)==int(load("res://scripts/hero_pose.gd").RUN))
 var max_delta=0.0
 for row in 6:
  var source_head=read_pixels(ROOT+"human-walk/layers/r%d-f0-head.png"%row)
  var direction=["down","up","right"][row%3]
  var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"run-"+direction+".json"))
  var unique=[{},{}]
  var toe_world=[]
  var id="male" if row<3 else "female"
  var exports=[read_pixels(OUT+id+"-roundtrip.png"),read_pixels(OUT+id+"-sword-roundtrip.png")]
  var exported=JSON.parse_string(FileAccess.get_file_as_string(OUT+id+"-roundtrip.json"))
  var armed_exported=JSON.parse_string(FileAccess.get_file_as_string(OUT+id+"-sword-roundtrip.json"))
  assert(exported.frames.size()==8 and armed_exported.frames.size()==8)
  for f in 8:
   assert(exported.frames[f].duration==60 and armed_exported.frames[f].duration==60)
   var near=read_pixels(OUT+"layers/r%d-f%d-near_leg.png"%[row,f])
   var far=read_pixels(OUT+"layers/r%d-f%d-far_leg.png"%[row,f])
   var n=near.get_used_rect();var b=far.get_used_rect()
   assert(n.end.y<=46 and b.end.y<=46,"Foot crosses floor")
   var support=str(data.phases[f].support)
   if row%3==2:
    if support=="near":assert(n.end.y==46 and b.end.y<46,"Near support / far swing wrong")
    elif support=="far":assert(n.end.y<46 and b.end.y==46,"Far support / near swing wrong")
    else:assert(n.end.y<46 and b.end.y<46,"Run flight phase has planted foot")
   else:
    # Front/back support moves in projected ground depth, unlike the side view.
    # A fixed Y=45 sole was the source of the old treadmill pose sequence.
    assert(n.end.y>=40 and b.end.y>=40,"Frontal run lost the readable lower leg")
    if f in [3,7]:
     assert(n.end.y<46 and b.end.y<46,"Flight drawings changed")
    else:
     var target=[46,43,40] if row%3==0 else [40,43,46]
     assert((n.end.y if f<4 else b.end.y)==target[f%4],"Wrong stance depth")
   if row%3==2 and f in [0,1,2]:
    var tip=-1
    for x in 64:
     if near.get_pixel(x,45).a>0:tip=x
    toe_world.append(float(tip)+f*7.5)
   for y in [36,37]:
    var width=0
    for x in 64:width+=int(near.get_pixel(x,y).a>0)
    assert(width>=4 and width<=6,"Thigh mass changed")
   assert(n.position.x>=24 and n.end.x<=44,"Run stride exceeded authored compact bounds")
   for mode in 2:
    var atlas=bare if mode==0 else equipped
    var frame=atlas.get_region(Rect2i(f*64,row*64,64,64))
    unique[mode][hash(frame.get_data())]=true
    for y in 48:
     for x in 48:
      var c=source_head.get_pixel(x,y)
      if c.a>0:assert(frame.get_pixel(x+8,y+8)==c,"Original head changed")
    var body=frame
    if mode==1:
     body=Image.create(64,64,false,Image.FORMAT_RGBA8)
     for part in ["off_arm","far_leg","torso","near_leg","armed_main_arm"]:
      body.blend_rect(read_pixels(OUT+"layers/r%d-f%d-%s.png"%[row,f,part]),Rect2i(0,0,64,64),Vector2i.ZERO)
     var head=read_pixels(OUT+"layers/r%d-f%d-head.png"%[row,f])
     for hy in 64:
      for hx in 64:
       var c=head.get_pixel(hx,hy)
       if c.a>0:body.set_pixel(hx,hy,c)
    var count=0;var seed=Vector2i(-1,-1)
    for y in 64:
     for x in 64:
      if body.get_pixel(x,y).a>=0.5:
       count+=1
       if seed.x<0:seed=Vector2i(x,y)
    var pending=[seed];var seen={}
    while not pending.is_empty():
     var q: Vector2i=pending.pop_back()
     if seen.has(q):continue
     seen[q]=true
     for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
      var a=q+d
      if Rect2i(0,0,64,64).has_point(a) and body.get_pixelv(a).a>=0.5 and not seen.has(a):pending.append(a)
    assert(count-seen.size()<=3,"Detached body, row %d frame %d: %d"%[row,f,count-seen.size()])
    var exported_frame=exports[mode].get_region(Rect2i(f*192+(row%3)*64,0,64,64))
    for y in 64:
     for x in 64:
      var a=frame.get_pixel(x,y);var bcolor=exported_frame.get_pixel(x,y)
      assert(absf(a.a-bcolor.a)<=1.0/255.0,"Aseprite alpha differs")
      if a.a>0.5:
       var delta=maxf(absf(a.r-bcolor.r),maxf(absf(a.g-bcolor.g),absf(a.b-bcolor.b)))
       max_delta=maxf(max_delta,delta)
       assert(delta<=2.0/255.0,"Aseprite visible pixel differs")
  if row%3==2:assert(toe_world.max()-toe_world.min()<=0.51,"Side toe drifts beyond pixel quantization at the preserved 60px stride")
  assert(unique[0].size()==8 and unique[1].size()==8,"Repeated run drawings")
 print("OK: 48 run poses, free/armed variants; two flight phases; support, leg mass, heads and connected bodies; Aseprite round trip max delta ",max_delta)
 quit()
