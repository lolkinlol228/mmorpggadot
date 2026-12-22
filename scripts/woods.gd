extends RefCounted
## Загадки Дальнего бора: где что стоит и какие ответы в этом мире. Правила — woods_host.gd, рисунок — woods_view.gd.
## Брёвна артели: девять стоячих брёвен. Клин роняет первое, оно роняет соседа в свою сторону. Надо попасть по засову сундука.
## Медведь и мёд: медведь спит у берлоги. Мёд из дупла надо донести до пня, пока гонятся осы, и медведь уйдёт есть.
## Светлячок: он ведёт через Чёрную лощину к корню, идти надо в его свете.
## За каждую загадку — зарубка лесоруба Егора; три зарубки рассказывают, что осколок делает с людьми рядом.

const BOARD := Vector2(4100, 2182)               # доска артели у перекрёстка
const GRID := Vector2(4250, 2270)                # первое бревно
const GAP := Vector2(44, 40)
const SIDE := 3
const DIRS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const WORDS := ["вправо", "вниз", "влево", "вверх"]
const WEDGE := Vector2(4220, 2280)
const LONG := 5                                  # короче этой цепочки быть не должно
const DEN := Vector2(4490, 1706)
const BEAR := Vector2(4486, 1730)
const STUMP := Vector2(4566, 1846)
const HIVE := Vector2(4310, 1896)
const LAMP := Vector2(4240, 2650)
const ROOT := Vector2(4484, 2540)
const TURNS := [Vector2(4300, 2580), Vector2(4330, 2650), Vector2(4350, 2540), Vector2(4400, 2640), Vector2(4430, 2590)]
const LIGHT := 46.0
const PAGES := ["secret:logs", "secret:bear", "secret:glow"]


static func install(data: Dictionary) -> void:
	data.props.append({"k": "board", "x": BOARD.x, "y": BOARD.y})
	data.rects.append([BOARD.x - 10, BOARD.y - 5, 20, 5])
	for i in SIDE * SIDE:
		data.rects.append([post(i).x - 4, post(i).y - 4, 8, 4])
	for row in SIDE:                                         # сундук стоит у одного из трёх рядов, место держим за всеми
		data.rects.append([crate(row).x - 9, crate(row).y - 5, 18, 5])
	data.rects.append([DEN.x - 30, DEN.y - 10, 60, 10])
	data.rects.append([STUMP.x - 8, STUMP.y - 5, 16, 5])
	data.rects.append([HIVE.x - 8, HIVE.y - 6, 16, 6])
	data.rects.append([LAMP.x - 3, LAMP.y - 3, 6, 3])
	data.rects.append([ROOT.x - 18, ROOT.y - 6, 36, 6])


static func post(i: int) -> Vector2:
	return GRID + Vector2(i % SIDE, i / SIDE) * GAP


static func crate(row: int) -> Vector2:
	return GRID + Vector2(SIDE, row) * GAP


static func spots() -> Array:
	var out := [_spot("woods", "Прочесть доску артели", BOARD + Vector2(0, 10), 40)]
	for i in SIDE * SIDE:
		out.append(_spot("log:%d" % i, "Повернуть бревно", post(i) + Vector2(0, 7), 34))
	out.append(_spot("wedge", "Вбить клин", WEDGE + Vector2(0, 7), 22))
	for row in SIDE:
		out.append(_spot("crate:%d" % row, "Сундук артели", crate(row) + Vector2(0, 8), 26))
	out.append(_spot("honey", "Взять мёд", HIVE + Vector2(0, 10), 50))
	out.append(_spot("stump", "Положить мёд", STUMP + Vector2(0, 10), 26))
	out.append(_spot("den", "Обыскать берлогу", DEN + Vector2(0, 14), 50))
	out.append(_spot("lamp", "Разбудить светлячка", LAMP + Vector2(0, 8), 44))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}


# ---------- брёвна ----------

## Куда упадёт бревно i: номер соседа, "crate" ряда как 100 + ряд, или -1 — мимо.
static func hits(i: int, dir: int) -> int:
	var c := Vector2i(i % SIDE, i / SIDE) + Vector2i(DIRS[dir])
	if c.x == SIDE and c.y >= 0 and c.y < SIDE:
		return 100 + c.y
	return c.y * SIDE + c.x if Rect2i(0, 0, SIDE, SIDE).has_point(c) else -1


## Самая короткая цепочка до сундука в ряду row мимо гнилых брёвен; пустая — не дойти.
static func chain(rotten: Array, row: int) -> Array:
	var queue := [[0]]
	var seen := {0: true}
	while not queue.is_empty():
		var way: Array = queue.pop_front()
		for d in 4:
			var to := hits(way[-1], d)
			if to == 100 + row:
				return way
			if to >= 0 and to < 100 and not seen.has(to) and to not in rotten:
				seen[to] = true
				queue.append(way + [to])
	return []


## Все расклады, где прямой дороги нет: [гнилые, ряд сундука].
static func layouts() -> Array:
	var out := []
	for a in range(1, SIDE * SIDE):
		for b in range(a + 1, SIDE * SIDE):
			for row in SIDE:
				if chain([a, b], row).size() >= LONG:
					out.append([[a, b], row])
	return out


static func layout(world_seed: int) -> Array:
	var all := layouts()
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 23
	return all[rng.randi_range(0, all.size() - 1)]


static func pages(firsts: Array) -> int:
	return PAGES.filter(func(k): return k in firsts).size()
