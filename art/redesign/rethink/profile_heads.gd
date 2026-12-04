extends RefCounted
## Переносим только перерисованный профиль головы, сохраняя исходное тело пиксель в пиксель.
const Parts=preload("res://art/redesign/production/atlas_parts.gd")
const SOURCE="res://art/redesign/rethink/source/grounded-profile.png"
const REGION=Rect2i(15,2,19,13)
static func apply(sheet: Image) -> void:
	if not FileAccess.file_exists(SOURCE): return
	var frames:=Parts.split(Parts.load_image(SOURCE),Vector2i(3,2))
	for sex in 2:
		var sprite:=Parts.fit(frames[sex*3+2],Vector2i(26,36))
		var cell:=Image.create(48,48,false,Image.FORMAT_RGBA8)
		Parts.blit(cell,sprite,Vector2((48-sprite.get_width())/2.0,38-sprite.get_height()))
		sheet.blit_rect(cell,REGION,Vector2i(96,sex*48)+REGION.position)
		# Два пикселя зрачка внутри нового лица: не используем старые координаты контура.
		for y in [10,11]:
			var at:=Vector2i(124,sex*48+y)
			var pupil:=Color("#252b30")
			pupil.a=sheet.get_pixelv(at).a
			sheet.set_pixelv(at,pupil)
