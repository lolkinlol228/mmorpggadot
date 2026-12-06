extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"rear-slash-study/"
func pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK,path)
 return image
func blank()->Image:return Image.create(80,80,false,Image.FORMAT_RGBA8)
func stamp(dst: Image,src: Image):
 for y in 80:
  for x in 80:
   var c=src.get_pixel(x,y)
   if c.a>0:dst.set_pixel(x,y,c)
func count(image: Image)->int:
 var total=0
 for y in image.get_height():
  for x in image.get_width():total+=int(image.get_pixel(x,y).a>0)
 return total
func _initialize():
 var data=JSON.parse_string(FileAccess.get_file_as_string(OUT+"poses.json"))
 var sword=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"sword-views.json"))
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var atlas=Image.create(960,160,false,Image.FORMAT_RGBA8)
 var plain=atlas.duplicate()
 var no_smear=atlas.duplicate()
 var steel=[]
 for key in ["s","S","A","M","H","I"]:steel.append(Color("#"+sword.palette[key]))
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var head=blank()
  head.blit_rect(pixels(ROOT+"human-master/layers/"+sex+"-head.png"),Rect2i(0,64,64,64),Vector2i(8,8))
  for f in 12:
   var pose: Dictionary=data.frames[f]
   var body=blank()
   for y in pose.rows.size():
    for x in str(pose.rows[y]).length():
     var key=str(pose.rows[y]).substr(x,1)
     if key!=".":body.set_pixel(int(pose.origin[0])+8+x,int(pose.origin[1])+8+y,Color("#"+data.palette[key]))
   var grip=Vector2i(int(pose.grip[0])+8,int(pose.grip[1])+8)
   assert(body.get_pixelv(grip).to_html(false) in ["bf8e72","e4b192","f3c6a6"],"Grip not in the whole-pose hand: "+str(f))
   var view: Dictionary=sword.views[pose.weapon]
   var native=pixels(ROOT+"human-slash/weapons/"+pose.weapon+".png")
   var weapon=blank()
   weapon.blit_rect(native,Rect2i(Vector2i.ZERO,native.get_size()),grip-Vector2i(view.grip[0],view.grip[1]))
   assert(count(weapon)==count(native),"Blade clipped: "+str(f))
   var fingers=blank()
   for y in 80:
    for x in 80:
     var c=body.get_pixel(x,y)
     if c.a>0 and c.to_html(false) in ["bf8e72","e4b192","f3c6a6"]:fingers.set_pixel(x,y,c)
     if weapon.get_pixel(x,y) in steel:
      if str(pose.get("blade_depth","front"))!="behind_head":assert(head.get_pixel(x,y).a==0,"Blade crosses head outside the loaded rear windup")
      if Vector2(x,y).distance_to(Vector2(grip))>4.5:
       assert(body.get_pixel(x,y).a==0,"Blade crosses whole-body silhouette in key %d at %d,%d"%[f,x,y])
   var trail=blank()
   # Pixel-drawn elliptical sword sweep: a tapered filled blade smear, not an orbiting aura.
   if f in [3,4]:
    var first=-135.0 if f==3 else -45.0
    var last=-45.0 if f==3 else 45.0
    for y in 80:
     for x in 80:
      var v=Vector2(x-grip.x,y-grip.y)/23.0
      var angle=rad_to_deg(v.angle());var r=v.length()
      if angle<first or angle>last:continue
      var progress=(angle-first)/(last-first)
      var width=(0.04+0.23*sin(progress*PI))*(1.0 if f==3 else 0.65)
      if r<=1.0 and r>=1.0-width:
       var edge=r>0.97
       trail.set_pixel(x,y,Color(0.93,0.95,0.88,0.96 if edge else (0.83 if f==3 else 0.48)))
   var frame=blank();frame.blend_rect(body,Rect2i(0,0,80,80),Vector2i.ZERO)
   frame.blend_rect(trail,Rect2i(0,0,80,80),Vector2i.ZERO)
   frame.blend_rect(weapon,Rect2i(0,0,80,80),Vector2i.ZERO)
   frame.blend_rect(fingers,Rect2i(0,0,80,80),Vector2i.ZERO);stamp(frame,head)
   atlas.blit_rect(frame,Rect2i(0,0,80,80),Vector2i(f*80,sex_index*80))
   var bare_fx=blank();bare_fx.blend_rect(body,Rect2i(0,0,80,80),Vector2i.ZERO)
   bare_fx.blend_rect(weapon,Rect2i(0,0,80,80),Vector2i.ZERO)
   bare_fx.blend_rect(fingers,Rect2i(0,0,80,80),Vector2i.ZERO);stamp(bare_fx,head)
   no_smear.blit_rect(bare_fx,Rect2i(0,0,80,80),Vector2i(f*80,sex_index*80))
   var clean=blank();clean.blend_rect(body,Rect2i(0,0,80,80),Vector2i.ZERO);stamp(clean,head)
   plain.blit_rect(clean,Rect2i(0,0,80,80),Vector2i(f*80,sex_index*80))
   var parts={"body":body,"head":head,"weapon":weapon,"fingers":fingers,"trail":trail}
   for part in parts:parts[part].save_png(OUT+"layers/"+sex+"-f%d-"%f+part+".png")
 atlas.save_png(OUT+"attack.png");no_smear.save_png(OUT+"attack-no-smear.png");plain.save_png(OUT+"bodies.png")
 var contact=Image.create(960,160,false,Image.FORMAT_RGBA8);contact.fill(Color("#30473b"))
 contact.blend_rect(atlas,Rect2i(0,0,960,160),Vector2i.ZERO)
 contact.resize(1920,320,Image.INTERPOLATE_NEAREST);contact.save_png(OUT+"contact.png")
 print("OK: 24 whole-body rear attack keys, twelve per appearance; exact fixed heads, skin grips, unclipped blades and controlled rear-windup occlusion and clear active blade paths")
 quit()
