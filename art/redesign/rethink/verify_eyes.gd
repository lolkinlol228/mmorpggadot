extends SceneTree
const Parts=preload("res://art/redesign/production/atlas_parts.gd")
const Eyes=preload("res://art/redesign/rethink/eye_grid.gd")
func _initialize():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var image:=Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/redesign/rethink/native/grounded.png"))
	var original:=Parts.split(Parts.load_image("res://art/redesign/rethink/source/grounded.png"),Vector2i(3,2))
	var expected:=Image.create(144,96,false,Image.FORMAT_RGBA8)
	for i in 6:
		var sprite:=Parts.fit(original[i],Vector2i(26,36))
		Parts.blit(expected,sprite,Vector2((i%3)*48+(48-sprite.get_width())/2.0,(i/3)*48+38-sprite.get_height()))
	var regions: Array[Rect2i]=[Rect2i(21,11,2,2),Rect2i(25,11,2,2),Rect2i(123,10,2,2),Rect2i(22,60,2,2),Rect2i(26,60,2,2),Rect2i(125,58,2,2)]
	var changed:=0
	for y in 96:
		for x in 144:
			var before:=expected.get_pixel(x,y)
			var after:=image.get_pixel(x,y)
			if before.a!=after.a:
				printerr("Альфа ",Vector2i(x,y)," ",before.a," -> ",after.a)
				quit(1)
				return
			if before.a==0.0: continue               # PNG может менять RGB полностью прозрачных пикселей
			if before==after: continue
			changed+=1
			if not regions.any(func(rect: Rect2i): return rect.has_point(Vector2i(x,y))):
				printerr("Вне глаз ",Vector2i(x,y)," ",before," -> ",after)
				quit(1)
				return
	assert(changed>0 and changed<=24)
	var review:=Image.create(96,96,false,Image.FORMAT_RGBA8)
	review.fill(Color("#30473b"))
	for i in 4:
		var cell: int=[0,2,3,5][i]
		review.blend_rect(image,Rect2i((cell%3)*48,(cell/3)*48,48,48),Vector2i((i%2)*48,(i/2)*48))
	review.resize(576,576,Image.INTERPOLATE_NEAREST)
	review.save_png("res://art/redesign/rethink/review/grounded-eyes.png")
	print("OK: глаза варианта B — ",changed," пикселей, силуэт/броня/волосы/спина не изменены")
	quit()
