extends SceneTree
func _initialize(): call_deferred("run")
func run():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var items = root.get_node("Items")
	var records := []
	for base in items.BASES:
		var b: Dictionary = items.BASES[base]
		records.append({"base":base,"name":b.name,"slot":b.slot,"art":items.art_base(base),"unique":bool(b.get("unique",false)),"relic":bool(b.get("relic",false))})
	var manifest := {"items":records,"characters":JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/char/char.json"))}
	var file := FileAccess.open("res://art/redesign/production/manifest.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest,"  "))
	print("[art] Полный список: ",records.size()," предметов, ",manifest.characters.races.size()," рас")
	quit()
