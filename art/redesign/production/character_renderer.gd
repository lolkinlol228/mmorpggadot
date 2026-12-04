extends RefCounted
const Parts := preload("res://art/redesign/production/atlas_parts.gd")
const Rig := preload("res://scripts/hero_pose.gd")
const Templates := preload("res://art/redesign/production/character_templates.gd")
const WEAPONS := ["sword","axe","dagger","abyss_blade","staff","wand","bow","hammer"]
const LENGTH := {"sword":11.0,"axe":11.0,"dagger":7.0,"abyss_blade":12.5,"staff":14.0,"wand":7.0,"bow":9.0,"hammer":11.0}
const TRIM := [Color("#a17b50"),Color("#879876"),Color("#548898"),Color("#8d779b"),Color("#d6ae64"),Color("#795057")]
var templates := Templates.new()
var weapons: Image
var aliases := {}
var cache := {}

func _init() -> void:
	weapons = Parts.load_image("res://art/redesign/production/native/weapons.png")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/redesign/production/manifest.json"))
	for item in manifest.items:
		aliases[item.base] = item.art

func _patch(outfit: String, sex: String, d: int, rect: Rect2i) -> Image:
	return templates.full(outfit,sex,d).get_region(rect)

func _trim(image: Image, rarity: int) -> Image:
	var result := image.duplicate() as Image
	for y in result.get_height():
		for x in result.get_width():
			var c := result.get_pixel(x,y)
			if c.a > 0.5 and c.r > 0.65 and c.g > 0.5 and c.b < 0.42 and c.r > c.g*1.1:
				var trim: Color = TRIM[rarity]
				result.set_pixel(x,y,Color(trim.r,trim.g,trim.b,1))
	return result

func _hand(tone: String) -> Image:
	var key := "hand/"+tone
	if not cache.has(key):
		var image := Image.create(3,3,false,Image.FORMAT_RGBA8)
		var base: Color = Templates.SKIN.get(tone,Templates.SKIN.light)
		for point in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(2,1),Vector2i(1,2)]:
			var factor := 1.15 if point.x+point.y < 2 else (0.7 if point.x+point.y > 2 else 1.0)
			image.set_pixelv(point,Color(minf(1.0,base.r*factor),minf(1.0,base.g*factor),minf(1.0,base.b*factor),1))
		cache[key] = image
	return cache[key]

func _weapon(base: String, rarity: int) -> Image:
	var key := "weapon/"+base+str(rarity)
	if cache.has(key): return cache[key]
	var path := "res://art/redesign/production/native/items/"+base+".png"
	var image: Image
	if not WEAPONS.has(base) and FileAccess.file_exists(path):
		image = Parts.load_image(path)
	else:
		var row := WEAPONS.find(str(aliases.get(base,base)))
		image = weapons.get_region(Rect2i((5 if base == "abyss_blade" else rarity)*32,maxi(0,row)*32,32,32))
	cache[key] = image
	return image

func _grip(image: Image, expected: Vector2) -> Vector2:
	# Исходные рукояти слегка различаются. Хват должен лежать на материале, а не в воздухе.
	var best := expected
	var distance := INF
	for y in range(maxi(0,int(expected.y)-6),mini(32,int(expected.y)+7)):
		for x in range(maxi(0,int(expected.x)-6),mini(32,int(expected.x)+7)):
			if image.get_pixel(x,y).a < 0.5: continue
			var point := Vector2(x+0.5,y+0.5)
			var d := point.distance_squared_to(expected)
			if d < distance:
				distance=d
				best=point
	return best

