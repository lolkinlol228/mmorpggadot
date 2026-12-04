extends SceneTree
func _initialize(): call_deferred("run")
func run():
	await process_frame
	await process_frame
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1100,640)
	root.content_scale_size=Vector2i(1100,640)
	var sheet:=Image.new()
	sheet.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/redesign/rethink/native/grounded.png"))
	for i in 4:
		var origin:=Vector2((i%2)*550,(i/2)*310)
		var cell: int=[0,2,3,5][i]
		var label:=Label.new()
		label.text="cell "+str(cell)
		label.position=origin
		root.add_child(label)
		for x in range(16,33):
			var number:=Label.new()
			number.text=str(x)
			number.position=origin+Vector2(30+(x-16)*28,25)
			root.add_child(number)
		for y in range(6,15):
			var number:=Label.new()
			number.text=str(y)
			number.position=origin+Vector2(0,50+(y-6)*28)
			root.add_child(number)
			for x in range(16,33):
				var pixel:=ColorRect.new()
				pixel.color=sheet.get_pixel((cell%3)*48+x,(cell/3)*48+y)
				pixel.position=origin+Vector2(30+(x-16)*28,50+(y-6)*28)
				pixel.size=Vector2(26,26)
				root.add_child(pixel)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("D:/Projects/Actual/Player/qa/redesign-all-enemies/rethink/eye-grid-inspection.png")
	quit()
