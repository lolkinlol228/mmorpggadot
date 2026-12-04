extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-run/"
var palette: Dictionary
func blank()->Image:return Image.create(64,64,false,Image.FORMAT_RGBA8)
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func grid(part: Dictionary)->Image:
 var image=blank()
 for y in part.rows.size():
  for x in str(part.rows[y]).length():
   var key=str(part.rows[y]).substr(x,1)
   if key!=".":image.set_pixel(x+part.origin[0]+8,y+part.origin[1]+8,Color("#"+str(palette[key])))
 return image
func stamp_head(frame: Image,head: Image):
 for y in 64:
  for x in 64:
   var c=head.get_pixel(x,y)
   if c.a>0:frame.set_pixel(x,y,c)
func count_pixels(image: Image)->int:
 var n=0
 for y in image.get_height():
  for x in image.get_width():n+=int(image.get_pixel(x,y).a>0)
 return n
func _initialize():
 var swords=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"sword-views.json"))
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var plain=Image.create(512,384,false,Image.FORMAT_RGBA8)
 var armed=Image.create(512,384,false,Image.FORMAT_RGBA8)
 var skin=[Color("#bf8e72"),Color("#e4b192"),Color("#f3c6a6")]
 for sex in 2:
  for direction in 3:
   var name=["down","up","right"][direction]
   var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"run-"+name+".json"))
   palette=data.palette
   var row=sex*3+direction
   var source_head=read_pixels(ROOT+"human-walk/layers/r%d-f0-head.png"%row)
   var head=blank();head.blit_rect(source_head,Rect2i(0,0,48,48),Vector2i(8,8))
   for f in 8:
    var phase: Dictionary=data.phases[f]
    var parts={"head":head,"torso":grid(phase.torso),"near_leg":grid(phase.near_leg),"far_leg":grid(phase.far_leg),"main_arm":grid(phase.main_arm),"off_arm":grid(phase.off_arm),"armed_main_arm":grid(phase.armed_main_arm)}
    var body=blank()
    for part in ["off_arm","far_leg","torso","near_leg","main_arm"]:body.blend_rect(parts[part],Rect2i(0,0,64,64),Vector2i.ZERO)
    stamp_head(body,head)
    plain.blit_rect(body,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
    var grip=Vector2i(phase.grip[0]+8,phase.grip[1]+8)
    assert(parts.armed_main_arm.get_pixelv(grip) in skin,"Run grip not in drawn hand: %s phase %d"%[name,f])
    var view: Dictionary=swords.views[phase.weapon]
    var native=read_pixels(ROOT+"human-slash/weapons/"+phase.weapon+".png")
    var weapon=blank()
    weapon.blit_rect(native,Rect2i(0,0,native.get_width(),native.get_height()),grip-Vector2i(view.grip[0],view.grip[1]))
    assert(count_pixels(weapon)==count_pixels(native),"Run sword clipped: %s phase %d"%[name,f])
    var fingers=blank()
    for y in 64:
     for x in 64:
      var c=parts.armed_main_arm.get_pixel(x,y)
      if c in skin:fingers.set_pixel(x,y,c)
    var frame=blank()
    for part in ["off_arm","far_leg","torso","near_leg","armed_main_arm"]:frame.blend_rect(parts[part],Rect2i(0,0,64,64),Vector2i.ZERO)
    frame.blend_rect(weapon,Rect2i(0,0,64,64),Vector2i.ZERO)
    frame.blend_rect(fingers,Rect2i(0,0,64,64),Vector2i.ZERO)
    stamp_head(frame,head)
    armed.blit_rect(frame,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
    parts.weapon=weapon;parts.fingers=fingers
    for part in parts:parts[part].save_png(OUT+"layers/r%d-f%d-%s.png"%[row,f,part])
 plain.save_png(OUT+"run.png");armed.save_png(OUT+"equipped-run.png")
 for variant in ["plain","armed"]:
  var atlas=plain if variant=="plain" else armed
  var preview=Image.create(512,384,false,Image.FORMAT_RGBA8)
  preview.fill(Color("#30473b"));preview.blend_rect(atlas,Rect2i(0,0,512,384),Vector2i.ZERO)
  preview.resize(1536,1152,Image.INTERPOLATE_NEAREST);preview.save_png(OUT+variant+"-contact.png")
 var meta={"canvas":[64,64],"body_origin":[8,8],"pivot":[32,46],"frames":8,"frame_ms":[60,60,60,60,60,60,60,60],"duration_ms":480,"flight_phases":[3,7],"runtime_frame_start":10,"runtime_installed":false,"rows":["male-down","male-up","male-right","female-down","female-up","female-right"]}
 FileAccess.open(OUT+"animation.json",FileAccess.WRITE).store_string(JSON.stringify(meta,"\t")+"\n")
 print("[art] Eight native run phases in six views; separate free/armed arms; contact and flight")
 quit()
