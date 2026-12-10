extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"elf-walk/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var atlas=read_pixels(OUT+"walk.png")
 var side=read_pixels(ROOT+"elf-walk-right/walk.png")
 var maximum=0.0
 for row in 6:
  var exported=read_pixels(OUT+("male" if row<3 else "female")+"-roundtrip.png")
  var meta=JSON.parse_string(FileAccess.get_file_as_string(OUT+("male" if row<3 else "female")+"-roundtrip.json"))
  assert(meta.frames.size()==8)
  var unique={};var fixed_head=read_pixels(OUT+"layers/r%d-f0-head.png"%row)
  for f in 8:
   assert(meta.frames[f].duration==100)
   var cell=atlas.get_region(Rect2i(f*64,row*64,64,64));unique[hash(cell.get_data())]=true
   if row%3==2:assert(cell.get_data()==side.get_region(Rect2i(f*64,int(row/3)*64,64,64)).get_data(),"Approved native side cycle changed")
   var near=read_pixels(OUT+"layers/r%d-f%d-near_leg.png"%[row,f]);var far=read_pixels(OUT+"layers/r%d-f%d-far_leg.png"%[row,f])
   var ground=0
   for image in [near,far]:
    for y in [33,34,35]:
     var width=0
     for x in 64:width+=int(image.get_pixel(x,y).a>0)
     assert(width>=4 and width<=5,"Thigh thickness lost")
    for x in 64:ground+=int(image.get_pixel(x,45).a>0)
   if row%3==2:
    assert(ground>0,"Side walk lost both ground contacts")
   else:
    # Front/back feet move in ground depth; their projected sole is not a fixed horizontal baseline.
    var sole=maxi(near.get_used_rect().end.y,far.get_used_rect().end.y)
    assert(sole>=44 and sole<=46,"Projected foot depth exceeds the preserved leg proportions")
   if row%3!=2:
    for binding in [["near_leg",near],["far_leg",far]]:
     var original=read_pixels(ROOT+"human-walk/layers/r%d-f%d-%s.png"%[row,f,binding[0]])
     for y in range(39,46):
      for x in range(8,56):assert(binding[1].get_pixel(x,y)==original.get_pixel(x-8,y-8),"View-specific boot registration changed")
   for y in 64:
    for x in 64:
     var a=cell.get_pixel(x,y);var b=exported.get_pixel(f*192+(row%3)*64+x,y)
     assert(absf(a.a-b.a)<=1.0/255.0)
     if a.a>0:
      var delta=maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))
      maximum=maxf(maximum,delta);assert(delta<=1.0/255.0)
     var head=fixed_head.get_pixel(x,y)
     if head.a>0:assert(a==head,"Face/head changed across phases")
  assert(unique.size()==8,"Walk lost unique phase drawings")
 print("OK: 48 elf walk cells, all views/eight distinct keys, 4-5px thighs, ground/boot registration, fixed faces, side cycle unchanged, Aseprite 800ms; max RGB delta ",maximum)
 quit()
