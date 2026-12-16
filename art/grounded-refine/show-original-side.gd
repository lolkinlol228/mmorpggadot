extends SceneTree
func _initialize():
 var source=Image.load_from_file("res://art/redesign/rethink/native/grounded.png")
 var preview=Image.create(48,48,false,Image.FORMAT_RGBA8)
 preview.fill(Color("#30473b"))
 preview.blend_rect(source,Rect2i(96,0,48,48),Vector2i.ZERO)
 preview.resize(480,480,Image.INTERPOLATE_NEAREST)
 preview.save_png("res://art/grounded-refine/native/original-side.png")
 quit()
