extends RefCounted
## Парящие скалы (ур. 22–24): гора ветряных мельниц. Их ветер дул в горны Литейной, пока третий удар не расколол гору.
## Куски поднялись на жилах удачи. Близкие люди связали мостами, а к дальним развернули старые ветродуи и летают по струе под парусом.
## Вниз скользят по канату. Шагом с края не упасть, но сдуть может: страховка вытянет, только больно. За мачту можно держаться.
## Земля — art/terrain/sky.py, постройки — art/buildings/lands.py, works.py, gear.py, edge.py, правила — sky_host.gd.

const O := Vector2(5400, 60)
const RECT := Rect2(5400, 60, 2400, 1300)
const NEED := "secret:second_master"
const SOUTH := Rect2(6566, 1320, 68, 40)
const HEIGHT := preload("res://assets/custom/world/sky_height.png")          # 0 пустота, 40 обрыв, 80 земля
const LAND := 60                                           # с такой высоты в карте начинается земля
const ISLES := {"dock": [1200, 1140, 262, 150], "mill": [470, 980, 300, 152], "village": [1930, 980, 310, 152], "masons": [400, 520, 246, 126],
	"pasture": [1980, 540, 256, 126], "yard": [1200, 660, 266, 126], "nest": [1200, 250, 336, 168], "tower": [2130, 190, 166, 92]}
const BOSS := O + Vector2(1200, 250)
const RING := Vector2(270, 130)                            # полуоси места боя: дальше обрыв
const STONE := O + Vector2(1090, 1112)
const YANA := O + Vector2(1306, 1146)
const MITYA := O + Vector2(1950, 556)
const MASTER := O + Vector2(2096, 236)
const CLOTH := O + Vector2(1745, 935)
const VALVES := O + Vector2(1216, 646)
const NEST := O + Vector2(2090, 470)
const HOLD := 32.0                                         # так близко к мачте ветер не сдует
const MASTS := [O + Vector2(1030, 190), O + Vector2(1370, 190), O + Vector2(1030, 325), O + Vector2(1370, 325), O + Vector2(1010, 640), O + Vector2(1120, 1034), O + Vector2(620, 1000), O + Vector2(1980, 940)]
const ARENA_MASTS := 4                                     # первые четыре стоят на вышке
const VANES := [["vane_cat", O + Vector2(330, 1050), "Кот"], ["vane_fish", O + Vector2(1870, 600), "Рыба"], ["vane_cock", O + Vector2(560, 480), "Петух"]]
const CHUNKS := [O + Vector2(300, 858), O + Vector2(236, 562), O + Vector2(2150, 590)]      # куски путевого камня
const FANS := [O + Vector2(682, 930), O + Vector2(1352, 636), O + Vector2(1462, 256)]
# полёты: откуда, куда, подпись, какой след нужен; первые три по струе вверх, дальше канаты вниз
const END := Vector2(10, -4)                      # нижний столбик каната: в шаге от места, где спрыгивают
const FLIGHTS := [[O + Vector2(658, 948), O + Vector2(1010, 706), "Лететь на Мачтовый двор", "secret:sky_mill"], [O + Vector2(1326, 656), O + Vector2(1200, 384), "Лететь к Ветряной вышке", "secret:sky_winds"],
	[O + Vector2(1436, 276), O + Vector2(2022, 206), "Лететь к Верхнему дому", "kill:boss_stormbird"],
	[O + Vector2(1010, 356), O + Vector2(1080, 716), "Съехать на Мачтовый двор", ""], [O + Vector2(1310, 734), O + Vector2(1270, 1058), "Съехать к подъёмнику", ""], [O + Vector2(2110, 266), O + Vector2(2016, 480), "Съехать на выпас", ""]]
const POSTS := [O + Vector2(984, 344), O + Vector2(1336, 726), O + Vector2(2084, 262)]       # столбы канатов
# куски вышки, которые Буревестник отрывает
const PIECES := [Rect2(6264, 230, 122, 150), Rect2(6430, 418, 150, 74), Rect2(6626, 410, 150, 82), Rect2(6520, 138, 170, 62)]
# вид, x, y, уровень, сколько, радиус
const CAMPS := [["stone_bird", 420, 930, 22, 2, 46], ["griffin", 380, 1090, 22, 1, 30], ["stone_bird", 330, 590, 23, 3, 46], ["stone_bird", 500, 440, 23, 2, 40], ["griffin", 1960, 920, 22, 2, 44],
	["stone_bird", 2110, 1080, 22, 2, 40], ["griffin", 2040, 500, 23, 3, 60], ["griffin", 1100, 700, 23, 2, 40], ["stone_bird", 1280, 590, 23, 2, 36], ["boss_stormbird", 1200, 230, 24, 1, 8]]
