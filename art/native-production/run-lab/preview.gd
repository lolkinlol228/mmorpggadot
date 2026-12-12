extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var baker=load("res://scripts/native_human_baker.gd")
	var look=load("res://scripts/char_baker.gd").DEFAULT_LOOK
	var armor={"body":root.get_node("Items").make("armor",0,"",false)}
	var reference=baker.bake(armor,look).get_image()
	var path="res://art/native-production/run-lab/"
	var sheet=Image.create(640,240,false,Image.FORMAT_RGBA8)
	var keys=Image.create(360,270,false,Image.FORMAT_RGBA8)
	keys.fill(Color("#384838"))
	for row in 3:
		var head=baker.head(look,{},row)
		if OS.get_cmdline_user_args().has("--heads"):
			var sprite=head[1].duplicate()
			baker.stamp(sprite,head[0],Vector2i.ZERO)
			sprite.save_png(path+"head%d.png"%row)
			continue
		for i in 8:
			var body=Image.load_from_file(path+"renders/"+["down","up","right"][row]+str(i+1)+".png")
			body.convert(Image.FORMAT_RGBA8)
			var tile=Image.create(80,80,false,Image.FORMAT_RGBA8)
			var at=Vector2i(8+(2 if row==2 else 0),[8,9,8,7][i%4]+[1,0,0][row])
			baker.stamp(tile,head[1],at)
			for y in range(1,79):
				for x in range(1,79):
					if body.get_pixel(x,y).a>0:
						for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
							tile.set_pixelv(Vector2i(x,y)+offset,Color("#1b1821"))
			baker.stamp(tile,body,Vector2i.ZERO)
			baker.stamp(tile,head[0],at)
			sheet.blit_rect(tile,Rect2i(0,0,80,80),Vector2i(i*80,row*80))
			keys.blend_rect(reference,Rect2i((10+i)*80+18,row*80+14,45,45),Vector2i(i*45,row*90))
			keys.blend_rect(tile,Rect2i(18,14,45,45),Vector2i(i*45,row*90+45))
	if OS.get_cmdline_user_args().has("--heads"):
		quit()
		return
	sheet.save_png(path+"stride.png")
	keys.resize(1440,1080,Image.INTERPOLATE_NEAREST)
	keys.save_png(path+"keys.png")
	quit()
