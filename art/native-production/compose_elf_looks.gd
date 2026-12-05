extends SceneTree
## Fitting existing native appearance drawings to the elf's authored body, not the human preview body.
const ROOT="res://art/native-production/"
const OUT=ROOT+"elf-looks/"
const PARTS=["off_arm","far_leg","torso","near_leg","main_arm"]
var cache={}
var skin: Dictionary
var elf: Dictionary
func pixels(path: String)->Image:
 if not cache.has(path):
  var image=Image.new()
  assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK,path)
  cache[path]=image
 return cache[path]
func blank()->Image:return Image.create(64,64,false,Image.FORMAT_RGBA8)
func stamp(dst: Image,src: Image,at=Vector2i.ZERO):
 var used=src.get_used_rect()
 for y in range(used.position.y,used.end.y):
  for x in range(used.position.x,used.end.x):
   var c=src.get_pixel(x,y)
   var q=Vector2i(x,y)+at
   if c.a>0 and Rect2i(Vector2i.ZERO,dst.get_size()).has_point(q):dst.set_pixelv(q,c)
func tinted(c: Color,tone: String)->Color:
 if tone=="light":return c
 var ramp=elf.pale_ramp if tone=="pale" else skin.tones.mid.ramp
 var luma=(c.r*0.2126+c.g*0.7152+c.b*0.0722)*255.0
 var index=0
 for threshold in skin.luma_thresholds:
  if luma>=threshold:index+=1
 var out=Color("#"+ramp[index]);out.a=c.a;return out
func body(sex: String,tone: String)->Image:
 var out=Image.create(2688,192,false,Image.FORMAT_RGBA8)
 for part in PARTS:
  var source=pixels(ROOT+"elf-master/layers/"+sex+"-"+part+".png").duplicate()
  if tone!="light" and part in ["off_arm","main_arm","torso"]:
   for y in 192:
    for x in 2688:
     var c=source.get_pixel(x,y)
     if c.a>0 and c.to_html(false) in skin.arm_skin_colors:source.set_pixel(x,y,tinted(c,tone))
  out.blend_rect(source,Rect2i(0,0,2688,192),Vector2i.ZERO)
 return out
func head(sex_index: int,row: int,look: Dictionary)->Array:
 var face=pixels(ROOT+"elf-heads/face-"+look.skin+".png")
 var eyes=pixels(ROOT+"human-face-options/eyes/"+look.eyes+".png")
 var hair=pixels(ROOT+"human-hairstyles/front/"+look.hair+"-"+look.hair_color+".png")
 var back=pixels(ROOT+"human-hairstyles/back/"+look.hair+"-"+look.hair_color+".png")
 var ears=pixels(ROOT+"elf-heads/ears/"+look.skin+".png")
 var region=Rect2i(row*64,sex_index*64,64,64)
 var out=blank()
 stamp(out,face.get_region(region));stamp(out,eyes.get_region(region))
 if look.marks!="none":stamp(out,pixels(ROOT+"human-face-options/marks/"+look.marks+".png").get_region(region))
 stamp(out,hair.get_region(Rect2i(row*64,0,64,64)));stamp(out,ears.get_region(Rect2i(row*64,0,64,64)))
 for y in 64:
  for x in 64:
   var eye=eyes.get_pixel(row*64+x,sex_index*64+y)
   if eye.a>0:assert(out.get_pixel(x,y)==eye,"Appearance covers accepted eye/brow")
 return [out,back.get_region(Rect2i(row*64,0,64,64))]
func _initialize():
 skin=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"human-skin-tones.json"))
 elf=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"elf-heads.json"))
 var meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/char_v2/char.json"))
 var options: Dictionary=meta.races.elf
 var base={"skin":"light","hair":"straight","hair_color":"brown","eyes":"green","marks":"none"}
 var cases=[{"id":"reference","look":base.duplicate()}]
 for pair in [["skin",options.tones],["hair",options.hair],["hair_color",meta.hair_colors],["eyes",options.eyes],["marks",options.marks]]:
  for value in pair[1]:
   if value==base[pair[0]]:continue
   var look=base.duplicate();look[pair[0]]=value
   cases.append({"id":pair[0]+"-"+value,"look":look})
 cases.append({"id":"mixed","look":{"skin":"pale","hair":"braid","hair_color":"white","eyes":"violet","marks":"leafmark"}})
 DirAccess.make_dir_recursive_absolute(OUT+"sheets")
 DirAccess.make_dir_recursive_absolute(OUT+"heads")
 var review=Image.create(11*48,12*48,false,Image.FORMAT_RGBA8);review.fill(Color("#30473b"))
 var total=0
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var bodies={}
  for tone in options.tones:
   bodies[tone]=body(sex,tone)
   bodies[tone].save_png(OUT+sex+"-body-"+tone+".png")
  for case_index in cases.size():
   var test: Dictionary=cases[case_index];var look: Dictionary=test.look
   var sheet=Image.create(2688,192,false,Image.FORMAT_RGBA8)
   var heads=Image.create(192,64,false,Image.FORMAT_RGBA8)
   for row in 3:
    var drawing=head(sex_index,row,look)
    var foreground=blank();stamp(foreground,drawing[0],Vector2i(0,-1))
    var background=blank();stamp(background,drawing[1],Vector2i(0,-1))
    heads.blit_rect(foreground,Rect2i(0,0,64,64),Vector2i(row*64,0))
    for f in 42:
     var origin=Vector2i(f*64,row*64)
     var cell=blank();stamp(cell,background)
     cell.blend_rect(bodies[look.skin],Rect2i(origin,Vector2i(64,64)),Vector2i.ZERO)
     stamp(cell,foreground)
     sheet.blit_rect(cell,Rect2i(0,0,64,64),origin);total+=1
    var slot=case_index%11
    var line=(case_index/11)*6+sex_index*3+row
    review.blend_rect(sheet,Rect2i(8,row*64+8,48,48),Vector2i(slot*48,line*48))
   sheet.save_png(OUT+"sheets/"+sex+"-"+test.id+".png")
   heads.save_png(OUT+"heads/"+sex+"-"+test.id+".png")
 review.resize(1056,1152,Image.INTERPOLATE_NEAREST);review.save_png(OUT+"contact.png")
 FileAccess.open(OUT+"cases.json",FileAccess.WRITE).store_string(JSON.stringify({"cases":cases,"coverage":"one option at a time plus mixed case, both appearances, three views, all 42 poses; not exhaustive combinations","cells":total,"runtime_installed":false},"\t")+"\n")
 print("OK: ",cases.size()," elf appearance cases, ",total," authored-body cells, original eyes/brows protected; all existing elf option IDs covered")
 quit()
