extends SceneTree
const ROOT="res://art/native-production/"
const ACTIONS=["slash","chop","stab","idle","use","hurt","block"]
const PARTS=["off_arm","far_leg","torso","near_leg","main_arm","head"]
var palette: Dictionary
func pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK,path)
 return image
func blank()->Image:return Image.create(64,64,false,Image.FORMAT_RGBA8)
func grid(part: Dictionary)->Image:
 var image=blank()
 for y in part.rows.size():
  for x in str(part.rows[y]).length():
   var key=str(part.rows[y]).substr(x,1)
   if key!=".":image.set_pixel(int(part.origin[0])+8+x,int(part.origin[1])+8+y,Color("#"+palette[key]))
 return image
func stamp(dst: Image,src: Image):
 for y in 64:
  for x in 64:
   var c=src.get_pixel(x,y)
   if c.a>0:dst.set_pixel(x,y,c)
func _initialize():
 for action in ACTIONS:
  var out=ROOT+"elf-"+action+"/"
  DirAccess.make_dir_recursive_absolute(out+"layers")
  var count=6 if action in ["slash","chop","stab"] else 2
  var atlas=Image.create(count*64,384,false,Image.FORMAT_RGBA8)
  var equipped=atlas.duplicate()
  for row in 6:
   var sex="male" if row<3 else "female"
   var direction=["down","up","right"][row%3]
   var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"elf-"+action+"-"+direction+".json"))
   palette=data.palette
   var heads=pixels(ROOT+"elf-heads/heads/"+sex+"-straight-light.png")
   var head=blank()
   head.blit_rect(heads,Rect2i((row%3)*64,0,64,64),Vector2i(data.head_origin[0],data.head_origin[1]))
   for f in count:
    var prefix=ROOT+"human-"+action+"/layers/r%d-f%d-"%[row,f]
    var phase: Dictionary=data.phases[f]
    var parts={"head":head,"torso":grid(phase.torso),"near_leg":grid(phase.near_leg),"far_leg":grid(phase.far_leg)}
    for part in ["off_arm","main_arm"]:parts[part]=grid(phase[part]) if phase.has(part) else pixels(prefix+part+".png")
    var body=blank()
    for part in PARTS:
     if part!="head":body.blend_rect(parts[part],Rect2i(0,0,64,64),Vector2i.ZERO)
    var armed=body.duplicate()
    if FileAccess.file_exists(prefix+"weapon.png"):
     if action=="slash":
      var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"sword-views.json"))
      var view: Dictionary=spec.views[phase.weapon]
      var native=pixels(ROOT+"human-slash/weapons/"+phase.weapon+".png")
      var weapon=blank()
      var grip=Vector2i(int(phase.grip[0])+8,int(phase.grip[1])+8)
      assert(parts.main_arm.get_pixelv(grip).to_html(false) in ["bf8e72","e4b192","f3c6a6"],"Grip outside drawn hand")
      weapon.blit_rect(native,Rect2i(Vector2i.ZERO,native.get_size()),grip-Vector2i(view.grip[0],view.grip[1]))
      var source_pixels=0;var held_pixels=0
      for y in native.get_height():
       for x in native.get_width():source_pixels+=int(native.get_pixel(x,y).a>0)
      for y in 64:
       for x in 64:held_pixels+=int(weapon.get_pixel(x,y).a>0)
      assert(source_pixels==held_pixels,"Native sword clipped")
      var fingers=blank()
      for y in 64:
       for x in 64:
        var c=parts.main_arm.get_pixel(x,y)
        if c.to_html(false) in ["bf8e72","e4b192","f3c6a6"] and c.a>0:fingers.set_pixel(x,y,c)
      parts.weapon=weapon;parts.fingers=fingers
     else:
      for part in ["weapon","fingers"]:parts[part]=pixels(prefix+part+".png")
     for part in ["weapon","fingers"]:armed.blend_rect(parts[part],Rect2i(0,0,64,64),Vector2i.ZERO)
    stamp(body,head);stamp(armed,head)
    atlas.blit_rect(body,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
    equipped.blit_rect(armed,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
    for part in parts:parts[part].save_png(out+"layers/r%d-f%d-%s.png"%[row,f,part])
  atlas.save_png(out+"bodies.png");equipped.save_png(out+"equipped.png")
  var preview=Image.create(count*64,384,false,Image.FORMAT_RGBA8)
  preview.fill(Color("#30473b"));preview.blend_rect(equipped,Rect2i(0,0,count*64,384),Vector2i.ZERO)
  preview.resize(count*192,1152,Image.INTERPOLATE_NEAREST);preview.save_png(out+"contact.png")
  var source=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"elf-"+action+"-right.json"))
  FileAccess.open(out+"animation.json",FileAccess.WRITE).store_string(JSON.stringify({"cell":64,"pivot":[32,46],"frames":count,"frame_ms":source.frame_ms,"runtime_installed":false},"\t")+"\n")
 print("OK: 156 elf action/state cells, three directions, two appearances, fixed face and native weapon views")
 quit()
