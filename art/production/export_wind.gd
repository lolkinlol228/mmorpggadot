extends SceneTree
## Девять нарисованных фаз. Постоянные опоры берутся из игрового оригинала.
const KINDS := ["laundry", "scarecrow", "planter", "planter2"]

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	for kind in KINDS:
		var source: String = "res://art/production/source/" + ("planter" if kind == "planter2" else kind) + "-wind.png"
		if not FileAccess.file_exists(source):
			push_error("Нет источника анимации: " + source)
			quit(1)
			return
		_export(kind,source)
	quit()

func _moving(kind: String, uv: Vector2) -> bool:
	match kind:
		"laundry": return uv.x > 0.20 and uv.x < 0.80 and uv.y > 0.30 and uv.y < 0.86
		"scarecrow": return uv.x > 0.13 and uv.x < 0.87 and uv.y > 0.34 and uv.y < 0.79
		_: return uv.y < 0.57

func _export(kind: String, path: String) -> void:
	var atlas := Image.new()
	atlas.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	var original := Image.new()
	original.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/custom/props/"+kind+".png"))
	atlas.convert(Image.FORMAT_RGBA8)
	original.convert(Image.FORMAT_RGBA8)
	var size := original.get_size()
	var cell := Vector2i(atlas.get_width()/3,atlas.get_height()/3)
	var sheet := Image.create(size.x*9,size.y,false,Image.FORMAT_RGBA8)
	var bounds := original.get_used_rect()
	var palette: Array[Color] = []
	for y in size.y:
		for x in size.x:
			var c := original.get_pixel(x,y)
			if c.a > 0.5 and not palette.has(c):
				palette.append(c)
	for i in 9:
		var frame := original.duplicate() as Image
		var drawing := atlas.get_region(Rect2i(Vector2i((i%3)*cell.x,(i/3)*cell.y),cell))
		# Удаляем полупрозрачный ореол до вычисления границ.
		for y in drawing.get_height():
			for x in drawing.get_width():
				if drawing.get_pixel(x,y).a < 0.6:
					drawing.set_pixel(x,y,Color.TRANSPARENT)
		drawing = drawing.get_region(drawing.get_used_rect())
		drawing.resize(bounds.size.x,bounds.size.y,Image.INTERPOLATE_NEAREST)
		var aligned := Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
		aligned.blit_rect(drawing,Rect2i(Vector2i.ZERO,drawing.get_size()),bounds.position)
		for y in size.y:
			for x in size.x:
				if not _moving(kind,Vector2(x,y)/Vector2(size)):
					continue
				var color := aligned.get_pixel(x,y)
				if color.a < 0.6:
					frame.set_pixel(x,y,Color.TRANSPARENT)
					continue
				var nearest := Color.TRANSPARENT
				var distance := INF
				for candidate in palette:
					var d := Vector3(color.r-candidate.r,color.g-candidate.g,color.b-candidate.b).length_squared()
					if d < distance:
						distance = d
						nearest = candidate
				frame.set_pixel(x,y,nearest)
		sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i(i*size.x,0))
	sheet.save_png("res://assets/custom/props/"+kind+"_wind.png")
	print("[art] ",kind," · 9 нарисованных фаз, постоянное основание")
