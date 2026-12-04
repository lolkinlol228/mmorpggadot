extends SceneTree
## Native key drawings only: no limb transforms, time interpolation or cutout offsets.
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-walk/"
const ORDER=["far_arm","far_leg","torso","near_leg","near_arm","head"]
var palette: Dictionary
func blank()->Image: return Image.create(48,48,false,Image.FORMAT_RGBA8)
func read_image(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func grid(rows: Array,at: Vector2i)->Image:
 var image=blank()
 for y in rows.size():
  for x in str(rows[y]).length():
   var key=str(rows[y]).substr(x,1)
   if key!=".": image.set_pixelv(at+Vector2i(x,y),Color("#"+str(palette[key])))
 return image
func stationary(base: Image,direction: int,sex: int)->Dictionary:
 var head=blank()
 head.blit_rect(base,Rect2i(0,0,48,15),Vector2i.ZERO)
 if sex==1 and direction==2:
  # Preserve the existing ponytail behind the shoulder, in place.
  for y in range(15,23):
   for x in range(17,23):
    var color=base.get_pixel(x,y)
    if color.a>0.5 and color.r>color.g*1.15 and color.g>color.b*1.04: head.set_pixel(x,y,color)
 var torso=blank()
 torso.blit_rect(base,Rect2i(20,15,8 if direction==2 else 9,13),Vector2i(20,15))
 if direction==2:
  torso.fill_rect(Rect2i(25,19,3,9),Color.TRANSPARENT)
  torso.blend_rect(grid(["SAo","ASo","Sso","Cso","cso","cto","tto","to.","o.."],Vector2i(25,19)),Rect2i(0,0,48,48),Vector2i.ZERO)
 return {"head":head,"torso":torso}
func _initialize():
 var source=read_image("res://art/walk-keyframes/source/approved-base.png")
 var side=JSON.parse_string(FileAccess.get_file_as_string("res://art/walk-keyframes/walk.json"))
 var inputs=[JSON.parse_string(FileAccess.get_file_as_string(ROOT+"walk-down.json")),JSON.parse_string(FileAccess.get_file_as_string(ROOT+"walk-up.json")),side]
 var atlas=Image.create(384,288,false,Image.FORMAT_RGBA8)
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 for sex in 2:
  for direction in 3:
   var data: Dictionary=inputs[direction]
   palette=data.palette
   var base=source.get_region(Rect2i(direction*48,sex*48,48,48))
   var fixed=stationary(base,direction,sex)
   var row=sex*3+direction
   var row_image=Image.create(384,48,false,Image.FORMAT_RGBA8)
   for f in 8:
    var parts={}
    if direction==2:
     parts={"far_arm":grid(data.far_arms[f],Vector2i(21,16)),"far_leg":grid(data.far_legs[f],Vector2i(16,26)),"near_leg":grid(data.legs[f],Vector2i(16,26)),"near_arm":grid(data.arms[f],Vector2i(21,16))}
    else:
     parts={"far_arm":grid(data.right_arms[f],Vector2i(27,15)),"far_leg":grid(data.right_legs[f],Vector2i(25,26)),"near_leg":grid(data.left_legs[f],Vector2i(18,26)),"near_arm":grid(data.left_arms[f],Vector2i(15,15))}
    parts.head=fixed.head;parts.torso=fixed.torso
    var frame=blank()
    for name in ORDER:
     var image: Image=parts[name]
     image.save_png(OUT+"layers/r%d-f%d-%s.png"%[row,f,name])
     frame.blend_rect(image,Rect2i(0,0,48,48),Vector2i.ZERO)
    row_image.blit_rect(frame,Rect2i(0,0,48,48),Vector2i(f*48,0))
    atlas.blit_rect(frame,Rect2i(0,0,48,48),Vector2i(f*48,row*48))
   row_image.save_png(OUT+"row-%d.png"%row)
 atlas.save_png(OUT+"walks.png")
 var contacts=Image.create(384,288,false,Image.FORMAT_RGBA8)
 contacts.fill(Color("#30473b"));contacts.blend_rect(atlas,Rect2i(0,0,384,288),Vector2i.ZERO)
 contacts.resize(1152,864,Image.INTERPOLATE_NEAREST);contacts.save_png(OUT+"contact.png")
 var meta={"canvas":[48,48],"pivot":[24,38],"frames":8,"frame_ms":100,"rows":["male-down","male-up","male-right","female-down","female-up","female-right"],"source":"art/walk-keyframes/source/approved-base.png","runtime_installed":false,"inputs":["walk-down.json","walk-up.json","../walk-keyframes/walk.json"]}
 FileAccess.open(OUT+"animation.json",FileAccess.WRITE).store_string(JSON.stringify(meta,"\t")+"\n")
 print("[art] 48 authored walk poses: three directions, two appearances; original head drawings kept")
 quit()
