extends RefCounted
## Черты размещаются на нативной сетке. Уменьшение мастер-листа не должно терять глаз или нос.
static func apply(image: Image, race: String, skin: Color, direction: int) -> Image:
	if direction == 1: return image
	var out:=image.duplicate() as Image
	var cx:=image.get_width()/2
	var ink:=Color("#343038")
	var ivory:=Color("#dfd8c3")
	var eye:=Color(1,0,1)
	for y in range(5,mini(12,image.get_height()-1)):
		for x in range(maxi(1,cx-4),mini(image.get_width()-1,cx+5)):
			if image.get_pixel(x,y).a<0.5: continue
			if image.get_pixel(x-1,y).a<0.5 or image.get_pixel(x+1,y).a<0.5: continue
			var factor:=0.82 if y>=10 or x>cx+1 else (1.12 if x<cx and y<9 else 1.0)
			out.set_pixel(x,y,Color(skin.r*factor,skin.g*factor,skin.b*factor,1))
	if direction == 0:
		for side in [-1,1]:
			var x: int=cx+side*2
			put(out,x,6,ink)
			put(out,x+side,6,ink)
			put(out,x+side,7,ink if race=="undead" else ivory)
			put(out,x,7,eye)
			if race=="undead": put(out,x,8,ink)
		put(out,cx,8,skin.lightened(0.12))
		put(out,cx+1,9,skin.darkened(0.28))
		put(out,cx-1,10,skin.darkened(0.38))
		put(out,cx,10,skin.darkened(0.38))
		if race=="orc":
			put(out,cx-3,10,ivory)
			put(out,cx+3,10,ivory)
		elif race=="felin":
			put(out,cx,9,Color("#80514c"))
			put(out,cx-3,9,skin.darkened(0.3))
			put(out,cx+3,9,skin.darkened(0.3))
	else:
		var x:=image.get_width()-4
		put(out,x-1,5,ink)
		put(out,x,5,ink)
		put(out,x+1,6,ink if race=="undead" else ivory)
		put(out,x,6,eye)
		put(out,x+1,8,skin.lightened(0.1))
		put(out,x,10,skin.darkened(0.35))
		if race=="orc": put(out,x+1,10,ivory)
	return out

static func put(image: Image, x: int, y: int, color: Color) -> void:
	if Rect2i(Vector2i.ZERO,image.get_size()).has_point(Vector2i(x,y)) and image.get_pixel(x,y).a>0.5:
		image.set_pixel(x,y,color)
