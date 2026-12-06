extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-skins/"
const PARTS=["off_arm","far_leg","torso","near_leg","main_arm"]
var spec: Dictionary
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
func tinted(c: Color,tone: String)->Color:
 if tone=="light" or c.a==0:return c
 var luma=(c.r*0.2126+c.g*0.7152+c.b*0.0722)*255.0
 var index=0
 for threshold in spec.luma_thresholds:
  if luma>=threshold:index+=1
 var out=Color("#"+spec.tones[tone].ramp[index]);out.a=c.a
 return out
func neutral(sex: String,direction: String,x: int,y: int)->bool:
 for span in spec.neutral_face_spans[sex].get(direction,[]):
  if y==int(span[0]) and x>=int(span[1]) and x<=int(span[2]):return true
 return false
func _initialize():
 spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"human-skin-tones.json"))
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var face_source=read_pixels(ROOT+"human-hairstyles/face.png")
 var eyes=read_pixels(ROOT+"human-head-layers/eyes.png")
 var front=read_pixels(ROOT+"human-hairstyles/front/short-brown.png")
 var back=read_pixels(ROOT+"human-hairstyles/back/short-brown.png")
 var contact=Image.create(192,384,false,Image.FORMAT_RGBA8);contact.fill(Color("#30473b"))
 var head_review=Image.create(60,132,false,Image.FORMAT_RGBA8);head_review.fill(Color("#30473b"))
 var count=0
 for tone in spec.tones:
  var face=face_source.duplicate()
  for sex_index in 2:
   var sex=["male","female"][sex_index]
   for row in 3:
    var direction=["down","up","right"][row]
    for y in 64:
     for x in 64:
      if not neutral(sex,direction,x,y):face.set_pixel(row*64+x,sex_index*64+y,tinted(face_source.get_pixel(row*64+x,sex_index*64+y),tone))
  face.save_png(OUT+"face-"+tone+".png")
  for sex_index in 2:
   var sex=["male","female"][sex_index]
   var source=read_pixels(ROOT+"human-hairstyles/"+sex+"-short.png")
   var pieces=[]
   for part in PARTS:
    var pixels=read_pixels(ROOT+"human-master/layers/"+sex+"-"+part+".png")
    if part in ["main_arm","off_arm","torso"]:
     var path=ROOT+"human-materials/layers/"+sex+"-"+part+"-hands.png"
     var mask=read_pixels(path)
     for y in 192:
      for x in 2688:
       var c=pixels.get_pixel(x,y)
       var is_skin=mask.get_pixel(x,y).a>0 and (part=="torso" or c.to_html(false) in spec.arm_skin_colors)
       if is_skin:pixels.set_pixel(x,y,tinted(c,tone))
    pieces.append(pixels);pixels.save_png(OUT+"layers/"+sex+"-"+tone+"-"+part+".png")
   var sheet=Image.create(2688,192,false,Image.FORMAT_RGBA8)
   var heads=Image.create(192,64,false,Image.FORMAT_RGBA8)
   for row in 3:
    var head=blank();stamp(head,face.get_region(Rect2i(row*64,sex_index*64,64,64)));stamp(head,eyes.get_region(Rect2i(row*64,sex_index*64,64,64)));stamp(head,front.get_region(Rect2i(row*64,0,64,64)))
    heads.blit_rect(head,Rect2i(0,0,64,64),Vector2i(row*64,0))
    var review_row=sex_index*3+row;var column=spec.tones.keys().find(tone)
    head_review.blend_rect(head,Rect2i(22,8,20,22),Vector2i(column*20,review_row*22))
    for f in 42:
     var origin=Vector2i(f*64,row*64);var cell=blank()
     stamp(cell,back.get_region(Rect2i(row*64,0,64,64)))
     for pixels in pieces:cell.blend_rect(pixels,Rect2i(origin,Vector2i(64,64)),Vector2i.ZERO)
     stamp(cell,head)
     for y in 64:
      for x in 64:
       var a=cell.get_pixel(x,y);var b=source.get_pixelv(origin+Vector2i(x,y))
       assert(a.a==b.a,"Skin tone changed body silhouette")
       if tone=="light":assert(a==b,"Reference light tone changed accepted hairstyle/body pixels")
       var eye=eyes.get_pixel(row*64+x,sex_index*64+y)
       if eye.a>0:assert(a==eye,"Skin tone changed original eye/brow")
     sheet.blit_rect(cell,Rect2i(0,0,64,64),origin);count+=1
     if f==0:contact.blend_rect(cell,Rect2i(0,0,64,64),Vector2i(column*64,review_row*64))
   heads.save_png(OUT+sex+"-"+tone+"-heads.png");sheet.save_png(OUT+sex+"-"+tone+".png")
   var head_sheet=Image.create(2688,192,false,Image.FORMAT_RGBA8)
   for row in 3:
    for f in 42:head_sheet.blit_rect(heads,Rect2i(row*64,0,64,64),Vector2i(f*64,row*64))
   head_sheet.save_png(OUT+"layers/"+sex+"-"+tone+"-head.png")
 contact.resize(576,1152,Image.INTERPOLATE_NEAREST);contact.save_png(OUT+"contact.png")
 head_review.resize(480,1056,Image.INTERPOLATE_NEAREST);head_review.save_png(OUT+"heads-review.png")
 FileAccess.open(OUT+"animation.json",FileAccess.WRITE).store_string(FileAccess.get_file_as_string(ROOT+"human-master/animation.json"))
 print("OK: ",count," human skin cells; light tone exact, silhouette and original eyes/brows unchanged")
 quit()
