extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"elf-heads/"
const PARTS=["off_arm","far_leg","torso","near_leg","main_arm"]
var skin_spec: Dictionary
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
func pale(c: Color,ramp: Array)->Color:
 if c.a==0:return c
 var luma=(c.r*0.2126+c.g*0.7152+c.b*0.0722)*255.0;var index=0
 for threshold in skin_spec.luma_thresholds:
  if luma>=threshold:index+=1
 var out=Color("#"+ramp[index]);out.a=c.a;return out
func neutral(sex: String,direction: String,x: int,y: int)->bool:
 for span in skin_spec.neutral_face_spans[sex].get(direction,[]):
  if y==int(span[0]) and x>=int(span[1]) and x<=int(span[2]):return true
 return false
func ear(data: Dictionary,palette: Dictionary)->Image:
 var image=blank()
 for y in data.rows.size():
  for x in str(data.rows[y]).length():
   var k=str(data.rows[y]).substr(x,1)
   if k!=".":image.set_pixel(int(data.origin[0])+8+x,int(data.origin[1])+8+y,Color("#"+palette[k]))
 return image
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"elf-heads.json"))
 skin_spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"human-skin-tones.json"))
 for folder in ["ears","heads"]:DirAccess.make_dir_recursive_absolute(OUT+folder)
 var eyes=read_pixels(ROOT+"human-face-options/eyes/green.png")
 var faces={}
 var face_light=read_pixels(ROOT+"human-skins/face-light.png")
 faces.light=face_light;faces.mid=read_pixels(ROOT+"human-skins/face-mid.png");faces.pale=face_light.duplicate()
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  for row in 3:
   var direction=["down","up","right"][row]
   for y in 64:
    for x in 64:
     if not neutral(sex,direction,x,y):faces.pale.set_pixel(row*64+x,sex_index*64+y,pale(face_light.get_pixel(row*64+x,sex_index*64+y),spec.pale_ramp))
 var reviews=[]
 for tone in spec.tones:
  var palette=spec.palette.duplicate()
  if tone!="light":
   var ramp=spec.pale_ramp if tone=="pale" else skin_spec.tones.mid.ramp
   for key in ["o","s","S","H"]:palette[key]=ramp[{"o":1,"s":3,"S":4,"H":5}[key]]
  var ears=Image.create(192,64,false,Image.FORMAT_RGBA8)
  for row in 3:
   var tile=blank()
   for data in spec.ears[["down","up","right"][row]]:stamp(tile,ear(data,palette))
   ears.blit_rect(tile,Rect2i(0,0,64,64),Vector2i(row*64,0))
  ears.save_png(OUT+"ears/"+tone+".png");faces[tone].save_png(OUT+"face-"+tone+".png")
  var review=Image.create(160,144,false,Image.FORMAT_RGBA8);review.fill(Color("#30473b"))
  for sex_index in 2:
   var sex=["male","female"][sex_index]
   var pieces=[]
   for part in PARTS:
    var source_tone="mid" if tone=="mid" else "light"
    var pixels=read_pixels(ROOT+"human-skins/layers/"+sex+"-"+source_tone+"-"+part+".png")
    if tone=="pale" and part in ["off_arm","main_arm","torso"]:
     var mask=read_pixels(ROOT+"human-materials/layers/"+sex+"-"+part+"-hands.png")
     for y in 192:
      for x in 2688:
       var c=pixels.get_pixel(x,y)
       if mask.get_pixel(x,y).a>0 and (part=="torso" or c.to_html(false) in skin_spec.arm_skin_colors):pixels.set_pixel(x,y,pale(c,spec.pale_ramp))
    pieces.append(pixels)
   for style in spec.hair:
    var front=read_pixels(ROOT+"human-hairstyles/front/"+style+"-brown.png")
    var back=read_pixels(ROOT+"human-hairstyles/back/"+style+"-brown.png")
    var heads=Image.create(192,64,false,Image.FORMAT_RGBA8)
    var sheet=Image.create(2688,192,false,Image.FORMAT_RGBA8);var control=sheet.duplicate()
    for row in 3:
     var region=Rect2i(row*64,sex_index*64,64,64)
     var head=blank();stamp(head,faces[tone].get_region(region));stamp(head,eyes.get_region(region));stamp(head,front.get_region(Rect2i(row*64,0,64,64)))
     var e=ears.get_region(Rect2i(row*64,0,64,64))
     for y in 64:
      for x in 64:
       if eyes.get_pixel(row*64+x,sex_index*64+y).a>0:assert(e.get_pixel(x,y).a==0,"Ear covers original eye/brow")
     var with_ears=head.duplicate();stamp(with_ears,e)
     var review_head=blank();stamp(review_head,back.get_region(Rect2i(row*64,0,64,64)));stamp(review_head,with_ears)
     heads.blit_rect(review_head,Rect2i(0,0,64,64),Vector2i(row*64,0))
     review.blend_rect(review_head,Rect2i(22,6,20,24),Vector2i(spec.hair.find(style)*20,(sex_index*3+row)*24))
     if style=="straight":
      for f in 42:
       var origin=Vector2i(f*64,row*64);var cell=blank()
       stamp(cell,back.get_region(Rect2i(row*64,0,64,64)))
       for pixels in pieces:cell.blend_rect(pixels,Rect2i(origin,Vector2i(64,64)),Vector2i.ZERO)
       stamp(cell,head);control.blit_rect(cell,Rect2i(0,0,64,64),origin)
       stamp(cell,e);sheet.blit_rect(cell,Rect2i(0,0,64,64),origin)
    heads.save_png(OUT+"heads/"+sex+"-"+style+"-"+tone+".png")
    if style=="straight":sheet.save_png(OUT+sex+"-"+tone+".png");control.save_png(OUT+sex+"-"+tone+"-no-ears.png")
  review.resize(960,864,Image.INTERPOLATE_NEAREST);review.save_png(OUT+"review-"+tone+".png")
 print("OK: 144 elf head templates, three native ear views/three tones; six 42-frame human-body fitting previews; elf body still pending")
 quit()
