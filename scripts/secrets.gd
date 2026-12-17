extends RefCounted
## Мелкие тайны: пугала старой фермы, тень Дозорной башни, ямы под пеплом и следы мародёров.
## Здесь — где что стоит. Правила держит secrets_host.gd, рисует secrets_view.gd.

const Lands := preload("res://scripts/new_lands.gd")
const DAY_LENGTH := 480.0
const CROWS := [Vector2(215, 4678), Vector2(385, 4678), Vector2(215, 4738), Vector2(385, 4738)]
const DIRS := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
const SIGNS := ["крыло", "клык", "капля", "уголь"]
const HATCH := Vector2(446, 4668)
const NOTE := Vector2(450, 4752)
const NESTS := [[Vector2(330, 4470), Vector2(640, 4760)], [Vector2(3332, 4780)], [Vector2(520, 4330)], [Vector2(800, 9000)]]   # осы; Волчий лес за восточным краем; топь; сгоревший город за Бродом
const TOWER := Vector2(1330, 4238)
const SHADOW := 150.0
const DUSK := [0.46, 0.64]
const PITS := 12
const PIT_R := 12.0

static var _pits: Array = []


static func install(data: Dictionary) -> void:
	preload("res://scripts/atlas.gd").drop(data, func(p): return p.k == "scarecrow" and Vector2(p.x, p.y).distance_to(Vector2(300, 4700)) < 8.0)
	for at in CROWS:
		data.rects.append([at.x - 3, at.y - 3, 6, 3])
	Lands.place(data, "tower", TOWER)


## Доля суток 0..1, одна на всех: считается от часов.
static func phase() -> float:
	if OS.is_debug_build():
		for pair in [["--night", 0.75], ["--day", 0.2], ["--dusk", 0.55]]:
			if OS.get_cmdline_user_args().has(pair[0]):
				return pair[1]
	return fmod(Time.get_unix_time_from_system(), DAY_LENGTH) / DAY_LENGTH


static func dusk(at: float, spare := 0.0) -> bool:
	return at >= DUSK[0] - spare and at <= DUSK[1] + spare


static func until_dusk(at: float) -> int:
	return ceili(fposmod(DUSK[0] - at, 1.0) * DAY_LENGTH)


## Куда показывает тень: в каждом мире чуть иначе.
static func shadow_end(world_seed: int) -> Vector2:
	return TOWER + Vector2(SHADOW, 0).rotated(deg_to_rad(float(absi(world_seed) % 46) - 20.0))


## Знаки у пугал перемешаны в каждом мире по-своему.
static func signs(world_seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 5
	var out := [0, 1, 2, 3]
	for i in range(3, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = out[i]
		out[i] = out[j]
		out[j] = t
	return out


## Смотрит ли пугало i со знаком sign туда, где живёт то, чего оно боится.
static func right(i: int, sign: int, dir: int) -> bool:
	for nest in NESTS[sign]:
		if absf(DIRS[dir].angle_to(nest - CROWS[i])) <= deg_to_rad(60.0):
			return true
	return false


## Ямы: вдали от дорог, домов, лагерей и двора Поджигателя. Одни и те же у хоста и у игроков.
static func pits(world) -> Array:
	if not _pits.is_empty():
		return _pits
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var r: Rect2 = world.regions.burnt.rect.grow(-90)
	var Quarter = load("res://scripts/burnt_quarter.gd")
	for attempt in 4000:
		if _pits.size() >= PITS:
			break
		var at := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y)).round()
		if world.blocked(at, 22.0) or at.distance_to(Quarter.YARD) < 230.0 or at.distance_to(Quarter.STONE) < 160.0:
			continue
		if Quarter.HOUSES.any(func(h): return h.distance_to(at) < 80.0) or _pits.any(func(q): return q.distance_to(at) < 130.0) or on_road(world, at, 48.0):
			continue
		if load("res://scripts/terrain.gd").clear_spot(at) != at:
			continue
		_pits.append(at)
	return _pits


static func on_road(world, at: Vector2, width: float) -> bool:
	for road in world.zones.roads:
		for i in road.size() - 1:
			if Geometry2D.get_closest_point_to_segment(at, Vector2(road[i][0], road[i][1]), Vector2(road[i + 1][0], road[i + 1][1])).distance_to(at) < width:
				return true
	return false


static func spots() -> Array:
	var out := []
	for i in CROWS.size():
		out.append(_spot("crow:%d" % i, "Повернуть пугало", CROWS[i] + Vector2(0, 6), 62))
	out.append(_spot("note", "Записка фермера", NOTE, 30))
	out.append(_spot("hatch", "Погреб", HATCH + Vector2(0, 8), 16))
	out.append(_spot("tower", "Надпись на башне", TOWER + Vector2(0, 8), 62))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "secret", "id": "secret:" + id, "label": label, "x": at.x, "y": at.y, "h": h}
