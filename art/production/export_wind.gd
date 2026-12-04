extends SceneTree
## Единый масштаб и общая рамка всех 24 фаз. Опоры не перерисовываются.
const KINDS := ["laundry", "scarecrow", "planter", "planter2"]
const COLUMNS := 6
const ROWS := 4
const FRAMES := COLUMNS * ROWS
const ScarecrowArt := preload("res://art/production/scarecrow_art.gd")

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	for kind: String in KINDS:
		if kind == "scarecrow":
			if not ScarecrowArt.export_frames():
				quit(1)
				return
			continue
		var source := "res://art/production/source/" + ("planter" if kind == "planter2" else kind) + "-gust.png"
		if not FileAccess.file_exists(source) or not _export(kind,source):
			quit(1)
			return
	quit()

func _image(path: String) -> Image:
	var result := Image.new()
	result.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	result.convert(Image.FORMAT_RGBA8)
	return result

func _moving(kind: String, point: Vector2i, old_size: Vector2i, extra: int) -> bool:
	var uv := Vector2(point-Vector2i(0,extra))/Vector2(old_size)
	match kind:
		"laundry": return uv.x > 0.20 and uv.x < 0.80 and uv.y > 0.30 and uv.y < 0.86
		_: return uv.y < 0.57

func _export(kind: String, path: String) -> bool:
	var atlas := _image(path)
	if atlas.get_pixel(0,0).a > 0.1:
		push_error("Атлас должен иметь настоящий прозрачный фон: " + path)
		return false
	var original := _image("res://art/production/source/"+kind+"-base.png")
	var old_size := original.get_size()
	var cell := Vector2i(atlas.get_width()/COLUMNS,atlas.get_height()/ROWS)
	var drawings: Array[Image] = []
	var common := Rect2i()
	for i in FRAMES:
		var drawing := atlas.get_region(Rect2i(Vector2i((i%COLUMNS)*cell.x,(i/COLUMNS)*cell.y),cell))
		# Полупрозрачные обводки не участвуют ни в рамке, ни в рисунке.
		for y in cell.y:
			for x in cell.x:
				if drawing.get_pixel(x,y).a < 0.5:
					drawing.set_pixel(x,y,Color.TRANSPARENT)
		var used := drawing.get_used_rect()
		if used.size == Vector2i.ZERO:
			push_error("Пустая фаза " + str(i) + " в " + path)
			return false
		common = used if i == 0 else common.merge(used)
		drawings.append(drawing)
	var bounds := original.get_used_rect()
	var scale := float(bounds.size.x)/common.size.x
	if not kind.begins_with("planter"):
		scale = minf(scale,float(bounds.size.y)/common.size.y)
	var drawn_size := Vector2i(maxi(1,roundi(common.size.x*scale)),maxi(1,roundi(common.size.y*scale)))
	var extra := maxi(0,drawn_size.y-bounds.size.y) if kind.begins_with("planter") else 0
	var size := old_size+Vector2i(0,extra)
	var fixed := Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	fixed.blit_rect(original,Rect2i(Vector2i.ZERO,old_size),Vector2i(0,extra))
	var at := Vector2i(bounds.position.x,bounds.end.y+extra-drawn_size.y)
	var palette: Array[Color] = []
	for y in old_size.y:
		for x in old_size.x:
			var c := original.get_pixel(x,y)
			if c.a > 0.5 and not palette.has(c):
				palette.append(c)
	if kind.begins_with("planter"):
		# Материальная палитра листвы: серые полутона не должны заменять белые лепестки.
		palette.clear()
		for value in ["#222b2b","#294638","#3d604a","#52775a","#729067","#c6b38a","#e0d4ba","#f4e6bc","#fff1cf","#d6ae64"]:
			palette.append(Color(value))
	var sheet := Image.create(size.x*FRAMES,size.y,false,Image.FORMAT_RGBA8)
	var rest: Image
	for i in FRAMES:
		var frame := fixed.duplicate() as Image
		var drawing := drawings[i].get_region(common)
		# Одинаковая рамка для всех фаз сохраняет размер лепестков и корни.
		drawing.resize(drawn_size.x,drawn_size.y,Image.INTERPOLATE_NEAREST if kind.begins_with("planter") else Image.INTERPOLATE_LANCZOS)
		for y in size.y:
			for x in size.x:
				if not _moving(kind,Vector2i(x,y),old_size,extra):
					continue
				var p := Vector2i(x,y)-at
				var color := Color.TRANSPARENT
				if Rect2i(Vector2i.ZERO,drawn_size).has_point(p):
					color = drawing.get_pixelv(p)
				if color.a < 0.45:
					frame.set_pixel(x,y,Color.TRANSPARENT)
					continue
				if kind.begins_with("planter") and color.r > 0.4 and color.g > 0.4 and color.b > 0.35 and absf(color.r-color.g) < 0.13 and color.g < color.r*1.08:
					# Светлые нейтральные пиксели — лепестки, а не камень или металл.
					var light := (color.r+color.g+color.b)/3.0
					frame.set_pixel(x,y,Color("#fff1cf" if light > 0.78 else ("#f4e6bc" if light > 0.6 else "#e0d4ba")))
					continue
				var nearest := palette[0]
				var distance := INF
				for candidate in palette:
					var d := Vector3(color.r-candidate.r,color.g-candidate.g,color.b-candidate.b).length_squared()
					if d < distance:
						distance = d
						nearest = candidate
				frame.set_pixel(x,y,nearest)
		if i == 0:
			rest = frame
		if i == FRAMES-1:
			frame = rest
		sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i(i*size.x,0))
	# Штиль использует ровно тот же рисунок, без скачка к другому спрайту.
	rest.save_png("res://assets/custom/props/"+kind+".png")
	sheet.save_png("res://assets/custom/props/"+kind+"_wind.png")
	print("[art] ",kind," · 24 фазы, общая рамка ",size,", неподвижное основание")
	return true
