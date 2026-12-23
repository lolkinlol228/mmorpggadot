extends SceneTree
## Ищет места, запертые одними деревьями, и прорубает к ним кратчайшую просеку.
## Запуск после terrain.py: godot --path . --headless --script res://art/terrain/cuts.gd
const ENTRY := {"meadow": Vector2(800, 5030), "forest": Vector2(1770, 2260), "highlands": Vector2(4110, 1240), "burnt": Vector2(2100, 3075), "swamp": Vector2(4830, 2158), "tract": Vector2(7740, 3246), "cross": Vector2(6720, 4268), "sands": Vector2(7200, 5700), "sunken": Vector2(3500, 5230), "sky": Vector2(6600, 1270), "foundry": Vector2(330, 1680)}
const OUT := "res://assets/custom/world/cuts.json"
const SIDES := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var world: Node = root.get_node("World")
	var Land = load("res://scripts/terrain.gd")
	var Nav = load("res://scripts/host_nav.gd")
	var real: Dictionary = world._grid
	Land.bare = true
	var empty = load("res://scripts/world_data.gd").new()
	root.add_child(empty)
	Land.bare = false
	Land.dead = {}
	var cuts := {}
	var dead := {}
	if FileAccess.file_exists(OUT):
		for c in JSON.parse_string(FileAccess.get_file_as_string(OUT)).cut:
			cuts[Vector2i(int(c[0]), int(c[1]))] = true
	for id in ENTRY:
		var nav = Nav.new()
		var g: AStarGrid2D = nav.grid(id)
		world._grid = empty._grid
		var hard: AStarGrid2D = Nav.new().grid(id)
		world._grid = real
		var start: Vector2i = nav._free_cell(g, nav._cell(g, ENTRY[id]))
		var open := fill(g, start)
		var landings := {}
		var points := []
		var skip := {}
		for c in open:
			for i in 8:
				var to: Vector2 = Land.jump(world, g.offset + Vector2(c) * 16.0, Vector2.from_angle(TAU * i / 8.0))
				if to != Vector2.INF:
					points.append(to)
					var cell: Vector2i = nav._cell(g, to)
					if g.is_point_solid(cell):                 # у самого ствола: важна клетка рядом
						for q in near(cell, 2):
							if g.is_in_boundsv(q) and not g.is_point_solid(q):
								cell = q
								break
					landings[cell] = true
		var done := 0
		var left := 0
		for x in g.region.size.x:
			for y in g.region.size.y:
				var c := Vector2i(x, y)
				if open.has(c) or skip.has(c) or (g.is_point_solid(c) and not landings.has(c)):
					continue
				var pocket := fill(g, c) if not g.is_point_solid(c) else {c: true}
				if world.exits.any(func(e): return e.locked and e.rect.grow(30).has_point(g.offset + Vector2(c) * 16.0)):
					continue                                # за завалом и должно быть закрыто
				if pocket.size() < 5 and not landings.has(c):
					continue
				var way := path(g, hard, c, open)
				if way.is_empty():
					left += pocket.size()
					for q in pocket:
						var d: Vector2 = g.offset + Vector2(q) * 16.0
						for i in 9:
							dead[Land.key(d + Vector2(i % 3 - 1, i / 3 - 1) * 8.0)] = true
						skip[q] = true
				for w in way:
					if g.is_point_solid(w):
						var at: Vector2 = g.offset + Vector2(w) * 16.0
						for p in world.props:
							if p.k in Land.SOFT and absf(p.x - at.x) < (34.0 if p.k in ["rock", "log"] else 24.0) and absf(p.y - 3 - at.y) < 24.0:
								cuts[Vector2i(roundi(p.x), roundi(p.y))] = true
					open[w] = true
				if not way.is_empty():
					done += 1
					open.merge(pocket)
		for to in points:                              # отсюда не уйти — прыгать сюда нельзя
			if not near(nav._cell(g, to), 2).any(func(q): return open.has(q)):
				for i in 9:
					dead[Land.key(to + Vector2(i % 3 - 1, i / 3 - 1) * 8.0)] = true
		print("%s: просек %d, за скалой или водой клеток %d" % [id, done, left])
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"cut": cuts.keys().map(func(v): return [v.x, v.y]), "dead": dead.keys().map(func(v): return [v.x, v.y])}))
	f.close()
	print("срублено всего: %d" % cuts.size())
	quit()


func near(c: Vector2i, r: int) -> Array:
	var out := []
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			out.append(c + Vector2i(x, y))
	out.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
	return out


func fill(g: AStarGrid2D, start: Vector2i) -> Dictionary:
	var seen := {start: true}
	var queue := [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in SIDES:
			var q: Vector2i = c + d
			if g.is_in_boundsv(q) and not seen.has(q) and not g.is_point_solid(q):
				seen[q] = true
				queue.append(q)
	return seen


## Волна: свободная клетка стоит 1, клетка с деревом 5, скала и вода закрыты.
func path(g: AStarGrid2D, hard: AStarGrid2D, from: Vector2i, goal: Dictionary) -> Array:
	var rings := {0: [from]}
	var came := {from: from}
	var cost := {from: 0}
	for step in 240:
		for c in rings.get(step, []):
			if cost[c] != step:
				continue
			if goal.has(c):
				var way := [c]
				while came[c] != c:
					c = came[c]
					way.append(c)
				return way
			for d in SIDES:
				var q: Vector2i = c + d
				if not g.is_in_boundsv(q) or hard.is_point_solid(q):
					continue
				var n: int = step + (5 if g.is_point_solid(q) else 1)
				if n < int(cost.get(q, 9999)):
					cost[q] = n
					came[q] = c
					if not rings.has(n):
						rings[n] = []
					rings[n].append(q)
	return []
