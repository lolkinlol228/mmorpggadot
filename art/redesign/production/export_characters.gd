extends SceneTree
const Renderer = preload("res://art/redesign/production/character_renderer.gd")
const Rig = preload("res://scripts/hero_pose.gd")
const OUT = "res://assets/custom/char_v2/"
var meta: Dictionary
func spec_for(name: String) -> Dictionary:
	var spec := {"sex":"m"}
	var bits := name.split("_")
	if bits[0] in ["hair","hairb","beard"]:
		spec.merge({"layer":"hair_back" if bits[0] == "hairb" else bits[0],"style":bits[1],"color":bits[2]})
	elif bits[0] in ["ears","tail"]:
		spec.merge({"layer":bits[0],"color":bits[1]})
	elif bits[0] == "marks":
		spec.merge({"layer":"marks","style":bits[1]})
	elif bits[0] in ["m","f"]:
		spec.sex=bits[0]
		if bits[1] == "head":
			spec.merge({"layer":"head","race":bits[2],"tone":bits[3]})
		elif bits[1] == "hands":
			spec.merge({"layer":"hands_back" if bits[2] == "back" else "hands","tone":bits[-1]})
		elif bits[1] == "body":
			spec.layer=name.substr(7)
		else:
			for gear: String in meta.gear:
				var prefix: String = spec.sex+"_"+gear+"_"
				if name.begins_with(prefix):
					var rest := name.trim_prefix(prefix).rsplit("_r",true,1)
					spec.merge({"gear":gear,"layer":rest[0],"rarity":int(rest[1])})
					break
	return spec
func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	for key in ["race_heads","outfit_masters","hair_masters","headgear_masters","beard_masters","tail_masters"]:
		if not FileAccess.file_exists("res://art/redesign/production/source/characters/"+key+".png"):
			push_error("Сначала подготовьте мастер-лист "+key)
			quit(1)
			return
	meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/char/char.json"))
	var files: Array[String] = []
	for file in DirAccess.get_files_at("res://assets/custom/char/"):
		if file.ends_with(".png"): files.append(file.get_basename())
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/redesign/production/manifest.json"))
	for item in manifest.items:
		if item.relic and item.slot == "weapon":
			meta.gear[item.base]=["weapon_back","weapon"]
			for sex in ["m","f"]:
				for layer in ["weapon_back","weapon"]:
					for rarity in 6: files.append("%s_%s_%s_r%d" % [sex,item.base,layer,rarity])
	DirAccess.make_dir_recursive_absolute(OUT)
	var renderer := Renderer.new()
	var count := 0
	for file in files:
		var spec := spec_for(file)
		if not spec.has("layer"):
			push_error("Неизвестный слой "+file)
			quit(1)
			return
		var sheet := Image.create(Rig.COUNT*48,144,false,Image.FORMAT_RGBA8)
		for d in 3:
			for frame in Rig.COUNT:
				sheet.blit_rect(renderer.render(spec,d,frame),Rect2i(0,0,48,48),Vector2i(frame*48,d*48))
		sheet.save_png(OUT+file+".png")
		count+=1
		if count%50 == 0: print("[art] Слои героя ",count,"/",files.size())
	meta.frames=Rig.COUNT
	FileAccess.open(OUT+"char.json",FileAccess.WRITE).store_string(JSON.stringify(meta,"\t"))
	print("[art] Герои: ",count," слоёв × ",Rig.COUNT," фаз × 3 поворота")
	quit()
