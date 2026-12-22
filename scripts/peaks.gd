extends RefCounted
## Загадки Седых пиков: где что стоит и какие ответы в этом мире. Правила — peaks_host.gd, рисунок — peaks_view.gd.
## Туры проводника: шесть пирамидок из камней. Верхний камень смотрит на следующую, первая с красной лентой.
## Подъёмник: на площадку кладут камни с зарубками, пока не уравновесят корзину.
## Тихий склон: под снежным карнизом бег, рывок, удар и крик добавляют трещину, третья роняет снег.
## За каждую загадку — лист журнала литейщиков; три листа вместе рассказывают о третьем ударе.

const BOARD := Vector2(5046, 912)                # доска поста у развилки
const CAIRNS := [Vector2(5030, 958), Vector2(4650, 950), Vector2(4910, 1088), Vector2(5020, 670), Vector2(4640, 420), Vector2(5150, 330)]
const DIRS := 16                                 # столько направлений у верхнего камня
const CLEAR := 24.0                              # градусов: ближе к лучу другого тура быть не должно
const HOIST := Vector2(4830, 600)
const BASKET := Vector2(-27, 0)                  # корзина и площадка относительно столба
const PLATE := Vector2(27, 0)
const STONES := [Vector2(4776, 618), Vector2(4808, 630), Vector2(4852, 630), Vector2(4884, 618)]
const NOTCHES := [3, 5, 6, 7]                    # все суммы разные: ответ всегда один
const SLOPE := Rect2(4562, 1040, 160, 84)        # здесь надо идти тихо
const NICHE := Vector2(4672, 1048)               # ящик, вмёрзший под скалой
const CORNICE := Vector2(4692, 996)              # карниз висит на кромке над ящиком
const CRACKS := 3
const PAGES := ["secret:cairns", "secret:hoist", "secret:slope"]


static func install(data: Dictionary) -> void:
	data.props.append({"k": "board", "x": BOARD.x, "y": BOARD.y})
	data.rects.append([BOARD.x - 10, BOARD.y - 5, 20, 5])
	for at in CAIRNS:
		data.rects.append([at.x - 8, at.y - 5, 16, 5])
	data.rects.append([HOIST.x - 38, HOIST.y - 6, 76, 6])
	data.rects.append([NICHE.x - 11, NICHE.y - 6, 22, 6])


static func spots() -> Array:
	var out := [_spot("peaks", "Прочесть доску поста", BOARD + Vector2(0, 10), 40)]
	for i in CAIRNS.size():
		out.append(_spot("cairn:%d" % i, "Тронуть верхний камень", CAIRNS[i] + Vector2(0, 10), 56))
	for i in STONES.size():
		out.append(_spot("weight:%d" % i, "Камень", STONES[i] + Vector2(0, 8), 20))
	out.append(_spot("basket", "Корзина", HOIST + BASKET + Vector2(0, 8), 58))
	out.append(_spot("niche", "Откопать ящик", NICHE + Vector2(0, 10), 28))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}


## Сторона, в которую смотрит камень: номер из DIRS, 0 — вправо, дальше по часовой стрелке.
static func dir(from: Vector2, to: Vector2) -> int:
	return posmod(roundi((to - from).angle() / TAU * DIRS), DIRS)


## Понятно ли по камню, что речь именно об этом туре: рядом с лучом нет другого, который ближе или вровень.
static func plain(a: int, b: int) -> bool:
	var ray := Vector2.from_angle(dir(CAIRNS[a], CAIRNS[b]) * TAU / DIRS)
	for c in CAIRNS.size():
		if c == a or c == b:
			continue
		var to: Vector2 = CAIRNS[c] - CAIRNS[a]
		if absf(ray.angle_to(to)) < deg_to_rad(CLEAR) and to.length() < CAIRNS[a].distance_to(CAIRNS[b]) * 1.3:
			return false
	return true


## Все пути по турам, где каждый камень показывает ясно. Первый тур всегда с лентой.
static func routes() -> Array:
	var out := []
	_walk([0], out)
	return out


static func _walk(way: Array, out: Array) -> void:
	if way.size() == CAIRNS.size():
		out.append(way)
		return
	for next in range(1, CAIRNS.size()):
		if next not in way and plain(way[-1], next):
			_walk(way + [next], out)


static func route(world_seed: int) -> Array:
	var all := routes()
	return all[_pick(world_seed + 7, all.size())]


static func _pick(from_seed: int, count: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = from_seed
	return rng.randi_range(0, count - 1)


## Куда смотрит камень каждого тура; последний лежит плашмя (-1).
static func pointers(world_seed: int) -> Array:
	var way := route(world_seed)
	var out := []
	out.resize(CAIRNS.size())
	out.fill(-1)
	for k in way.size() - 1:
		out[way[k]] = dir(CAIRNS[way[k]], CAIRNS[way[k + 1]])
	return out


## Сколько зарубок весит корзина: сумма двух или трёх камней.
static func load_of(world_seed: int) -> int:
	var sums := []
	for mask in range(1, 16):
		var on := _bits(mask)
		if on.count(true) in [2, 3]:
			sums.append(weigh(on))
	return sums[_pick(world_seed + 11, sums.size())]


static func _bits(mask: int) -> Array:
	return range(4).map(func(i): return mask & (1 << i) != 0)


static func weigh(on: Array) -> int:
	var sum := 0
	for i in on.size():
		if on[i]:
			sum += int(NOTCHES[i])
	return sum


static func pages(firsts: Array) -> int:
	return PAGES.filter(func(k): return k in firsts).size()
