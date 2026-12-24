extends RefCounted
## Путевые камни: быстрый переход от камня к камню. Каждый будят своим способом, переход бесплатный,
## длится три секунды и срывается от удара или шага. Из боя не уйти.

const Quarter := preload("res://scripts/burnt_quarter.gd")
const STONES := {
	"town": {"name": "Пепельный Брод", "short": "Брод", "lv": 0, "levels": "город", "pos": Vector2(990, 1040), "region": "town", "how": "Открыт сразу"},
	"pier": {"name": "Пристань", "short": "Пристань", "lv": 5, "levels": "ур. 5–9", "pos": Vector2(2092, 2332), "region": "forest", "how": "Дойди до Пристани"},
	"burnt": {"name": "Сгоревший квартал", "short": "Квартал", "lv": 3, "levels": "ур. 3–6", "pos": Quarter.STONE, "region": "burnt", "how": "Сотри пепел с камня и прочти имя мастера его соседу в Броде"},
	"meadow": {"name": "Тихие луга", "short": "Луга", "lv": 1, "levels": "ур. 1–6", "pos": Vector2(1640, 4580), "region": "meadow", "how": "Принеси камню три разных полевых цветка"},
	"forest": {"name": "Волчий лес · у Круга", "short": "Лес", "lv": 6, "levels": "ур. 5–9", "pos": Vector2(3440, 1730), "region": "forest", "how": "Ночью ответь у камня на вой и постой тихо. Стая не отвечает тому, кто недавно убил волка"},
	"arena": {"name": "Круг Голема", "short": "Круг", "lv": 10, "levels": "ур. 9–12 · босс", "pos": Vector2(480, 3440), "region": "arena", "how": "Победи Голема"},
	"cave": {"name": "Пещера эха", "short": "Пещера", "lv": 9, "levels": "ур. 9–12", "pos": Vector2(1220, 3060), "region": "cave", "how": "Ударь рядом один раз и замри, пока не стихнет эхо"},
	"highlands": {"name": "Северный перевал", "short": "Перевал", "lv": 8, "levels": "ур. 8–13", "pos": Vector2(4168, 418), "region": "highlands", "how": "Донеси огонь от костра у входа на перевал, не получив ни одной раны"},
	"grove": {"name": "Шепчущая роща", "short": "Роща", "lv": 6, "levels": "ур. 6–8", "pos": preload("res://scripts/whisper_grove.gd").STONE, "region": "grove", "how": "Ночью пройди от холмов к камню по трём поющим грибам"},
	"lake": {"name": "Тихое озеро", "short": "Озеро", "lv": 5, "levels": "ур. 5–7", "pos": Vector2(4145, 3550), "region": "lake", "how": "Закинь удочку в омут у камня: со дна поднимется камень с тем же знаком"},
	"sands": {"name": "Стеклянные пески", "short": "Пески", "lv": 17, "levels": "ур. 17–20 · босс", "pos": preload("res://scripts/sands.gd").STONE, "region": "sands", "how": "Камень виден только в стекле. Встань там, где он должен стоять"},
	"foundry": {"name": "Литейная", "short": "Литейная", "lv": 24, "levels": "ур. 24–26 · босс", "pos": preload("res://scripts/foundry.gd").STONE, "region": "foundry", "how": "Отлей камню недостающий угол: форма ждёт в литейном дворе"},
	"sky": {"name": "Парящие скалы", "short": "Скалы", "lv": 22, "levels": "ур. 22–24 · босс", "pos": preload("res://scripts/sky.gd").STONE, "region": "sky", "how": "Собери у подъёмника камень из трёх кусков, разлетевшихся по островам"},
	"sunken": {"name": "Утонувший город", "short": "Город под водой", "lv": 19, "levels": "ур. 19–22 · босс", "pos": preload("res://scripts/sunken.gd").STONE, "stand": Vector2(0, 34), "region": "sunken", "how": "Донеси до камня на площади пузырь воздуха от трубы, не получив ни одной раны"},
	"cross": {"name": "Перекрёсток", "short": "Перекрёсток", "lv": 17, "levels": "город", "pos": preload("res://scripts/crossroads.gd").STONE, "region": "cross", "how": "Дойди до Перекрёстка"},
	"tract": {"name": "Западный тракт", "short": "Тракт", "lv": 15, "levels": "ур. 15–17 · босс", "pos": preload("res://scripts/tract.gd").STONE, "region": "tract", "how": "Доведи до камня обоз от заставы, не потеряв груз"},
	"swamp": {"name": "Гнилые топи", "short": "Топи", "lv": 14, "levels": "ур. 14–16 · босс", "pos": preload("res://scripts/swamp.gd").STONE, "region": "swamp", "how": "Соскреби мох у камня и отбейся от пиявок"},
	"mine": {"name": "Затопленная шахта", "short": "Шахта", "lv": 13, "levels": "ур. 13 · босс", "pos": Vector2(2740, 780), "region": "mine", "how": "Очисти шахту от панцирников, тогда вода уйдёт и от камня"}}
