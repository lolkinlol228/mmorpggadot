extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"elf-run/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func grounded(image: Image)->bool:
 for x in 64:
  if image.get_pixel(x,45).a>0:return true
 return false
func toe(image: Image)->int:
 var last=-1
 for x in 64:
  if image.get_pixel(x,45).a>0:last=x
 return last
func _initialize():
 var free=read_pixels(OUT+"run.png");var armed=read_pixels(OUT+"equipped-run.png")
 var largest=0.0
 for row in 6:
  var sex="male" if row<3 else "female";var direction=["down","up","right"][row%3]
  var source=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"run-"+direction+".json"))
  var head=read_pixels(ROOT+"elf-walk/layers/r%d-f0-head.png"%row)
  var contacts={"near_leg":[],"far_leg":[]}
  for mode in 2:
   var atlas=free if mode==0 else armed
   var id=sex+("" if mode==0 else "-sword")
   var exported=read_pixels(OUT+id+"-roundtrip.png")
   var meta=JSON.parse_string(FileAccess.get_file_as_string(OUT+id+"-roundtrip.json"))
   assert(meta.frames.size()==8)
   var unique={}
   for f in 8:
    assert(meta.frames[f].duration==60)
    var cell=atlas.get_region(Rect2i(f*64,row*64,64,64));unique[hash(cell.get_data())]=true
    for y in 64:
     for x in 64:
      var a=cell.get_pixel(x,y);var b=exported.get_pixel(f*192+(row%3)*64+x,y)
      assert(absf(a.a-b.a)<=1.0/255.0)
      if a.a>0:
       var delta=maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))
       largest=maxf(largest,delta);assert(delta<=1.0/255.0)
      var face=head.get_pixel(x,y)
      if face.a>0:assert(a==face,"Elf face changed in run or weapon mode")
   assert(unique.size()==8,"Run lost unique phase drawings")
  for f in 8:
   var support=[]
   for part in ["near_leg","far_leg"]:
    var image=read_pixels(OUT+"layers/r%d-f%d-%s.png"%[row,f,part])
    var original=read_pixels(ROOT+"human-run/layers/r%d-f%d-%s.png"%[row,f,part])
    var data: Dictionary=source.phases[f][part]
    var boot_start=0
    for line in data.rows:
     if (str(line).contains("T") if part=="near_leg" else str(line).contains("d")):break
     boot_start+=1
    for y in range(int(data.origin[1])+8+boot_start,64):
     for x in 64:assert(image.get_pixel(x,y)==original.get_pixel(x,y),"Accepted run boot/sole coordinate changed")
    for y in [33,34,35]:
     var width=0
     for x in 64:width+=int(image.get_pixel(x,y).a>0)
     assert(width>=4 and width<=5,"Elf thigh too thin or wide")
    support.append(grounded(image))
    if row%3==2 and ((part=="near_leg" and f<=2) or (part=="far_leg" and f>=4 and f<=6)):contacts[part].append(float(toe(image))+f*7.5)
   if row%3==2 or f in [3,7]:
    assert((not support[0] and not support[1]) if f in [3,7] else (support[0] or support[1]),"Run contact/flight phases changed")
   else:
    # Frontal support is registered in ground depth, not a fixed screen row.
    for part in ["near_leg","far_leg"]:
     var leg=read_pixels(OUT+"layers/r%d-f%d-%s.png"%[row,f,part])
     assert(leg.get_used_rect().end.y>=40 and leg.get_used_rect().end.y<=46,"Frontal leg disappeared or grew")
     if part==("near_leg" if f<4 else "far_leg"):
      var target=[46,43,40] if row%3==0 else [40,43,46]
      assert(leg.get_used_rect().end.y==target[f%4],"Wrong stance depth")
  if row%3==2:
   for points in contacts.values():assert(points.max()-points.min()<=0.51,"Reference support toe slides at 60px/cycle (0.5px quantization)")
 print("OK: 96 elf run cells (free/sword), 4-5px thighs, two flight phases, unchanged run boots and fixed face, side toe holds at 60px/cycle (0.5px quantization), four Aseprite 480ms exports; max RGB delta ",largest)
 quit()
