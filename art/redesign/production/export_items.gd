extends SceneTree
const Parts = preload("res://art/redesign/production/atlas_parts.gd")
func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var groups: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/redesign/production/inventory.json"))
	DirAccess.make_dir_recursive_absolute("res://art/redesign/production/native/items")
	for group in groups:
		var source := Parts.load_image("res://art/redesign/production/source/items/"+group.key+".png")
		if source == null:
			quit(1)
			return
		var frames := Parts.split(source,Vector2i(int(group.grid[0]),int(group.grid[1])))
		for i in group.items.size():
			if not frames[i].get_used_rect().has_area():
				push_error("Пустой предмет "+group.items[i].base)
				quit(1)
				return
			var part := Parts.fit(frames[i],Vector2i(26,26))
			var cell := Image.create(32,32,false,Image.FORMAT_RGBA8)
			Parts.blit(cell,part,Vector2((32-part.get_width())/2.0,(32-part.get_height())/2.0))
			cell.save_png("res://art/redesign/production/native/items/"+group.items[i].base+".png")
		print("[art] Предметы ",group.key,": ",group.items.size())
	quit()
