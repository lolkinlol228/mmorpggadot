extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-boots/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var cells=0
 var icons=read_pixels(OUT+"icons.png")
 var exported_icons=read_pixels(OUT+"icons-roundtrip.png")
 for y in 32:
  for x in 192:
   var a=icons.get_pixel(x,y);var b=exported_icons.get_pixel(x,y)
   assert(a.a==b.a and (a.a==0 or a==b),"Native icon Aseprite pixels changed")
 for sex in ["male","female"]:
  var master=read_pixels(ROOT+"human-master/"+sex+".png")
  var near_mask=read_pixels(ROOT+"human-materials/layers/"+sex+"-near_leg-boots.png")
  var far_mask=read_pixels(ROOT+"human-materials/layers/"+sex+"-far_leg-boots.png")
  for rarity in 6:
   var sheet=read_pixels(OUT+sex+"-r%d.png"%rarity)
   var near=read_pixels(OUT+"layers/"+sex+"-near_leg-r%d.png"%rarity)
   var far=read_pixels(OUT+"layers/"+sex+"-far_leg-r%d.png"%rarity)
   var exported=read_pixels(OUT+sex+"-r%d-roundtrip.png"%rarity)
   for row in 3:
    for f in 42:
     var origin=Vector2i(f*64,row*64)
     var boot=Image.create(64,64,false,Image.FORMAT_RGBA8)
     boot.blend_rect(far,Rect2i(origin,Vector2i(64,64)),Vector2i.ZERO)
     boot.blend_rect(near,Rect2i(origin,Vector2i(64,64)),Vector2i.ZERO)
     for y in 64:
      for x in 64:
       var p=origin+Vector2i(x,y)
       var a=sheet.get_pixelv(p);var b=master.get_pixelv(p)
       assert(a.a==b.a,"Accepted silhouette or sole contact changed")
       if near_mask.get_pixelv(p).a==0 and far_mask.get_pixelv(p).a==0:assert(a==b,"Boot variant changed non-footwear pixels")
       var expected=boot.get_pixel(x,y);var actual=exported.get_pixel(f*192+row*64+x,y)
       assert(expected.a==actual.a and (expected.a==0 or expected==actual),"Editable footwear pixels differ")
     cells+=1
 print("OK: ",cells," footwear cells; twelve Aseprite roundtrips exact; silhouettes, soles and all non-footwear pixels preserved")
 quit()
