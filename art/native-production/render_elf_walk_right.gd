extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"elf-walk-right/"
var spec: Dictionary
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
   if k!=".":image.set_pixel(int(origin[0])+8+x,int(origin[1])+8+y,Color("#"+spec.palette[k]))
 return image
func stamp(dst: Image,src: Image):
 for y in 64:
  for x in 64:
   var c=src.get_pixel(x,y)
   if c.a>0:dst.set_pixel(x,y,c)
func _initialize():
 spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"elf-walk-right.json"))
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var atlas=Image.create(512,128,false,Image.FORMAT_RGBA8)
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var head_source=read_pixels(ROOT+"elf-heads/heads/"+sex+"-straight-light.png")
  var head=blank();head.blit_rect(head_source,Rect2i(128,0,64,64),Vector2i(spec.head_origin[0],spec.head_origin[1]))
  var torso=grid(spec.torso.rows,spec.torso.origin)
  for f in 8:
   var parts={"head":head,"torso":torso,"near_leg":grid(spec.near_leg[f],spec.leg_origin),"far_leg":grid(spec.far_leg[f],spec.leg_origin)}
   for binding in [["off_arm","far_arm"],["main_arm","near_arm"]]:
    var arm=blank();arm.blit_rect(read_pixels(ROOT+"human-walk/layers/r%d-f%d-%s.png"%[sex_index*3+2,f,binding[1]]),Rect2i(0,0,48,48),Vector2i(8,8));parts[binding[0]]=arm
   var cell=blank()
   for part in ["off_arm","far_leg","torso","near_leg","main_arm"]:cell.blend_rect(parts[part],Rect2i(0,0,64,64),Vector2i.ZERO)
   stamp(cell,head)
   for part in parts:parts[part].save_png(OUT+"layers/"+sex+"-f%d-%s.png"%[f,part])
   atlas.blit_rect(cell,Rect2i(0,0,64,64),Vector2i(f*64,sex_index*64))
 atlas.save_png(OUT+"walk.png")
 var contact=Image.create(512,128,false,Image.FORMAT_RGBA8);contact.fill(Color("#30473b"));contact.blend_rect(atlas,Rect2i(0,0,512,128),Vector2i.ZERO)
 contact.resize(1536,384,Image.INTERPOLATE_NEAREST);contact.save_png(OUT+"contact.png")
 FileAccess.open(OUT+"animation.json",FileAccess.WRITE).store_string(JSON.stringify({"race":"elf","direction":"right","cell":64,"pivot":[32,46],"head_origin":spec.head_origin,"frames":8,"frame_ms":spec.duration_ms,"runtime_frame_start":2,"rows":["male","female"],"arms":"shared native human walk armour arms, in place","runtime_installed":false},"\t")+"\n")
 print("OK: 16 elf side-walk cells, native hips/knees/torso, accepted boot poses, one fixed taller race head anchor; shared native arms")
 quit()
