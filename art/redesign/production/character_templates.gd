extends RefCounted
const Parts := preload("res://art/redesign/production/atlas_parts.gd")
const ROOT := "res://art/redesign/production/source/characters/"
const RACES := ["human","elf","dwarf","orc","undead","felin","goblin"]
const STYLES := ["short","long","tail","spiky","braid","bob","bun","mohawk","tufts","topknot","wisps","crop","slick","straight","ears"]
const BEARDS := ["full","moustache","stubble","goatee","braided"]
const SKIN := {"light":Color8(222,166,118),"mid":Color8(178,121,87),"dark":Color8(112,77,58),"pale":Color8(207,199,186),"green":Color8(126,154,94),"olive":Color8(143,148,86),"moss":Color8(91,128,80),"ash":Color8(153,154,150),"bluish":Color8(137,153,171),"lime":Color8(166,181,91),"khaki":Color8(154,153,94),"greygreen":Color8(125,148,108)}
const HAIR := {"brown":Color8(112,72,46),"black":Color8(50,46,60),"blond":Color8(219,185,112),"red":Color8(173,82,49),"white":Color8(206,208,211)}
var sources := {}
var cache := {}

func _init() -> void:
	for spec in [["race_heads",Vector2i(6,7)],["outfit_masters",Vector2i(6,4)],["hair_masters",Vector2i(9,5)],["headgear_masters",Vector2i(3,3)],["beard_masters",Vector2i(3,5)],["tail_masters",Vector2i(3,1)]]:
		var image := Parts.load_image(ROOT+spec[0]+".png")
		if image != null: sources[spec[0]] = Parts.split(image,spec[1])

func full(outfit: String, sex: String, direction: int) -> Image:
	var key := "full/"+outfit+sex+str(direction)
	if not cache.has(key):
		var row := ["tunic","jerkin","armor","robe"].find(outfit)
		var index := maxi(0,row)*6+(3 if sex == "f" else 0)+direction
		var part := Parts.fit(sources.outfit_masters[index],Vector2i(22,32))
		var image := Image.create(48,48,false,Image.FORMAT_RGBA8)
		Parts.blit(image,part,Vector2((48-part.get_width())/2.0,38-part.get_height()))
		cache[key] = image
	return cache[key]

func skin(image: Image, tone: String) -> Image:
	var result := image.duplicate() as Image
	var base: Color = SKIN.get(tone,SKIN.light)
	var average := 0.0
	var count := 0
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x,y)
			var light := (c.r+c.g+c.b)/3.0
			if c.a > 0.5 and light > 0.25:
				average += light
				count += 1
	average = maxf(0.3,average/maxi(1,count))
	for y in result.get_height():
		for x in result.get_width():
			var c := result.get_pixel(x,y)
			if c.a < 0.5: continue
			var light := (c.r+c.g+c.b)/3.0
			if c.r > 0.5 and c.b > 0.5 and c.g < 0.4:
				c = Color(1,0,1)
			elif light < 0.23:
				c = Color("#29282d")
			elif y > result.get_height()*0.5 and light > 0.82 and absf(c.r-c.b) < 0.16:
				c = Color("#e0d4ba")
			else:
				var ratio := light/average
				var factor := 0.65 if ratio < 0.8 else (0.9 if ratio < 1.05 else 1.15)
				c = Color(minf(1.0,base.r*factor),minf(1.0,base.g*factor),minf(1.0,base.b*factor),1)
			result.set_pixel(x,y,c)
	return result

func recolor_hair(image: Image, color: String) -> Image:
	var result := image.duplicate() as Image
	var base: Color = HAIR.get(color,HAIR.brown)
	for y in result.get_height():
		for x in result.get_width():
			var c := result.get_pixel(x,y)
			if c.a < 0.5: continue
			var light := (c.r+c.g+c.b)/3.0
			var factor := 0.48 if light < 0.2 else (0.75 if light < 0.32 else (1.0 if light < 0.45 else 1.3))
			result.set_pixel(x,y,Color(minf(1.0,base.r*factor),minf(1.0,base.g*factor),minf(1.0,base.b*factor),1))
	return result

