extends SceneTree
const ROOT="res://art/native-production/human-walk/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var source=read_pixels("res://art/walk-keyframes/source/approved-base.png")
 var atlas=read_pixels(ROOT+"walks.png")
 var accepted_side=read_pixels("res://art/walk-keyframes/native/walk.png")
 assert(atlas.get_size()==Vector2i(384,288))
 assert(atlas.get_region(Rect2i(0,96,384,48)).get_data()==accepted_side.get_data(),"Male side walk changed")
 for row in 6:
  var direction=row%3
  var source_head=source.get_region(Rect2i(direction*48,row/3*48,48,15))
  var composite_head=atlas.get_region(Rect2i(0,row*48,48,15)).get_data()
  var signatures={}
  for f in 8:
   var head=read_pixels(ROOT+"layers/r%d-f%d-head.png"%[row,f])
   assert(head.get_region(Rect2i(0,0,48,15)).get_data()==source_head.get_data(),"Source face/hair moved or changed")
   var frame=atlas.get_region(Rect2i(f*48,row*48,48,48))
   assert(frame.get_region(Rect2i(0,0,48,15)).get_data()==composite_head,"Face occluded by moving arm")
   signatures[hash(frame.get_data())]=true
   var near=read_pixels(ROOT+"layers/r%d-f%d-near_leg.png"%[row,f])
   var far=read_pixels(ROOT+"layers/r%d-f%d-far_leg.png"%[row,f])
   var a=near.get_used_rect();var b=far.get_used_rect()
   assert(a.end.y<=38 and b.end.y<=38,"Foot below floor registration")
   if direction==2: assert(a.position.x>=20 and a.end.x<=34,"Side stride outside accepted bounds")
   else:
    assert(a.position.x>=18 and a.end.x<=25 and b.position.x>=25 and b.end.x<=32,"Frontal legs crossed or widened")
   for y in [28,29]:
    var width=0
    for x in 48: width+=int(near.get_pixel(x,y).a>=0.5)
    assert(width>=4 and width<=6,"Thigh thickness drift")
   var pending=[]
   var total=0
   for y in 48:
    for x in 48:
     if frame.get_pixel(x,y).a>=0.5:
      total+=1
      if pending.is_empty(): pending.append(Vector2i(x,y))
   # Only the first point seeds the flood-fill, not every pixel.
   pending=[pending[0]]
   var seen={}
   while not pending.is_empty():
    var at: Vector2i=pending.pop_back()
    if seen.has(at):continue
    seen[at]=true
    for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
     var q=at+delta
     if Rect2i(0,0,48,48).has_point(q) and frame.get_pixelv(q).a>=0.5 and not seen.has(q):pending.append(q)
   assert(total-seen.size()<=3,"Detached silhouette in row %d phase %d: %d pixels"%[row,f,total-seen.size()])
  assert(signatures.size()==8,"Repeated full-body drawings")
 print("OK: 48 walk poses; six original head views fixed; accepted male side walk identical; thickness, foot registration and connected silhouettes checked")
 quit()
