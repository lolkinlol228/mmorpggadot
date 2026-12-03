extends SceneTree
## Первая партия: два полных врага и исследование ходьбы героя.
const SPECS := {"slime":Vector2i(30,26), "wolf":Vector2i(40,26), "hero_walk":Vector2i(48,48)}
const GRID := Vector2i(8,3)
const ENEMY_PALETTES := {
	"slime":["#222b2b","#2c414b","#3e6671","#548898","#80a9b6","#a6ccd0"],
	"wolf":["#222b2b","#34343e","#494752","#62616b","#82818a","#a7a396","#c6bda5"]}

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://assets/custom/actors")
	var settings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/production/style.json"))
	var palette: Array[Color] = []
	for value in settings.palette:
		palette.append(Color(value))
	for kind: String in SPECS:
		if not _export(kind,SPECS[kind],palette):
			quit(1)
			return
	quit()

func _export(kind: String, size: Vector2i, palette: Array[Color]) -> bool:
	if ENEMY_PALETTES.has(kind):
		palette = []
		for value in ENEMY_PALETTES[kind]:
			palette.append(Color(value))
	var path := "res://art/production/source/"+kind+"-actor.png"
	if not FileAccess.file_exists(path):
		push_error("Не найден исходник: " + path)
		return false
	var source := Image.new()
	source.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	source.convert(Image.FORMAT_RGBA8)
	var cell := source.get_size()/GRID
	var frames: Array[Image] = []
	var common := Rect2i()
	for i in GRID.x*GRID.y:
		var frame := source.get_region(Rect2i(Vector2i(i%GRID.x,i/GRID.x)*cell,cell))
		for y in cell.y:
			for x in cell.x:
				if frame.get_pixel(x,y).a < 0.6:
					frame.set_pixel(x,y,Color.TRANSPARENT)
		var used := frame.get_used_rect()
		if used.size == Vector2i.ZERO:
			push_error("Пустой кадр " + str(i) + " в " + path)
			return false
		common = used if i == 0 else common.merge(used)
		frames.append(frame)
	var max_height := 30 if kind == "hero_walk" else size.y-6
	var scale := minf(float(size.x-6)/common.size.x,float(max_height)/common.size.y)
	var native := Vector2i(maxi(1,roundi(common.size.x*scale)),maxi(1,roundi(common.size.y*scale)))
	var at := Vector2i((size.x-native.x)/2,(38 if kind == "hero_walk" else size.y-3)-native.y)
	var output := Image.create(size.x*GRID.x,size.y*GRID.y,false,Image.FORMAT_RGBA8)
	for i in frames.size():
		var frame := frames[i].get_region(common)
		frame.resize(native.x,native.y,Image.INTERPOLATE_NEAREST)
		for y in native.y:
			for x in native.x:
				var c := frame.get_pixel(x,y)
				if c.a < 0.45:
					frame.set_pixel(x,y,Color.TRANSPARENT)
					continue
				var closest := palette[0]
				var distance := INF
				for candidate in palette:
					var d := Vector3(c.r-candidate.r,c.g-candidate.g,c.b-candidate.b).length_squared()
					if d < distance:
						distance = d
						closest = candidate
				frame.set_pixel(x,y,closest)
		if kind == "slime":
			_preserve_eyes(frames[i],frame,common,scale)
		output.blit_rect(frame,Rect2i(Vector2i.ZERO,native),Vector2i(i%GRID.x,i/GRID.x)*size+at)
	var name := "hero_walk_study" if kind == "hero_walk" else kind
	output.save_png("res://assets/custom/actors/"+name+".png")
	print("[art] ",name," · 8×3 кадра ",size,", опора ",38 if kind == "hero_walk" else size.y-3)
	return true

func _preserve_eyes(source: Image, native: Image, crop: Rect2i, scale: float) -> void:
	# На таком размере две тёмные точки важнее полутонов блика.
	var points: Array[Vector2] = []
	var left := INF
	var right := -INF
	for y in crop.size.y:
		for x in crop.size.x:
			var c := source.get_pixelv(crop.position+Vector2i(x,y))
			if c.a > 0.8 and c.r < 0.06 and c.g < 0.10 and c.b < 0.10:
				points.append(Vector2(x,y))
				left = minf(left,x)
				right = maxf(right,x)
	if points.size() < 6 or right-left < 8:
		return
	var mid := (left+right)*0.5
	for side in 2:
		var sum := Vector2.ZERO
		var count := 0
		for p in points:
			if (p.x < mid) == (side == 0):
				sum += p
				count += 1
		if count == 0:
			continue
		var point := Vector2i((sum/count)*scale)
		if Rect2i(Vector2i.ZERO,native.get_size()).has_point(point):
			native.set_pixelv(point,Color("#222b2b"))
