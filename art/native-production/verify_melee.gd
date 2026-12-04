extends SceneTree
const ROOT="res://art/native-production/"
var action="chop"
var OUT: String
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--action="):action=arg.trim_prefix("--action=")
 assert(action in ["chop","stab"])
 OUT=ROOT+"human-"+action+"/"
 var atlas=read_pixels(OUT+action+".png")
 var bodies=read_pixels(OUT+"bodies.png")
 var meta=JSON.parse_string(FileAccess.get_file_as_string(OUT+"animation.json"))
 assert(atlas.get_size()==Vector2i(384,384) and Vector2i(meta.pivot[0],meta.pivot[1])==Vector2i(32,46))
 assert(meta.frame_ms.reduce(func(a,b):return a+b,0)==meta.duration_ms)
 var styles=load("res://scripts/player_view.gd").STYLES
 assert(is_equal_approx(float(meta.duration_ms),float(styles[action][1])*1000.0),"Action duration differs from runtime visual style")
 var largest_roundtrip_delta=0.0
 for row in 6:
  var head=read_pixels(ROOT+"human-walk/layers/r%d-f0-head.png"%row)
  var unique={}
  var roundtrip=read_pixels(OUT+("male" if row<3 else "female")+"-roundtrip.png")
  var exported=JSON.parse_string(FileAccess.get_file_as_string(OUT+("male" if row<3 else "female")+"-roundtrip.json"))
  assert(exported.frames.size()==6,"Editable source lost frames")
  for f in 6:
   assert(exported.frames[f].duration==meta.frame_ms[f],"Editable source timing mismatch")
   var at=Vector2i(f*64,row*64)
   var body=bodies.get_region(Rect2i(at,Vector2i(64,64)))
   var frame=atlas.get_region(Rect2i(at,Vector2i(64,64)))
   unique[hash(body.get_data())]=true
   for y in 48:
    for x in 48:
     var c=head.get_pixel(x,y)
     if c.a>0:
      assert(frame.get_pixel(x+8,y+8)==c,"Original head changed or shifted")
   var near=read_pixels(OUT+"layers/r%d-f%d-near_leg.png"%[row,f])
   var far=read_pixels(OUT+"layers/r%d-f%d-far_leg.png"%[row,f])
   assert(near.get_used_rect().end.y==46 and far.get_used_rect().end.y==46,"Foot lost floor contact")
   for y in [36,37]:
    var width=0
    for x in 64:width+=int(near.get_pixel(x,y).a>0)
    assert(width>=4 and width<=6,"Thigh thickness changed")
   var pending=[];var count=0
   for y in 64:
    for x in 64:
     if body.get_pixel(x,y).a>=0.5:
      count+=1
      if pending.is_empty():pending.append(Vector2i(x,y))
   pending=[pending[0]]
   var seen={}
   while not pending.is_empty():
    var q: Vector2i=pending.pop_back()
    if seen.has(q):continue
    seen[q]=true
    for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
     var b=q+delta
     if Rect2i(0,0,64,64).has_point(b) and body.get_pixelv(b).a>=0.5 and not seen.has(b):pending.append(b)
   assert(count-seen.size()<=3,"Detached body fragment row %d phase %d: %d"%[row,f,count-seen.size()])
   var baked=roundtrip.get_region(Rect2i(f*192+(row%3)*64,0,64,64))
   for y in 64:
    for x in 64:
     var a=frame.get_pixel(x,y);var b=baked.get_pixel(x,y)
     assert(absf(a.a-b.a)<=1.0/255.0,"Editable source coverage differs")
     if a.a>0.5:
      var difference=maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))
      largest_roundtrip_delta=maxf(largest_roundtrip_delta,difference)
      assert(difference<=2.0/255.0,"Editable source visible pixels differ")
  assert(unique.size()==6,"Attack body is not six distinct drawings")
 print("OK: 36 melee poses; heads preserved; planted feet and connected body; six unique bodies per view; Aseprite action timing and visible round-trip pixels verified (max delta ",largest_roundtrip_delta,")")
 quit()