func render(spec: Dictionary, d: int, f: int) -> Image:
	var out := Image.create(48,48,false,Image.FORMAT_RGBA8)
	var sex: String = spec.get("sex","m")
	var layer: String = spec.layer
	var gear: String = spec.get("gear","")
	var rarity := int(spec.get("rarity",0))
	var g := Rig.pose(d,f,sex)
	var outfit := gear if gear in ["jerkin","armor","robe"] else "tunic"
	if layer == "head":
		var head := templates.head(spec.race,sex,spec.tone,d)
		Parts.blit(out,head,g.head-Vector2(head.get_size())*0.5)
	elif layer in ["hands","hands_back"]:
		var hand := _hand(spec.tone)
		if d == 2:
			Parts.blit(out,hand,(g.hand_back if layer == "hands_back" else g.hand)-Vector2(1,1))
		elif layer == "hands":
			Parts.blit(out,hand,g.hand_back-Vector2(1,1))
			Parts.blit(out,hand,g.hand-Vector2(1,1))
	elif layer == "torso":
		var body := _trim(_patch(outfit,sex,d,Rect2i(19,20,10,10)),rarity)
		body.resize(11 if sex == "f" else 12,10,Image.INTERPOLATE_NEAREST)
		Parts.blit(out,body,g.torso-Vector2(body.get_width()*0.5,0))
	elif layer == "skirt":
		var part := _trim(_patch("robe",sex,d,Rect2i(16,29,16,8)),rarity)
		Parts.blit(out,part,Vector2(g.torso.x-8,29))
	elif layer in ["arms_front","arms_back"]:
		for side in 2:
			if (d == 2 and side != (0 if layer == "arms_back" else 1)) or (d != 2 and layer == "arms_back"): continue
			var source_rect := Rect2i(25 if side == 1 else 22,21,3,5) if d == 2 else Rect2i(29 if side == 1 else 17,21,3,5)
			var texture := _trim(_patch(outfit,sex,d,source_rect),rarity)
			var end: Vector2 = g.hand if side == 1 else g.hand_back
			Parts.limb(out,texture,g.shoulders[side],end-Vector2(0,0.7),3.0)
	elif layer == "legs":
		for side in 2:
			var texture := _patch("tunic",sex,d,Rect2i(20 if side == 0 else 25,30,3,5))
			Parts.limb(out,texture,g.legs[side],g.feet[side]-Vector2(0,2),3.0)
	elif layer == "feet":
		var boot := _trim(_patch("armor" if gear == "boots" else "tunic",sex,d,Rect2i(19,35,5,3)),rarity)
		for side in 2:
			Parts.blit(out,boot,g.feet[side]-Vector2(2,2))
	elif layer in ["weapon","weapon_back"]:
		if layer != ("weapon_back" if d == 1 else "weapon"): return out
		var art: String = aliases.get(gear,gear)
		var image := _weapon(gear,rarity)
		var grip := Vector2(9,23)
		var angle: float = deg_to_rad(float(g.angle)+45.0)
		var scale := float(LENGTH.get(art,11.0))/21.0
		if art == "bow":
			grip = Vector2(16,16)
			angle = deg_to_rad(float(g.angle))
			scale = 0.65
		Parts.rotate(out,image,_grip(image,grip),g.hand,angle,scale)
	elif layer in ["hair","hair_back"]:
		var image := templates.hair(spec.style,spec.color,d,layer == "hair_back")
		Parts.blit(out,image,g.head-Vector2(image.get_width()*0.5,8))
	elif layer == "beard":
		var image := templates.beard(spec.style,spec.color,d)
		Parts.blit(out,image,g.head+Vector2(-image.get_width()*0.5,3))
	elif layer == "ears":
		var image := templates.hair("ears",spec.color,d,false).duplicate() as Image
		for y in image.get_height():
			for x in image.get_width():
				if y>=7 or (x>=4 and x<image.get_width()-4): image.set_pixel(x,y,Color.TRANSPARENT)
		Parts.blit(out,image,g.head-Vector2(image.get_width()*0.5,9))
	elif layer == "tail":
		var image := templates.tail(spec.color,d)
		var angle := sin(float(f-Rig.WALK)*TAU/8.0)*0.1 if f >= Rig.WALK and f < Rig.SLASH else 0.0
		Parts.rotate(out,image,Vector2(image.get_width()*0.5,image.get_height()-1),Vector2(24,29),angle,1.0)
	elif layer in ["headgear","hat"]:
		var image := _trim(templates.headgear(gear,d),rarity) if gear != "dawn_crown" else templates.headgear(gear,d)
		Parts.blit(out,image,g.head-Vector2(image.get_width()*0.5,12 if gear == "dawn_crown" else 8))
	elif layer == "marks":
		_marks(out,spec.style,d,g.head)
	return out

func _marks(out: Image, style: String, d: int, head: Vector2) -> void:
	if d == 1: return
	var origin := Vector2i((head+Vector2(-3 if d == 0 else 3,1)).round())
	var color := Color("#624b36")
	var points: Array[Vector2i] = []
	match style:
		"scar": points.assign([Vector2i(0,-1),Vector2i(1,0),Vector2i(1,1)])
		"freckles": points.assign([Vector2i(0,1),Vector2i(2,2),Vector2i(5,1)])
		"warpaint": points.assign([Vector2i(0,0),Vector2i(1,0),Vector2i(4,0),Vector2i(5,0)]); color=Color("#7b4f43")
		"leafmark": points.assign([Vector2i(2,-3),Vector2i(3,-2),Vector2i(2,-1)]); color=Color("#3d604a")
		"soot": points.assign([Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(4,1)]); color=Color("#34343e")
		"runes": points.assign([Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]); color=Color("#548898")
		"tribal": points.assign([Vector2i(0,0),Vector2i(0,1),Vector2i(0,2),Vector2i(2,1)])
		"stitches": points.assign([Vector2i(0,2),Vector2i(1,2),Vector2i(2,2),Vector2i(1,1),Vector2i(1,3)])
		"bones": points.assign([Vector2i(0,1),Vector2i(1,1),Vector2i(4,1),Vector2i(5,1)]); color=Color("#e0d4ba")
		"whiskers": points.assign([Vector2i(0,2),Vector2i(1,2),Vector2i(4,2),Vector2i(5,2)])
		"stripes": points.assign([Vector2i(0,0),Vector2i(0,1),Vector2i(5,0),Vector2i(5,1)])
		"earrings": points.assign([Vector2i(-2,0),Vector2i(-2,1)]); color=Color("#d6ae64")
	for point in points:
		var at := origin+point
		if Rect2i(0,0,48,48).has_point(at): out.set_pixelv(at,color)
