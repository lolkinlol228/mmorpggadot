extends RefCounted
## Загадки старых мест: где что стоит. Правила держит riddles_host.gd, рисует riddles_view.gd.
## Паучьи нити: три светящиеся нити от дерева к трём коконам, к добыче ведёт та, что не дрожит.
## Следы без зверя: цепочка волчьих следов обрывается посреди пути, продолжается дальше и ведёт к дуплу.
## Три жаровни (перевал): ветер задувает огонь, зажигать надо с подветренной стороны и успеть за FIRE.
## Эхо (пещера): четыре трубы, пещера играет мелодию значками и звуком, повторять надо с конца.

const WEB := Vector2(3250, 2190)                 # дерево, на котором сидит паутина
const COCOONS := [Vector2(3190, 2228), Vector2(3250, 2250), Vector2(3310, 2228)]
const TRACK_FROM := Vector2(1950, 2290)          # след сходит с дороги
const HOLLOW := Vector2(2500, 1740)              # старое дерево с дуплом
const GAP := [0.38, 0.58]                        # где след пропадает: доля пути
const STEP := 16.0                               # шаг поиска пути
const PRINT := 15.0                              # через сколько пикселей отпечаток
const BRAZIERS := [Vector2(4420, 330), Vector2(4560, 300), Vector2(4700, 330)]   # с запада на восток
const POST := Vector2(4700, 430)                 # сундук поста гильдии у развалин поста
const FIRE := 30000                              # мс: столько горит первая зажжённая жаровня
const OPEN := 90000                              # мс: столько открыт пост, когда горят все три
const PIPES := [Vector2(1090, 2985), Vector2(1125, 2980), Vector2(1160, 2980), Vector2(1195, 2985)]
const WORDS := Vector2(1050, 3075)               # камень с надписью «Эхо начинает с конца»
const NOTE := 0.6                                # секунд на ноту, когда пещера играет

static var _track := PackedVector2Array()


static func install(data: Dictionary) -> void:
	data.props.append({"k": "deadtree", "x": HOLLOW.x, "y": HOLLOW.y})
	data.rects.append([HOLLOW.x - 8, HOLLOW.y - 6, 16, 6])
	data.props.append({"k": "oak", "x": WEB.x, "y": WEB.y})
	data.rects.append([WEB.x - 8, WEB.y - 6, 16, 6])
	for at in BRAZIERS:
		data.props.append({"k": "brazier", "x": at.x, "y": at.y})
		data.rects.append([at.x - 6, at.y - 4, 12, 4])
	for at in PIPES:
		data.props.append({"k": "echo_pipe", "x": at.x, "y": at.y})
		data.rects.append([at.x - 5, at.y - 4, 10, 4])
	data.props.append({"k": "rock", "x": WORDS.x, "y": WORDS.y})
	data.rects.append([WORDS.x - 8, WORDS.y - 5, 16, 5])
	data.props.append({"k": "chest", "x": POST.x, "y": POST.y})
	data.rects.append([POST.x - 8, POST.y - 5, 16, 5])


static func spots() -> Array:
	var out := []
	for i in COCOONS.size():
		out.append(_spot("cocoon:%d" % i, "Вскрыть кокон", COCOONS[i] + Vector2(0, 8), 30))
	out.append(_spot("hollow", "Дупло", HOLLOW + Vector2(0, 10), 40))
	for i in BRAZIERS.size():
		out.append(_spot("brazier:%d" % i, "Зажечь жаровню", BRAZIERS[i] + Vector2(0, 8), 30))
	out.append(_spot("post", "Сундук поста", POST + Vector2(0, 10), 30))
	for i in PIPES.size():
		out.append(_spot("pipe:%d" % i, "Ударить в трубу", PIPES[i] + Vector2(0, 10), 24))
	out.append(_spot("listen", "Прочитать надпись", WORDS + Vector2(0, 10), 30))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}


## Какая нить не дрожит: в каждом мире своя.
static func still(world_seed: int) -> int:
	return absi(world_seed * 7 + 3) % COCOONS.size()


## Куда дует ветер на перевале: 1 — на восток, -1 — на запад. В каждом мире свой.
static func wind(world_seed: int) -> int:
	return 1 if absi(world_seed * 5 + 1) % 2 == 0 else -1


## Порядок жаровен: первой зажигают ту, куда летит снег, последней — ту, откуда дует.
static func order(world_seed: int) -> Array:
	return [2, 1, 0] if wind(world_seed) == 1 else [0, 1, 2]


## Мелодия пещеры: четыре ноты, не меньше трёх разных труб, задом наперёд звучит иначе.
static func melody(world_seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 31 + 7
	while true:
		var m := []
		for k in 4:
			m.append(rng.randi_range(0, PIPES.size() - 1))
		var back := m.duplicate()
		back.reverse()
		var kinds := {}
		for v in m:
			kinds[v] = true
		if back != m and kinds.size() >= 3:
			return m
	return []


## Отпечатки лап от дороги до дупла, без середины. Один и тот же у хоста и у игроков.
static func track(world) -> PackedVector2Array:
	if not _track.is_empty():
		return _track
	var path := _path(world, TRACK_FROM, HOLLOW + Vector2(0, 18))
	if path.size() < 2:
		return _track
	var length := 0.0
	for i in path.size() - 1:
		length += path[i].distance_to(path[i + 1])
	var walked := 0.0
	var next := 0.0
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var seg := a.distance_to(b)
		while next <= walked + seg:
			var share := next / length
			if share < GAP[0] or share > GAP[1]:
				_track.append(a.lerp(b, (next - walked) / seg).round())
			next += PRINT
		walked += seg
	return _track


## Путь по сетке в обход деревьев и камней, сглаженный по диагоналям.
static func _path(world, from: Vector2, to: Vector2) -> PackedVector2Array:
	var rect: Rect2 = world.regions[world.region_at(from)].rect
	var start := from.snapped(Vector2(STEP, STEP))
	var came := {start: start}
	var queue := [start]
	var goal := Vector2.INF
	while not queue.is_empty():
		var c: Vector2 = queue.pop_front()
		if c.distance_to(to) < STEP * 1.5:
			goal = c
			break
		for d in [Vector2(STEP, 0), Vector2(-STEP, 0), Vector2(0, STEP), Vector2(0, -STEP), Vector2(STEP, STEP), Vector2(-STEP, STEP), Vector2(STEP, -STEP), Vector2(-STEP, -STEP)]:
			var n: Vector2 = c + d
			if not came.has(n) and rect.has_point(n) and not world.blocked(n, 7.0):
				came[n] = c
				queue.append(n)
	var out := PackedVector2Array()
	if goal == Vector2.INF:
		return out
	var at := goal
	while at != start:
		out.append(at)
		at = came[at]
	out.append(start)
	out.reverse()
	return out
