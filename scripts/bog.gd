extends RefCounted
## Загадки Гнилых топей: где что стоит. Правила — bog_host.gd, рисунок — bog_view.gd.
## Огоньки: ночью над прудом пять огней, и только один отражается в воде. Три раза пойди за ним.
## Неудачные сундуки: в топях всё наоборот, лучший сундук выглядит хуже всех.
## Гать: четыре доски до островка, где сидит дозорный Лука. Он же потом мостит короткий путь к озеру.
## Рядом с Маткой лежит еда: брось ей не то, что она просит.

const Swamp := preload("res://scripts/swamp.gd")
const O := Swamp.ORIGIN
const POND := O + Vector2(735, 330)
const ANGLES := [-160.0, -130.0, -95.0, -60.0, -25.0]
const ROUNDS := 3
const MIRE := O + Vector2(745, 478)                      # сюда заводит ложный огонь
const CHESTS := [O + Vector2(330, 200), O + Vector2(400, 188), O + Vector2(470, 200)]
const ESTATE := O + Vector2(352, 246)                    # записка у старой усадьбы
const WATCH := O + Vector2(196, 940)                     # доска в лагере дозорных
const PLANKS := [O + Vector2(690, 905), O + Vector2(900, 1080), O + Vector2(960, 905), O + Vector2(800, 1010)]
const BANK := O + Vector2(1012, 1010)
const LUKA := O + Vector2(1200, 976)
const HOME := O + Vector2(296, 946)                      # Лука дома, в лагере дозорных
const FOODS := [Swamp.BOSS + Vector2(-112, 26), Swamp.BOSS + Vector2(108, 34), Swamp.BOSS + Vector2(4, -84)]
const FOOD_NAMES := ["рыбу", "ягоды", "гриб"]
const PAGES := ["secret:lights", "secret:badchests", "secret:brother"]


static func install(data: Dictionary) -> void:
	for at in [ESTATE, WATCH]:
		data.props.append({"k": "board", "x": at.x, "y": at.y})
		data.rects.append([at.x - 10, at.y - 5, 20, 5])
	for at in CHESTS:
		data.rects.append([at.x - 11, at.y - 6, 22, 6])


## Где висит огонёк и откуда за ним идут.
static func light(i: int) -> Vector2:
	var a := deg_to_rad(ANGLES[i])
	return POND + Vector2(cos(a) * 128.0, sin(a) * 62.0)


static func shore(i: int) -> Vector2:
	var a := deg_to_rad(ANGLES[i])
	return POND + Vector2(cos(a) * 172.0, sin(a) * 106.0)


static func spots() -> Array:
	var out := [_spot("watch", "Прочесть доску дозорных", WATCH + Vector2(0, 10), 40), _spot("estate", "Прочесть записку", ESTATE + Vector2(0, 10), 40)]
	for i in ANGLES.size():
		out.append(_spot("wisp:%d" % i, "Пойти за огоньком", shore(i), 26))
	for i in CHESTS.size():
		out.append(_spot("bogchest:%d" % i, "Открыть сундук", CHESTS[i] + Vector2(0, 8), 26))
	for i in PLANKS.size():
		out.append(_spot("plank:%d" % i, "Взять доску", PLANKS[i] + Vector2(0, 6), 16))
	out.append(_spot("bank", "Положить доску", BANK, 22))
	out.append(_spot("luka", "Лука, дозорный", LUKA + Vector2(0, 10), 46))
	out.append(_spot("lukahome", "Лука, дозорный", HOME + Vector2(0, 10), 46))
	for i in FOODS.size():
		out.append(_spot("food:%d" % i, "Бросить %s Матке" % FOOD_NAMES[i], FOODS[i] + Vector2(0, 6), 20))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}


## Какой сундук где стоит в этом мире: 0 нарядный, 1 простой, 2 гнилой.
static func order(world_seed: int) -> Array:
	var all := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
	return all[absi(world_seed * 11 + 5) % all.size()]


static func pages(firsts: Array) -> int:
	return PAGES.filter(func(k): return k in firsts).size()
