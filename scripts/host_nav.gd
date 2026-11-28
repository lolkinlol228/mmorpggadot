extends RefCounted
## Хост: как врагу дойти до точки, не упираясь в деревья, скалы и воду.
## По каждой локации — сетка AStarGrid2D (клетка 16 px), занятые клетки берутся из World.blocked.
## Если путь по прямой свободен — враг идёт прямо; иначе — по найденному пути (пересчёт раз в 0,5 с
## или когда цель ушла). Сетка строится при первом обращении к локации.

const CELL := 16.0
const CLEARANCE := 9.0          # запас от препятствия для клетки сетки (радиус волка ~7,5)
const REPATH_MS := 500

var grids := {}                 # region id -> AStarGrid2D


func grid(region: String) -> AStarGrid2D:
	if grids.has(region):
		return grids[region]
	var r: Rect2 = World.regions[region].rect
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, ceili(r.size.x / CELL), ceili(r.size.y / CELL))
	g.cell_size = Vector2(CELL, CELL)
	g.offset = r.position + Vector2(CELL, CELL) * 0.5
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for x in g.region.size.x:
		for y in g.region.size.y:
			if World.blocked(g.offset + Vector2(x, y) * CELL, CLEARANCE):
				g.set_point_solid(Vector2i(x, y))
	grids[region] = g
	return g


## Направление (единичный вектор), в котором врагу e идти к точке goal. r — радиус врага.
func dir(e: Dictionary, goal: Vector2, r: float) -> Vector2:
	var from: Vector2 = e.pos
	if from.distance_to(goal) < 2.0:
		return Vector2.ZERO
	var now := Time.get_ticks_msec()
	if now < int(e.get("nav_until", 0)) and Vector2(e.get("nav_goal", goal)).distance_to(goal) < 24.0:
		return e.nav_dir                                   # решение держится 0,12 с — дешевле для хоста
	e.nav_dir = _decide(e, from, goal, r, now)
	e.nav_goal = goal
	e.nav_until = now + 120
	return e.nav_dir


func _decide(e: Dictionary, from: Vector2, goal: Vector2, r: float, now: int) -> Vector2:
	if clear(from, goal, r):
		e.erase("nav")
		return from.direction_to(goal)
	var nav: Dictionary = e.get("nav", {})
	if nav.is_empty() or now >= int(nav.at) or Vector2(nav.goal).distance_to(goal) > 32.0 or (nav.path as PackedVector2Array).is_empty():
		nav = {"path": path(from, goal), "goal": goal, "at": now + REPATH_MS}
		e.nav = nav
	var pts: PackedVector2Array = nav.path
	while pts.size() > 1 and (from.distance_to(pts[0]) < 10.0 or clear(from, pts[1], r)):
		pts.remove_at(0)                                   # срезает углы, если следующая точка видна
	nav.path = pts
	if pts.is_empty():
		return from.direction_to(goal)
	return from.direction_to(pts[0])


## Путь по сетке своей локации; пустой — если локаций разные или пути нет.
func path(from: Vector2, goal: Vector2) -> PackedVector2Array:
	var region: String = World.region_at(from)
	if region == "" or region != World.region_at(goal):
		return PackedVector2Array()
	var g := grid(region)
	var a := _free_cell(g, _cell(g, from))
	var b := _free_cell(g, _cell(g, goal))
	if a == Vector2i(-1, -1) or b == Vector2i(-1, -1):
		return PackedVector2Array()
	return g.get_point_path(a, b, true)


## Свободна ли прямая для тела радиуса r (проверка каждые 8 px).
func clear(a: Vector2, b: Vector2, r: float) -> bool:
	var n := ceili(a.distance_to(b) / 8.0)
	for i in range(1, n + 1):
		if World.blocked(a.lerp(b, float(i) / n), r):
			return false
	return true


func _cell(g: AStarGrid2D, p: Vector2) -> Vector2i:
	var c := Vector2i(((p - g.offset) / CELL).round())
	return c.clamp(Vector2i.ZERO, g.region.size - Vector2i.ONE)


## Ближайшая свободная клетка (враг или герой могут стоять у самого края препятствия).
func _free_cell(g: AStarGrid2D, c: Vector2i) -> Vector2i:
	if not g.is_point_solid(c):
		return c
	for ring in range(1, 4):
		for dx in range(-ring, ring + 1):
			for dy in range(-ring, ring + 1):
				var n := c + Vector2i(dx, dy)
				if g.is_in_boundsv(n) and not g.is_point_solid(n):
					return n
	return Vector2i(-1, -1)
