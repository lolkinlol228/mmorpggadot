extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-head-layers/"
const PARTS=["off_arm","far_leg","torso","near_leg","main_arm"]
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func stamp(destination: Image,source: Image):
 for y in 64:
  for x in 64:
   var c=source.get_pixel(x,y)
   if c.a>0:destination.set_pixel(x,y,c)
func _initialize():
 var layers={}
 for part in ["face","eyes","hair"]:layers[part]=read_pixels(OUT+part+".png")
 var roundtrip=read_pixels(OUT+"roundtrip.png")
 var reference=read_pixels(OUT+"reconstructed.png")
 for y in 128:
  for x in 192:
   var a=reference.get_pixel(x,y);var b=roundtrip.get_pixel(x,y)
   assert(a.a==b.a and (a.a==0 or a==b),"Default layered Aseprite differs from accepted source")
 var count=0
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var master=read_pixels(ROOT+"human-master/"+sex+".png")
  var body_parts=[]
  for part in PARTS:body_parts.append(read_pixels(ROOT+"human-master/layers/"+sex+"-"+part+".png"))
  for variant in ["reference","bald"]:
   var sheet=Image.create(2688,192,false,Image.FORMAT_RGBA8)
   for row in 3:
    var head=Image.create(64,64,false,Image.FORMAT_RGBA8)
    for part in ["face","eyes","hair"]:
     if part=="hair" and variant=="bald":continue
     stamp(head,layers[part].get_region(Rect2i(row*64,sex_index*64,64,64)))
    for f in 42:
     var origin=Vector2i(f*64,row*64)
     var cell=Image.create(64,64,false,Image.FORMAT_RGBA8)
     for pixels in body_parts:cell.blend_rect(pixels,Rect2i(origin,Vector2i(64,64)),Vector2i.ZERO)
     stamp(cell,head)
     for y in 64:
      for x in 64:
       var a=cell.get_pixel(x,y);var original=master.get_pixelv(origin+Vector2i(x,y))
       if variant=="reference":assert(a==original,"Reference head reconstruction changed a live pose")
       var eye=layers.eyes.get_pixel(row*64+x,sex_index*64+y)
       if eye.a>0:assert(a==eye,"Hair removal changed original eye or eyebrow pixels")
     sheet.blit_rect(cell,Rect2i(0,0,64,64),origin);count+=1
   sheet.save_png(OUT+sex+"-"+variant+".png")
 print("OK: exact layered head Aseprite; ",count," full pose cells; default matches master literally, original eye/brow pixels unchanged in both variants")
 quit()
