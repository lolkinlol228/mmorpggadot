extends SceneTree
func _initialize():
 var source=load_pixels("res://art/walk-keyframes/native/sword.png")
 var icon=Image.create(32,32,false,Image.FORMAT_RGBA8)
 icon.blit_rect(source,Rect2i(0,0,24,32),Vector2i(4,0))
 icon.save_png("res://art/walk-keyframes/native/sword-icon.png")
 var image=Image.create(48,40,false,Image.FORMAT_RGBA8)
 image.fill(Color("#30473b"))
 image.blend_rect(source,Rect2i(0,0,24,32),Vector2i(0,4))
 image.fill_rect(Rect2i(24,0,24,40),Color("#252936"))
 image.blend_rect(source,Rect2i(0,0,24,32),Vector2i(24,4))
 image.resize(576,480,Image.INTERPOLATE_NEAREST)
 image.save_png("res://art/walk-keyframes/native/sword-review.png")
 quit()

func load_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
