extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"elf-run/"
var palette: Dictionary
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func blank()->Image:return Image.create(64,64,false,Image.FORMAT_RGBA8)
func grid(rows: Array,origin: Array)->Image:
 var image=blank()
 for y in rows.size():
  for x in str(rows[y]).length():
   var k=str(rows[y]).substr(x,1)
   if k!=".":image.set_pixel(int(origin[0])+8+x,int(origin[1])+8+y,Color("#"+palette[k]))
 return image
func stamp(dst: Image,src: Image):
 for y in 64:
  for x in 64:
   var c=src.get_pixel(x,y)
   if c.a>0:dst.set_pixel(x,y,c)
func _initialize():
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var atlas=Image.create(512,384,false,Image.FORMAT_RGBA8)
 var armed_bodies=atlas.duplicate();var equipped=atlas.duplicate()
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var heads=read_pixels(ROOT+"elf-heads/heads/"+sex+"-straight-light.png")
  for direction in 3:
   var name=["down","up","right"][direction]
   var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"elf-run-"+name+".json"))
   palette=data.palette
   var row=sex_index*3+direction
   var head=blank();head.blit_rect(heads,Rect2i(direction*64,0,64,64),Vector2i(data.head_origin[0],data.head_origin[1]))
   for f in 8:
    var phase: Dictionary=data.phases[f]
    var parts={"head":head,"torso":grid(phase.torso.rows,phase.torso.origin),"near_leg":grid(phase.near_leg.rows,phase.near_leg.origin),"far_leg":grid(phase.far_leg.rows,phase.far_leg.origin)}
    for part in ["off_arm","main_arm"]:parts[part]=read_pixels(ROOT+"human-run/layers/r%d-f%d-%s.png"%[row,f,part])
    var cell=blank()
    for part in ["off_arm","far_leg","torso","near_leg","main_arm"]:cell.blend_rect(parts[part],Rect2i(0,0,64,64),Vector2i.ZERO)
    stamp(cell,head)
    for part in parts:parts[part].save_png(OUT+"layers/r%d-f%d-%s.png"%[row,f,part])
    atlas.blit_rect(cell,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
    var armed=blank()
    var armed_main=read_pixels(ROOT+"human-run/layers/r%d-f%d-armed_main_arm.png"%[row,f])
    parts.armed_main_arm=armed_main
    var weapon=read_pixels(ROOT+"human-run/layers/r%d-f%d-weapon.png"%[row,f])
    var fingers=read_pixels(ROOT+"human-run/layers/r%d-f%d-fingers.png"%[row,f])
    parts.weapon=weapon;parts.fingers=fingers
    for part in ["off_arm","far_leg","torso","near_leg","armed_main_arm"]:armed.blend_rect(parts[part],Rect2i(0,0,64,64),Vector2i.ZERO)
    var bare=armed.duplicate();stamp(bare,head)
    armed_bodies.blit_rect(bare,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
    armed.blend_rect(weapon,Rect2i(0,0,64,64),Vector2i.ZERO);armed.blend_rect(fingers,Rect2i(0,0,64,64),Vector2i.ZERO);stamp(armed,head)
    equipped.blit_rect(armed,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
    for part in ["armed_main_arm","weapon","fingers"]:parts[part].save_png(OUT+"layers/r%d-f%d-%s.png"%[row,f,part])
 atlas.save_png(OUT+"run.png");armed_bodies.save_png(OUT+"armed-bodies.png");equipped.save_png(OUT+"equipped-run.png")
 var contact=Image.create(512,384,false,Image.FORMAT_RGBA8);contact.fill(Color("#30473b"));contact.blend_rect(atlas,Rect2i(0,0,512,384),Vector2i.ZERO)
 contact.resize(1536,1152,Image.INTERPOLATE_NEAREST);contact.save_png(OUT+"contact.png")
 var armed_review=Image.create(512,384,false,Image.FORMAT_RGBA8);armed_review.fill(Color("#30473b"));armed_review.blend_rect(equipped,Rect2i(0,0,512,384),Vector2i.ZERO)
 armed_review.resize(1536,1152,Image.INTERPOLATE_NEAREST);armed_review.save_png(OUT+"equipped-contact.png")
 FileAccess.open(OUT+"animation.json",FileAccess.WRITE).store_string(JSON.stringify({"race":"elf","cell":64,"pivot":[32,46],"head_origin":[0,-1],"frames":8,"frame_ms":[60,60,60,60,60,60,60,60],"runtime_frame_start":10,"rows":["male-down","male-up","male-right","female-down","female-up","female-right"],"arms":"shared native direction-specific human run armour arms in place","runtime_installed":false},"\t")+"\n")
 print("OK: 48 elf run cells, three native torso/leg views, shared native armour arms, fixed taller head anchor")
 quit()
