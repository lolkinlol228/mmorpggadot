extends SceneTree
## Жители: каждый путь по городу свободен, дела известны, слова помещаются в окно, у каждого есть дом.
const Day := preload("res://scripts/town_day.gd")
var ok := 0
var bad := 0


func check(v: bool, what: String) -> void:
	ok += int(v)
	bad += int(not v)
	if not v:
		print("FAIL ", what)


func _init() -> void:
	await process_frame
	var world = root.get_node("World")
	var g := Day.graph()
	for r in Day.ROADS:
		_clear(world, Day.NODES[r[0]], Day.NODES[r[1]], str(r))
	for id in Day.PLACES:
		check(Day.NODES.has(Day.PLACES[id][1]), "перекрёсток: " + id)
		check(g.get_point_path(0, Day.NODES.keys().find(Day.PLACES[id][1])).size() > 0, "дорога есть: " + id)
		_clear(world, Day.NODES[Day.PLACES[id][1]], Day.PLACES[id][0], id)
	var kinds: Dictionary = load("res://scripts/work_anim.gd").KINDS
	for who in Day.PEOPLE:
		var sleeps := false
		for part in who.day:
			for step in part[1]:
				check(Day.PLACES.has(step[0]), "%s: место %s" % [who.name, step[0]])
				check(step[2] in ["", "drill", "sleep"] or kinds.has(step[2]), "%s: дело %s" % [who.name, step[2]])
				check(step[2] in ["", "sleep"] or Day.PLACES[step[0]].size() == 3, "%s: не видно, над чем работает (%s)" % [who.name, step[0]])
				sleeps = sleeps or step[2] == "sleep"
			for line in part[2]:
				check(line.length() <= 200, "%s: длинно" % who.name)
		check(sleeps or who.day.size() == 3 and who.name in ["Лавр", "Рада"], who.name + " когда-то спит")
		for i in 96:
			check(Day.PLACES.has(Day.now(who, i / 96.0, 480.0)[0]), who.name + " всегда где-то есть")
	print("[test_town_day] ok=%d bad=%d" % [ok, bad])
	quit(1 if bad else 0)


func _clear(world, a: Vector2, b: Vector2, what: String) -> void:
	for i in 21:
		var at := a.lerp(b, i / 20.0)
		if world.blocked(at, 3.0):
			check(false, "проход закрыт: %s у %s" % [what, at])
			return
	check(true, "")
