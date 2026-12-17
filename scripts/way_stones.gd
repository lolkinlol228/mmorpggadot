extends RefCounted
## Путевые камни: быстрый переход от камня к камню. Каждый будят своим способом, переход бесплатный,
## длится три секунды и срывается от удара или шага. Из боя не уйти.

const Quarter := preload("res://scripts/burnt_quarter.gd")
const STONES := {
	"town": {"name": "Пепельный Брод", "pos": Vector2(1108, 958), "region": "town", "how": "Открыт сразу"},
	"pier": {"name": "Пристань", "pos": Vector2(2092, 2332), "region": "forest", "how": "Дойди до Пристани"},
	"burnt": {"name": "Сгоревший квартал", "pos": Quarter.STONE, "region": "burnt", "how": "Сотри пепел с камня и прочти имя мастера его соседу в Броде"}}
const CAST := 3000
const CALM := 5000               # мс без ран, прежде чем камень отзовётся
const NEAR := 62.0


static func install(data: Dictionary) -> void:
	for id in STONES:
		var at: Vector2 = STONES[id].pos
		data.rects.append([at.x - 9, at.y - 8, 18, 8])
		data.zones.interact.append({"kind": "burnt", "action": "stone", "id": id, "label": "Путевой камень", "x": at.x, "y": at.y + 10, "h": 46})


static func awake(p: Dictionary, id: String) -> bool:
	match id:
		"town": return true
		"pier": return p.get("visited", {}).has("east")
		"burnt": return int(p.get("quarter", {}).get("stone", 0)) >= 2
	return false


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
			host.talents.travel(pid, STONES[trip.to].pos + Vector2(0, 20))
			host._all("c_world_pulse", [p.pos, 46.0, Color(0.5, 0.9, 0.88)])
