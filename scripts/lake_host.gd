extends RefCounted
## Хост: Тихое озеро. Лодки, зеркала островов, маяк и Туманный остров. Где что стоит — quiet_lake.gd.
## Зеркала общие для всех. Туманный остров виден, пока ночью луч маяка через зеркала падает на него.

const Q := preload("res://scripts/quiet_lake.gd")
const Stones := preload("res://scripts/way_stones.gd")
const Progress := preload("res://scripts/progress.gd")
const GOLD := Color(1, 0.85, 0.4)
const REACH := 60.0
const TROUT_CHANCE := 0.25
const NIGHT := 0.5                   # с этой темноты маяк горит

var host
var aims: Array = []                 # куда смотрит зеркало каждого острова (индекс в Q.AIMS[i])
var seen := false                    # Туманный остров сейчас в луче


func tell(pid: int, text: String, color := Color.WHEAT) -> void:
	host._to(pid, "c_announce", [text, color])


func _aims() -> Array:
	if aims.is_empty():
		aims = Q.start(str(host.burnt.plan().seed))
	return aims


func state() -> Dictionary:
	return {"aims": _aims().duplicate(), "seen": seen}


func welcome(pid: int) -> void:
	host._to(pid, "c_secret", ["lake", state()])


func tick() -> void:
	var now: bool = World.night >= NIGHT and Q.lit_mist(_aims())
	if now != seen:
		seen = now
		host._all("c_secret", ["lake", state()])
		if seen:
			for pid in host.players:
				if World.region_at(host.players[pid].pos) == "lake":
					tell(pid, "Луч маяка лёг на воду, и в тумане проступил остров.", GOLD)


func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	match what:
		"boat":
			_boat(pid, p)
		"mirror":
			if i >= 0 and i < 4 and p.pos.distance_to(Q.ISLANDS[i].mid) <= REACH:
				_mirror(pid, i)
		"light":
			if p.pos.distance_to(Q.LIGHT_SPOT) <= REACH:
				tell(pid, "Маяк смотрителя. Ночью его луч падает на зеркало Камышового острова, а куда дальше — решают зеркала." if World.night < NIGHT
					else "Маяк горит. Луч идёт на Камышовый остров, оттуда — куда смотрят зеркала.")
		"chest":
			if p.pos.distance_to(Q.ISLANDS[Q.MIST].mid) <= REACH:
				_chest(pid, p)


## Лодка у ближайшего причала везёт к следующему. Из боя не уплыть.
func _boat(pid: int, p: Dictionary) -> void:
	var here := ""
	for pier in [Q.PIER_N, Q.PIER_S] + Q.ISLANDS:
		if p.pos.distance_to(pier.land) <= REACH:          # с Туманного острова лодка уходит и днём
			here = pier.id
	if here == "":
		return
	if Stones.in_fight(host, pid):
		tell(pid, "Лодку не отвязать, пока на тебя нападают.", Color.ORANGE)
		return
	var to: Dictionary = Q.pier(Q.next_stop(here, seen))
	host.professions.stop_work(pid)
	host.talents.travel(pid, to.land)
	host._all("c_world_pulse", [to.boat, 30.0, Color(0.6, 0.8, 1.0)])
	if to.id == "mist":
		tell(pid, "Туманный остров. На западном берегу клюёт лунная форель, пока маяк разгоняет туман. Из неё готовят уху смотрителя.", GOLD)
	else:
		tell(pid, "Лодка довезла: " + str(to.name) + ".")


func _mirror(pid: int, i: int) -> void:
	_aims()
	aims[i] = (int(aims[i]) + 1) % Q.AIMS[i].size()
	var at: int = Q.AIMS[i][aims[i]]
	tell(pid, "Зеркало повёрнуто: теперь оно смотрит на " + ("туман над водой" if at == Q.MIST else str(Q.ISLANDS[at].name)) + ".")
	host._all("c_secret", ["lake", state()])
	tick()


func _chest(pid: int, p: Dictionary) -> void:
	if Progress.first(host, pid, "secret:lighthouse", "Туманный остров", roundi(Rules.typical_xp(int(p.level)) * 10.0)):
		p.coins += 120
		var mats := {"gem": 1, "rich_fish": 4}
		for m in mats:
			p.materials[m] = mini(999, int(p.materials.get(m, 0)) + int(mats[m]))
		host._send_self(pid)
		tell(pid, "В сундуке смотрителя кошель, самоцвет и вяленая рыба. На крышке: «Свет найдёт, кто ищет ночью».", GOLD)
	else:
		tell(pid, "Сундук смотрителя пуст: свою долю ты уже забрал.")


## Свет проверяем при завершении рыбалки. Первая форель гарантирована каждому герою.
func trout(p: Dictionary, at: Vector2) -> bool:
	if at.distance_to(Q.ISLANDS[Q.MIST].mid) > 44.0 or World.night < NIGHT or not Q.lit_mist(_aims()):
		return false
	return "gather:moon_trout" not in p.get("firsts", []) or randf() < TROUT_CHANCE


## После рыбалки: в омуте у камня на крючок попадается камень со знаком, и путевой камень просыпается.
func fished(pid: int, at: Vector2) -> void:
	if at.distance_to(Q.POOL) > 40.0 or Stones.awake(host.players[pid], "lake"):
		return
	tell(pid, "На крючке не рыба, а гладкий камень с тем же знаком, что на путевом.", GOLD)
	load("res://scripts/stone_wake.gd").wake(host, pid, "lake")
