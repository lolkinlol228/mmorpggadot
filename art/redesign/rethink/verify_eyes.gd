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
	Eyes.apply(expected)
	var regions: Array[Rect2i]=[Rect2i(111,2,19,13),Rect2i(111,50,19,13)]
	var changed:=0
	for y in 96:
		for x in 144:
			var before:=expected.get_pixel(x,y)
			var after:=image.get_pixel(x,y)
			var in_profile:=regions.any(func(rect: Rect2i): return rect.has_point(Vector2i(x,y)))
			if in_profile:
				if before!=after: changed+=1
				continue
			if before.a!=after.a:
				printerr("Альфа ",Vector2i(x,y)," ",before.a," -> ",after.a)
				quit(1)
				return
			if before.a==0.0: continue               # PNG может менять RGB полностью прозрачных пикселей
			if before==after: continue
			changed+=1
			printerr("Вне профиля ",Vector2i(x,y)," ",before," -> ",after)
			quit(1)
			return
	assert(changed>0 and changed<=494)
	# Зрачки лежат внутри непрозрачной части лица и читаются без полупрозрачного края.
	for point in [Vector2i(22,11),Vector2i(26,11),Vector2i(124,10),Vector2i(23,60),Vector2i(27,60),Vector2i(124,58)]:
		for dy in 2:
			var color:=image.get_pixelv(point+Vector2i(0,dy))
			if color.a<0.95 or color.get_luminance()>0.2:
				printerr("Пропал зрачок ",point+Vector2i(0,dy)," ",color)
				quit(1)
				return
	var review:=Image.create(192,96,false,Image.FORMAT_RGBA8)
	review.fill(Color("#30473b"))
	for sex in 2:
		for direction in 4:
			var cell: int=[0,2,2,1][direction]+sex*3
			var frame:=image.get_region(Rect2i((cell%3)*48,(cell/3)*48,48,48))
			if direction==2: frame.flip_x()
			review.blend_rect(frame,Rect2i(0,0,48,48),Vector2i(direction*48,sex*48))
	review.resize(1152,576,Image.INTERPOLATE_NEAREST)
	review.save_png("res://art/redesign/rethink/review/grounded-eyes.png")
	review.save_png("res://art/redesign/rethink/review/grounded-profile-v3.png")
	var detail:=Image.create(32,24,false,Image.FORMAT_RGBA8)
	detail.fill(Color("#30473b"))
	for i in 4:
		var cell: int=[0,2,3,5][i]
		detail.blend_rect(image,Rect2i((cell%3)*48+16,(cell/3)*48+6,16,12),Vector2i((i%2)*16,(i/2)*12))
	detail.resize(512,384,Image.INTERPOLATE_NEAREST)
	detail.save_png("res://art/redesign/rethink/review/grounded-profile-detail-v3.png")
	print("OK: профиль B — ",changed," пикселей головы, тело/фронт/спина не изменены; зрачки читаемы")
	quit()
