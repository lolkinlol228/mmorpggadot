extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"rear-slash-study/"
func pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK,path)
 return image
func _initialize():
 var atlas=pixels(OUT+"attack.png")
 var data=JSON.parse_string(FileAccess.get_file_as_string(OUT+"poses.json"))
 assert(data.frames.size()==12 and data.frame_ms.reduce(func(a,b):return a+b,0)==400)
 assert(data.frames[2].weapon=="up_left" and data.frames[3].weapon=="up_right" and data.frames[4].weapon=="down_right","Descending cut must pass through a raised windup into a low follow-through")
 for f in 12:
  assert(str(data.frames[f].blade_depth)==("behind_head" if f in [1,2] else "front"),"Rear occlusion must be limited to the loaded windup")
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var source=pixels(ROOT+"human-master/layers/"+sex+"-head.png")
  var exported=pixels(OUT+sex+"-roundtrip.png")
  var meta=JSON.parse_string(FileAccess.get_file_as_string(OUT+sex+"-roundtrip.json"))
  assert(meta.frames.size()==12)
  var ready=pixels(OUT+"layers/"+sex+"-f0-body.png")
  var support=Vector2i(int(data.support_contact[0])+8,int(data.support_contact[1])+8)
  assert(ready.get_pixelv(support).a>0)
  for f in 12:
   assert(meta.frames[f].duration==data.frame_ms[f])
   var frame=atlas.get_region(Rect2i(f*80,sex_index*80,80,80))
   for y in 80:
    for x in 80:
     var a=frame.get_pixel(x,y);var b=exported.get_pixel(f*80+x,y)
     assert(absf(a.a-b.a)<=1.0/255.0,"Aseprite coverage changed")
     if a.a>0:assert(maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))<=1.0/255.0,"Aseprite pixels changed")
   for y in 64:
    for x in 64:
     var c=source.get_pixel(x,64+y)
     if c.a>0:assert(frame.get_pixel(x+8,y+8)==c,"Approved head changed")
   var body=pixels(OUT+"layers/"+sex+"-f%d-body.png"%f)
   assert(body.get_pixelv(support)==ready.get_pixelv(support),"Lead support foot moved")
   var heel=str(data.frames[f].rear_heel)
   assert(body.get_used_rect().end.y==({"down":54,"rolling":53,"raised":52}[heel]),"Rear heel failed to roll/lift independently")
 print("OK: 24 study keys, exact approved heads, stable lead foot, rolling rear heel, 12-frame Aseprite timing and RGBA roundtrips; extra padding preserves native body scale")
 quit()
