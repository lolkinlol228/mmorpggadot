extends Node
## Мир из отдельных локаций (tools/art/regions.py): у каждой своя земля, границы и выходы.
## Пройти можно только внутри локации; между локациями переходят через выходы (exits).
## Коллизии (прямоугольники и круги) разложены по сетке 128 px, чтобы проверка была быстрой.

const LAYOUT := "res://assets/custom/world/layout.json"
const MINE_LAYOUT := "res://assets/custom/world/mine.json"   # tools/art/mine.py: фонари и предметы шахты
const Sites := preload("res://scripts/adventure_sites.gd")
const Quest := preload("res://scripts/mine_quest.gd")
var mine_open := false
var mine_lights: Array = []
var mine_top := 0.0          # северный откос шахты: на него не зайти
const CELL := 128.0

var size := Vector2(2400, 1600)
var spawn := Vector2(880, 900)
var town := Rect2()
var zones := {}
var regions := {}    # id -> {"id", "name", "sub", "rect": Rect2}
var exits: Array = []  # {"id", "region", "rect": Rect2, "to": Vector2, "label", "side", "locked"}
var nodes := {}        # точки добычи: id -> {"id", "sprite", "res", "tier", "x", "y"} (tools/art/regions.py)
var props: Array = []
var bell := ""        # судьба колокола в этом мире: пусто, recast, smash или ring (foundry_host.gd)
var night := 0.0     # 0 — день, 1 — ночь (ставит ambience.gd)
var _grid := {}      # Vector2i -> Array of [type, data]


