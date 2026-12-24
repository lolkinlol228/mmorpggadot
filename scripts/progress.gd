extends RefCounted
## Темп прокачки: за что герой получает опыт, кроме убийств, и почему не выгодно часами бить один лагерь.
## Мера всему — «враг»: сколько опыта даёт обычный враг уровня героя (Rules.typical_xp).

const FIRST_KILL := 8            # первый враг вида стоит как восемь таких же
const FIRST := {"region": 10, "gather": 4, "craft": 5, "relic": 40}   # первый раз, в «врагах»
const BOUNTY := 1.5              # заказ даёт в полтора раза больше, чем сами враги по нему
const TIRED_KILLS := 40          # столько врагов одного лагеря — и учиться там больше нечему
const TIRED_MS := 600000         # отдых места
const TIRED_MULT := 0.5
const REST_AFTER := 72000.0      # секунд без игры (20 часов) — герой отдохнул
const REST_TIME := 1800.0        # секунд двойного опыта после отдыха


## Опыт за заказ: враги нужного уровня, с теми же скидками за слишком слабых. Босс считается один раз.
static func bounty_xp(b: Dictionary, level: int) -> int:
	var one := kill_xp(str(b.kind), int(b.lvl), level)
	return roundi(one * int(b.need) * (1.0 if b.kind in preload("res://scripts/boss_kinds.gd").FULL else BOUNTY))


static func kill_xp(kind: String, lvl: int, level: int) -> int:
	return load("res://scripts/enemy_combat.gd").new().xp_for({"level": lvl}, int(Rules.XP_FOR_KILL.get(kind, 5)), level)


## Первый раз бывает один. Возвращает true, если он случился сейчас.
static func first(host, pid: int, key: String, title: String, xp: int) -> bool:
	var p: Dictionary = host.players[pid]
	var known: Array = p.get_or_add("firsts", [])
	if key in known:
		return false
	known.append(key)
	host._to(pid, "c_announce", ["Впервые: %s · +%d опыта" % [title, xp], Color(0.75, 0.7, 1.0)])
	host.skills.give_xp(pid, xp)
	return true


static func first_of(host, pid: int, group: String, id: String, title: String) -> void:
	first(host, pid, group + ":" + id, title, roundi(Rules.typical_xp(int(host.players[pid].level)) * float(FIRST[group])))


## Убийство: вид врага и вожак впервые, усталость места, темп после 10 уровня. Возвращает множитель опыта.
static func on_kill(host, pid: int, e: Dictionary, xp: int) -> float:
	if e.is_empty():
		return 1.0
	if e.kind == "wolf":
		host.players[pid].wolf_at = Time.get_ticks_msec()     # стая у путевого камня не ответит
	preload("res://scripts/story.gd").kill(host, pid, e)
	if e.get("leader", "") != "":
		first(host, pid, "leader:" + str(e.leader), str(e.leader), xp)
	first(host, pid, "kill:" + str(e.kind), str(Items.ENEMIES[e.kind].name), xp if e.kind in preload("res://scripts/boss_kinds.gd").FULL or e.has("leader") else xp * FIRST_KILL)
	var plain: bool = not (e.kind in preload("res://scripts/boss_kinds.gd").FULL or e.has("leader"))
	return tired(host, pid, int(e.get("camp", -1))) * (pace(int(host.players[pid].level)) if plain else 1.0)


## После 10 уровня обычные враги учат меньше, с 14-го вдвое: стаю можно косить разом, а расти только на этом нельзя.
## Боссы, вожаки, задания, заказы и тайники дают прежний опыт.
static func pace(level: int) -> float:
	return clampf(remap(level, 10, 14, 1.0, 0.5), 0.5, 1.0)


static func tired(host, pid: int, camp: int) -> float:
	if camp < 0:
		return 1.0
	var t := Time.get_ticks_msec()
	var row: Array = host.players[pid].get_or_add("tired", {}).get(camp, [0, 0])
	if t - int(row[1]) > TIRED_MS:
		row = [0, t]
	row = [int(row[0]) + 1, t]
	host.players[pid].tired[camp] = row
	if int(row[0]) == TIRED_KILLS + 1:
		host._to(pid, "c_announce", ["Здесь ты всему научился: опыта вдвое меньше. Смени место, через 10 минут всё вернётся.", Color(1, 0.84, 0.45)])
	return TIRED_MULT if int(row[0]) > TIRED_KILLS else 1.0


## Вход в мир: кто не играл почти сутки, получает двойной опыт на полчаса.
static func arrive(host, pid: int) -> void:
	var p: Dictionary = host.players[pid]
	preload("res://scripts/story.gd").arrive(host, pid)
	var away := Time.get_unix_time_from_system() - float(p.get("seen", 0.0))
	if float(p.get("seen", 0.0)) > 0.0 and away >= REST_AFTER:
		p.rest = REST_TIME
	if float(p.get("rest", 0.0)) > 60.0:
		host._to(pid, "c_announce", ["Ты отдохнул: двойной опыт ещё %d мин." % ceili(float(p.rest) / 60.0), Color(0.75, 0.7, 1.0)])


static func tick(host, pid: int, delta: float) -> void:
	var p: Dictionary = host.players[pid]
	if float(p.get("rest", 0.0)) > 0.0:
		p.rest = maxf(0.0, float(p.rest) - delta)
	p.look_acc = float(p.get("look_acc", 0.0)) + delta
	if p.look_acc < 1.0:
		return
	p.look_acc = 0.0
	var here: String = World.region_at(p.pos)
	if here not in ["", "town"] and "region:" + here not in p.get("firsts", []):
		first_of(host, pid, "region", here, str(World.regions[here].name))


static func sanitize(out: Dictionary, d: Dictionary) -> void:
	out.firsts = []
	var known = d.get("firsts", [])
	if known is Array:
		for key in known.slice(0, 2000):
			if key is String and key.length() <= 60 and key not in out.firsts:
				out.firsts.append(key)
	out.book = load("res://scripts/finds.gd").sanitize(d.get("book"))
	for field in ["seen", "rest"]:
		var value = d.get(field, 0.0)
		out[field] = maxf(0.0, float(value)) if value is float or value is int else 0.0
	out.rest = minf(out.rest, REST_TIME)
