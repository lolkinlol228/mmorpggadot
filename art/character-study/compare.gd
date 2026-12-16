extends SceneTree
func _initialize():
 var paths=["res://art/redesign/rethink/native/grounded.png","res://art/pixel-native/native/character.png","res://art/restart-native/native/hero.png"]
 var out=Image.create(144,48,false,Image.FORMAT_RGBA8)
 out.fill(Color("#30473b"))
 for i in 3:
  var im=Image.load_from_file(paths[i])
  out.blend_rect(im,Rect2i(0,0,48,48),Vector2i(i*48,0))
 out.resize(1152,384,Image.INTERPOLATE_NEAREST)
 out.save_png("res://art/character-study/native/previous-options.png")
 quit()