func _ready() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	if not (data is Dictionary):
		push_error("layout.json не загрузился")
		return
	size = Vector2(data.size[0], data.size[1])
	preload("res://scripts/town_plan.gd").install(data)
	preload("res://scripts/north_pass.gd").install(data)
	preload("res://scripts/advanced_resources.gd").install(data)
	preload("res://scripts/burnt_quarter.gd").install(data)
	preload("res://scripts/way_stones.gd").install(data)
	preload("res://scripts/atlas.gd").install(data)
	preload("res://scripts/quiet_lake.gd").install(data)
	preload("res://scripts/whisper_grove.gd").install(data)
	preload("res://scripts/swamp.gd").install(data)
	preload("res://scripts/tract.gd").install(data)
	preload("res://scripts/crossroads.gd").install(data)
	preload("res://scripts/sands.gd").install(data)
	preload("res://scripts/sunken.gd").install(data)
	preload("res://scripts/sky.gd").install(data)
	preload("res://scripts/foundry.gd").install(data)
	preload("res://scripts/ringer.gd").install(data)
	preload("res://scripts/eve.gd").install(data)
	size = Vector2(data.size[0], data.size[1])
	preload("res://scripts/secrets.gd").install(data)
	preload("res://scripts/riddles.gd").install(data)
	preload("res://scripts/terrain.gd").install(data)
	preload("res://scripts/quiet_lake.gd").clear(data)
	preload("res://scripts/whisper_grove.gd").clear(data)
	preload("res://scripts/swamp.gd").clear(data)
	preload("res://scripts/buildings.gd").install(data)
	zones = data.zones
	spawn = Vector2(zones.spawn[0], zones.spawn[1])
	var t: Array = zones.town
	town = Rect2(t[0], t[1], t[2] - t[0], t[3] - t[1])
	props = data.props
	for r in zones.get("regions", []):
		regions[r.id] = {"id": r.id, "name": r.name, "sub": r.sub, "rect": Rect2(r.rect[0], r.rect[1], r.rect[2], r.rect[3])}
	regions["mine"] = {"id": "mine", "name": "Затопленная шахта", "sub": "в глубине слышен звон", "rect": Sites.MINE}
	for e in zones.get("exits", []):
		var locked: bool = e.get("locked", false)        # путь к будущей локации: завал и табличка
		exits.append({"id": e.id, "region": e.region, "rect": Rect2(e.rect[0], e.rect[1], e.rect[2], e.rect[3]),
			"to": Vector2.ZERO if locked else Vector2(e.to[0], e.to[1]), "label": e.label, "side": e.side, "min_level": int(e.get("min_level", 1)), "locked": locked,
			"need": str(e.get("need", "")), "why": str(e.get("why", ""))})   # need — что герой должен был сделать, why — что ему сказать
	var flax := 0
	veins.clear()
	for n in zones.get("nodes", []):
		if str(n.get("sprite", "")) == "flax":                 # льна было 71 куст — поле обесценивалось; оставляем каждый третий
			flax += 1
			if flax % 3 != 0:
				continue
		nodes[n.id] = n
		if str(n.get("sprite", "")).begins_with("vein_"):
			veins.append(Vector2(n.x, n.y))
	var sites := preload("res://scripts/adventure_sites.gd")
	for m: Vector2 in [Vector2(1090, 1092), sites.CAMPS.east + Vector2(30, -6)]:
		zones.interact.append({"kind": "market", "x": m.x, "y": m.y + 8, "h": 58, "label": "Рынок"})
		props.append({"k": "market_stall", "x": m.x, "y": m.y})
		var counter := Rect2(m + Vector2(-28, -13), Vector2(56, 13))
		_add(counter.grow(12), ["r", counter])
	props.append({"k": "loom", "x": 640, "y": 930})
	for box in [Rect2(604, 898, 70, 24), Rect2(590, 920, 18, 9), Rect2(668, 920, 16, 9)]:      # станок с навесом, корзина, стопка ткани
		_add(box, ["r", box])
	for pair in [[sites.MINE_GATE, "Затопленная шахта", "enter"], [sites.MINE_EXIT, "К Пристани", "leave"]]:
		zones.interact.append({"kind": "mine", "x": pair[0].x, "y": pair[0].y, "label": pair[1], "action": pair[2], "h": 12})
	for spot in zones.interact:
		if spot.label in ["Рыбак", "Горн, кузнец"]:
			spot.actor = "fisher" if spot.label == "Рыбак" else "smith"
	for r in data.rects:
		_add(Rect2(r[0], r[1], r[2], r[3]), ["r", Rect2(r[0], r[1], r[2], r[3])])
	for c in data.circles:
		var rad: float = c[2]
		_add(Rect2(c[0] - rad, c[1] - rad, rad * 2, rad * 2), ["c", Vector3(c[0], c[1], rad)])
	var mine = JSON.parse_string(FileAccess.get_file_as_string(MINE_LAYOUT))
	if mine is Dictionary:
		mine_lights = mine.lights
		mine_top = Sites.MINE.position.y + float(mine.top_face)
		for p in mine.props:
			props.append({"k": p.k, "x": p.x, "y": p.y})
			if float(p.r) > 0.0:                                # у перемычек столкновение задаёт MINE_WALLS
				add_circle(Vector2(p.x, p.y - 4), float(p.r))


func update_mine(p: Dictionary) -> void:
	mine_open = p.mine_open
	for spot in zones.interact:
		if spot.kind != "talk":
			continue
		var usual: Array = spot.get_or_add("usual", spot.lines)
		var now: Array = preload("res://scripts/town_talk.gd").lines(spot, p)      # жители замечают, что изменилось
		spot.lines = now if not now.is_empty() else ([Quest.dialogue(spot.actor, mine_open, p)] if spot.has("actor") else usual)


func _add(bounds: Rect2, entry: Array) -> void:
	for gx in range(int(bounds.position.x / CELL), int(bounds.end.x / CELL) + 1):
		for gy in range(int(bounds.position.y / CELL), int(bounds.end.y / CELL) + 1):
			var k := Vector2i(gx, gy)
			if not _grid.has(k):
				_grid[k] = []
			_grid[k].append(entry)


