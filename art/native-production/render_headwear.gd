extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-headwear/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"headwear.json"))
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var contact=Image.create(256,384,false,Image.FORMAT_RGBA8);contact.fill(Color("#30473b"))
 var count=0
 for item in spec.items:
  var views=Image.create(192,64,false,Image.FORMAT_RGBA8)
  for row in 3:
   var direction=["down","up","right"][row]
   var data=spec.items[item][direction]
   var tile=Image.create(64,64,false,Image.FORMAT_RGBA8)
   for y in data.rows.size():
    for x in str(data.rows[y]).length():
     var k=str(data.rows[y]).substr(x,1)
     if k!=".":tile.set_pixel(x+int(data.origin[0])+8,y+int(data.origin[1])+8,Color("#"+spec.palette[k]))
   var face=spec.protected_faces[direction]
   if face!=null:
    for y in range(int(face[1]),int(face[1]+face[3])):
     for x in range(int(face[0]),int(face[0]+face[2])):assert(tile.get_pixel(x,y).a==0,"Headwear covers protected face: "+item+" "+direction)
   views.blit_rect(tile,Rect2i(0,0,64,64),Vector2i(row*64,0))
  views.save_png(OUT+item+"-views.png")
  for sex in ["male","female"]:
   var source_folder="human-master/" if item=="helm" else "human-robe/"
   var source=read_pixels(ROOT+source_folder+sex+".png")
   var sheet=source.duplicate()
   var layer=Image.create(2688,192,false,Image.FORMAT_RGBA8)
   for row in 3:
    for f in 42:
     var target=Vector2i(f*64,row*64)
     layer.blit_rect(views,Rect2i(row*64,0,64,64),target)
     sheet.blend_rect(views,Rect2i(row*64,0,64,64),target)
     if f==0:
      var review_row=row+(0 if sex=="male" else 3)
      contact.blend_rect(source,Rect2i(target,Vector2i(64,64)),Vector2i(0,review_row*64))
      contact.blend_rect(sheet,Rect2i(target,Vector2i(64,64)),Vector2i((1+["helm","hood","dawn_crown"].find(item))*64,review_row*64))
     count+=1
   layer.save_png(OUT+"layers/"+sex+"-"+item+".png")
   sheet.save_png(OUT+sex+"-"+item+".png")
 contact.resize(1024,1536,Image.INTERPOLATE_NEAREST);contact.save_png(OUT+"contact.png")
 print("OK: ",count," equipped headwear cells; protected face rectangles untouched")
 quit()
