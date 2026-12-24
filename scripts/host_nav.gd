extends RefCounted
## Хост: как врагу дойти до точки, не упираясь в деревья, скалы и воду.
## По каждой локации — сетка AStarGrid2D (клетка 16 px), занятые клетки берутся из World.blocked.
## Если путь по прямой свободен — враг идёт прямо; иначе — по найденному пути (пересчёт раз в 0,5 с
## или когда цель ушла). Сетка строится при первом обращении к локации.

const CELL := 16.0
const CLEARANCE := 9.0          # запас от препятствия для клетки сетки (радиус волка ~7,5)
const REPATH_MS := 500

var grids := {}                 # region id -> AStarGrid2D
var building := {}              # region id -> [сетка, готовых колонок]
var clock := -1                 # тесты двигают время сами; -1 — реальные часы


func _now() -> int:
	return clock if clock >= 0 else Time.get_ticks_msec()


func grid(region: String) -> AStarGrid2D:
	while not grids.has(region):
		_fill(region)
	return grids[region]


## Заранее, понемногу каждый кадр: сначала местность героев, потом остальные. Иначе первый же враг
## в новой местности строил всю сетку разом, и игра замирала на четверть секунды.
func warm(players: Array, usec := 1500) -> void:
	if grids.size() >= World.regions.size():
		return
	var next := ""
	for id in players.map(func(p): return World.region_at(p.pos)) + World.regions.keys():
		if id != "" and not grids.has(id):
			next = id
			break
	var until := Time.get_ticks_usec() + usec
	while next != "" and not grids.has(next) and Time.get_ticks_usec() < until:
		_fill(next)


## Одна колонка сетки; последняя колонка делает сетку готовой.
func _fill(region: String) -> void:
	if building.has(region):
		var b: Array = building[region]
		var a: AStarGrid2D = b[0]
		for y in a.region.size.y:
			var c: Vector2 = a.offset + Vector2(b[1], y) * CELL
			if World.blocked(c, CLEARANCE) or _edge_blocked(c):
				a.set_point_solid(Vector2i(b[1], y))
		b[1] += 1
		if b[1] >= a.region.size.x:
			grids[region] = a
			building.erase(region)
		return
	var r: Rect2 = World.regions[region].rect
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, ceili(r.size.x / CELL), ceili(r.size.y / CELL))
	g.cell_size = Vector2(CELL, CELL)
	g.offset = r.position + Vector2(CELL, CELL) * 0.5
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	building[region] = [g, 0]


## Направление (единичный вектор), в котором врагу e идти к точке goal. r — радиус врага.
func dir(e: Dictionary, goal: Vector2, r: float) -> Vector2:
	var from: Vector2 = e.pos
	if from.distance_to(goal) < 2.0:
		return Vector2.ZERO
	if e.get("fly", false):
		return from.direction_to(goal)                     # летуны (осы, мыши) летят над деревьями напрямую
	var now := _now()
	if now < int(e.get("nav_until", 0)) and Vector2(e.get("nav_goal", goal)).distance_to(goal) < 24.0:
		return e.nav_dir                                   # решение держится 0,12 с — дешевле для хоста
	_unstick(e, from)
	e.nav_dir = _decide(e, from, goal, r, now)
	e.nav_goal = goal
	e.nav_until = now + 120
	return e.nav_dir


## Три решения подряд без движения — клетка впереди слишком тесная для этого тела: враг запоминает
## её (до 12 клеток, только для себя — общая сетка не меняется) и ищет путь в обход.
func _unstick(e: Dictionary, from: Vector2) -> void:
	var moved: float = from.distance_to(e.get("nav_last", from + Vector2(9, 9)))
	e.nav_last = from
	var holding: bool = Vector2(e.get("nav_dir", Vector2.ONE)) == Vector2.ZERO   # стоит нарочно — не застрял
	e.nav_stuck = int(e.get("nav_stuck", 0)) + 1 if moved < 0.3 and not holding else 0
	if int(e.nav_stuck) < 3:
		return
	e.nav_stuck = 0
	var region: String = World.region_at(from)
	var pts: PackedVector2Array = e.get("nav", {}).get("path", PackedVector2Array())
	if region != "" and not pts.is_empty():
		var g := grid(region)
		var c := _cell(g, pts[0])
		var avoid: Array = e.get_or_add("nav_avoid", [])
		if c != _cell(g, from) and not avoid.has(c):
			avoid.append(c)
			if avoid.size() > 12:
				avoid.pop_front()
	e.erase("nav")


