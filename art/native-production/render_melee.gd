extends SceneTree
## Explicit native action drawings; 8px transparent margins preserve figure scale and sword length.
const ROOT="res://art/native-production/"
var action="chop"
var OUT: String
var palette: Dictionary
func blank()->Image:return Image.create(64,64,false,Image.FORMAT_RGBA8)
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func grid(part: Dictionary)->Image:
 var image=blank()
 var at=Vector2i(part.origin[0]+8,part.origin[1]+8)
 for y in part.rows.size():
  for x in str(part.rows[y]).length():
   var key=str(part.rows[y]).substr(x,1)
   if key!=".":image.set_pixelv(at+Vector2i(x,y),Color("#"+str(palette[key])))
 return image
func count_pixels(image: Image)->int:
 var n=0
 for y in image.get_height():
  for x in image.get_width():n+=int(image.get_pixel(x,y).a>0)
 return n
func stamp_head(dst: Image,head: Image):
 # Preserve the source RGB/alpha literally: bright steel must not bleed through the old 253-alpha scalp.
 for y in 64:
  for x in 64:
   var color=head.get_pixel(x,y)
   if color.a>0:dst.set_pixel(x,y,color)
func _initialize():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--action="):action=arg.trim_prefix("--action=")
 assert(action in ["chop","stab"])
 OUT=ROOT+"human-"+action+"/"
 var asset="axe" if action=="chop" else "dagger"
 var timing=[80,70,30,50,50,60] if action=="chop" else [30,20,20,20,30,40]
 var swords=JSON.parse_string(FileAccess.get_file_as_string(ROOT+asset+"-views.json"))
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var atlas=Image.create(384,384,false,Image.FORMAT_RGBA8)
 var bodies=Image.create(384,384,false,Image.FORMAT_RGBA8)
 var skin=[Color("#bf8e72"),Color("#e4b192"),Color("#f3c6a6")]
 for sex in 2:
  for direction in 3:
   var name=["down","up","right"][direction]
   var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+action+"-"+name+".json"))
   palette=data.palette
   var row=sex*3+direction
   var fixed_head=read_pixels(ROOT+"human-walk/layers/r%d-f0-head.png"%row)
   var fixed_torso=read_pixels(ROOT+"human-walk/layers/r%d-f0-torso.png"%row)
   for f in 6:
    var phase: Dictionary=data.phases[f]
    var head=blank();head.blit_rect(fixed_head,Rect2i(0,0,48,48),Vector2i(8,8))
    var torso=blank()
    if phase.torso==null:torso.blit_rect(fixed_torso,Rect2i(0,0,48,48),Vector2i(8,8))
    else:torso=grid(phase.torso)
    var parts={"head":head,"torso":torso,"main_arm":grid(phase.main_arm),"off_arm":grid(phase.off_arm),"near_leg":grid(phase.near_leg),"far_leg":grid(phase.far_leg)}
    var grip=Vector2i(phase.grip[0]+8,phase.grip[1]+8)
    assert(parts.main_arm.get_pixelv(grip) in skin,"Grip not in drawn hand, %s phase %d"%[name,f])
    var view: Dictionary=swords.views[phase.weapon]
    assert(str(view.rows[int(view.grip[1])]).substr(int(view.grip[0]),1) in ["t","T","b"],"Weapon grip is not on its leather wrap")
    var native=read_pixels(OUT+"weapons/"+phase.weapon+".png")
    var weapon=blank()
    weapon.blit_rect(native,Rect2i(0,0,native.get_width(),native.get_height()),grip-Vector2i(view.grip[0],view.grip[1]))
    assert(count_pixels(weapon)==count_pixels(native),"Weapon clipped, %s phase %d"%[name,f])
    var fingers=blank()
    for y in 64:
     for x in 64:
      var c=parts.main_arm.get_pixel(x,y)
      if c in skin:fingers.set_pixel(x,y,c)
    var body=blank()
    for part in ["off_arm","far_leg","torso","near_leg","main_arm"]:body.blend_rect(parts[part],Rect2i(0,0,64,64),Vector2i.ZERO)
    stamp_head(body,head)
    bodies.blit_rect(body,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
    var frame=blank()
    for part in ["off_arm","far_leg","torso","near_leg","main_arm"]:frame.blend_rect(parts[part],Rect2i(0,0,64,64),Vector2i.ZERO)
    frame.blend_rect(weapon,Rect2i(0,0,64,64),Vector2i.ZERO)
    frame.blend_rect(fingers,Rect2i(0,0,64,64),Vector2i.ZERO)
    stamp_head(frame,head)
    parts.weapon=weapon;parts.fingers=fingers
    for part in parts:parts[part].save_png(OUT+"layers/r%d-f%d-%s.png"%[row,f,part])
    atlas.blit_rect(frame,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
 atlas.save_png(OUT+action+".png");bodies.save_png(OUT+"bodies.png")
 var preview=Image.create(384,384,false,Image.FORMAT_RGBA8)
 preview.fill(Color("#30473b"));preview.blend_rect(atlas,Rect2i(0,0,384,384),Vector2i.ZERO)
 preview.resize(1152,1152,Image.INTERPOLATE_NEAREST);preview.save_png(OUT+"contact.png")
 var meta={"canvas":[64,64],"body_origin":[8,8],"pivot":[32,46],"frames":6,"frame_ms":timing,"duration_ms":340 if action=="chop" else 160,"runtime_frame_start":24 if action=="chop" else 30,"preview_hold_ms":500,"runtime_installed":false,"rows":["male-down","male-up","male-right","female-down","female-up","female-right"]}
 FileAccess.open(OUT+"animation.json",FileAccess.WRITE).store_string(JSON.stringify(meta,"\t")+"\n")
 print("[art] Six native %s phases in six human views; original heads and full blades preserved"%action)
 quit()
