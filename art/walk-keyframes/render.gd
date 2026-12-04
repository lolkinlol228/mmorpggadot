extends SceneTree
## Only renders explicit native grids. No limb extraction, rotation, rig or interpolation.
const ROOT="res://art/walk-keyframes/"
var data: Dictionary
func blank()->Image: return Image.create(48,48,false,Image.FORMAT_RGBA8)
func pixels(rows: Array,origin: Vector2i)->Image:
 var image=blank()
 for y in rows.size():
  var row: String=rows[y]
  for x in row.length():
   var key=row.substr(x,1)
   if key==".": continue
   var color=Color("#"+str(data.palette[key]))
   image.set_pixel(x+origin.x,y+origin.y,color)
 return image
func _initialize():
 data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"walk.json"))
 var source=load_pixels(str(data.source)).get_region(Rect2i(96,0,48,48))
 var head=blank()
 head.blit_rect(source,Rect2i(0,0,48,15),Vector2i.ZERO)
 var torso=blank()
 torso.blit_rect(source,Rect2i(20,15,8,13),Vector2i(20,15))
 # Painted underlying jacket replaces pixels previously belonging to the hanging arm.
 var jacket=["SAo","ASo","Sso","Cso","cso","cto","tto","to.","o.."]
 var fill=pixels(jacket,Vector2i(25,19))
 torso.fill_rect(Rect2i(25,19,3,9),Color.TRANSPARENT)
 torso.blend_rect(fill,Rect2i(0,0,48,48),Vector2i.ZERO)
 var sheet=Image.create(384,48,false,Image.FORMAT_RGBA8)
 var contact=Image.create(384,48,false,Image.FORMAT_RGBA8)
 contact.fill(Color("#30473b"))
 DirAccess.make_dir_recursive_absolute(ROOT+"native/layers")
 for f in 8:
  var layers={"far_arm":pixels(data.far_arms[f],Vector2i(21,16)),"far_leg":pixels(data.far_legs[f],Vector2i(16,26)),"torso":blank(),"near_leg":pixels(data.legs[f],Vector2i(16,26)),"near_arm":pixels(data.arms[f],Vector2i(21,16)),"head":blank()}
  layers.torso.blit_rect(torso,Rect2i(0,0,48,48),Vector2i.ZERO)
  layers.head.blit_rect(head,Rect2i(0,0,48,48),Vector2i.ZERO)
  var frame=blank()
  for name in ["far_arm","far_leg","torso","near_leg","near_arm","head"]:
   var layer: Image=layers[name]
   layer.save_png(ROOT+"native/layers/%02d-%s.png"%[f,name])
   frame.blend_rect(layer,Rect2i(0,0,48,48),Vector2i.ZERO)
  sheet.blit_rect(frame,Rect2i(0,0,48,48),Vector2i(f*48,0))
  contact.blend_rect(frame,Rect2i(0,0,48,48),Vector2i(f*48,0))
 sheet.save_png(ROOT+"native/walk.png")
 contact.resize(1536,192,Image.INTERPOLATE_NEAREST)
 contact.save_png(ROOT+"native/contact.png")
 print("[art] Eight explicit native key drawings rendered; original face retained")
 quit()

func load_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
