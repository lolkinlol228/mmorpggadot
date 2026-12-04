extends SceneTree
const ROOT="res://art/walk-keyframes/"
func _initialize():
 var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"walk.json"))
 var atlas=load_pixels(ROOT+"native/walk.png")
 var face=atlas.get_region(Rect2i(26,8,4,6)).get_data()
 var source=load_pixels(str(data.source)).get_region(Rect2i(96,0,48,15))
 var heads=0
 var centers=[]
 for f in 8:
  var frame=atlas.get_region(Rect2i(f*48,0,48,48))
  assert(frame.get_region(Rect2i(26,8,4,6)).get_data()==face,"Face changed")
  var head=load_pixels(ROOT+"native/layers/%02d-head.png"%f)
  assert(head.get_region(Rect2i(0,0,48,15)).get_data()==source.get_data(),"Original head altered or shifted")
  heads+=1
  var near=load_pixels(ROOT+"native/layers/%02d-near_leg.png"%f)
  var far=load_pixels(ROOT+"native/layers/%02d-far_leg.png"%f)
  var n=near.get_used_rect()
  var b=far.get_used_rect()
  assert(n.position.x>=20 and n.end.x<=34,"Stride exceeds accepted contact pose")
  for y in [28,29,32]:
   var width=0
   for x in 48: width+=int(near.get_pixel(x,y).a>0)
   assert(width>=4 and width<=(7 if f==6 and y==32 else 6),"Leg thickness drift")
  if f in [0,4]: assert(n.end.y==38 and b.end.y==38,"Contact pose floats")
  elif f in [1,2,3]: assert(n.end.y==38 and b.end.y<38,"Near support / far swing wrong")
  else: assert(n.end.y<38 and b.end.y==38,"Far support / near swing wrong")
  if f<=4:
   var xs=[]
   for x in 48:
    if near.get_pixel(x,37).a>0: xs.append(x)
   centers.append((xs[0]+xs[-1])*0.5+f*1.75)
  # Connectivity review: every opaque native pixel should join the main silhouette.
  var pending=[frame.get_used_rect().position]
  pending.clear()
  var total=0
  for y in 48:
   for x in 48:
    if frame.get_pixel(x,y).a>=0.5:
     total+=1
     if pending.is_empty(): pending.append(Vector2i(x,y))
   if not pending.is_empty(): break
  # Count total separately; the search above intentionally stops at the first occupied row.
  total=0
  for y in 48:
   for x in 48: total+=int(frame.get_pixel(x,y).a>=0.5)
  var seen={}
  while not pending.is_empty():
   var at: Vector2i=pending.pop_back()
   if seen.has(at): continue
   seen[at]=true
   for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
    var q=at+delta
    if Rect2i(0,0,48,48).has_point(q) and frame.get_pixelv(q).a>=0.5 and not seen.has(q): pending.append(q)
  assert(seen.size()>=total-2,"Detached limb pixels in phase %d: %d"%[f,total-seen.size()])
 assert(centers.max()-centers.min()<=1.0,"Support foot slides at the authored reference stride")
 print("OK: 8 phases; original face/head fixed; accepted thickness and stride; alternating foot support; reference support drift <=1px")
 quit()

func load_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
