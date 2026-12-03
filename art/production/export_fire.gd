extends SceneTree
## Сборка настоящих кадров пламени поверх неизменных камней и поленьев.
const COLORS := [Color("#b64d2e"),Color("#e17c38"),Color("#f3b94f"),Color("#ffe0a0")]

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var atlas := Image.load_from_file("res://art/production/source/flames.png")
	var base := Image.load_from_file("res://art/production/source/campfire-base.png")
	if atlas == null or base == null:
		quit(1)
		return
	atlas.convert(Image.FORMAT_RGBA8)
	base.convert(Image.FORMAT_RGBA8)
	for y in mini(17,base.get_height()):
		for x in base.get_width():
			var c := base.get_pixel(x,y)
			if c.r > 0.45 and c.r > c.g * 1.1 and c.g > c.b * 1.3:
				base.set_pixel(x,y,Color.TRANSPARENT)
	var size := Vector2i(atlas.get_width()/3,atlas.get_height()/3)
	var flames: Array[Image] = []
	var bounds: Array[Rect2i] = []
	var height := 1
	for i in 9:
		var flame := atlas.get_region(Rect2i(Vector2i((i%3)*size.x,(i/3)*size.y),size))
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
	var sheet := Image.create(base.get_width()*9,base.get_height(),false,Image.FORMAT_RGBA8)
	for i in 9:
		var frame := base.duplicate() as Image
		var flame := flames[i].get_region(bounds[i])
		var scale := 15.0 / height
		flame.resize(maxi(1,roundi(flame.get_width()*scale)),maxi(1,roundi(flame.get_height()*scale)),Image.INTERPOLATE_NEAREST)
		var at := Vector2i((base.get_width()-flame.get_width())/2,18-flame.get_height())
		frame.blend_rect(flame,Rect2i(Vector2i.ZERO,flame.get_size()),at)
		sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,frame.get_size()),Vector2i(i*base.get_width(),0))
		if i < 2:
			frame.save_png("res://assets/custom/props/campfire%d.png" % i)
	var result := sheet.save_png("res://assets/custom/props/campfire_anim.png")
	print("[art] Огонь · 9 кадров, камни и поленья неподвижны")
	quit(int(result != OK))