const DECOR := [["sky_house", 1190, 1046], ["sky_lift", 1376, 1132], ["crate", 1322, 1110], ["sacks", 1302, 1114], ["bench", 1150, 1066], ["lamp", 1128, 1160], ["lamp", 1262, 1180], ["barrel", 1264, 1040],       # пристань на горе
	["windmill", 520, 900], ["sacks", 582, 912], ["sacks", 470, 914], ["crate", 600, 900], ["wind_fan", 682, 930], ["vane_cat", 330, 1050],                                                                      # мельница
	["sky_house_cut", 1745, 935], ["sky_house", 1862, 908], ["sky_house", 2140, 1000], ["well", 1890, 1112], ["bench", 2084, 1050], ["lamp", 1910, 962], ["crate", 2196, 1012], ["sacks", 1800, 946],             # деревня
	["bird_block", 320, 506], ["stone_stack", 480, 526], ["stone_stack", 250, 520], ["vane_cock", 560, 480], ["crate", 390, 470],                                                                                 # двор камнерезов
	["goat_shed", 1816, 512], ["griffin_nest", 2090, 470], ["vane_fish", 1870, 600],                                                                                                                                 # выпас
	["sail_loft", 1056, 622], ["wind_valves", 1216, 646], ["wind_fan", 1352, 636], ["rope_slide", 1336, 726], ["crate", 1000, 658],                                                                              # мачтовый двор
	["wind_fan", 1462, 256], ["rope_slide", 984, 344],                                                                                                                                                                  # вышка
	["sky_tower", 2184, 200], ["rope_slide", 2084, 262], ["crate", 2236, 214]]                                                                                                                                            # верхний дом
const LABELS := [["Подъёмник", 1290, 1000], ["Мельница", 480, 800], ["Расколотая деревня", 1930, 812], ["Двор камнерезов", 400, 400], ["Козий выпас", 1970, 408], ["Мачтовый двор", 1200, 524], ["Ветряная вышка", 1200, 104], ["Верхний дом", 2130, 74]]
const BODY := {"sky_house": [Rect2(-38, -30, 76, 22)], "sky_house_cut": [Rect2(-38, -30, 62, 22)], "sky_lift": [Rect2(-36, -22, 72, 14)], "sky_tower": [Rect2(-26, -34, 52, 24)], "sail_loft": [Rect2(-54, -34, 108, 22)],
	"wind_valves": [Rect2(-48, -24, 96, 16)], "wind_fan": [Rect2(-24, -24, 48, 16)], "bird_block": [Rect2(-26, -24, 52, 16)], "stone_stack": [Rect2(-28, -22, 56, 16)], "goat_shed": [Rect2(-44, -24, 60, 16), Rect2(22, -10, 22, 6)],
	"griffin_nest": [Rect2(-26, -26, 52, 18)], "rope_slide": [Rect2(-8, -12, 18, 8)], "vane_cat": [Rect2(-7, -12, 14, 8)], "vane_fish": [Rect2(-7, -12, 14, 8)], "vane_cock": [Rect2(-7, -12, 14, 8)], "storm_mast": [Rect2(-6, -9, 12, 6)],
	"windmill": [Rect2(-22, -30, 44, 26)], "well": [Rect2(-14, -12, 28, 12)], "bench": [Rect2(-12, -6, 24, 5)]}
const NODES := [["herb", "herb", "moonflower", "Луноцвет", [[600, 1090], [2060, 1110]]], ["herb", "herb", "frostleaf", "Морозник", [[210, 480], [2150, 540], [1200, 1200]]],
	["torn_sail", "cloth", "sailcloth", "Старый парус", [[1090, 756], [1392, 742], [1786, 610]], 4]]      # два на дворе, где паруса чинили, третий ветер унёс на выпас
const NPCS := [["Яна", "хозяйка подъёмника", 1306, 1146, "yana"], ["Митя", "козопас", 1950, 556, "mitya"]]

static var map: Image


