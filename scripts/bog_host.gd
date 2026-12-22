extends "res://scripts/riddle_base.gd"
## Хост: удача наоборот, топь, огоньки, неудачные сундуки, гать к дозорному и кормёжка Болотной Матки.

const B := preload("res://scripts/bog.gd")
const Swamp := preload("res://scripts/swamp.gd")
const Moves := preload("res://scripts/bog_moves.gd")
const SINK := 600                    # мс в топи без рывка — и героя затянуло
const SINK_HURT := 0.12
const LURE_HURT := 0.06
const TRAP_HURT := 0.15
const LOCK := 15000                  # мс: сундуки закрываются после ошибки
const LEECHES := 2
const PULL := 0.03                   # столько здоровья Матка пьёт из удара «Назло»
const FEED_WAIT := 21000             # мс между просьбами Матки
const FEED_TIME := 14000             # мс: столько она ждёт еду
const FEED_NEAR := 330.0
const CHOKE := 2500

var right := -1                      # какой огонёк верный
var round_at := 0                    # сколько раз уже пошли верно
var chest_open := -1
var chest_until := 0
var lying := [true, true, true, true]
var carry := {}                      # pid -> [какая доска, когда ранили в последний раз]
var laid := 0
var leeches: Array = []
var feed := {}                       # боссу: want, until, next
var last := 0


func state() -> Dictionary:
	return {"right": right, "step": round_at, "order": B.order(world_seed()), "open": chest_open, "lying": lying.duplicate(), "carry": carry.keys(),
		"laid": Swamp.laid, "back": Swamp.back, "want": int(feed.get("want", -1)), "boss": int(feed.get("eid", -1))}


func send() -> void:
	host._all("c_secret", ["bog", state()])


func welcome(pid: int) -> void:
	_way()
	host._to(pid, "c_secret", ["bog", state()])


## Настил общий: он цел, если его довели до конца или в мире есть тот, кто уже вывел Луку.
func _way() -> void:
	var saved: bool = host.players.values().any(func(p): return Swamp.SAVED in p.get("firsts", []))
	var now := Swamp.PLANKS if saved else laid
	if now == Swamp.laid and saved == Swamp.back:
		return
	Swamp.laid = now
	Swamp.back = saved
	send()


# ---------- удача наоборот ----------

## Удар героя: [критический ли, множитель, выпила ли его Матка].
func strike(pid: int, p: Dictionary, e: Dictionary, crit: bool) -> Array:
	var had: bool = p.get("spite", false)
	var out: Array = Swamp.luck(p, crit)
	var has: bool = p.get("spite", false)
	if had != has:
		host._to(pid, "c_secret", ["bog_luck", has])
	var drunk: bool = had and out[0] and e.kind == Moves.BOSS and Time.get_ticks_msec() < int(e.get("bad_luck", 0))
	if drunk:
		host.combat.provoked(e, pid)
		_heal(e, PULL)
		host._all("c_world_pulse", [e.pos, 46.0, Color(0.55, 0.9, 0.45)])
	return [out[0], out[1], drunk]


func luck_turned(e: Dictionary, seconds: float) -> void:
	host._all("c_secret", ["bog_drink", [e.id, seconds]])
	_say(e.pos, "Матка перевернула удачу: шесть секунд удар «Назло» лечит её. Потрать его на пиявок.", Color.ORANGE, FEED_NEAR)


func _heal(e: Dictionary, part: float) -> void:
	e.hp = mini(int(e.max_hp), int(e.hp) + ceili(float(e.max_hp) * part))
	host._all("c_enemy_hit", [e.id, e.hp, 0, false])


func _say(at: Vector2, text: String, color: Color, near := SHARE) -> void:
	for pid in host.players:
		if host.players[pid].pos.distance_to(at) < near:
			tell(pid, text, color)


# ---------- действия ----------

