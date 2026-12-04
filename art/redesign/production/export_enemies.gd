extends SceneTree
const SOURCE := "res://art/redesign/production/source/enemies/"
const OUT := "res://assets/custom/actors/"
func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only = arg.trim_prefix("--only=")
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/redesign/production/enemies.json"))
	for kind: String in config:
		if only != "" and only != kind: continue
		if not _export(kind,config[kind]):
			quit(1)
			return
	quit()
func _export(kind: String, config: Dictionary) -> bool:
	var path := SOURCE+kind+".png"
	if not FileAccess.file_exists(path):
		push_error("Нет исходника "+path)
		return false
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return false
	image.convert(Image.FORMAT_RGBA8)
	var grid := Vector2i(8,int(config.rows))
	var source_size := image.get_size()/grid
	var row_cuts := _row_cuts(image,grid.y)
	var frames: Array[Image] = []
	var bounds: Array[Rect2i] = []
	var maximum := Vector2i.ZERO
	for i in grid.x*grid.y:
		var row := i/grid.x
		var region := Rect2i((i%grid.x)*source_size.x,row_cuts[row],source_size.x,row_cuts[row+1]-row_cuts[row])
		var frame := image.get_region(region)
		for y in frame.get_height():
			for x in source_size.x:
				if frame.get_pixel(x,y).a < 0.65:
					frame.set_pixel(x,y,Color.TRANSPARENT)
		var rect := frame.get_used_rect()
		if not rect.has_area():
			push_error("Пустой кадр "+kind+" / "+str(i))
			return false
		maximum.x = maxi(maximum.x,rect.size.x)
		maximum.y = maxi(maximum.y,rect.size.y)
		frames.append(frame)
		bounds.append(rect)
	var size := Vector2i(int(config.w),int(config.h))
	var scale := minf(float(size.x-6)/maximum.x,float(size.y-6)/maximum.y)
	var palette: Array[Color] = []
	for value in config.palette: palette.append(Color(value))
	var out := Image.create(size.x*grid.x,size.y*grid.y,false,Image.FORMAT_RGBA8)
	var distinct := {}
	for i in frames.size():
		var frame := frames[i].get_region(bounds[i])
		var native := Vector2i(maxi(1,roundi(frame.get_width()*scale)),maxi(1,roundi(frame.get_height()*scale)))
		if i < 8 and native.y < size.y*0.25:
			push_error("Обрезанная поза "+kind+" / "+str(i))
			return false
		frame.resize(native.x,native.y,Image.INTERPOLATE_NEAREST)
		for y in native.y:
			for x in native.x:
				var color := frame.get_pixel(x,y)
				if color.a < 0.65:
					frame.set_pixel(x,y,Color.TRANSPARENT)
					continue
				var nearest := palette[0]
				var distance := INF
				for candidate in palette:
					if kind == "golem" and candidate.g > candidate.r*1.08 and not (color.g > color.r*1.08 and color.g > color.b*1.03):
						continue
					var d := Vector3(color.r-candidate.r,color.g-candidate.g,color.b-candidate.b).length_squared()
					if d < distance:
						distance = d
						nearest = candidate
				frame.set_pixel(x,y,nearest)
		var cell := Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
		cell.blit_rect(frame,Rect2i(Vector2i.ZERO,native),Vector2i((size.x-native.x)/2,size.y-3-native.y))
		distinct[hash(cell.get_data())] = true
		out.blit_rect(cell,Rect2i(Vector2i.ZERO,size),Vector2i(i%8,i/8)*size)
	out.save_png(OUT+kind+".png")
	print("[art] ",kind,": ",frames.size()," фаз, ",distinct.size()," различных, опора ",size.y-3)
	return true

func _row_cuts(image: Image, rows: int) -> PackedInt32Array:
	# Генератор оставляет разные верхние поля. Находим полосы рисунков,
	# чтобы фиксированная сетка не разрезала ноги и не склеивала две позы.
	var bands: Array[Vector2i] = []
	var start := -1
	var end := -1
	for y in image.get_height():
		var occupied := 0
		for x in image.get_width():
			if image.get_pixel(x,y).a >= 0.65: occupied += 1
		if occupied >= maxi(4,int(image.get_width()*0.003)):
			if start < 0: start = y
			end = y
		elif start >= 0 and y-end > 5:
			bands.append(Vector2i(start,end+1))
			start = -1
	if start >= 0: bands.append(Vector2i(start,end+1))
	var cuts := PackedInt32Array([0])
	for i in range(1,rows):
		cuts.append((bands[i-1].y+bands[i].x)/2 if bands.size() == rows else image.get_height()*i/rows)
	cuts.append(image.get_height())
	return cuts