const CAST := 3000
const CALM := 5000               # мс без ран, прежде чем камень отзовётся
const NEAR := 62.0


static func install(data: Dictionary) -> void:
	for id in STONES:
		var at: Vector2 = STONES[id].pos
		data.rects.append([at.x - 9, at.y - 8, 18, 8])
		data.zones.interact.append({"kind": "burnt", "action": "stone", "id": id, "label": "Путевой камень", "x": at.x, "y": at.y + 10, "h": 46})
	load("res://scripts/stone_wake.gd").install(data)


static func awake(p: Dictionary, id: String) -> bool:
	match id:
		"town": return true
		"cross": return "region:cross" in p.get("firsts", [])
		"pier": return p.get("visited", {}).has("east")
		"burnt": return int(p.get("quarter", {}).get("stone", 0)) >= 2
		"arena": return "kill:golem" in p.get("firsts", [])
		"mine": return int(p.get("quests", {}).get("step", 0)) >= 3
	return "stone:" + id in p.get("firsts", [])


static func at_stone(p: Dictionary) -> String:
	for id in STONES:
		if p.pos.distance_to(STONES[id].pos) <= NEAR:
			return id
	return ""


## Хост: начать переход. Пустая строка — начат, иначе причина отказа.
static func start(host, pid: int, to: String) -> String:
	var p: Dictionary = host.players[pid]
	var here := at_stone(p)
	if here == "" or not STONES.has(to) or here == to:
		return "Подойди к путевому камню."
	for id in [here, to]:
		if not awake(p, id):
			return "Камень «%s» ещё спит. %s." % [STONES[id].name, STONES[id].how]
	if in_fight(host, pid):
		return "Из боя камень не уводит."
	if p.has("trip"):
		return ""
	var t := Time.get_ticks_msec()
	p.trip = {"to": to, "at": t + CAST, "pos": p.pos, "from": t}
	host._all("c_world_pulse", [p.pos, 34.0, Color(0.5, 0.9, 0.88)])
	return "Камень откликается. Постой три секунды."


static func in_fight(host, pid: int) -> bool:
	var p: Dictionary = host.players[pid]
	var t := Time.get_ticks_msec()
	if p.has("hurt_at") and t - int(p.hurt_at) < CALM:
		return true
	return host.enemies.values().any(func(e): return int(e.get("target", -1)) == pid and int(e.get("alert_until", 0)) > t and e.pos.distance_to(p.pos) < 260.0)


static func tick(host) -> void:
	var t := Time.get_ticks_msec()
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if not p.has("trip"):
			continue
		var trip: Dictionary = p.trip
		if int(p.hp) <= 0 or p.pos.distance_to(trip.pos) > 10.0 or int(p.get("hurt_at", 0)) > int(trip.from):
			p.erase("trip")
			host._to(pid, "c_announce", ["Переход прерван.", Color.ORANGE])
		elif t >= int(trip.at):
			p.erase("trip")
			host.professions.stop_work(pid)
			host.talents.travel(pid, STONES[trip.to].pos + STONES[trip.to].get("stand", Vector2(0, 20)))
			host._all("c_world_pulse", [p.pos, 46.0, Color(0.5, 0.9, 0.88)])
