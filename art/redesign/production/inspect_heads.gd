extends SceneTree
const Templates=preload("res://art/redesign/production/character_templates.gd")
func _initialize():
	var templates:=Templates.new()
	var out:=Image.create(7*32,3*24,false,Image.FORMAT_RGBA8)
	out.fill(Color("#30473b"))
	var tones: Array=["light","pale","light","green","ash","mid","lime"]
	for i in 7:
		for d in 3:
			var head:=templates.head(templates.RACES[i],"m",tones[i],d)
			out.blend_rect(head,Rect2i(Vector2i.ZERO,head.get_size()),Vector2i(i*32+8,d*24+4))
	out.resize(1344,432,Image.INTERPOLATE_NEAREST)
	out.save_png("D:/Projects/Actual/Player/qa/redesign-all-enemies/heads-after.png")
	quit()
