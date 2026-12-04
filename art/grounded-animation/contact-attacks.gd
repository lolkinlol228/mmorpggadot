extends SceneTree
func _initialize():
 var atlas=Image.load_from_file("res://art/grounded-animation/native/heroes.png")
 var image=Image.create(48*8,48*3,false,Image.FORMAT_RGBA8)
 image.fill(Color("#30473b"))
 for d in 3:
  for f in 8: image.blend_rect(atlas,Rect2i(([18,19,20,21,24,25,26,27][f])*48,d*48,48,48),Vector2i(f*48,d*48))
 image.resize(1536,576,Image.INTERPOLATE_NEAREST)
 image.save_png("res://art/grounded-animation/native/attack-contact.png")
 quit()
