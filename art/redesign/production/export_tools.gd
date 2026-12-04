extends SceneTree
const Parts=preload("res://art/redesign/production/atlas_parts.gd")
func _initialize():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	for config in [["coins",Vector2i(4,1),32,26],["tools",Vector2i(6,4),20,16]]:
		var grid: Vector2i=config[1]
		var cell: int=config[2]
		var limit: int=config[3]
		var source:=Parts.load_image("res://art/redesign/production/source/items/"+config[0]+".png")
		var frames:=Parts.split(source,grid)
		var sheet:=Image.create(grid.x*cell,grid.y*cell,false,Image.FORMAT_RGBA8)
		for i in frames.size():
			assert(frames[i].get_used_rect().has_area(),"Пустая монета/инструмент")
			var native:=Parts.fit(frames[i],Vector2i(limit,limit))
			Parts.blit(sheet,native,Vector2((i%grid.x)*cell+(cell-native.get_width())/2.0,(i/grid.x)*cell+(cell-native.get_height())/2.0))
		sheet.save_png("res://art/redesign/production/native/"+config[0]+".png")
		print("[art] ",config[0],": ",frames.size()," рисунков")
	quit()
