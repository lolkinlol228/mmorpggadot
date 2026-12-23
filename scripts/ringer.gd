extends RefCounted
## Большая тайна: семь колокольчиков гильдии и комната звонаря под колодцем Брода. Игра о них нигде не сообщает.
## По этим колокольчикам гильдия проверяла звон перед ударом: висят они там, где у неё была работа. Порядок знали
## только мастера и звонарь; Лина срисовала его на обороты карт с дощечек, не зная, что это.
## Замок под водой слушает звон: семь голосов по порядку, и вода уходит. Рисунки — art/buildings/ringer.py.

const ORDER := ["meadow", "burnt", "forest", "cave", "arena", "highlands", "mine"]
## Мельница мелет для гильдии; двор старосты созывал на пожар; мост к Пристани; трубы пещеры, по ним сверяли тон;
## вход в Круг мастеров; пост на перевале; касса шахты, по звонку выдавали жалованье.
const BELLS := [Vector2(2124, 4200), Vector2(2986, 3244), Vector2(2072, 2226), Vector2(1130, 3156), Vector2(500, 3482), Vector2(4594, 474), Vector2(2706, 396)]
## Знаки мест 5×5: колос, огонь, ель, свод, круг, гора, кирка.
const SIGNS := [
	["..#..", "#.#.#", ".###.", "#.#.#", "..#.."],
	["..#..", ".##..", ".###.", "#####", ".###."],
	["..#..", ".###.", "..#..", "#####", "..#.."],
	[".###.", "#...#", "#...#", "#...#", "#...#"],
	[".###.", "#...#", "#.#.#", "#...#", ".###."],
	["..#..", ".#.#.", ".#.##", "#...#", "#####"],
	[".###.", "#.#.#", "..#..", "..#..", "..#.."]]
const PITCH := [0.8, 0.9, 1.0, 1.07, 1.2, 1.35, 1.5]
const WAIT := 1440                   # секунд гудит колокольчик, пока ждёт следующего: три игровых дня
const NIGHT := [0.59, 0.95]          # доля суток, когда звон слышно

const WELL := Vector2(1020, 1075)
const O := Vector2(100, 3660)
const RECT := Rect2(O, Vector2(400, 270))
const LADDER := O + Vector2(200, 90)
const DOWN := O + Vector2(200, 116)
const UP := Vector2(1020, 1094)
const DESK := O + Vector2(300, 126)
const TONGUE := O + Vector2(206, 217)
const SHELF := O + Vector2(98, 102)
const DECOR := [["ringer_ladder", 200, 90], ["ringer_bells", 98, 100], ["ringer_bed", 66, 176], ["ringer_desk", 300, 112], ["ringer_tongue", 206, 212], ["barrel", 352, 226], ["crate", 336, 236], ["lamp", 150, 104]]
const BODY := {"ringer_ladder": Rect2(-10, -8, 40, 8), "ringer_bells": Rect2(-46, -8, 92, 8), "ringer_bed": Rect2(-20, -16, 42, 16), "ringer_desk": Rect2(-20, -14, 42, 14), "ringer_tongue": Rect2(-28, -12, 58, 12)}


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	z.regions.append({"id": "ringer", "name": "Комната звонаря", "sub": "под колодцем · звона здесь не слышно", "rect": [O.x, O.y, RECT.size.x, RECT.size.y]})
	for at in BELLS:
		data.rects.append([at.x - 13, at.y - 7, 13, 7])
	data.rects.append([O.x, O.y, RECT.size.x, 88])
	data.rects.append([O.x, O.y, 38, RECT.size.y])
	data.rects.append([O.x + 362, O.y, 38, RECT.size.y])
	data.rects.append([O.x, O.y + 238, RECT.size.x, 32])
	for d in DECOR:
		var at := O + Vector2(d[1], d[2])
		if BODY.has(d[0]):
			var b: Rect2 = BODY[d[0]]
			data.props.append({"k": d[0], "x": at.x, "y": at.y})
			data.rects.append([at.x + b.position.x, at.y + b.position.y, b.size.x, b.size.y])
		else:
			preload("res://scripts/new_lands.gd").place(data, d[0], at)


static func spots() -> Array:
	var out := [_spot("well", "Заглянуть в колодец", WELL + Vector2(-16, 8), 40), _spot("up", "Подняться наверх", LADDER + Vector2(0, 14), 40), _spot("diary", "Читать тетрадь", DESK, 34),
		_spot("tongue", "Осмотреть язык колокола", TONGUE + Vector2(0, 8), 60)]
	for i in BELLS.size():
		out.append(_spot("guild:%d" % i, "Колокольчик гильдии", BELLS[i] + Vector2(0, 8), 44))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}


## Порядок звона: в каждом мире свой.
static func order(world_seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 71 + 29
	var out := range(BELLS.size())
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: int = out[i]
		out[i] = out[j]
		out[j] = keep
	return out


static func night(phase: float) -> bool:
	return phase >= NIGHT[0] and phase <= NIGHT[1]
