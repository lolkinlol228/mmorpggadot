extends RefCounted
## Импорт мастер-атласов без потери прозрачности и без разрезания поз полями генератора.
static func load_image(path: String) -> Image:
	var image := Image.new()
	if not FileAccess.file_exists(path) or image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Нет изображения "+path)
		return null
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x,y).a < 0.65: image.set_pixel(x,y,Color.TRANSPARENT)
	return image

static func cuts(image: Image, count: int, vertical: bool) -> PackedInt32Array:
	var length := image.get_height() if vertical else image.get_width()
	var breadth := image.get_width() if vertical else image.get_height()
	var bands: Array[Vector2i] = []
	var start := -1
	var end := -1
	for i in length:
		var total := 0
		for j in breadth:
			var color := image.get_pixel(j,i) if vertical else image.get_pixel(i,j)
			if color.a > 0.5: total += 1
		if total >= maxi(3,int(breadth*0.002)):
			if start < 0: start = i
			end = i
		elif start >= 0 and i-end > 4:
			bands.append(Vector2i(start,end+1))
			start = -1
	if start >= 0: bands.append(Vector2i(start,end+1))
	var result := PackedInt32Array([0])
	for i in range(1,count):
		result.append((bands[i-1].y+bands[i].x)/2 if bands.size() == count else length*i/count)
	result.append(length)
	return result

static func split(image: Image, grid: Vector2i) -> Array[Image]:
	var xs := cuts(image,grid.x,false)
	var ys := cuts(image,grid.y,true)
	var result: Array[Image] = []
	for y in grid.y:
		for x in grid.x:
			var frame := image.get_region(Rect2i(xs[x],ys[y],xs[x+1]-xs[x],ys[y+1]-ys[y]))
			var rect := frame.get_used_rect()
			result.append(frame.get_region(rect) if rect.has_area() else Image.create(1,1,false,Image.FORMAT_RGBA8))
	return result

static func fit(image: Image, maximum: Vector2i) -> Image:
	var scale := minf(float(maximum.x)/image.get_width(),float(maximum.y)/image.get_height())
	var result := image.duplicate() as Image
	result.resize(maxi(1,roundi(image.get_width()*scale)),maxi(1,roundi(image.get_height()*scale)),Image.INTERPOLATE_NEAREST)
	return result

static func blit(out: Image, part: Image, at: Vector2) -> void:
	out.blend_rect(part,Rect2i(Vector2i.ZERO,part.get_size()),Vector2i(at.round()))

static func limb(out: Image, texture: Image, a: Vector2, b: Vector2, width: float) -> void:
	var delta := b-a
	var length := maxf(1.0,delta.length())
	var forward := delta/length
	var side := Vector2(-forward.y,forward.x)
	var low := Vector2i((a.min(b)-Vector2.ONE*width).floor()).max(Vector2i.ZERO)
	var high := Vector2i((a.max(b)+Vector2.ONE*width).ceil()).min(out.get_size()-Vector2i.ONE)
	for y in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var point := Vector2(x+0.5,y+0.5)-a
			var u := point.dot(side)/width+0.5
			var v := point.dot(forward)/length
			if u < 0.0 or u >= 1.0 or v < 0.0 or v >= 1.0: continue
			var color := texture.get_pixel(mini(texture.get_width()-1,int(u*texture.get_width())),mini(texture.get_height()-1,int(v*texture.get_height())))
			if color.a > 0.5: out.set_pixel(x,y,color)

static func rotate(out: Image, texture: Image, grip: Vector2, at: Vector2, angle: float, scale: float) -> void:
	var radius := texture.get_size().length()*scale
	var low := Vector2i((at-Vector2.ONE*radius).floor()).max(Vector2i.ZERO)
	var high := Vector2i((at+Vector2.ONE*radius).ceil()).min(out.get_size()-Vector2i.ONE)
	for y in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var uv := (Vector2(x+0.5,y+0.5)-at).rotated(-angle)/scale+grip
			var point := Vector2i(uv.floor())
			if Rect2i(Vector2i.ZERO,texture.get_size()).has_point(point):
				var color := texture.get_pixelv(point)
				if color.a > 0.5: out.set_pixel(x,y,color)
