extends RefCounted
## Голова и каркас всегда из одного неподвижного рисунка. Атлас содержит только ткань.
const SIZE := Vector2i(32,46)
const FRAMES := 24
const CLOTH_RECT := Rect2i(5,21,22,17)
const CLEAR_RECT := Rect2i(4,21,24,17)
const HEAD_RECT := Rect2i(0,0,32,21)
const SHOULDERS_RECT := Rect2i(0,19,32,7)
const POST_RECT := Rect2i(0,38,32,8)
const HANDS := [Rect2i(0,21,7,6),Rect2i(25,21,7,6)]

static func _image(path: String) -> Image:
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x,y).a < 0.6:
				image.set_pixel(x,y,Color.TRANSPARENT)
	return image

static func _quantize(image: Image, palette: Array[Color]) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x,y)
			if color.a < 0.6:
				image.set_pixel(x,y,Color.TRANSPARENT)
				continue
			var closest := palette[0]
			var distance := INF
			for candidate in palette:
				var d := Vector3(color.r-candidate.r,color.g-candidate.g,color.b-candidate.b).length_squared()
				if d < distance:
					distance = d
					closest = candidate
			image.set_pixel(x,y,closest)

static func export_frames() -> bool:
	var source := _image("res://art/production/source/scarecrow-rest-v2.png")
	var atlas := _image("res://art/production/source/scarecrow-cloth-gust.png")
	if source == null or atlas == null:
		push_error("Нет рисунка пугала или отдельных фаз рубахи")
		return false
	var settings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/production/style.json"))
	var palette: Array[Color] = []
	for value in settings.palette:
		palette.append(Color(value))
	var used := source.get_used_rect()
	var scale := minf(26.0/used.size.x,40.0/used.size.y)
	var native := Vector2i(roundi(used.size.x*scale),roundi(used.size.y*scale))
	var drawing := source.get_region(used)
	drawing.resize(native.x,native.y,Image.INTERPOLATE_NEAREST)
	_quantize(drawing,palette)
	var hardware := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	hardware.blit_rect(drawing,Rect2i(Vector2i.ZERO,native),Vector2i((SIZE.x-native.x)/2,43-native.y))
	var cell := atlas.get_size()/Vector2i(6,4)
	var frames: Array[Image] = []
	var common := Rect2i()
	for i in FRAMES:
		var frame := atlas.get_region(Rect2i(Vector2i(i%6,i/6)*cell,cell))
		var bounds := frame.get_used_rect()
		if not bounds.has_area():
			push_error("Пустой кадр рубахи " + str(i))
			return false
		common = bounds if i == 0 else common.merge(bounds)
		frames.append(frame)
	var sheet := Image.create(SIZE.x*FRAMES,SIZE.y,false,Image.FORMAT_RGBA8)
	var rest_cloth: Image
	var rest: Image
	for i in FRAMES:
		var cloth := frames[i].get_region(common)
		cloth.resize(CLOTH_RECT.size.x,CLOTH_RECT.size.y,Image.INTERPOLATE_NEAREST)
		_quantize(cloth,palette)
		if i == 0:
			rest_cloth = cloth.duplicate() as Image
		# Шов у плеч и ворот не меняют координаты даже в исходниках анимации.
		cloth.blit_rect(rest_cloth,Rect2i(0,0,22,3),Vector2i.ZERO)
		var frame := hardware.duplicate() as Image
		frame.fill_rect(CLEAR_RECT,Color.TRANSPARENT)
		# Столб проходит и за тканью: поднявшийся подол открывает дерево, не пустоту.
		for y in range(CLEAR_RECT.position.y,CLEAR_RECT.end.y):
			frame.blit_rect(hardware,Rect2i(14,39,4,1),Vector2i(14,y))
		frame.blend_rect(cloth,Rect2i(Vector2i.ZERO,cloth.get_size()),CLOTH_RECT.position)
		for hand: Rect2i in HANDS:
			frame.blit_rect(hardware,hand,hand.position)
		# Ворот и ткань поверх перекладины остаются одним цельным рисунком.
		# Отдельный атлас начинается ниже подмышек, без щели у плеч.
		frame.blit_rect(hardware,Rect2i(0,0,32,26),Vector2i.ZERO)
		if i == 0:
			rest = frame.duplicate() as Image
		if i == FRAMES-1:
			frame = rest.duplicate() as Image
		# Не даём сборке снова незаметно затронуть голову или опору.
		for fixed: Rect2i in [HEAD_RECT,SHOULDERS_RECT,POST_RECT,HANDS[0],HANDS[1]]:
			if frame.get_region(fixed).get_data() != hardware.get_region(fixed).get_data():
				push_error("Сдвиг неподвижной части пугала в кадре " + str(i))
				return false
		sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,SIZE),Vector2i(i*SIZE.x,0))
	rest.save_png("res://assets/custom/props/scarecrow.png")
	sheet.save_png("res://assets/custom/props/scarecrow_wind.png")
	print("[art] Пугало · отдельная рубаха, голова/шляпа/руки/опора одинаковы во всех 24 кадрах")
	return true