func _decide(e: Dictionary, from: Vector2, goal: Vector2, r: float, now: int) -> Vector2:
	if clear(from, goal, r):
		e.erase("nav")
		return from.direction_to(goal)
	var nav: Dictionary = e.get("nav", {})
	if nav.is_empty() or now >= int(nav.at) or Vector2(nav.goal).distance_to(goal) > 32.0 or (nav.path as PackedVector2Array).is_empty():
		nav = {"path": path(from, goal, e.get("nav_avoid", [])), "goal": goal, "at": now + REPATH_MS}
		e.nav = nav
	var pts: PackedVector2Array = nav.path
	if pts.size() == 1 and from.distance_to(pts[0]) < 8.0 and from.distance_to(goal) > 24.0:
		return Vector2.ZERO                                # цель отрезана (река, чаща): ждёт у ближайшей точки
	while pts.size() > 1 and (from.distance_to(pts[0]) < 10.0 or clear(from, pts[1], r)):
		pts.remove_at(0)                                   # срезает углы, если следующая точка видна
	nav.path = pts
	if pts.is_empty():
		return from.direction_to(goal)
	return from.direction_to(pts[0])


## Путь по сетке своей локации; пустой — если локаций разные или пути нет.
func path(from: Vector2, goal: Vector2, avoid: Array = []) -> PackedVector2Array:
	var region: String = World.region_at(from)
	if region == "" or region != World.region_at(goal):
		return PackedVector2Array()
	var g := grid(region)
	var a := _free_cell(g, _cell(g, from))
	var b := _free_cell(g, _cell(g, goal))
	if a == Vector2i(-1, -1) or b == Vector2i(-1, -1):
		return PackedVector2Array()
	var closed := []                                       # личные тесные места врага — только на время поиска
	for c in avoid:
		if c != a and c != b and not g.is_point_solid(c):
			g.set_point_solid(c)
			closed.append(c)
	var out := g.get_point_path(a, b, true)
	for c in closed:
		g.set_point_solid(c, false)
	if not closed.is_empty() and (out.is_empty() or _cell(g, out[out.size() - 1]) != b):
		avoid.clear()                                      # личные пометки отрезали цель — забыть их
		out = g.get_point_path(a, b, true)
	if not out.is_empty() and _cell(g, out[out.size() - 1]) != b:
		for ring in range(1, 3):                           # тело срезало угол и стоит в закутке сетки —
			for dx in range(-ring, ring + 1):               # ищем путь от соседней клетки
				for dy in range(-ring, ring + 1):
					var n := a + Vector2i(dx, dy)
					if g.is_in_boundsv(n) and not g.is_point_solid(n):
						var alt := g.get_point_path(n, b, false)
						if not alt.is_empty():
							return alt
	return out


## Мелкое препятствие между центрами клеток (бревно, ящик): проверка по краям клетки.
func _edge_blocked(c: Vector2) -> bool:
	for d in [Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6)]:
		if World.blocked(c + d, CLEARANCE - 1.5):
			return true
	return false


## Можно ли дойти до goal целиком (а не только приблизиться).
func reachable(from: Vector2, goal: Vector2) -> bool:
	var region: String = World.region_at(from)
	if region == "" or region != World.region_at(goal):
		return false
	var g := grid(region)
	var a := _free_cell(g, _cell(g, from))
	var b := _cell(g, goal)
	return a != Vector2i(-1, -1) and not g.is_point_solid(b) and not g.get_id_path(a, b).is_empty()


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
