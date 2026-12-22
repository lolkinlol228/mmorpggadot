extends "res://scripts/riddle_base.gd"
## Хост: брёвна артели, медведь и мёд, светлячок Чёрной лощины и зарубки лесоруба.

const W := preload("res://scripts/woods.gd")
const FALL := 350                    # мс: столько падает одно бревно
const LIE := 2500                    # мс: потом лебёдка поднимает их снова
const LOG_HURT := 0.10
const HONEY := 30000                 # мс: потом мёд стекает
const HONEY_AGAIN := 6000
const WASPS := 3
const WALK := 2600                   # мс: медведь идёт к пню или обратно
const EAT := 26000
const BEAR_NEAR := 40.0              # ближе спящий медведь просыпается
const DEN_NEAR := 58.0
const PAW := 2200                    # мс между ударами лапы
const PAW_HURT := 0.18
const FLY_SLOW := 62.0
const FLY_FAST := 104.0
const FLY_REST := 900                # мс: светлячок отдыхает на повороте
const DARK := 1400                   # мс без света — и он гаснет
const FLY_AGAIN := 6000
const SEND := 120
const SPIDERS := 2

var dirs: Array = []
var fallen: Array = []
var falling := -1                    # какое бревно падает сейчас
var fall_at := 0
var raise_at := 0
var logs_until := 0
var honey := {}                      # pid -> [до какого времени, когда ранили в последний раз]
var honey_at := 0
var wasps: Array = []
var bear := "sleep"                  # sleep, go, eat, back
var bear_at := 0                     # когда кончится то, что он делает
var paw := {}
var fly_pid := 0                     # за кем светлячок; 0 — спит в фонаре
var fly := Vector2.ZERO
var way: PackedVector2Array = []
var turns: Array = []                # номера точек пути, где он отдыхает
var leg := 0
var rest_until := 0
var lit_at := 0
var fly_ready := 0
var sent_at := 0
var spiders: Array = []
var last := 0


func _init() -> void:
	dirs.resize(W.SIDE * W.SIDE)
	dirs.fill(3)


func state() -> Dictionary:
	var l: Array = W.layout(world_seed())
	return {"dirs": dirs.duplicate(), "rotten": l[0], "row": l[1], "fallen": fallen.duplicate(), "open": logs_until > 0,
		"honey": honey.keys(), "bear": bear, "fly": fly_pid != 0}


func send() -> void:
	host._all("c_secret", ["woods", state()])


func welcome(pid: int) -> void:
	host._to(pid, "c_secret", ["woods", state()])


func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	match what:
		"woods":
			if p.pos.distance_to(W.BOARD) <= REACH:
				_board(pid, p)
		"log":
			if i >= 0 and i < dirs.size() and p.pos.distance_to(W.post(i)) <= REACH:
				_turn(pid, i)
		"wedge":
			if p.pos.distance_to(W.WEDGE) <= REACH:
				_wedge(pid)
		"crate":
			var row: int = W.layout(world_seed())[1]
			if i == row and p.pos.distance_to(W.crate(row)) <= REACH:
				_crate(pid)
		"honey":
			if p.pos.distance_to(W.HIVE) <= REACH:
				_honey(pid, p)
		"stump":
			if p.pos.distance_to(W.STUMP) <= REACH:
				_stump(pid)
		"den":
			if p.pos.distance_to(W.DEN) <= DEN_NEAR:
				_den(pid)
		"lamp":
			if p.pos.distance_to(W.LAMP) <= REACH:
				_lamp(pid, p)


func _board(pid: int, p: Dictionary) -> void:
	var firsts: Array = p.get("firsts", [])
	var left := []
	if W.PAGES[0] not in firsts:
		left.append("сундук за брёвнами: поверни их, чтобы упали друг на друга, и вбей клин")
	if W.PAGES[1] not in firsts:
		left.append("берлога на северо-востоке: медведь уходит только на мёд, дупло с пчёлами к западу от неё")
	if W.PAGES[2] not in firsts:
		left.append("Чёрная лощина: разбуди светлячка в фонаре и не выходи из света")
	if left.is_empty():
		tell(pid, str(Story.SCENES["story:cut3"][1]), Story.VOICE)
	else:
		tell(pid, "Артель Егора. Его зарубок у тебя: %d из 3. Где искать: %s." % [W.pages(firsts), "; ".join(left)])


