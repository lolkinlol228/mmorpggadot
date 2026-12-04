extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"elf-walk-right/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func sole(image: Image)->Rect2i:
 var min_x=64;var max_x=-1
 for x in 64:
  if image.get_pixel(x,45).a>0:min_x=mini(min_x,x);max_x=maxi(max_x,x)
 return Rect2i(min_x,45,maxi(0,max_x-min_x+1),1)
func _initialize():
 var atlas=read_pixels(OUT+"walk.png")
 var largest_delta=0.0
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var exported=read_pixels(OUT+sex+"-roundtrip.png")
  var data=JSON.parse_string(FileAccess.get_file_as_string(OUT+sex+"-roundtrip.json"))
  assert(data.frames.size()==8)
  var unique={}
  var world_toes={"near_leg":[],"far_leg":[]}
  for f in 8:
   assert(data.frames[f].duration==100)
   var cell=atlas.get_region(Rect2i(f*64,sex_index*64,64,64));unique[hash(cell.get_data())]=true
   var head=read_pixels(OUT+"layers/"+sex+"-f%d-head.png"%f)
   for y in 64:
    for x in 64:
     var a=cell.get_pixel(x,y);var b=exported.get_pixel(f*64+x,y)
     assert(absf(a.a-b.a)<=1.0/255.0)
     if a.a>0:
      var delta=maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))
      largest_delta=maxf(largest_delta,delta);assert(delta<=1.0/255.0,"Editable source pixels differ")
     if head.get_pixel(x,y).a>0:assert(a==head.get_pixel(x,y),"Elf face changed across walk keys")
   for part in ["near_leg","far_leg"]:
    var image=read_pixels(OUT+"layers/"+sex+"-f%d-%s.png"%[f,part])
    var original=read_pixels(ROOT+"human-walk/layers/r%d-f%d-%s.png"%[sex_index*3+2,f,part])
    for y in [33,34,35]:
     var width=0
     for x in 64:width+=int(image.get_pixel(x,y).a>0)
     assert(width>=4 and width<=5,"Elf thigh too thin or wide")
    var heel_edit=(part=="far_leg" and f==0) or (part=="near_leg" and f==4)
    for y in range(39,46):
     for x in 64:
      if not (heel_edit and y>=44):assert(image.get_pixel(x,y)==original.get_pixel(x-8,y-8) if x>=8 and x<56 else image.get_pixel(x,y).a==0,"Accepted boot pose changed outside heel roll")
    var contact=sole(image)
    if heel_edit:assert(contact.size.x==2 and contact.end.x-1==34,"Push-off heel not raised around fixed toe")
    if part=="near_leg" and f<=4:world_toes[part].append(float(contact.end.x-1)+f*1.75)
    if part=="far_leg" and f>=4:world_toes[part].append(float(contact.end.x-1)+f*1.75)
   assert(sole(read_pixels(OUT+"layers/"+sex+"-f%d-near_leg.png"%f)).size.x>0 or sole(read_pixels(OUT+"layers/"+sex+"-f%d-far_leg.png"%f)).size.x>0,"Walk lost both ground contacts")
  world_toes.far_leg.append(float(sole(read_pixels(OUT+"layers/"+sex+"-f0-far_leg.png")).end.x-1)+14.0)
  assert(unique.size()==8)
  for points in world_toes.values():assert(points.max()-points.min()<=1.0,"Support toe slides at controlled 14px/cycle advance")
 print("OK: 16 elf side-walk cells, eight distinct keys, 4-5px thighs, planted support/fixed push-off toes, controlled toe drift <=1px, Aseprite 800ms; max RGB delta ",largest_delta)
 quit()
