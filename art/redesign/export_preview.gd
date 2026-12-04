extends SceneTree
const SPECS := {
	"hero_turnaround":{"grid":Vector2i(3,2),"cell":Vector2i(48,48),"fit":Vector2i(22,32),"foot":38},
	"wolf_motion":{"grid":Vector2i(8,3),"cell":Vector2i(40,32),"fit":Vector2i(34,24),"foot":29},
	"sword_family":{"grid":Vector2i(3,2),"cell":Vector2i(32,32),"fit":Vector2i(26,26),"foot":29},
	"potion":{"grid":Vector2i(1,1),"cell":Vector2i(32,32),"fit":Vector2i(22,24),"foot":28}}
func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://art/redesign/native")
	for key: String in SPECS:
		if not _export(key,SPECS[key]):
			quit(1)
			return
	quit()
func _export(key: String, spec: Dictionary) -> bool:
	var source := Image.new()
	var path := "res://art/redesign/source/"+key+".png"
	if not FileAccess.file_exists(path):
		push_error("Нет исходника: "+path)
		return false
	if source.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return false
	source.convert(Image.FORMAT_RGBA8)
	var grid: Vector2i = spec.grid
	var source_cell := source.get_size()/grid
	var frames: Array[Image] = []
	var maximum := Vector2i.ZERO
	var bounds_list: Array[Rect2i] = []
	for i in grid.x*grid.y:
		var frame := source.get_region(Rect2i(Vector2i(i%grid.x,i/grid.x)*source_cell,source_cell))
		for y in frame.get_height():
			for x in frame.get_width():
				if frame.get_pixel(x,y).a < 0.65:
					frame.set_pixel(x,y,Color.TRANSPARENT)
		var bounds := frame.get_used_rect()
		if not bounds.has_area():
			push_error("Пустая фаза "+str(i)+" в "+path)
			return false
		maximum.x = maxi(maximum.x,bounds.size.x)
		maximum.y = maxi(maximum.y,bounds.size.y)
		bounds_list.append(bounds)
		frames.append(frame)
	var fit: Vector2i = spec.fit
	var scale := minf(float(fit.x)/maximum.x,float(fit.y)/maximum.y)
	var cell: Vector2i = spec.cell
	var output := Image.create(cell.x*grid.x,cell.y*grid.y,false,Image.FORMAT_RGBA8)
	for i in frames.size():
		var bounds := bounds_list[i]
		var native := Vector2i(maxi(1,roundi(bounds.size.x*scale)),maxi(1,roundi(bounds.size.y*scale)))
		var frame := frames[i].get_region(bounds)
		frame.resize(native.x,native.y,Image.INTERPOLATE_NEAREST)
		for y in native.y:
			for x in native.x:
				var c := frame.get_pixel(x,y)
				c.a = 1.0 if c.a >= 0.65 else 0.0
				if key == "wolf_motion" and c.a > 0.5:
					var closest := Color("#252a2b")
					var distance := INF
					for value in ["#252a2b","#3b3d43","#585b64","#7b7d86","#a5a59e","#d0c8b7"]:
						var color := Color(value)
						var d := Vector3(c.r-color.r,c.g-color.g,c.b-color.b).length_squared()
						if d < distance:
							distance = d
							closest = color
					c = closest
				frame.set_pixel(x,y,c)
		var at := Vector2i(i%grid.x,i/grid.x)*cell+Vector2i((cell.x-native.x)/2,int(spec.foot)-native.y)
		output.blit_rect(frame,Rect2i(Vector2i.ZERO,native),at)
	output.save_png("res://art/redesign/native/"+key+".png")
	print("[redesign] ",key,": ",frames.size()," кадров · ",cell)
	return true
