extends SceneTree
func _initialize():
 var source=load_pixels("res://art/grounded-animation/source/approved-base.png")
 var pose=load_pixels("res://art/walk-keyframes/native/walk.png")
 var image=Image.create(96,48,false,Image.FORMAT_RGBA8)
 image.fill(Color("#30473b"))
 image.blend_rect(source,Rect2i(96,0,48,48),Vector2i.ZERO)
 image.blend_rect(pose,Rect2i(0,0,48,48),Vector2i(48,0))
 image.resize(768,384,Image.INTERPOLATE_NEAREST)
 image.save_png("res://art/walk-keyframes/native/pose-study.png")
 quit()

func load_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