func tick(t: int) -> void:
	var dt := clampi(t - last, 0, 200)
	last = t
	_logs(t)
	_carry(t)
	_bear(t)
	if fly_pid != 0:
		_fly(t, dt)


# ---------- брёвна ----------

func _turn(pid: int, i: int) -> void:
	if falling >= 0 or raise_at > 0 or logs_until > 0:
		tell(pid, "Брёвна сейчас не повернуть: подожди, пока лебёдка поставит их на место.")
	elif i in W.layout(world_seed())[0]:
		tell(pid, "Это бревно сгнило: не повернуть, и падать на него бесполезно.")
	else:
		dirs[i] = (int(dirs[i]) + 1) % 4
		send()


func _wedge(pid: int) -> void:
	if falling >= 0 or raise_at > 0:
		tell(pid, "Подожди, пока лебёдка поставит брёвна на место.")
	elif logs_until > 0:
		tell(pid, "Засов уже сбит: открывай сундук.")
	else:
		falling = 0
		fall_at = last + FALL
		host._all("c_secret", ["woods_fall", [0, dirs[0]]])


func _logs(t: int) -> void:
	if falling >= 0 and t >= fall_at:
		_landed(t)
	elif raise_at > 0 and t >= raise_at or logs_until > 0 and t >= logs_until:
		raise_at = 0
		logs_until = 0
		fallen.clear()
		send()


func _landed(t: int) -> void:
	var i := falling
	var l: Array = W.layout(world_seed())
	var to: int = W.hits(i, dirs[i])
	falling = -1
	fallen.append(i)
	var a: Vector2 = W.post(i)
	var b := a + Vector2(W.DIRS[dirs[i]]) * W.GAP
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if int(p.hp) > 0 and p.pos.distance_to(Geometry2D.get_closest_point_to_segment(p.pos, a.lerp(b, 0.25), b)) < 10.0:
			host._hurt_player(pid, maxi(1, roundi(float(p.max_hp) * LOG_HURT)), -1, "log")
	if to == 100 + int(l[1]):
		logs_until = t + OPEN
		_say(W.crate(l[1]), "Последнее бревно сбило засов! Сундук артели открыт.", GOLD)
		host._all("c_world_pulse", [W.crate(l[1]), 30.0, GOLD])
	elif to >= 0 and to < 100 and to not in fallen and to not in l[0]:
		falling = to
		fall_at = t + FALL
		host._all("c_secret", ["woods_fall", [to, dirs[to]]])
	else:
		raise_at = t + LIE
		_say(W.post(4), "Бревно ударило в гнилое и увязло." if to in l[0] else "Бревно упало мимо. Лебёдка сейчас поднимет все.", Color.WHEAT)
	send()


func _say(at: Vector2, text: String, color: Color) -> void:
	for pid in host.players:
		if host.players[pid].pos.distance_to(at) < SHARE:
			tell(pid, text, color)


func _crate(pid: int) -> void:
	if logs_until == 0:
		tell(pid, "Засов сундука не поддаётся рукам. Его собьёт только падающее бревно.")
		return
	_share(pid, W.crate(W.layout(world_seed())[1]), W.PAGES[0], "Брёвна артели", 60, {"oak": 3, "ingot": 1}, "В сундуке артели инструмент, дубовые доски и общая касса.")


# ---------- медведь и мёд ----------

