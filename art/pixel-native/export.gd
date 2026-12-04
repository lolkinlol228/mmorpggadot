extends SceneTree
## Один символ источника = один игровой пиксель. Масштабирование только у превью.
const ROOT="res://art/pixel-native/"
func draw_pattern(out: Image, pattern: Array, origin: Vector2i, palette: Dictionary) -> void:
	for y in pattern.size():
		var row: String=pattern[y]
		for x in row.length():
			var key:=row.substr(x,1)
			assert(palette.has(key),"Неизвестный цвет "+key)
			if key!=".": out.set_pixelv(origin+Vector2i(x,y),Color("#"+str(palette[key])))
func _initialize():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"character.json"))
	DirAccess.make_dir_recursive_absolute(ROOT+"native/layers")
	var sheet:=Image.create(144,96,false,Image.FORMAT_RGBA8)
	for sex in 2:
		var key: String=["m","f"][sex]
		for direction in 3:
			var body:=Image.create(48,48,false,Image.FORMAT_RGBA8)
			var head:=Image.create(48,48,false,Image.FORMAT_RGBA8)
			draw_pattern(body,data.bodies[direction],Vector2i(data.body_origin[0],data.body_origin[1]),data.palette)
			draw_pattern(head,data.heads[key][direction],Vector2i(data.head_origin[0],data.head_origin[1]),data.palette)
			body.save_png(ROOT+"native/layers/body_"+str(direction)+".png")
			head.save_png(ROOT+"native/layers/"+key+"_head_"+str(direction)+".png")
			body.blend_rect(head,Rect2i(0,0,48,48),Vector2i.ZERO)
			sheet.blit_rect(body,Rect2i(0,0,48,48),Vector2i(direction*48,sex*48))
	var colors: Dictionary={}
	for y in 96:
		for x in 144:
			var color:=sheet.get_pixel(x,y)
			assert(color.a==0.0 or color.a==1.0,"Полупрозрачный пиксель")
			if color.a==1.0: colors[color.to_html()]=true
	sheet.save_png(ROOT+"native/character.png")
	var preview:=Image.create(192,96,false,Image.FORMAT_RGBA8)
	preview.fill(Color("#30473b"))
	for sex in 2:
		for direction in 4:
			var index: int=[0,2,2,1][direction]
			var frame:=sheet.get_region(Rect2i(index*48,sex*48,48,48))
			if direction==2: frame.flip_x()
			preview.blend_rect(frame,Rect2i(0,0,48,48),Vector2i(direction*48,sex*48))
	preview.resize(1152,576,Image.INTERPOLATE_NEAREST)
	preview.save_png(ROOT+"native/review.png")
	print("OK: ручной пиксель-арт, 6 видов, ",colors.size()," цветов, alpha 0/255; исходные пиксели не масштабировались")
	quit()
