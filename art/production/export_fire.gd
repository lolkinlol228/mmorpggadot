extends SceneTree
## Сборка настоящих кадров пламени поверх неизменных камней и поленьев.
const COLORS := [Color("#b64d2e"),Color("#e17c38"),Color("#f3b94f"),Color("#ffe0a0")]
const COUNT := 60
const GRID := Vector2i(10,6)

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var atlas := Image.new()
	var base := Image.new()
	var atlas_error := atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/production/source/flames-60.png"))
	var base_error := base.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/production/source/campfire-base.png"))
	if atlas_error != OK or base_error != OK:
		quit(1)
		return
	atlas.convert(Image.FORMAT_RGBA8)
	base.convert(Image.FORMAT_RGBA8)
	for y in mini(17,base.get_height()):
		for x in base.get_width():
			var c := base.get_pixel(x,y)
			if c.r > 0.45 and c.r > c.g * 1.1 and c.g > c.b * 1.3:
				base.set_pixel(x,y,Color.TRANSPARENT)
	var size := atlas.get_size()/GRID
	var flames: Array[Image] = []
	var bounds: Array[Rect2i] = []
	var height := 1
	for i in COUNT:
		var flame := atlas.get_region(Rect2i(Vector2i((i%GRID.x)*size.x,(i/GRID.x)*size.y),size))
		for y in size.y:
			for x in size.x:
				var c := flame.get_pixel(x,y)
				if c.a < 0.65:
					flame.set_pixel(x,y,Color.TRANSPARENT)
				else:
					var nearest: Color = COLORS[0]
					var distance := INF
					for color: Color in COLORS:
						var d := Vector3(c.r-color.r,c.g-color.g,c.b-color.b).length_squared()
						if d < distance:
							distance = d
							nearest = color
					flame.set_pixel(x,y,nearest)
		var rect := flame.get_used_rect()
		if rect.size.x == 0 or rect.size.y == 0:
			quit(1)
			return
		height = maxi(height,rect.size.y)
		flames.append(flame)
		bounds.append(rect)
	var sheet := Image.create(base.get_width()*COUNT,base.get_height(),false,Image.FORMAT_RGBA8)
	var distinct := {}
	var hot_core: Image
	var minimum_area := 1000000
	for i in COUNT:
		var frame := base.duplicate() as Image
		var flame := flames[i].get_region(bounds[i])
		# Исходник менял силу огня от маленькой вспышки до большого пламени.
		# Костёр уже разгорелся: сохраняем полную ширину и высоту на всём цикле.
		var target_height := 15 if bounds[i].size.y > height*0.8 else 14
		flame.resize(12,target_height,Image.INTERPOLATE_NEAREST)
		var at := Vector2i((base.get_width()-flame.get_width())/2,18-flame.get_height())
		frame.blend_rect(flame,Rect2i(Vector2i.ZERO,flame.get_size()),at)
		if i == 0:
			hot_core = frame.get_region(Rect2i(12,15,6,3))
		# Раскалённое основание не пропадает, пока языки меняют форму.
		frame.blend_rect(hot_core,Rect2i(0,0,6,3),Vector2i(12,15))
		var area := 0
		for y in flame.get_height():
			for x in flame.get_width():
				if flame.get_pixel(x,y).a > 0.5:
					area += 1
		minimum_area = mini(minimum_area,area)
		distinct[hash(frame.get_data())] = true
		sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,frame.get_size()),Vector2i(i*base.get_width(),0))
		if i < 2:
			frame.save_png("res://assets/custom/props/campfire%d.png" % i)
	var result := sheet.save_png("res://assets/custom/props/campfire_anim.png")
	print("[art] Постоянный огонь · 60 кадров, уникальных: ",distinct.size(),", высота 14–15, минимум площади: ",minimum_area,", основание не гаснет")
	quit(int(result != OK))
