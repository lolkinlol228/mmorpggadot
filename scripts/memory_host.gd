extends RefCounted
## Хост: «Чья это вещь» (45 уровень). Герой приводит надетую реликвию на её место, а потом решает у Горна.
## Состояние лежит в самой вещи, поэтому уходит вместе с ней. Места, числа и слова — relic_memory.gd.

const Memory := preload("res://scripts/relic_memory.gd")
const Story := preload("res://scripts/story.gd")
const GOLD := Color(1, 0.85, 0.4)


## i — номер вещи в Memory.LIST. Вещь надета, пробуждена и стоит на своём месте.
static func recall(host, pid: int, i: int) -> void:
	if i < 0 or i >= Memory.LIST.size():
		return
	var id: String = Memory.LIST.keys()[i]
	var at: Vector2 = Memory.LIST[id].at
	var p: Dictionary = host.players[pid]
	var it := Memory.restless(p, id)
	if int(p.hp) <= 0 or int(p.get("trade", 0)) != 0 or it.is_empty() or World.region_at(p.pos) != World.region_at(at):
		return
	if p.pos.distance_to(at) > Memory.NEAR:
		host._to(pid, "c_announce", ["Подойди ближе.", Color.WHEAT])
		return
	it.memory = "seen"
	Story.show(host, pid, "feat:relic:" + id)
	for other in host.players:
		if World.region_at(host.players[other].pos) == World.region_at(at):
			host._to(other, "c_recall", [id, at])
	host._to(pid, "c_announce", ["Вещь вспомнила это место. Теперь с ней к Горну.", GOLD])
	host._all("c_equip", [pid, p.equip.duplicate(true)])
	host._send_self(pid)


## arg — «путь:uid». Возвращает, почему нельзя; пусто — решено (или решать нечего).
static func decide(host, pid: int, arg: String) -> String:
	var p: Dictionary = host.players[pid]
	var way := arg.get_slice(":", 0)
	if not Memory.WAYS.has(way) or int(p.hp) <= 0 or not host.professions.near_workshop(p):
		return ""
	if int(p.get("trade", 0)) != 0:
		return "Сначала закончи обмен."
	var it: Dictionary = load("res://scripts/relic_awake.gd").find(p, arg.trim_prefix(way + ":"))
	if not Memory.open(it, int(p.level)) or Memory.way(it) != "":
		return ""
	if Memory.state(it) != "seen":
		return "Сначала сходи с ней туда, куда просится: %s." % Memory.LIST[it.base].where
	var cost: Dictionary = Memory.COST[way]
	var need := {}
	for m in cost:
		if int(p.materials.get(m, 0)) < int(cost[m]):
			need[m] = int(cost[m]) - int(p.materials.get(m, 0))
	if not need.is_empty():
		return "Не хватает: %s." % load("res://scripts/feats.gd").stuff(need)
	for m in cost:
		p.materials[m] = int(p.materials[m]) - int(cost[m])
	it.memory = way
	load("res://scripts/item_guard.gd").fit(it, int(p.level))
	var firsts: Array = p.get_or_add("firsts", [])
	var key := "feat:memory:" + way
	Story.show(host, pid, key)
	if "%s:%s" % [key, Memory.LIST[it.base].whose] not in firsts:
		firsts.append("%s:%s" % [key, Memory.LIST[it.base].whose])
	host._all("c_equip", [pid, p.equip.duplicate(true)])
	host._all("c_world_pulse", [p.pos, 60.0, Items.color(it)])
	host._send_self(pid)
	return ""