static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	z.regions.append({"id": "sky", "name": "Парящие скалы", "sub": "ур. 22–24 · ветер, полёты, Буревестник", "rect": _a(RECT)})
	for e in z.exits:
		if e.id == "cross_n":
			e.merge({"locked": false, "to": [SOUTH.get_center().x, SOUTH.position.y - 34], "min_level": 21, "label": "Парящие скалы · ур. 22–24", "need": NEED,
				"why": "Подъёмник возит только тех, кого ждут. Второй мастер из Утонувшего города знает, к кому наверх."}, true)
	z.exits.append({"id": "sky_s", "region": "sky", "rect": _a(SOUTH), "side": "bottom", "to": [6160, 3880], "label": "Перекрёсток · город"})
	for c in CAMPS:
		z.camps.append({"kind": c[0], "x": O.x + c[1], "y": O.y + c[2], "level": c[3], "n": c[4], "r": c[5], "leader": ""})
	for l in LABELS:
		z.labels.append([l[0], O.x + l[1], O.y + l[2]])
	for n in NPCS:
		z.npcs.append([n[0], n[1], O.x + n[2], O.y + n[3], n[4], "down"])
	for n in NODES:
		for at in n[4]:
			z.nodes.append({"id": "sky_%d_%d" % [at[0], at[1]], "sprite": n[0], "res": n[1], "yield_base": n[2], "label": n[3], "tier": n[5] if n.size() > 5 else 3, "x": O.x + at[0], "y": O.y + at[1]})
	for d in DECOR:
		_put(data, d[0], O + Vector2(d[1], d[2]))
	for at in MASTS:
		_put(data, "storm_mast", at)


static func _put(data: Dictionary, kind: String, at: Vector2) -> void:
	if not BODY.has(kind):
		preload("res://scripts/new_lands.gd").place(data, kind, at)
		return
	if kind != "wind_fan":                                     # лопасти крутит sky_view.gd
		data.props.append({"k": kind, "x": at.x, "y": at.y})
	for r: Rect2 in BODY[kind]:
		data.rects.append([at.x + r.position.x, at.y + r.position.y, r.size.x, r.size.y])


static func _a(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


static func inside(at: Vector2) -> bool:
	return RECT.has_point(at)


## Есть ли под этой точкой земля или настил моста.
static func solid(at: Vector2) -> bool:
	if not RECT.has_point(at):
		return true
	if map == null:
		map = HEIGHT.get_image()
		if map.is_compressed():
			map.decompress()
	return map.get_pixelv(Vector2i(at - O)).r8 >= LAND


## Остров, к которому относится место.
static func isle(at: Vector2) -> String:
	var out := ""
	var best := INF
	for id in ISLES:
		var i: Array = ISLES[id]
		var d := ((at - O - Vector2(i[0], i[1])) / Vector2(i[2], i[3])).length()
		if d < best:
			best = d
			out = id
	return out


## Ближайшая точка места боя: босс не вылетает за край вышки.
static func in_ring(at: Vector2) -> Vector2:
	var v := (at - BOSS) / RING
	return BOSS + v.limit_length(1.0) * RING


## Порядок вентилей в этом мире: какой по счёту ветер ловит каждый флюгер.
static func winds(world_seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 31 + 7
	var order := [0, 1, 2]
	for i in [2, 1]:
		var j := rng.randi_range(0, i)
		var keep: int = order[i]
		order[i] = order[j]
		order[j] = keep
	return order


static func spots() -> Array:
	var out := [_spot("yana", "Поговорить с Яной", YANA + Vector2(0, 14), 48), _spot("mitya", "Поговорить с Митей", MITYA + Vector2(0, 14), 48), _spot("master3", "Поговорить с мастером", MASTER + Vector2(0, 14), 48),
		_spot("cloth", "Снять парусину с чердака", CLOTH + Vector2(8, 10), 60), _spot("sail", "Натянуть парусину на лопасти", FANS[0] + Vector2(0, 10), 70), _spot("griffnest", "Обыскать гнездо", NEST + Vector2(0, 10), 40)]
	for i in 3:
		out.append(_spot("valve:%d" % i, "Повернуть вентиль: " + ["кот", "рыба", "петух"][i], VALVES + Vector2(-32 + 32 * i, 10), 94))
		out.append(_spot("vane:%d" % i, "Осмотреть флюгер", VANES[i][1] + Vector2(0, 10), 100))
		out.append(_spot("chunk:%d" % i, "Взять осколок камня", CHUNKS[i] + Vector2(0, 6), 26))
	for i in FLIGHTS.size():
		out.append(_spot("fly:%d" % i, FLIGHTS[i][2], FLIGHTS[i][0], 54))
	for i in ARENA_MASTS:
		out.append(_spot("mast:%d" % i, "Сбить молнии с мачты", MASTS[i] + Vector2(0, 10), 60))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}
