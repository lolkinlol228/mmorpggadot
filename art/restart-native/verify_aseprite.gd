extends SceneTree
func _initialize():
	var a:=Image.new()
	var b:=Image.new()
	a.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/restart-native/native/hero.png"))
	b.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/restart-native/native/hero-aseprite.png"))
	assert(a.get_size()==Vector2i(48,48) and b.get_size()==a.get_size())
	for y in 48:
		for x in 48:
			var p:=a.get_pixel(x,y)
			var q:=b.get_pixel(x,y)
			if p.a!=q.a or (p.a>0.0 and p!=q):
				printerr("PNG differs at ",Vector2i(x,y),": ",p," / ",q)
				quit(1)
				return
	print("OK: Aseprite PNG matches native pixel source exactly, 48x48")
	quit()
