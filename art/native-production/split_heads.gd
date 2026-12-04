extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-head-layers/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func blank()->Image:return Image.create(64,64,false,Image.FORMAT_RGBA8)
func stamp(destination: Image,source: Image):
 for y in 64:
  for x in 64:
   var c=source.get_pixel(x,y)
   if c.a>0:destination.set_pixel(x,y,c)
func contains(spans: Array,p: Vector2i)->bool:
 for span in spans:
  if p.y==int(span[0]) and p.x>=int(span[1]) and p.x<=int(span[2]):return true
 return false
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"head-layers.json"))
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var atlases={}
 for part in ["face","eyes","hair","scalp","reconstructed"]:atlases[part]=Image.create(192,128,false,Image.FORMAT_RGBA8)
 var contact=Image.create(72,120,false,Image.FORMAT_RGBA8);contact.fill(Color("#30473b"))
 var failures=[];var visible=0
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var master=read_pixels(ROOT+"human-master/layers/"+sex+"-head.png")
  for row in 3:
   var direction=["down","up","right"][row]
   var original=master.get_region(Rect2i(0,row*64,64,64))
   var scalp=blank();var face=blank();var eyes=blank();var hair=blank()
   var data=spec.scalp[sex][direction]
   for y in data.rows.size():
    for x in str(data.rows[y]).length():
     var k=str(data.rows[y]).substr(x,1)
     if k!=".":scalp.set_pixel(x+int(data.origin[0])+8,y+int(data.origin[1])+8,Color("#"+spec.palette[k]))
   face.blit_rect(scalp,Rect2i(0,0,64,64),Vector2i.ZERO)
   for y in 64:
    for x in 64:
     var p=Vector2i(x,y);var c=original.get_pixelv(p)
     if c.a==0:continue
     visible+=1
     if contains(spec.eye_spans[sex][direction],p):eyes.set_pixelv(p,c)
     elif contains(spec.hair_spans[sex][direction],p):hair.set_pixelv(p,c)
     else:face.set_pixelv(p,c)
   var bald=blank();stamp(bald,face);stamp(bald,eyes)
   var rebuilt=bald.duplicate();stamp(rebuilt,hair)
   for y in 64:
    for x in 64:
     var a=original.get_pixel(x,y);var b=rebuilt.get_pixel(x,y)
     if a.a!=b.a or (a.a>0 and a!=b):failures.append([sex,direction,x,y])
   var parts={"face":face,"eyes":eyes,"hair":hair,"scalp":scalp,"reconstructed":rebuilt}
   for part in parts:
    parts[part].save_png(OUT+"layers/"+sex+"-"+direction+"-"+part+".png")
    atlases[part].blit_rect(parts[part],Rect2i(0,0,64,64),Vector2i(row*64,sex_index*64))
   var review_row=sex_index*3+row
   for col in 4:
    var image=[original,bald,hair,eyes][col]
    contact.blend_rect(image,Rect2i(24,8,18,20),Vector2i(col*18,review_row*20))
 if not failures.is_empty():print("Unexpected changed pixels: ",failures)
 assert(failures.is_empty(),"Hidden scalp extends outside the accepted silhouette or overlaps reference details")
 for part in atlases:atlases[part].save_png(OUT+part+".png")
 contact.resize(576,960,Image.INTERPOLATE_NEAREST);contact.save_png(OUT+"contact.png")
 print("OK: six accepted heads separated; ",visible," reference pixels reconstruct exactly; native hidden scalp, independent eyes and hair")
 quit()
