extends SceneTree
const Parts := preload("res://art/redesign/production/atlas_parts.gd")
const TYPES := ["sword","axe","dagger","abyss_blade","staff","wand","bow","hammer"]
const FIT := {"dagger":20,"wand":20,"staff":28,"bow":28,"abyss_blade":28}
func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://art/redesign/production/native")
	var sheet := Image.create(192,256,false,Image.FORMAT_RGBA8)
	for row in TYPES.size():
		var key: String = TYPES[row]
		var source := Parts.load_image("res://art/redesign/production/source/weapons/"+key+".png")
		if source == null:
			quit(1)
			return
		var frames := Parts.split(source,Vector2i(3,2))
		var maximum := Vector2i.ZERO
		for frame in frames:
			maximum.x = maxi(maximum.x,frame.get_width())
			maximum.y = maxi(maximum.y,frame.get_height())
		var fit := int(FIT.get(key,26))
		var scale := minf(float(fit)/maximum.x,float(fit)/maximum.y)
		for rarity in 6:
			var frame := frames[5 if key == "abyss_blade" else rarity].duplicate() as Image
			if not frame.get_used_rect().has_area():
				push_error("Нет оружия "+key+" / "+str(rarity))
				quit(1)
				return
			frame.resize(maxi(1,roundi(frame.get_width()*scale)),maxi(1,roundi(frame.get_height()*scale)),Image.INTERPOLATE_NEAREST)
			Parts.blit(sheet,frame,Vector2(rarity*32+(32-frame.get_width())/2.0,row*32+29-frame.get_height()))
		print("[art] Оружие ",key," · 6 редкостей")
	sheet.save_png("res://art/redesign/production/native/weapons.png")
	quit()
