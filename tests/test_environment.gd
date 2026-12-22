extends SceneTree
## Стены города и знаки над местами: рисунки на месте, у каждой точки свой знак, проходы в стене свободны.
var ok := 0
var bad := 0


func _initialize() -> void:
	run.call_deferred()


func check(cond: bool, what: String) -> void:
	if cond:
		ok += 1
	else:
		bad += 1
		print("  FAIL: ", what)


func run() -> void:
	await process_frame
	var world = root.get_node("World")
	var Signs = load("res://scripts/signs.gd")
	var Walls = load("res://scripts/town_walls.gd")
	var names = JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/ui/signs.json"))
	check(names == Signs.ORDER, "порядок знаков как в картинке")
	check(Signs.SHEET.get_width() == names.size() * 17 and Signs.SHEET.get_height() == 40, "размер картинки знаков")
	var spots: Array = world.zones.interact + load("res://scripts/adventure_sites.gd").spots(world) + load("res://scripts/terrain_view.gd").spots()
	var vague := []
	for s in spots:
		check(Signs.icon(s) in Signs.ORDER, "знак для " + str(s.label))
		if Signs.icon(s) == "look" and not Signs.POINT.has(str(s.get("id", "")).get_slice(":", 1)):
			vague.append(s.label)
	check(vague.is_empty(), "без своего знака: " + str(vague))
	for p in world.props:
		check(p.k not in ["wall_h", "wall_v"], "старая стена убрана")
	for piece in Walls.PIECES + Walls.SIDES:
		for tail in [".png", "_shadow.png"]:
			check(ResourceLoader.exists(Walls.DIR + piece[0] + tail), piece[0] + tail)
	for way in [[Vector2(1020, 820), Vector2(1020, 880)], [Vector2(1220, 1025), Vector2(1270, 1025)], [Vector2(770, 1070), Vector2(820, 1070)]]:
		for i in 11:
			check(not world.blocked(way[0].lerp(way[1], i / 10.0), 5.0), "проход свободен " + str(way[0].lerp(way[1], i / 10.0)))
	for shut in [Vector2(900, 844), Vector2(1246, 900), Vector2(794, 900), Vector2(1020, 1177)]:
		check(world.blocked(shut, 5.0), "стена держит " + str(shut))
	print("[test_environment] ok=%d bad=%d" % [ok, bad])
	quit(1 if bad else 0)
