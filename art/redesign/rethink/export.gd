extends SceneTree
const Parts=preload("res://art/redesign/production/atlas_parts.gd")
const EyeGrid=preload("res://art/redesign/rethink/eye_grid.gd")
const ProfileHeads=preload("res://art/redesign/rethink/profile_heads.gd")
func _initialize():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://art/redesign/rethink/native")
	for key in ["compact","grounded"]:
		var source:=Parts.load_image("res://art/redesign/rethink/source/"+key+".png")
		var frames:=Parts.split(source,Vector2i(3,2))
		var sheet:=Image.create(144,96,false,Image.FORMAT_RGBA8)
		for i in 6:
			var sprite:=Parts.fit(frames[i],Vector2i(26,36))
			Parts.blit(sheet,sprite,Vector2((i%3)*48+(48-sprite.get_width())/2.0,(i/3)*48+38-sprite.get_height()))
		if key=="grounded":
			EyeGrid.apply(sheet)
			ProfileHeads.apply(sheet)
		sheet.save_png("res://art/redesign/rethink/native/"+key+".png")
		print("[art] Проба ",key,": 36 px, оба пола и три поворота")
	quit()