func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	match what:
		"watch":
			if p.pos.distance_to(B.WATCH) <= REACH:
				_watch(pid, p)
		"estate":
			if p.pos.distance_to(B.ESTATE) <= REACH:
				tell(pid, "«Здесь всё наоборот: красивое кусается, а хорошее прячут в гниль. Хозяин, уходя»." if B.PAGES[1] not in p.get("firsts", []) else "Записка хозяина усадьбы. Он предупреждал верно.")
		"wisp":
			if i >= 0 and i < B.ANGLES.size() and p.pos.distance_to(B.shore(i)) <= REACH:
				_wisp(pid, i)
		"bogchest":
			if i >= 0 and i < B.CHESTS.size() and p.pos.distance_to(B.CHESTS[i]) <= REACH:
				_chest(pid, p, i)
		"plank":
			if i >= 0 and i < B.PLANKS.size() and p.pos.distance_to(B.PLANKS[i]) <= REACH:
				_plank(pid, p, i)
		"bank":
			if p.pos.distance_to(B.BANK) <= REACH:
				_bank(pid)
		"luka":
			if p.pos.distance_to(B.LUKA) <= REACH:
				_luka(pid, p)
		"lukahome":
			if p.pos.distance_to(B.HOME) <= REACH and Swamp.SAVED in p.get("firsts", []):
				tell(pid, "Ребят уже не вернуть, но огни я теперь знаю в лицо. Матку бей, когда она подавится: она просит одно, а ты бросай другое.", Story.VOICE)
		"food":
			if i >= 0 and i < B.FOODS.size() and p.pos.distance_to(B.FOODS[i]) <= REACH:
				_food(pid, i)


func _watch(pid: int, p: Dictionary) -> void:
	var firsts: Array = p.get("firsts", [])
	var left := []
	if B.PAGES[0] not in firsts:
		left.append("огни над большим прудом выходят ночью, верный видит сам себя")
	if B.PAGES[1] not in firsts:
		left.append("в старой усадьбе на бугре три сундука")
	if B.PAGES[2] not in firsts:
		left.append("Лука ушёл на островок в Чёрной топи и не вернулся, нужны четыре доски")
	if left.is_empty():
		tell(pid, str(Story.SCENES["story:bog3"][1]), Story.VOICE)
	else:
		tell(pid, "Дозор Брода, шестеро. Листов Луки у тебя: %d из 3. Последние записи: %s." % [B.pages(firsts), "; ".join(left)])


func tick(t: int) -> void:
	last = t
	_way()
	_sink(t)
	_lights()
	_carry()
	if chest_open >= 0 and t >= chest_until:
		chest_open = -1
		send()
	_feed(t)
	for pid in host.players:                                 # с листами Луки в руках герой пришёл к Мире
		var p: Dictionary = host.players[pid]
		if "secret:swamp" in p.get("firsts", []) and "story:mira" not in p.firsts and host.eco._near(p, "shop"):
			Story.show(host, pid, "story:mira")


# ---------- топь ----------

func _sink(t: int) -> void:
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if not Swamp.in_swamp(p.pos) or int(p.hp) <= 0:
			p.erase("_sink")
			p.erase("_dry")
			continue
		if Swamp.mud(p.pos) != 2:
			p.erase("_sink")
			if Swamp.mud(p.pos) == 0:
				p._dry = p.pos
			continue
		if not p.has("_sink"):
			p._sink = t
		if t < int(p.get("invuln_until", 0)) and not p.get("admin_god", false):
			p._sink = t                                      # рывок держит на поверхности
		elif t - int(p._sink) >= SINK:
			p.erase("_sink")
			host._all("c_world_pulse", [p.pos, 26.0, Color(0.35, 0.45, 0.3)])
			host._hurt_player(pid, maxi(1, roundi(float(p.max_hp) * SINK_HURT)), -1, "bog")
			if int(p.hp) > 0:
				host.talents.travel(pid, p.get("_dry", Swamp.STONE))
				tell(pid, "Тебя затянуло. Чёрную топь не перейти без настила.", Color.ORANGE)


# ---------- огоньки ----------

func _lights() -> void:
	var on: bool = World.night >= 0.5
	if on == (right >= 0):
		return
	right = randi_range(0, B.ANGLES.size() - 1) if on else -1
	round_at = 0
	send()