func _honey(pid: int, p: Dictionary) -> void:
	if honey.has(pid):
		tell(pid, "Мёд уже у тебя. Неси его на пень у берлоги.")
	elif bear != "sleep":
		tell(pid, "Медведь ещё сыт. Подожди, пока он вернётся к берлоге.")
	elif last < honey_at:
		tell(pid, "Пчёлы и осы слишком злые. Подожди немного.")
	else:
		honey_at = last + HONEY_AGAIN
		honey[pid] = [last + HONEY, int(p.get("hurt_at", 0))]
		wasps = wasps.filter(func(eid): return host.enemies.has(eid))
		for k in WASPS - wasps.size():
			var eid: int = host.host_enemies.spawn_at("wasp", W.HIVE + Vector2(-26 + 26 * k, -20), int(p.level), "warrior", true)
			wasps.append(eid)
		for eid in wasps:
			host.enemies[eid].target = pid
			host.enemies[eid].alert_until = Time.get_ticks_msec() + 20000
		tell(pid, "Мёд у тебя, осы это заметили! Неси его к пню у берлоги. Если тебя ранят, мёд выльется.", GOLD)
		send()


func _carry(t: int) -> void:
	for pid in honey.keys():
		var p: Dictionary = host.players.get(pid, {})
		var why := ""
		if p.is_empty() or int(p.hp) <= 0 or World.region_at(p.pos) != "forest":
			why = "Мёд пропал по дороге."
		elif int(p.get("hurt_at", 0)) != int(honey[pid][1]):
			why = "Тебя ранили, мёд вылился. Вернись к дуплу."
		elif t >= int(honey[pid][0]):
			why = "Мёд стёк по рукам. Попробуй донести быстрее."
		if why != "":
			honey.erase(pid)
			if not p.is_empty():
				tell(pid, why, Color.ORANGE)
			send()


func _stump(pid: int) -> void:
	if not honey.has(pid):
		tell(pid, "Пень весь в старых следах когтей и липкий. Медведь здесь что-то ел.")
		return
	if bear != "sleep":
		tell(pid, "Медведь уже ест.")
		return
	honey.erase(pid)
	bear = "go"
	bear_at = last + WALK
	send()
	_say(W.STUMP, "Медведь учуял мёд и идёт к пню. Берлога пуста, поторопись!", GOLD)


func _den(pid: int) -> void:
	if bear != "eat" and bear != "go":
		tell(pid, "Медведь спит у самого входа. Мимо не пройти, надо его увести.")
		return
	_share(pid, W.DEN, W.PAGES[1], "Берлога старого медведя", 70, {"rich_hide": 2, "rich_wood": 2}, "В берлоге порванная котомка лесоруба: монеты, шкуры и зарубка на дощечке.")


func _bear(t: int) -> void:
	if bear != "sleep" and t >= bear_at:
		match bear:
			"go":
				bear = "eat"
				bear_at = t + EAT
			"eat":
				bear = "back"
				bear_at = t + WALK
				_say(W.DEN, "Мёд кончился. Медведь возвращается!", Color.ORANGE)
			"back":
				bear = "sleep"
		send()
	if bear == "go":                                         # пока он идёт, есть время отойти от пня
		return
	var at: Vector2 = W.STUMP if bear == "eat" else W.BEAR
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if int(p.hp) > 0 and p.pos.distance_to(at) < BEAR_NEAR and t >= int(paw.get(pid, 0)):
			paw[pid] = t + PAW
			host._all("c_secret", ["woods_paw", p.pos])
			host._hurt_player(pid, maxi(1, roundi(float(p.max_hp) * PAW_HURT)), -1, "bear")


# ---------- светлячок ----------

func _lamp(pid: int, p: Dictionary) -> void:
	if fly_pid != 0:
		tell(pid, "Светлячок уже в пути: догоняй его свет.")
	elif last < fly_ready:
		tell(pid, "Светлячок ещё не разгорелся. Подожди немного.")
	elif W.PAGES[2] in p.get("firsts", []) and not _new_near(W.LAMP):
		tell(pid, "Светлячок дремлет: дорогу к корню ты уже знаешь.")
	else:
		_route()
		if way.size() < 2:
			return
		fly_pid = pid
		fly = way[0]
		leg = 1
		rest_until = last + FLY_REST
		lit_at = last
		tell(pid, "Светлячок проснулся. Иди за ним и не выходи из света: в темноте ждут пауки.", GOLD)
		send()
		_send_fly()


