extends SceneTree
## Враги доходят до цели в обход деревьев, скал и воды: случайные пары точек в каждой локации,
## шаг тела как у врага (World.move), направление — host_nav.gd.

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world: Node = root.get_node("World")
	var nav = load("res://scripts/host_nav.gd").new()
	seed(7)
	var stuck := []
	for region in ["meadow", "forest", "town", "cave", "arena"]:
		var rect: Rect2 = world.regions[region].rect
		var tries := 0
		var pairs := 0
		while pairs < 8 and tries < 2000:
			tries += 1
			var a := rect.position + Vector2(randf() * rect.size.x, randf() * rect.size.y)
			var b := rect.position + Vector2(randf() * rect.size.x, randf() * rect.size.y)
			if world.blocked(a, 10.0) or world.blocked(b, 10.0) or a.distance_to(b) < 200.0 or a.distance_to(b) > 600.0:
				continue
			if nav.path(a, b).is_empty() and not nav.clear(a, b, 7.5):
				continue                                           # точка в замкнутом кармане — пропускаем
			pairs += 1
			var e := {"pos": a}
			var steps := 0
			while e.pos.distance_to(b) > 20.0 and steps < 900:
				var d: Vector2 = nav.dir(e, b, 7.5)
				e.pos = world.move(e.pos, d * 132.0 / 30.0, 7.5)   # волк, 30 кадров в секунду
				steps += 1
				if steps % 4 == 0:
					e.erase("nav_until")                           # в тесте время не идёт — пересчёт чаще
			checks += 1
			if e.pos.distance_to(b) > 20.0:
				failures += 1
				stuck.append("%s %s -> %s застрял у %s" % [region, a.round(), b.round(), e.pos.round()])
	for s in stuck.slice(0, 8):
		print(s)
	print("OK: пути врагов — %d маршрутов" % checks if failures == 0 else "FAIL: застряли %d из %d" % [failures, checks])
	quit(int(failures > 0))