func add_circle(p: Vector2, r: float) -> void:
	_add(Rect2(p.x - r, p.y - r, r * 2, r * 2), ["c", Vector3(p.x, p.y, r)])


var veins: Array = []          # позиции рудных жил — для столкновений (жилы стоят на своих местах)


var shut := {}                 # закрытые сейчас ворота: имя -> прямоугольник


func blocked(p: Vector2, r: float) -> bool:
	for name in shut:
		if shut[name].has_area() and shut[name].grow(r).has_point(p):
			return true
	if Sites.MINE.has_point(p):
		for wall: Rect2 in Sites.MINE_WALLS:
			if wall.grow(r).has_point(p):
				return true
		if p.y < mine_top + r or not Sites.MINE.grow(-maxf(10.0, r)).has_point(p):
			return true
		return _hits_grid(p, r)
	if not mine_open and p.distance_to(Sites.MINE_GATE) < 13.0 + r:
		return true
	var region := region_at(p)
	if region == "" or not regions[region].rect.grow(-maxf(8.0, r)).has_point(p):
		return true                                     # за краем локации — пустота
	for v in veins:                                     # рудные жилы твёрдые: сквозь камень не пройти
		if p.distance_to(v) < 9.0 + r:
			return true
	return _hits_grid(p, r)


## Локация, в которой точка ("" — вне всех).
func region_at(p: Vector2) -> String:
	for id in regions:
		if regions[id].rect.has_point(p):
			return id
	return ""


func region_rect(p: Vector2) -> Rect2:
	var id := region_at(p)
	return regions[id].rect if id != "" else Rect2(Vector2.ZERO, size)


## Выход, в полосе которого стоит точка, или пустой словарь.
func exit_at(p: Vector2) -> Dictionary:
	for e in exits:
		if not e.locked and e.rect.has_point(p):
			return e
	return {}


func _hits_grid(p: Vector2, r: float) -> bool:
	var k := Vector2i(int(p.x / CELL), int(p.y / CELL))
	for e in _grid.get(k, []):
		if e[0] == "r":
			var rc: Rect2 = e[1]
			var q := Vector2(clampf(p.x, rc.position.x, rc.end.x), clampf(p.y, rc.position.y, rc.end.y))
			if q.distance_squared_to(p) < r * r:
				return true
		else:
			var c: Vector3 = e[1]
			if Vector2(c.x, c.y).distance_squared_to(p) < (c.z + r) * (c.z + r):
				return true
	return false


## Двигает точку с учётом препятствий: по осям отдельно, чтобы скользить вдоль стен.
func move(p: Vector2, delta: Vector2, r := 5.0) -> Vector2:
	var out := p
	if not blocked(out + Vector2(delta.x, 0), r):
		out.x += delta.x
	if not blocked(out + Vector2(0, delta.y), r):
		out.y += delta.y
	return out


func in_town(p: Vector2, margin := 24.0) -> bool:
	return town.grow(margin).has_point(p) or preload("res://scripts/crossroads.gd").RECT.has_point(p)


## Случайная свободная точка в зоне врагов ("slime" — эллипс, "wolf" — прямоугольник, "golem" — центр).
func random_spawn(kind: String) -> Vector2:
	for i in 40:
		var p: Vector2
		match kind:
			"slime":
				var z: Array = zones.slime
				var a := randf() * TAU
				var d := sqrt(randf())
				p = Vector2(z[0] + cos(a) * z[2] * d, z[1] + sin(a) * z[3] * d)
			"wolf":
				var z: Array = zones.wolf
				p = Vector2(randf_range(z[0], z[2]), randf_range(z[1], z[3]))
			_:
				var z: Array = zones.golem
				p = Vector2(z[0], z[1]) + Vector2.from_angle(randf() * TAU) * randf() * 40.0
		if not blocked(p, 12.0) and p.distance_to(Sites.CAMPS.east) > 170.0:   # не у костра Пристани
			return p
	return Vector2(zones.golem[0], zones.golem[1])
