extends SceneTree
const DIR="res://art/grounded-animation/native/"
func _initialize():
 var source=Image.load_from_file("res://art/grounded-animation/source/approved-base.png")
 var atlas=Image.load_from_file(DIR+"heroes.png")
 var tests=0
 assert(atlas.get_size()==Vector2i(2016,288))
 for row in 6:
  var base=source.get_region(Rect2i(row%3*48,row/3*48,48,48))
  var signatures={}
  for f in 42:
   var cell=atlas.get_region(Rect2i(f*48,row*48,48,48))
   assert(not cell.is_empty() and cell.get_used_rect().has_area())
   assert(cell.get_used_rect().position.x>0 and cell.get_used_rect().end.x<48,"Clipped limb")
   if f<2: assert(cell.get_data()==base.get_data(),"Chosen standing artwork changed")
   if f>=2 and f<10: signatures[hash(cell.get_data())]=true
   # The face must occur intact somewhere within the allowed whole-pixel head motion.
   var face_rect=Rect2i(20,9,8,5) if row%3!=2 else Rect2i(122-96,8,4,6)
   var face=base.get_region(face_rect)
   var found=false
   for dy in range(-2,2):
    for dx in range(-2,3):
     if cell.get_region(Rect2i(face_rect.position+Vector2i(dx,dy),face_rect.size)).get_data()==face.get_data(): found=true
   assert(found,"Face was distorted in row %d frame %d"%[row,f])
   tests+=1
  assert(signatures.size()>=6,"Walk has too few distinct poses")
 for weapon in ["sword","axe","hammer","dagger","bow","staff","wand","abyss_blade"]:
  var image=Image.load_from_file(DIR+weapon+"-poses.png")
  assert(image.get_size()==atlas.get_size())
  for y in image.get_height():
   for x in image.get_width(): assert(image.get_pixel(x,y).a in [0.0,1.0],"Weapon has filtered alpha")
 print("OK: ",tests," character frames; standing poses and faces preserved; eight matching weapon atlases")
 quit()
