extends RefCounted
## Нативная правка: nearest-уменьшение теряло зрачки. Остальной рисунок не меняется.
static func apply(sheet: Image) -> void:
	# Индекс поворота, начало глаза в клетке, зрачок слева/справа.
	for eye in [[0,Vector2i(21,11),false],[0,Vector2i(25,11),false],
			[2,Vector2i(27,10),false],[3,Vector2i(22,12),false],
			[3,Vector2i(26,12),false],[5,Vector2i(29,10),false]]:
		var cell: int=eye[0]
		var origin:=Vector2i((cell%3)*48,(cell/3)*48)+Vector2i(eye[1])
		var pupil:=Color("#30383c")
		var white:=Color("#d5cdbb")
		var lid:=Color("#644c3e")
		put(sheet,origin,lid)
		put(sheet,origin+Vector2i(1,0),lid)
		put(sheet,origin+Vector2i(0,1),pupil if eye[2] else white)
		put(sheet,origin+Vector2i(1,1),white if eye[2] else pupil)

static func put(sheet: Image, at: Vector2i, color: Color) -> void:
	color.a=sheet.get_pixelv(at).a
	sheet.set_pixelv(at,color)
