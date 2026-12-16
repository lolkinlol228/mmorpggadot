extends SceneTree
const ROOT="res://art/character-study/"
func _initialize():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"hero.json"))
	var image:=Image.create(48,48,false,Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(ROOT+"native")
	for layer in data.layers:
		var part:=Image.create(48,48,false,Image.FORMAT_RGBA8)
		for y in layer.rows.size():
			var row: String=layer.rows[y]
			for x in row.length():
				var key:=row.substr(x,1)
				if key!=".": part.set_pixel(x+data.origin[0],y+data.origin[1],Color("#"+str(data.palette[key])))
		part.save_png(ROOT+"native/"+layer.name+".png")
		image.blend_rect(part,Rect2i(0,0,48,48),Vector2i.ZERO)
	image.save_png(ROOT+"native/hero.png")
	var colors: Dictionary={}
	for y in 48:
		for x in 48:
			var color:=image.get_pixel(x,y)
			assert(color.a==0.0 or color.a==1.0)
			if color.a>0.0: colors[color.to_html()]=true
	var occupied:=image.get_used_rect()
	assert(occupied.size.y==37 and occupied.end.y==38)
	var seen: Dictionary={}
	var pending: Array[Vector2i]=[]
	for y in 48:
		for x in 48:
			if image.get_pixel(x,y).a>0.0 and pending.is_empty(): pending.append(Vector2i(x,y))
		if not pending.is_empty(): break
	while not pending.is_empty():
		var p: Vector2i=pending.pop_back()
		if seen.has(p): continue
		seen[p]=true
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var q: Vector2i=p+delta
			if Rect2i(0,0,48,48).has_point(q) and image.get_pixelv(q).a>0.0 and not seen.has(q): pending.append(q)
	var total:=0
	for y in 48:
		for x in 48:
			if image.get_pixel(x,y).a>0.0: total+=1
	assert(seen.size()==total,"Отделённый фрагмент: голова или одежда не соединены с телом")
	var preview:=Image.create(96,48,false,Image.FORMAT_RGBA8)
	preview.fill(Color("#30473b"))
	preview.blend_rect(image,Rect2i(0,0,48,48),Vector2i(0,0))
	preview.fill_rect(Rect2i(48,0,48,48),Color("#252936"))
	preview.blend_rect(image,Rect2i(0,0,48,48),Vector2i(48,0))
	preview.resize(768,384,Image.INTERPOLATE_NEAREST)
	preview.save_png(ROOT+"native/hero-review.png")
	print("OK: новый герой, 37 px, ",colors.size()," цветов, единый силуэт, alpha 0/255")
	quit()