func _new_near(at: Vector2) -> bool:
	return host.players.values().any(func(p): return p.pos.distance_to(at) < SHARE and W.PAGES[2] not in p.get("firsts", []))


## Дорога каждый раз другая: три поворота из пяти, а между ними обычный проход по лощине.
func _route() -> void:
	var stops: Array = W.TURNS.duplicate()
	stops.shuffle()
	stops = [W.LAMP + Vector2(0, 14)] + stops.slice(0, 3) + [W.ROOT + Vector2(0, 16)]
	var g: AStarGrid2D = host.nav.grid("forest")
	way = PackedVector2Array()
	turns = []
	for k in stops.size() - 1:
		var part: PackedVector2Array = g.get_point_path(host.nav._free_cell(g, host.nav._cell(g, stops[k])), host.nav._free_cell(g, host.nav._cell(g, stops[k + 1])))
		if part.is_empty():
			continue
		way.append_array(part if k == 0 else part.slice(1))
		turns.append(way.size() - 1)


func _fly(t: int, dt: int) -> void:
	if t >= rest_until and leg < way.size():
		var part: int = turns.filter(func(k): return k < leg).size()
		fly = fly.move_toward(way[leg], (FLY_FAST if part % 2 == 1 else FLY_SLOW) * dt / 1000.0)
		if fly.distance_to(way[leg]) < 0.5:
			if leg in turns:
				rest_until = t + FLY_REST
			leg += 1
	var lit: bool = host.players.values().any(func(p): return int(p.hp) > 0 and p.pos.distance_to(fly) <= W.LIGHT)
	if lit:
		lit_at = t
	if leg >= way.size() and lit:
		var near := fly_pid
		_sleep(t)
		for pid in host.players:                             # открывает тот, кто дошёл
			if host.players[pid].pos.distance_to(W.ROOT) < W.LIGHT + 24.0:
				near = pid
				break
		_share(near, W.ROOT, W.PAGES[2], "Светлячок Чёрной лощины", 70, {"silver": 1, "moonflower": 1}, "Светлячок сел на корень. Под ним пустая яма со свежими краями: кто-то выкопал то, что тут лежало, и обронил кошель.")
		return
	if t - lit_at >= DARK:
		_dark(t)
		return
	if t >= sent_at:
		sent_at = t + SEND
		_send_fly()


func _send_fly() -> void:
	host._all("c_secret", ["woods_fly", fly])


func _sleep(t: int) -> void:
	fly_pid = 0
	fly_ready = t + FLY_AGAIN
	send()


func _dark(t: int) -> void:
	var pid := fly_pid
	_sleep(t)
	if not host.players.has(pid):
		return
	var p: Dictionary = host.players[pid]
	tell(pid, "Свет погас, и пауки это заметили. Вернись к фонарю.", Color.ORANGE)
	if int(p.hp) <= 0 or p.pos.distance_to(fly) > 300.0:
		return
	spiders = spiders.filter(func(eid): return host.enemies.has(eid))
	for k in SPIDERS - spiders.size():
		var at: Vector2 = host.Sites.open_point(World, p.pos + Vector2(-70 + 140 * k, -20))
		spiders.append(host.host_enemies.spawn_at("spider", at, int(p.level), "warrior", true))
	for eid in spiders:
		host.enemies[eid].target = pid
		host.enemies[eid].alert_until = Time.get_ticks_msec() + 8000


# ---------- зарубки ----------

func _page(pid: int, p: Dictionary) -> void:
	var n: int = W.pages(p.firsts)
	Story.show(host, pid, "story:cut%d" % n)
	if n == W.PAGES.size():
		_finish(pid, p, "secret:woodsman", "Зарубки лесоруба", "Все зарубки прочитаны. Егор закопал осколок в лощине, но яма под корнем пуста. Расскажи об этом Старому Иву.")
