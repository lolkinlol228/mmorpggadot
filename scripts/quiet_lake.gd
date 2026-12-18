extends RefCounted
## Тихое озеро (ур. 5–7): вода с пятью островами, на островах зеркала, на северном мысу маяк.
## Лодки у причалов возят по кругу. Загадка: ночью луч маяка идёт по зеркалам; кто направит его
## на Туманный остров, увидит его и сможет туда доплыть. Земля — art/terrain/layouts.py (lake).

const ORIGIN := Vector2(3950, 2950)
const RECT := Rect2(3950, 2950, 1300, 1050)
const MIN_LEVEL := 5
# острова: название, середина (там стоит зеркало), где сойти на берег, где стоит лодка
const ISLANDS := [
	{"id": "willow", "name": "Ивовый остров", "mid": Vector2(4420, 3430), "land": Vector2(4420, 3466), "boat": Vector2(4420, 3494)},
	{"id": "reed", "name": "Камышовый остров", "mid": Vector2(4710, 3350), "land": Vector2(4710, 3380), "boat": Vector2(4710, 3406)},
	{"id": "fisher", "name": "Рыбачий остров", "mid": Vector2(4590, 3640), "land": Vector2(4590, 3600), "boat": Vector2(4590, 3584)},
	{"id": "bird", "name": "Птичий остров", "mid": Vector2(4940, 3560), "land": Vector2(4940, 3592), "boat": Vector2(4940, 3618)},
	{"id": "mist", "name": "Туманный остров", "mid": Vector2(4880, 3380), "land": Vector2(4880, 3398), "boat": Vector2(4880, 3428)}]
const MIST := 4                                          # Туманный остров: виден только в луче маяка
const PIER_N := {"id": "north", "name": "Северный причал", "land": Vector2(4640, 3186), "boat": Vector2(4671, 3236)}
const PIER_S := {"id": "south", "name": "Южный причал", "land": Vector2(4640, 3872), "boat": Vector2(4671, 3824)}
const RING := ["north", "willow", "reed", "bird", "fisher", "south"]   # лодка везёт к следующему; к Туманному — с Рыбачьего
const LIGHT := Vector2(5040, 3104)                       # маяк на мысу
const LAMP_OFFSET := Vector2(0, -51)
const MIRROR_OFFSET := Vector2(0, -15)
const LIGHT_SPOT := Vector2(5010, 3120)
# куда может смотреть зеркало каждого острова (индексы ISLANDS); луч маяка всегда приходит на Камышовый
const AIMS := [[1, 2], [0, 3, 2], [0, 3, MIST], [1, 2]]
const FIRST := 1
const STONE := Vector2(4145, 3550)
const POOL := Vector2(4180, 3590)                        # омут у камня: со дна можно выудить камень
const TOP_GATE := Rect2(4240, 2950, 80, 40)
const DEEP_GATE := Rect2(4240, 2860, 80, 40)             # край Дальнего бора
const DEEP_PATH := [Vector2(4140, 2780), Vector2(4210, 2840), Vector2(4280, 2895)]
const DOWN_GATE := Rect2(4600, 3960, 80, 40)
# вид, x, y, уровень, сколько, радиус (местные координаты)
const CAMPS := [["boss_pike", 790, 233, 7, 1, 20], ["crab", 300, 300, 5, 3, 70], ["crab", 1150, 420, 6, 3, 70], ["crab", 500, 950, 5, 3, 70], ["crab", 470, 470, 6, 2, 24],
	["crab", 990, 600, 6, 2, 24], ["water_snake", 250, 850, 6, 3, 60], ["water_snake", 950, 940, 7, 3, 70], ["water_snake", 640, 680, 7, 2, 30],
	["water_snake", 1180, 660, 7, 3, 60]]
