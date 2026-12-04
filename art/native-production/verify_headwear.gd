extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-headwear/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"headwear.json"))
 var roundtrip=read_pixels(OUT+"roundtrip.png")
 var index=0
 for item in ["helm","hood","dawn_crown"]:
  var views=read_pixels(OUT+item+"-views.png")
  for y in 64:
   for x in 192:
    var a=views.get_pixel(x,y);var b=roundtrip.get_pixel(index*192+x,y)
    assert(a.a==b.a and (a.a==0 or a==b),"Native headwear Aseprite pixels differ")
  for sex in ["male","female"]:
   var source_folder="human-master/" if item=="helm" else "human-robe/"
   var source=read_pixels(ROOT+source_folder+sex+".png")
   var equipped=read_pixels(OUT+sex+"-"+item+".png")
   for row in 3:
    var face=spec.protected_faces[["down","up","right"][row]]
    for f in 42:
     for y in 64:
      for x in 64:
       var a=source.get_pixel(f*64+x,row*64+y)
       var b=equipped.get_pixel(f*64+x,row*64+y)
       var overlay=views.get_pixel(row*64+x,y)
       if overlay.a==0:assert(a==b,"Headwear altered pixels outside its authored overlay")
       if face!=null and Rect2i(face[0],face[1],face[2],face[3]).has_point(Vector2i(x,y)):
        assert(a==b,"Headwear changed protected face")
  index+=1
 print("OK: nine native headwear views, exact Aseprite roundtrip; 756 equipped cells, faces and all uncovered pixels unchanged")
 quit()
