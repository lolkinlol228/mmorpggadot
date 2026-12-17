extends RefCounted
## Хост: загадка Сгоревшего квартала, вода и пожар. Что где лежит — burnt_quarter.gd.

const Quarter := preload("res://scripts/burnt_quarter.gd")
const Stones := preload("res://scripts/way_stones.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
const Wake := preload("res://scripts/stone_wake.gd")
const REACH := 62.0
const SHARE := 280.0                 # кусок портрета достаётся всем, кто рядом
const BARREL_CD := 18000
const SPLASH := 78.0
const WET := 2400                    # мс: Поджигатель мокрый и открытый
const BUCKET := 3
const FIRE_TIME := 150.0
const FIRE_GROW := 13.0              # секунд до нового очага
const FIRE_NEAR := 800.0
const GOLD := Color(1.0, 0.85, 0.4)
const LETTER := "«Сын, мы ушли запирать дверь под шахтой. Когда нас не станет, встанет каменный человек. Не буди его. Отец»"

var host
var barrels := {}                    # номер -> когда бочка снова полна
var _plan := {}


static func blank() -> Dictionary:
	return {"seed": 0, "searched": [], "shards": [], "cellar": false, "stone": 0}


static func sanitize(raw) -> Dictionary:
	var out := blank()
	if not raw is Dictionary:
		return out
	for key in ["seed", "stone"]:
		if raw.get(key) is int or raw.get(key) is float:
			out[key] = int(raw[key])
	out.stone = clampi(out.stone, 0, 2)
	out.cellar = raw.get("cellar") is bool and raw.cellar
	for key in ["searched", "shards"]:
		if raw.get(key) is Array:
			for v in raw[key]:
				if (v is int or v is float) and int(v) >= 0 and int(v) < (6 if key == "searched" else 4) and int(v) not in out[key]:
					out[key].append(int(v))
	return out


func plan() -> Dictionary:
	if _plan.is_empty():
		var owner := str(host.players.get(1, {}).get("hid", ""))
		if owner == "":
			return Quarter.layout("").merged({"seed": 1})
		_plan = Quarter.layout(owner)
		_plan.seed = (hash(owner) & 0x3fffffff) + 1
	return _plan


## Записи героя. В чужом мире куски лежат иначе: обыск начинается заново, найденное остаётся.
func notes(pid: int) -> Dictionary:
	var q: Dictionary = host.players[pid].get_or_add("quarter", blank())
	if int(q.seed) != int(plan().seed):
		q.seed = plan().seed
		q.searched = []
	return q


## Что видит клиент: знак на портрете и адрес соседа появляются, только когда герой их узнал.
func private(pid: int) -> Dictionary:
	var q := notes(pid).duplicate(true)
	q.sign = plan().cellar if q.shards.size() >= 4 else -1
	q.name = plan().name if int(q.stone) >= 1 else -1
	q.neighbor = plan().neighbor if int(q.stone) >= 1 else -1
	q.bucket = int(host.players[pid].get("bucket", 0))
	q.merge(Wake.private(host.players[pid]))
	return q


func handle(pid: int, arg: String) -> void:
	var p: Dictionary = host.players[pid]
	var what := arg.get_slice(":", 0)
	var id := arg.get_slice(":", 1) if ":" in arg else ""
	var i := int(id) if id.is_valid_int() else -1
	var message := ""
	match what:
		"house":
			if i >= 0 and i < Quarter.HOUSES.size() and p.pos.distance_to(Quarter.HOUSES[i] + Vector2(-6, 10)) <= REACH:
				message = house(pid, i)
		"stone":
			if p.pos.distance_to(Quarter.STONE) <= REACH:
				message = wipe(pid)
		"read":
			message = read(pid, id)
		"travel":
			message = Stones.start(host, pid, id)
		"flower", "ember", "wake":
			message = Wake.act(host, pid, what, id)
		"barrel":
			if i >= 0 and i < Quarter.BARRELS.size() and p.pos.distance_to(Quarter.BARRELS[i]) <= REACH:
				message = spill(i)
		"well":
			if p.pos.distance_to(Quarter.WELL) <= REACH and burning():
				p.bucket = BUCKET
				message = "Вода набрана: хватит на %d очага." % BUCKET
		"fire":
			message = douse(pid, i)
	if message != "":
		host._to(pid, "c_announce", [message, Color.WHEAT])
	host._send_self(pid)


# ---------- дома ----------

func house(pid: int, i: int) -> String:
	var q := notes(pid)
	if i in q.searched:
		return dig(pid, i)
	q.searched.append(i)
	var shard: int = plan().shards.find(i)
	if shard < 0:
		var coins := randi_range(8, 18)
		host.players[pid].coins += coins
		return "Под золой: %s. Портрета здесь нет." % Items.format_coins(coins)
	var at: Vector2 = Quarter.HOUSES[i]
	for other in host.players:
		if World.region_at(host.players[other].pos) != "burnt" or host.players[other].pos.distance_to(at) > SHARE:
			continue
		var mine := notes(other)
		if shard in mine.shards:
			continue
		mine.shards.append(shard)
		var whole: bool = mine.shards.size() >= 4
		host._to(other, "c_announce", ["Портрет собран! Посмотри, какой знак над дверью." if whole else "Кусок портрета: %d из 4" % mine.shards.size(), GOLD])
		host.skills.give_xp(other, roundi(Rules.typical_xp(int(host.players[other].level)) * 3.0))
		host._send_self(other)
	return ""


func dig(pid: int, i: int) -> String:
	var q := notes(pid)
	var p: Dictionary = host.players[pid]
	if q.cellar:
		return "Погреб уже пуст." if i == plan().cellar else "Здесь больше ничего нет."
	var t := Time.get_ticks_msec()
	if t < int(p.get("dig_at", 0)):
		return "Отдышись: копать можно через %d с." % ceili((int(p.dig_at) - t) / 1000.0)
	p.dig_at = t + 15000
	if i != plan().cellar:
		for side in [-1, 1]:
			var at: Vector2 = Sites.open_point(World, Quarter.HOUSES[i] + Vector2(48 * side, 18))
			host.moves.spawn_mini("looter", at, {"level": 4, "home": at, "roam": 80.0}, "warrior", pid)
		return "Под полом пусто, а на стук сбежались мародёры! Нужный дом покажет портрет."
	q.cellar = true
	var coins := 160
	p.coins += coins
	for m in [["coal", 6], ["ingot", 2]]:
		p.materials[m[0]] = mini(999, int(p.materials.get(m[0], 0)) + int(m[1]))
	var gear: Dictionary = Items.apply_level(Items.roll_drop(false, {"rare_find": 2.0}, 1, str(p.cls)), 5)
	host.rewards.reserve(gear, p.pos + Vector2(0, 16), pid, 120, false)
	host._to(pid, "c_announce", ["Погреб открыт! +%s, уголь, слитки и вещь рядом с тобой." % Items.format_coins(coins), GOLD])
	host._to(pid, "c_announce", ["Письмо: " + LETTER, Color(0.8, 0.9, 1.0)])
	host._all("c_world_pulse", [Quarter.HOUSES[i], 60.0, GOLD])
	host.skills.give_xp(pid, roundi(Rules.typical_xp(int(p.level)) * 15.0))
	return ""


# ---------- камень ----------

func wipe(pid: int) -> String:
	var q := notes(pid)
	if int(q.stone) >= 2:
		return ""
	q.stone = 1
	host._all("c_world_pulse", [Quarter.STONE, 26.0, Color(0.6, 0.58, 0.56)])
	return "Под пеплом надпись: «%s, %s». Прочти имя соседу в Броде." % [Quarter.MASTERS[plan().name], Quarter.HINTS[plan().neighbor]]


func read(pid: int, who: String) -> String:
	var q := notes(pid)
	var p: Dictionary = host.players[pid]
	if int(q.stone) != 1 or not World.zones.interact.any(func(s): return s.kind == "talk" and s.label == who and p.pos.distance_to(Vector2(s.x, s.y)) <= 80.0):
		return ""
	if who != Quarter.NEIGHBORS[plan().neighbor]:
		return ""
	q.stone = 2
	host._to(pid, "c_announce", ["Имя прочитано вслух. Путевой камень квартала проснулся!", Color(0.55, 0.95, 0.9)])
	host.skills.give_xp(pid, roundi(Rules.typical_xp(int(p.level)) * 10.0))
	return ""


# ---------- бочки во дворе ----------

## Вода гасит огонь вокруг бочки. Поджигатель, стоящий рядом, тухнет и открыт для ударов.
func spill(i: int) -> String:
	var t := Time.get_ticks_msec()
	if t < int(barrels.get(i, 0)):
		return "Бочка пуста, вода набежит через %d с." % ceili((int(barrels[i]) - t) / 1000.0)
	barrels[i] = t + BARREL_CD
	var at: Vector2 = Quarter.BARRELS[i]
	host._all("c_world_pulse", [at, SPLASH, Color(0.45, 0.75, 1.0)])
	preload("res://scripts/burnt_moves.gd").quench(host, at, SPLASH)
	for e in host.enemies.values():
		if e.pos.distance_to(at) > SPLASH:
			continue
		if e.kind == "arsonist":
			host.combat.cancel(e)
			e.stun_until = t + WET
			e.guard = {"until": t + WET, "front": 1.25, "back": 1.25, "dir": Vector2.LEFT}
			host._all("c_announce", ["Поджигатель промок! Бей!", Color(0.6, 0.85, 1.0)])
		elif e.kind == "ember_dog":
			e.slow_until = t + 3000
	return ""


func tick() -> void:
	Stones.tick(host)
	Wake.tick(host)


# ---------- пожар ----------

func burning() -> bool:
	return host.events.event.get("kind", "") == "fire"


func fire_begin(ev: Dictionary) -> void:
	var order := range(Quarter.FIRES.size())
	order.shuffle()
	ev.pos = Quarter.WELL
	ev.fires = order.slice(0, 5)
	ev.left = FIRE_TIME
	ev.t = FIRE_GROW
	ev.progress = _saved(ev)
	for p in host.players.values():
		p.erase("bucket")


func _saved(ev: Dictionary) -> float:
	return 1.0 - ev.fires.size() / float(Quarter.FIRES.size())


func fire_tick(ev: Dictionary, delta: float) -> void:
	var heroes: Array = host.events.near(FIRE_NEAR)
	if ev.fires.is_empty():
		host.events.finish(true, "Пожар потушен!", heroes)
		return
	if float(ev.left) <= 0.0:
		host.events.finish(false, "Огонь догорел сам, тушить больше нечего.")
		return
	ev.progress = _saved(ev)
	if heroes.is_empty():
		return
	ev.t = float(ev.t) - delta
	if float(ev.t) > 0.0:
		return
	ev.t = FIRE_GROW
	var free: Array = range(Quarter.FIRES.size()).filter(func(i): return i not in ev.fires)
	if not free.is_empty():
		ev.fires.append(free.pick_random())
	if host.events.alive() < 1 + heroes.size():
		var from: Vector2 = Sites.open_point(World, Quarter.FIRES[ev.fires.pick_random()] + Vector2(16, 10))
		var dog: Dictionary = host.events._foe("ember_dog", from)
		dog.home = from
	host.events._send()


func douse(pid: int, i: int) -> String:
	var p: Dictionary = host.players[pid]
	if not burning() or i not in host.events.event.fires or p.pos.distance_to(Quarter.FIRES[i]) > REACH:
		return ""
	if int(p.get("bucket", 0)) <= 0:
		return "Воды нет. Набери её в колодце посреди квартала."
	p.bucket = int(p.bucket) - 1
	host.events.event.fires.erase(i)
	host._all("c_world_pulse", [Quarter.FIRES[i], 34.0, Color(0.45, 0.75, 1.0)])
	host.events._send()
	return ""
