extends SceneTree
## Враг из любого лагеря догоняет героя в любой доступной точке своей локации в обход деревьев,
## скал и воды: шаг тела как у врага на хосте, направление — host_nav.gd, время идёт как в игре.

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world: Node = root.get_node("World")
	var nav = load("res://scripts/host_nav.gd").new()
	nav.clock = 0
	seed(7)
	var stuck := []
	var camps: Array = world.zones.camps
	for n in 120:                                                   # враг из лагеря догоняет героя в любой точке локации
		var c: Dictionary = camps[n % camps.size()]
		var center := Vector2(c.x, c.y)
		var rect: Rect2 = world.region_rect(center)
		var a := center + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * float(c.r)
		var b := rect.position + Vector2(randf() * rect.size.x, randf() * rect.size.y)
		if world.blocked(a, 12.0) or world.blocked(b, 10.0) or a.distance_to(b) < 150.0:
			continue
		var g: AStarGrid2D = nav.grid(world.region_at(b))
		if g.is_point_solid(nav._cell(g, b)) or not nav.reachable(a, b):
			continue                                               # герой за рекой или в закутке, куда телу не пройти
		var e := {"pos": a}
		var steps := 0
		while e.pos.distance_to(b) > 20.0 and steps < 1500:
			var d: Vector2 = nav.dir(e, b, 7.5) * 132.0 / 30.0     # волк, 30 кадров в секунду
			var np: Vector2 = world.move(e.pos, d, 7.5)
			if np.distance_squared_to(e.pos) < 0.0001:              # как host_enemies._step: шаг вбок
				for side in [d.orthogonal(), -d.orthogonal()]:
					np = world.move(e.pos, side, 7.5)
					if np.distance_squared_to(e.pos) > 0.0001:
						break
			e.pos = np
			steps += 1
			nav.clock += 33                                        # 30 кадров в секунду
		checks += 1
		if e.pos.distance_to(b) > 40.0:                          # дошёл на расстояние удара
			failures += 1
			stuck.append("%s %s -> %s застрял у %s" % [c.kind, a.round(), b.round(), e.pos.round()])
	for s in stuck.slice(0, 8):
		print(s)
	print("OK: пути врагов — %d маршрутов" % checks if failures == 0 else "FAIL: застряли %d из %d" % [failures, checks])
	quit(int(failures > 0))
