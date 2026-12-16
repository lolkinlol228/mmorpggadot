extends SceneTree
func _initialize():
 var before=Image.load_from_file("res://art/redesign/rethink/native/grounded.png")
 var after=Image.load_from_file("res://art/grounded-refine/native/hero.png")
 var changed=0
 for y in 96:
  for x in 144:
   if before.get_pixel(x,y)!=after.get_pixel(x,y):
    assert((x>=20 and x<=27 and y%48>=11 and y%48<=14) or (x>=123 and x<=125 and y%48>=9 and y%48<=13),"Unexpected body edit")
    changed+=1
 var review=Image.create(144,48,false,Image.FORMAT_RGBA8)
 review.fill(Color("#30473b"))
 review.blend_rect(before,Rect2i(0,0,48,48),Vector2i.ZERO)
 review.blend_rect(after,Rect2i(0,0,48,48),Vector2i(48,0))
 review.blend_rect(after,Rect2i(96,0,48,48),Vector2i(96,0))
 review.resize(1152,384,Image.INTERPOLATE_NEAREST)
 review.save_png("res://art/grounded-refine/native/comparison.png")
 print("OK: ",changed," changed face pixels; body, hair and armour unchanged")
 quit()