func head(race: String, sex: String, tone: String, direction: int) -> Image:
	var key := "head/"+race+sex+tone+str(direction)
	if not cache.has(key):
		var index := RACES.find(race)*6+(3 if sex == "f" else 0)+direction
		var source: Image = sources.race_heads[index]
		var image := skin(Parts.fit(source,Vector2i(12,13)),tone)
		if direction != 1:
			# Вниз/вбок радужка остаётся отдельным цветовым ключом настройки героя.
			var points := [Vector2(-2,2),Vector2(2,2)] if direction == 0 else [Vector2(3,0)]
			for point in points:
				var expected: Vector2 = Vector2(image.get_size())*0.5+point
				var best := Vector2i(-1,-1)
				var distance := INF
				for y in range(maxi(0,int(expected.y)-1),mini(image.get_height(),int(expected.y)+2)):
					for x in range(maxi(0,int(expected.x)-1),mini(image.get_width(),int(expected.x)+2)):
						var c := image.get_pixel(x,y)
						if c.a < 0.5: continue
						var d := Vector2(x,y).distance_squared_to(expected)+(c.r+c.g+c.b)*0.8
						if d < distance:
							distance = d
							best = Vector2i(x,y)
				if best.x >= 0: image.set_pixelv(best,Color(1,0,1))
		cache[key] = image
	return cache[key]

func hair(style: String, color: String, direction: int, back: bool) -> Image:
	var key := "hair/"+style+color+str(direction)+str(back)
	if cache.has(key): return cache[key]
	if style == "bald" or not STYLES.has(style) or (back and not style in ["long","tail","braid","bob","bun","topknot"]):
		return Image.create(1,1,false,Image.FORMAT_RGBA8)
	var maximum := Vector2i(14,23 if style in ["long","tail","braid"] else (16 if style in ["bob","bun","topknot"] else 12))
	var image := recolor_hair(Parts.fit(sources.hair_masters[STYLES.find(style)*3+direction],maximum),color)
	if not back and direction != 1:
		for y in image.get_height():
			for x in image.get_width():
				var dx := x-image.get_width()*0.5
				if y >= 8 and (absf(dx)<3.5 if direction == 0 else dx>=2.0):
					image.set_pixel(x,y,Color.TRANSPARENT)
	cache[key] = image
	return image

func beard(style: String, color: String, direction: int) -> Image:
	if direction == 1 or not BEARDS.has(style): return Image.create(1,1,false,Image.FORMAT_RGBA8)
	var key := "beard/"+style+color+str(direction)
	if not cache.has(key):
		var h := 18 if style == "braided" else (3 if style == "moustache" else (6 if style == "stubble" else (8 if style == "goatee" else 10)))
		cache[key] = recolor_hair(Parts.fit(sources.beard_masters[BEARDS.find(style)*3+direction],Vector2i(14,h)),color)
	return cache[key]

func headgear(kind: String, direction: int) -> Image:
	var key := "hat/"+kind+str(direction)
	if not cache.has(key):
		var row := ["helm","hood","dawn_crown"].find(kind)
		var image := Parts.fit(sources.headgear_masters[row*3+direction],Vector2i(16,8 if row == 2 else 16))
		if row < 2 and direction != 1:
			for y in image.get_height():
				for x in image.get_width():
					var dx := x-image.get_width()*0.5
					if y >= 5 and y < 13 and (absf(dx)<3.5 if direction == 0 else dx>=2.0):
						image.set_pixel(x,y,Color.TRANSPARENT)
		cache[key] = image
	return cache[key]

func tail(color: String, direction: int) -> Image:
	var key := "tail/"+color+str(direction)
	if not cache.has(key): cache[key] = recolor_hair(Parts.fit(sources.tail_masters[direction],Vector2i(16,18)),color)
	return cache[key]
