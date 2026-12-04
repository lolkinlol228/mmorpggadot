extends SceneTree
func _initialize():
 var image=Image.create(288,72,false,Image.FORMAT_RGBA8)
 for f in 3:
  var source=Image.new()
  assert(source.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/native-production/human-run/town-sword-frames/%02d.png"%f))==OK)
  image.blit_rect(source,Rect2i(320,110,96,72),Vector2i(f*96,0))
  # Guide below the source toe; no sprite pixels are painted over.
  image.fill_rect(Rect2i(f*96+31,55,1,9),Color("#cfb276"))
 image.resize(864,216,Image.INTERPOLATE_NEAREST)
 image.save_png("res://art/native-production/human-run/toe-reference.png")
 quit()
