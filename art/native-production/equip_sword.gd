extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-walk/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func opaque(image: Image)->int:
 var result=0
 for y in image.get_height():
  for x in image.get_width():result+=int(image.get_pixel(x,y).a>0)
 return result
func _initialize():
 var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"held-sword.json"))
 var native=read_pixels(OUT+"held-sword.png")
 var bodies=read_pixels(OUT+"walks.png")
 var overlays=Image.create(384,288,false,Image.FORMAT_RGBA8)
 var equipped=bodies.duplicate()
 var skin=[Color("#bf8e72"),Color("#e4b192"),Color("#f3c6a6")]
 DirAccess.make_dir_recursive_absolute(OUT+"grips")
 for row in 6:
  var direction=row%3
  var name=["down","up","right"][direction]
  var view="left" if direction==1 else "right"
  var sword=native.get_region(Rect2i(24 if view=="left" else 0,0,24,20))
  var source_grip=Vector2i(data[view].grip[0],data[view].grip[1])
  for f in 8:
   var hand=Vector2i(data.walk_grips[name][f][0],data.walk_grips[name][f][1])
   var arm_name="far_arm" if direction==0 else "near_arm"
   var arm=read_pixels(OUT+"layers/r%d-f%d-%s.png"%[row,f,arm_name])
   assert(arm.get_pixelv(hand) in skin,"Grip is not inside the drawn hand")
   var overlay=Image.create(48,48,false,Image.FORMAT_RGBA8)
   overlay.blit_rect(sword,Rect2i(0,0,24,20),hand-source_grip)
   assert(opaque(overlay)==opaque(sword),"Weapon clipped at cell border")
   var mask=Image.create(48,48,false,Image.FORMAT_RGBA8)
   for y in 48:
    for x in 48:
     var c=arm.get_pixel(x,y)
     if c in skin:mask.set_pixel(x,y,c)
   # The fingers are an occlusion mask at their original pixel positions, never translated.
   mask.save_png(OUT+"grips/r%d-f%d.png"%[row,f])
   overlay.save_png(OUT+"grips/r%d-f%d-sword.png"%[row,f])
   var at=Vector2i(f*48,row*48)
   overlays.blit_rect(overlay,Rect2i(0,0,48,48),at)
   equipped.blend_rect(overlay,Rect2i(0,0,48,48),at)
   equipped.blend_rect(mask,Rect2i(0,0,48,48),at)
   assert(equipped.get_region(Rect2i(at,Vector2i(48,15))).get_data()==bodies.get_region(Rect2i(at,Vector2i(48,15))).get_data(),"Sword obscures original head")
 overlays.save_png(OUT+"sword-overlays.png")
 equipped.save_png(OUT+"equipped-walks.png")
 var preview=Image.create(384,288,false,Image.FORMAT_RGBA8)
 preview.fill(Color("#30473b"));preview.blend_rect(equipped,Rect2i(0,0,384,288),Vector2i.ZERO)
 preview.resize(1152,864,Image.INTERPOLATE_NEAREST);preview.save_png(OUT+"equipped-contact.png")
 print("OK: 48 native sword bindings, every grip inside its drawn hand; full blade preserved; fingers occlude grip; heads unchanged")
 quit()
