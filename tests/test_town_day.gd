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
	for way in Day.WAYS:
		for i in range(1, way.size()):
			_clear(world, way[i - 1], way[i], str(way[i]))
	for id in Day.PLACES:
		var near := g.get_closest_point(Day.PLACES[id][0])
		check(g.get_point_path(0, near).size() > 0, "дорога есть: " + id)
		_clear(world, g.get_point_position(near), Day.PLACES[id][0], id)
	# от площади можно дойти до каждой двери
	var doors: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/town_homes.json"))
	doors.merge({"house": {"door": -13}, "house_b": {"door": -26}, "house_c": {"door": -14}, "tavern": {"door": 0}, "forge": {"door": 0}, "watermill": {"door": -18}})
	var seen := {Vector2i(146, 150): true}
	var edge: Array = seen.keys()
	while not edge.is_empty():
		var at: Vector2i = edge.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to: Vector2i = at + d
			if not seen.has(to) and Rect2i(2, 2, 400, 234).has_point(to) and not world.blocked(Vector2(to * 6), 5.0):
				seen[to] = true
				edge.append(to)
	for p in world.props:
		if doors.has(p.k) and world.region_at(Vector2(p.x, p.y)) == "town":
			var door := Vector2i(roundi((p.x + float(doors[p.k].door)) / 6.0), ceili((p.y + 9.0) / 6.0))
			check(seen.has(door) or seen.has(door + Vector2i.DOWN), "к двери не подойти: %s %s" % [p.k, Vector2(p.x, p.y)])
	for v in Day.VISITS:
		for id in v[3]:
			check(Day.PLACES.has(id), "встреча: место " + id)
		for talk in v[4]:
			for line in talk:
				check(line[1].length() <= 75, "реплика коротка: " + line[1])
		for who in v[2]:
			var man: Dictionary = Day.PEOPLE.filter(func(p): return p.name == who)[0]
			check(Day.now(man, v[0] + 0.002, 480.0)[3] == Day.VISITS.find(v), "%s приходит на встречу %s" % [who, v[0]])
			check(Day.now(man, v[0] + float(v[1]) / 480.0 + 0.002, 480.0)[1] != "sleep", "%s не засыпает сразу после разговора" % who)
	var kinds: Dictionary = load("res://scripts/work_anim.gd").KINDS
	for who in Day.PEOPLE:
		var sleeps := false
		for part in who.day:
			for step in part[1]:
				check(Day.PLACES.has(step[0]), "%s: место %s" % [who.name, step[0]])
				check(step[2] in ["", "drill", "sleep"] or kinds.has(step[2]), "%s: дело %s" % [who.name, step[2]])
				check(step[2] in ["", "sleep"] or Day.PLACES[step[0]].size() == 2, "%s: не видно, над чем работает (%s)" % [who.name, step[0]])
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
