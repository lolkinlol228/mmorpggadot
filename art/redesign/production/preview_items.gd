extends SceneTree
const Parts = preload("res://art/redesign/production/atlas_parts.gd")
const WEAPONS = ["sword","axe","dagger","abyss_blade","staff","wand","bow","hammer"]
func _initialize():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/redesign/production/manifest.json"))
	var weapons:=Parts.load_image("res://art/redesign/production/native/weapons.png")
	var out:=Image.create(9*40,9*40,false,Image.FORMAT_RGBA8)
	out.fill(Color("#283c34"))
	for i in manifest.items.size():
		var item: Dictionary=manifest.items[i]
		var index:=WEAPONS.find(item.base)
		var image:=weapons.get_region(Rect2i(2*32,index*32,32,32)) if index>=0 else Parts.load_image("res://art/redesign/production/native/items/"+item.base+".png")
		Parts.blit(out,image,Vector2((i%9)*40+4,(i/9)*40+4))
	out.resize(1080,1080,Image.INTERPOLATE_NEAREST)
	out.save_png("D:/Projects/Actual/Player/qa/redesign-all-enemies/all-items.png")
	quit()