func _wisp(pid: int, i: int) -> void:
	if right < 0:
		tell(pid, "Днём огней не видно. Они выходят ночью.")
		return
	if i != right:
		round_at = 0
		_next_light()
		host._hurt_player(pid, maxi(1, roundi(float(host.players[pid].max_hp) * LURE_HURT)), -1, "bog")
		if int(host.players[pid].hp) > 0:
			host.talents.travel(pid, B.MIRE)
			_ambush(pid, B.MIRE)
			tell(pid, "Огонь завёл тебя в трясину! Верный видит сам себя: смотри на воду под огнями.", Color.ORANGE)
		return
	round_at += 1
	host._all("c_world_pulse", [B.light(i), 34.0, Color(0.7, 1.0, 0.6)])
	if round_at < B.ROUNDS:
		_next_light()
		tell(pid, "Верный огонь! Он перелетел. Найди его ещё раз: %d из %d." % [round_at, B.ROUNDS], GOLD)
		return
	round_at = 0
	_next_light()
	_share(pid, B.shore(i), B.PAGES[0], "Огоньки", 90, {"moonflower": 1, "silver": 2}, "Огонёк остановился над корягой. Под ней сумка дозорных: серебро, луноцвет и лист Луки.")


func _next_light() -> void:
	right = (right + randi_range(1, B.ANGLES.size() - 1)) % B.ANGLES.size()
	send()


func _ambush(pid: int, at: Vector2) -> void:
	leeches = leeches.filter(func(eid): return host.enemies.has(eid))
	for k in LEECHES - leeches.size():
		var spot: Vector2 = host.Sites.open_point(World, at + Vector2(-54 + 108 * k, 10))
		leeches.append(host.host_enemies.spawn_at("leech", spot, maxi(13, int(host.players[pid].level)), "warrior", true))
	for eid in leeches:
		host.combat.provoked(host.enemies[eid], pid)


# ---------- сундуки ----------

func _chest(pid: int, p: Dictionary, i: int) -> void:
	if chest_open >= 0:
		tell(pid, "Крышки захлопнулись сами. Подожди, пока сундуки успокоятся.")
		return
	var kind: int = B.order(world_seed())[i]
	chest_open = i
	chest_until = last + LOCK
	send()
	match kind:
		0:
			host._hurt_player(pid, maxi(1, roundi(float(p.max_hp) * TRAP_HURT)), -1, "trap")
			if int(p.hp) > 0:
				_ambush(pid, B.CHESTS[i])
			tell(pid, "Нарядный сундук щёлкнул зубами, из него посыпались пиявки!", Color.ORANGE)
		1:
			tell(pid, "Пусто. Обычный сундук, обычное невезение.")
		2:
			_share(pid, B.CHESTS[i], B.PAGES[1], "Неудачные сундуки", 110, {"gem": 1, "bog_iron": 2}, "Гнилая крышка рассыпалась, а внутри сухо: монеты, самоцвет, железо и лист Луки.")


# ---------- гать ----------

func _plank(pid: int, _p: Dictionary, i: int) -> void:
	if Swamp.laid >= Swamp.PLANKS:
		tell(pid, "Настил уже готов, доски больше не нужны.")
	elif carry.has(pid):
		tell(pid, "Больше одной доски не унести. Клади её у Чёрной топи.")
	elif lying[i]:
		lying[i] = false
		carry[pid] = [i, int(host.players[pid].get("hurt_at", 0))]
		tell(pid, "Доска у тебя. Неси её к Чёрной топи на юго-востоке. Если тебя ранят, уронишь.", GOLD)
		send()


func _carry() -> void:
	for pid in carry.keys():
		var p: Dictionary = host.players.get(pid, {})
		var lost: bool = p.is_empty() or int(p.hp) <= 0 or not Swamp.in_swamp(p.pos)
		if lost or int(p.get("hurt_at", 0)) != int(carry[pid][1]):
			lying[int(carry[pid][0])] = true
			carry.erase(pid)
			if not p.is_empty():
				tell(pid, "Доска упала и уплыла туда, где лежала.", Color.ORANGE)
			send()


