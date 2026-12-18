extends RefCounted
## Загадки Затопленной шахты. Хост держит правила, mine_riddles_view.gd рисует.
## Вода и заслонки: три желоба, в каждом вода 0–2. Рычаг перепускает воду из одного желоба в соседний.
##   Касса гильдии за средним желобом: открыть можно, когда он сухой. Решается в три движения.
## Немой колокольчик: из пяти один не звенит. Ударь по нему рядом со звонарём — тот глохнет на минуту.

const Progress := preload("res://scripts/progress.gd")
const Story := preload("res://scripts/story.gd")
const CHANNELS := [Vector2(2710, 450), Vector2(2760, 450), Vector2(2810, 450)]   # середина желоба
const CHANNEL := Vector2(22, 70)                 # размер желоба
const LEVERS := [Vector2(2710, 525), Vector2(2760, 525), Vector2(2810, 525)]
const CASH := Vector2(2760, 392)                 # касса за средним желобом
const START := [1, 2, 1]                         # уровни воды в начале; до сухого среднего три движения
const FLOWS := [[0, 1], [1, 2], [2, 0]]          # куда перепускает вода: из какого желоба в какой
const BELLS := [Vector2(2900, 420), Vector2(2925, 420), Vector2(2950, 420), Vector2(2975, 420), Vector2(3000, 420)]
const DEAF := 60000                              # мс: столько звонарь не может звонить
const DEAF_NEAR := 420.0
const REACH := 60.0
const GOLD := Color(1, 0.85, 0.4)

var host
var water: Array = START.duplicate()


static func install(data: Dictionary) -> void:
	for at in CHANNELS:
		data.rects.append([at.x - CHANNEL.x / 2.0, at.y - CHANNEL.y / 2.0, CHANNEL.x, CHANNEL.y])
	data.props.append({"k": "chest", "x": CASH.x, "y": CASH.y})
	data.rects.append([CASH.x - 8, CASH.y - 5, 16, 5])


static func spots() -> Array:
	var out := []
	for i in LEVERS.size():
		out.append(_spot("lever:%d" % i, "Повернуть рычаг", LEVERS[i] + Vector2(0, 8), 26))
	out.append(_spot("cash", "Касса гильдии", CASH + Vector2(0, 10), 30))
	for i in BELLS.size():
		out.append(_spot("bell:%d" % i, "Ударить в колокольчик", BELLS[i] + Vector2(0, 12), 44))
	return out + Story.spots()


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}


## Какой рычаг что делает: в каждом мире рычаги перепутаны по-своему.
static func levers(world_seed: int) -> Array:
	var order := [0, 1, 2]
	var turns := absi(world_seed * 3 + 2) % 6
	for k in turns:
		var j := (k % 2) + 1
		var swap: int = order[0]
		order[0] = order[j]
		order[j] = swap
	return order.map(func(f): return FLOWS[f])


## Немой колокольчик этого мира.
static func mute(world_seed: int) -> int:
	return absi(world_seed * 11 + 4) % BELLS.size()


## Перепустить воду рычагом. Пусто, откуда льём, или полно, куда льём, — заслонка не идёт.
static func flow(levels: Array, move: Array) -> Array:
	if int(levels[move[0]]) <= 0 or int(levels[move[1]]) >= 2:
		return []
	var out := levels.duplicate()
	out[move[0]] -= 1
	out[move[1]] += 1
	return out


func world_seed() -> int:
	return int(host.burnt.plan().seed)


func tell(pid: int, text: String, color := Color.WHEAT) -> void:
	host._to(pid, "c_announce", [text, color])


func state() -> Dictionary:
	return {"water": water.duplicate(), "flows": levers(world_seed())}


func welcome(pid: int) -> void:
	host._to(pid, "c_secret", ["mine_riddles", state()])


func handle(pid: int, what: String, i: int) -> bool:
	var p: Dictionary = host.players[pid]
	match what:
		"lever":
			if i >= 0 and i < LEVERS.size() and p.pos.distance_to(LEVERS[i]) <= REACH:
				_lever(pid, i)
		"cash":
			if p.pos.distance_to(CASH) <= REACH:
				_cash(pid, p)
		"bell":
			if i >= 0 and i < BELLS.size() and p.pos.distance_to(BELLS[i]) <= REACH:
				_bell(pid, p, i)
		"severin":
			if p.pos.distance_to(Story.SEVERIN) <= REACH and not Story.show(host, pid, "story:severin"):
				tell(pid, str(Story.SCENES["story:severin"][1]), Story.VOICE)
		_:
			return false
	return true


func _lever(pid: int, i: int) -> void:
	var next := flow(water, levers(world_seed())[i])
	if next.is_empty():
		tell(pid, "Рычаг не идёт: в одном желобе пусто или в другом уже до краёв.")
		return
	water = next
	host._all("c_secret", ["mine_riddles", state()])


func _cash(pid: int, p: Dictionary) -> void:
	if int(water[1]) > 0:
		tell(pid, "Касса за средним желобом, а он под водой. Перепусти воду рычагами.")
		return
	if Progress.first(host, pid, "secret:cash", "Касса гильдии", roundi(Rules.typical_xp(int(p.level)) * 10.0)):
		p.coins += 150
		p.materials["silver"] = mini(999, int(p.materials.get("silver", 0)) + 2)
		host._send_self(pid)
		tell(pid, "Старая касса гильдии: жалованье шахтёров, которое так и не выдали, и два слитка серебра.", GOLD)
		host._all("c_world_pulse", [CASH, 36.0, GOLD])
	else:
		tell(pid, "В кассе пусто: свою долю ты уже забрал.")


## Звонкий колокольчик будит шахту, немой глушит звонарей рядом.
func _bell(pid: int, p: Dictionary, i: int) -> void:
	var t := Time.get_ticks_msec()
	host._all("c_secret", ["mine_bell", {"i": i, "mute": i == mute(world_seed())}])
	if i != mute(world_seed()):
		for e in host.enemies.values():
			if e.pos.distance_to(BELLS[i]) < DEAF_NEAR and int(e.get("target", -1)) == -1:
				e.target = pid
				e.alert_until = t + 6000
		tell(pid, "Колокольчик звенит на всю шахту. Кто-то идёт на звон.", Color.ORANGE)
		return
	var deaf := 0
	for e in host.enemies.values():
		if e.kind == "ringer" and e.pos.distance_to(BELLS[i]) < DEAF_NEAR:
			e.ring_at = maxi(int(e.get("ring_at", 0)), t + DEAF)
			if e.get("phase") == "ring":
				e.phase = ""
			e.deaf_until = t + DEAF
			deaf += 1
	if deaf == 0:
		tell(pid, "Глухой стук: этот колокольчик не звенит. Рядом нет звонаря, чтобы это проверить.")
		return
	Progress.first(host, pid, "secret:mute", "Немой колокольчик", roundi(Rules.typical_xp(int(p.level)) * 5.0))
	tell(pid, "Немой колокольчик гасит звон: звонари рядом не могут звонить целую минуту.", GOLD)
