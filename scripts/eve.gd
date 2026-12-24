extends RefCounted
## Изнанка: Сгоревший квартал за час до третьего удара, каким его помнят. Каждое воскрешение отнимает память, и вся она здесь.
## Дома и улицы стоят там же, где в настоящем квартале (burnt_quarter.gd): чья дверь, подскажут руины. Рисунки — art/terrain/eve.py, art/buildings/relics.py.

const Quarter := preload("res://scripts/burnt_quarter.gd")
const O := Vector2(100, 5240)
const RECT := Rect2(O, Vector2(900, 640))
const FROM := Vector2(2020, 3040)    # эта точка настоящего квартала совпадает с углом Изнанки
const ART := ["house", "forge", "house_b", "house", "house", "house_c"]
const HOME := 5                      # дом мастера Северина: на его двери колокольчик
const THINGS := ["подкова", "ключ", "рыба", "сноп", "подсолнух"]      # по вещи с каждого порога; дом тот же, что и знак

const DOOR := Vector2(2724, 3550)    # в настоящем квартале: от дома мастера осталась одна дверь
const START := O + Vector2(80, 112)
const EXIT := O + Vector2(80, 92)
const TABLE := O + Vector2(532, 368)
const WELL := O + Vector2(510, 305)
const FAR := O + Vector2(780, 337)   # отсюда приходит Тень
const EVENING := 80.0                # секунд до удара
const SLIP := 12.0                   # столько вечера съедает чужая дверь
const SHELTER := 46.0                # у порога дома, который вспомнили, удар не страшен

const ROADS := [[Vector2(80, 90), Vector2(80, 160), Vector2(95, 290), Vector2(210, 345), Vector2(440, 350), Vector2(740, 340), Vector2(790, 336)], [Vector2(440, 350), Vector2(470, 260), Vector2(500, 110)],
	[Vector2(440, 350), Vector2(350, 440), Vector2(330, 590)], [Vector2(740, 340), Vector2(730, 460), Vector2(745, 580)]]
const PATHS := [[Vector2(204, 218), Vector2(206, 345)], [Vector2(394, 183), Vector2(420, 350)], [Vector2(599, 218), Vector2(560, 345)], [Vector2(194, 488), Vector2(260, 500), Vector2(342, 470)],
	[Vector2(449, 533), Vector2(400, 555), Vector2(335, 548)], [Vector2(634, 508), Vector2(690, 520), Vector2(732, 500)]]


static func house(i: int) -> Vector2:
	return Quarter.HOUSES[i] - FROM + O


static func porch(i: int) -> Vector2:
	return house(i) + Vector2(-8, 14)


static func thing(i: int) -> Vector2:
	return TABLE + Vector2(-38 + i * 19, 0)


static func install(data: Dictionary) -> void:
	data.zones.regions.append({"id": "eve", "name": "Изнанка", "sub": "вечер перед третьим ударом", "rect": [O.x, O.y, RECT.size.x, RECT.size.y]})
	for i in ART.size():
		data.rects.append([house(i).x - 38, house(i).y - 38, 76, 36])
	data.rects.append([WELL.x - 14, WELL.y - 12, 28, 12])
	data.rects.append([TABLE.x - 48, TABLE.y - 14, 98, 14])
	var cell := 10                       # пустоту не помнит никто: туда не ступить
	for y in range(0, int(RECT.size.y), cell):
		var from := -1
		for x in range(0, int(RECT.size.x) + cell, cell):
			var empty: bool = x < int(RECT.size.x) and _depth(Vector2(x + 5, y + 5)) > -8.0
			if empty and from < 0:
				from = x
			elif not empty and from >= 0:
				data.rects.append([O.x + from, O.y + y, x - from, cell])
				from = -1


## Меньше нуля — место помнят. Та же форма, что в art/terrain/eve.py, без рваного края.
static func _depth(at: Vector2) -> float:
	var out := minf(_far(at, ROADS) - 48.0, _far(at, PATHS) - 24.0)
	out = minf(out, (at - Vector2(510, 327)).length() - 76.0)
	for i in ART.size():
		var d := at - house(i) + O + Vector2(0, 6)
		out = minf(out, Vector2(d.x / 1.35, d.y).length() - 60.0)
	return out


static func _far(at: Vector2, lines: Array) -> float:
	var out := 9999.0
	for line in lines:
		for i in line.size() - 1:
			out = minf(out, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])))
	return out


static func spots() -> Array:
	var out := [_spot("evedoor", "Войти в дверь", DOOR + Vector2(0, 8), 62), _spot("eveexit", "Вернуться в квартал", EXIT + Vector2(0, 10), 62), _spot("evevera", "Вера", porch(HOME) + Vector2(24, 4), 48)]
	for i in THINGS.size():
		out.append(_spot("evetake:%d" % i, "Взять: " + THINGS[i], thing(i) + Vector2(0, 8), 32))
	for i in ART.size():
		out.append(_spot("evehome:%d" % i, "Постучать", porch(i), 44))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}