func _bank(pid: int) -> void:
	if Swamp.laid >= Swamp.PLANKS:
		tell(pid, "Настил держит. Иди по доскам и не сходи с них.")
	elif not carry.has(pid):
		tell(pid, "Кто-то начал мостить гать и бросил. На островке виден человек. Досок положено: %d из %d." % [laid, Swamp.PLANKS])
	else:
		carry.erase(pid)
		laid += 1
		_way()
		host._all("c_world_pulse", [B.BANK, 26.0, GOLD])
		_say(B.BANK, "Доска легла: %d из %d." % [laid, Swamp.PLANKS] if laid < Swamp.PLANKS else "Настил готов! Иди к островку по доскам.", GOLD)


func _luka(pid: int, p: Dictionary) -> void:
	if Swamp.SAVED in p.get("firsts", []):
		return
	_share(pid, B.LUKA, B.PAGES[2], "Дозорный Лука", 100, {"rich_hide": 2, "ingot": 2}, "Лука жив! Он намостил тропу на юг: теперь от Тихого озера до топей рукой подать.")
	_way()


# ---------- кормёжка Матки ----------

func _feed(t: int) -> void:
	var boss := {}
	for e in host.enemies.values():
		if e.kind == Moves.BOSS and e.has("fight") and int(e.fight.stage) >= 1 and int(e.hp) > 0:
			boss = e
	if boss.is_empty():
		if not feed.is_empty():
			feed = {}
			send()
		return
	if feed.is_empty() or int(feed.eid) != int(boss.id):
		feed = {"eid": boss.id, "want": -1, "next": t + 4000}
	elif int(feed.want) >= 0 and t >= int(feed.until):
		_heal(boss, 0.03)
		_say(boss.pos, "Матка не дождалась и проглотила пиявку: ей полегчало.", Color.ORANGE, FEED_NEAR)
		_fed(t)
	elif int(feed.want) < 0 and t >= int(feed.next):
		feed.want = randi_range(0, B.FOODS.size() - 1)
		feed.until = t + FEED_TIME
		_say(boss.pos, "Матка просит %s! Брось ей что-нибудь другое, и она подавится." % B.FOOD_NAMES[feed.want], GOLD, FEED_NEAR)
		send()


func _fed(t: int) -> void:
	feed.want = -1
	feed.next = t + FEED_WAIT
	send()


func _food(pid: int, i: int) -> void:
	var boss: Dictionary = host.enemies.get(int(feed.get("eid", -1)), {})
	if boss.is_empty() or int(feed.get("want", -1)) < 0:
		tell(pid, "Матка сейчас не голодна. Она попросит, когда разозлится." if boss.is_empty() else "Матка ещё жуёт. Подожди, пока попросит снова.")
		return
	if boss.pos.distance_to(B.FOODS[i]) > FEED_NEAR:
		tell(pid, "Матка слишком далеко: не добросить.")
		return
	host._all("c_shot", [B.FOODS[i], boss.pos, "goo", 0.0])
	if i == int(feed.want):
		_heal(boss, 0.06)
		_say(boss.pos, "Матка съела, что просила, и окрепла. Бросай другое!", Color.ORANGE, FEED_NEAR)
	else:
		host.combat.cancel(boss)
		boss.stun_until = last + CHOKE
		boss.guard = {"until": Time.get_ticks_msec() + CHOKE, "front": 1.3, "back": 1.3, "dir": boss.get("facing", Vector2.LEFT)}
		host._all("c_world_pulse", [boss.pos, 60.0, GOLD])
		_say(boss.pos, "Матка подавилась! Бей, пока не откашлялась.", GOLD, FEED_NEAR)
	_fed(last)


# ---------- листы Луки ----------

func _page(pid: int, p: Dictionary) -> void:
	var n: int = B.pages(p.firsts)
	Story.show(host, pid, "story:bog%d" % n)
	if n == B.PAGES.size():
		_finish(pid, p, "secret:swamp", "Листы дозорного Луки", "Все листы у тебя. Осколок в брюхе Матки, и за него уже кто-то платит. Расскажи об этом Стражнице у восточных ворот.")
