extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-face-options/"
const PARTS=["off_arm","far_leg","torso","near_leg","main_arm"]
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func blank()->Image:return Image.create(64,64,false,Image.FORMAT_RGBA8)
func stamp(dst: Image,src: Image):
 for y in 64:
  for x in 64:
   var c=src.get_pixel(x,y)
   if c.a>0:dst.set_pixel(x,y,c)
func _initialize():
 var eye_spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"eye-colors.json"))
 var mark_spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"face-marks.json"))
 for folder in ["eyes","marks"]:DirAccess.make_dir_recursive_absolute(OUT+folder)
 var face=read_pixels(ROOT+"human-skins/face-light.png")
 var original_eyes=read_pixels(ROOT+"human-head-layers/eyes.png")
 var front=read_pixels(ROOT+"human-hairstyles/front/short-brown.png")
 var back=read_pixels(ROOT+"human-hairstyles/back/short-brown.png")
 var eyes={};var marks={};var cases=[]
 var eye_review=Image.create(162,120,false,Image.FORMAT_RGBA8);eye_review.fill(Color("#30473b"))
 var mark_review=Image.create(234,120,false,Image.FORMAT_RGBA8);mark_review.fill(Color("#30473b"))
 for color in eye_spec.colors:
  var pixels=original_eyes.duplicate()
  if eye_spec.colors[color]!=null:
   for sex_index in 2:
    var sex=["male","female"][sex_index]
    for row in 3:
     var direction=["down","up","right"][row]
     for point in eye_spec.iris[sex][direction]:
      var p=Vector2i(row*64+int(point[0]),sex_index*64+int(point[1]))
      var old=pixels.get_pixelv(p);assert(old.a>0,"Iris anchor outside eye")
      var ink=Color("#"+eye_spec.colors[color]);ink.a=old.a;pixels.set_pixelv(p,ink)
  pixels.save_png(OUT+"eyes/"+color+".png");eyes[color]=pixels
  cases.append({"id":"eye-"+color,"eye":color,"mark":"none"})
 marks.none=Image.create(192,128,false,Image.FORMAT_RGBA8)
 for name in mark_spec.marks:
  var data=mark_spec.marks[name];var pixels=Image.create(192,128,false,Image.FORMAT_RGBA8)
  for sex_index in 2:
   var sex=["male","female"][sex_index]
   for row in 3:
    var direction=["down","up","right"][row]
    for point in data[sex].get(direction,[]):
     var p=Vector2i(row*64+int(point[0]),sex_index*64+int(point[1]))
     var skin=face.get_pixelv(p)
     assert(skin.a>0,"Mark anchor outside face: "+name+" "+sex+" "+direction)
     assert(original_eyes.get_pixelv(p).a==0,"Mark covers original eye/brow: "+name)
     var ink=Color("#"+data.color);ink.a=skin.a;pixels.set_pixelv(p,ink)
  pixels.save_png(OUT+"marks/"+name+".png");marks[name]=pixels
  cases.append({"id":"mark-"+name,"eye":"brown","mark":name})
 var total=0
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var baseline=read_pixels(ROOT+"human-skins/"+sex+"-light.png")
  var pieces=[]
  for part in PARTS:pieces.append(read_pixels(ROOT+"human-master/layers/"+sex+"-"+part+".png"))
  for data in cases:
   var sheet=Image.create(2688,192,false,Image.FORMAT_RGBA8)
   for row in 3:
    var region=Rect2i(row*64,sex_index*64,64,64)
    var head=blank();stamp(head,face.get_region(region));stamp(head,marks[data.mark].get_region(region));stamp(head,eyes[data.eye].get_region(region));stamp(head,front.get_region(Rect2i(row*64,0,64,64)))
    var col=eye_spec.colors.keys().find(data.eye)
    var review_row=sex_index*3+row
    if data.mark=="none":
     eye_review.blend_rect(head,Rect2i(24,8,18,20),Vector2i(col*18,review_row*20))
     if data.eye=="brown":mark_review.blend_rect(head,Rect2i(24,8,18,20),Vector2i(0,review_row*20))
    else:
     col=1+mark_spec.marks.keys().find(data.mark)
     mark_review.blend_rect(head,Rect2i(24,8,18,20),Vector2i(col*18,review_row*20))
    for f in 42:
     var origin=Vector2i(f*64,row*64);var cell=blank()
     stamp(cell,back.get_region(Rect2i(row*64,0,64,64)))
     for pixels in pieces:cell.blend_rect(pixels,Rect2i(origin,Vector2i(64,64)),Vector2i.ZERO)
     stamp(cell,head)
     for y in 64:
      for x in 64:
       var a=cell.get_pixel(x,y);var b=baseline.get_pixelv(origin+Vector2i(x,y))
       assert(a.a==b.a,"Face option changed accepted silhouette")
       if data.eye=="brown" and data.mark=="none":assert(a==b,"Reference face changed")
     sheet.blit_rect(cell,Rect2i(0,0,64,64),origin);total+=1
   sheet.save_png(OUT+sex+"-"+data.id+".png")
 eye_review.resize(972,720,Image.INTERPOLATE_NEAREST);eye_review.save_png(OUT+"eyes-review.png")
 mark_review.resize(1170,600,Image.INTERPOLATE_NEAREST);mark_review.save_png(OUT+"marks-review.png")
 FileAccess.open(OUT+"cases.json",FileAccess.WRITE).store_string(JSON.stringify(cases,"\t")+"\n")
 print("OK: ",total," face option pose cells; nine eye colors/twelve mark templates; silhouette unchanged, reference exact")
 quit()