const LABELS := [["Тихое озеро", 4640, 3000], ["Маяк", 5040, 3025]]


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	z.regions.append({"id": "lake", "name": "Тихое озеро", "sub": "ур. 5–7 · крабы, водяные змеи, маяк и острова",
		"rect": [RECT.position.x, RECT.position.y, RECT.size.x, RECT.size.y]})
	z.exits.append({"id": "deep_s", "region": "forest", "rect": _a(DEEP_GATE), "side": "bottom", "to": [4280, 2995], "min_level": MIN_LEVEL - 1,
		"label": "Тихое озеро · ур. 5–7"})
	z.exits.append({"id": "lake_n", "region": "lake", "rect": _a(TOP_GATE), "side": "top", "to": [4215, 2844], "label": "Волчий лес · Дальний бор"})
	z.exits.append({"id": "lake_s", "region": "lake", "rect": _a(DOWN_GATE), "side": "bottom", "to": [4650, 4140], "min_level": MIN_LEVEL,
		"label": "Шепчущая роща · ур. 6–8"})
	z.roads.append(DEEP_PATH.map(func(v): return [v.x, v.y]))
	for c in CAMPS:
		z.camps.append({"kind": c[0], "x": ORIGIN.x + c[1], "y": ORIGIN.y + c[2], "level": c[3], "n": c[4], "r": c[5], "leader": ""})
	for l in LABELS:
		z.labels.append(l)
	data.props.append({"k": "lighthouse", "x": LIGHT.x, "y": LIGHT.y})
	data.rects.append([LIGHT.x - 12, LIGHT.y - 12, 24, 12])
	for i in 4:
		var m: Vector2 = ISLANDS[i].mid
		data.rects.append([m.x - 6, m.y - 5, 12, 5])
	for pier in [PIER_N, PIER_S]:
		data.props.append({"k": "boat", "x": pier.boat.x, "y": pier.boat.y})
	for i in 4:
		data.props.append({"k": "boat", "x": ISLANDS[i].boat.x, "y": ISLANDS[i].boat.y})


## Деревья рельефа ставятся позже install: тропу из бора расчищаем после них.
static func clear(data: Dictionary) -> void:
	preload("res://scripts/atlas.gd").drop(data, func(p): return _near_path(Vector2(p.x, p.y)) and (str(p.k).begins_with("pine") or p.k in ["bush", "rock", "log", "stump", "deadtree", "oak", "birch"]))


## Рядом с тропой из Дальнего бора к озеру: здесь деревья убраны.
static func _near_path(p: Vector2) -> bool:
	for i in DEEP_PATH.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, DEEP_PATH[i], DEEP_PATH[i + 1]).distance_to(p) < 34.0:
			return true
	return false


static func _a(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


## Места, которые можно потрогать (клиент и хост видят одно и то же).
static func spots() -> Array:
	var out := []
	for pier in [PIER_N, PIER_S] + ISLANDS:
		out.append(_spot("boat:" + str(pier.id), "Лодка", pier.land + Vector2(0, 4), 26))
	for i in 4:
		out.append(_spot("mirror:%d" % i, "Повернуть зеркало", ISLANDS[i].mid + Vector2(0, 10), 26))
	out.append(_spot("light", "Маяк", LIGHT_SPOT + Vector2(0, 10), 30))
	out.append(_spot("chest", "Сундук смотрителя", ISLANDS[MIST].mid + Vector2(14, 8), 22))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "lake", "id": "lake:" + id, "label": label, "x": at.x, "y": at.y, "h": h}


## Причал или остров по id: {"id", "name", "land", "boat"}.
static func pier(id: String) -> Dictionary:
	for p in [PIER_N, PIER_S] + ISLANDS:
		if p.id == id:
			return p
	return {}


## Куда везёт лодка от этого причала. С Рыбачьего, пока Туманный остров виден, — туда.
static func next_stop(id: String, mist_seen: bool) -> String:
	if id == "mist":
		return "fisher"
	if id == "fisher" and mist_seen:
		return "mist"
	var i := RING.find(id)
	return RING[(i + 1) % RING.size()] if i >= 0 else ""


## Путь луча: точки от маяка через зеркала; последняя — где луч кончился. aims[i] — индекс в AIMS[i].
static func beam(aims: Array) -> Array:
	var pts := [LIGHT + LAMP_OFFSET]
	var at := FIRST
	var seen := {}
	while at >= 0 and at < 4 and not seen.has(at):
		seen[at] = true
		pts.append(ISLANDS[at].mid + MIRROR_OFFSET)
		at = AIMS[at][int(aims[at]) % AIMS[at].size()]
	if at == MIST:
		pts.append(ISLANDS[MIST].mid + Vector2(0, -6))
	return pts


## Луч дошёл до Туманного острова.
static func lit_mist(aims: Array) -> bool:
	var pts := beam(aims)
	return pts[-1].distance_to(ISLANDS[MIST].mid + Vector2(0, -6)) < 1.0


## Как стоят зеркала в начале: от мира зависит, но луч на Туманный не идёт.
static func start(seed_text: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("маяк:" + seed_text)
	for _i in 40:
		var aims := []
		for i in 4:
			aims.append(rng.randi_range(0, AIMS[i].size() - 1))
		if not lit_mist(aims):
			return aims
	return [0, 0, 0, 0]
