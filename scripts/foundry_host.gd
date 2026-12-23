extends "res://scripts/riddle_base.gd"
## Хост Литейной: струя металла по желобам, заслонки на цепях, решётка ямы, прессы в бою и голосование о колоколе.

const F := preload("res://scripts/foundry.gd")
const Burnt := preload("res://scripts/burnt_moves.gd")
const Moves := preload("res://scripts/foundry_moves.gd")
const WEIGHT := "secret:foundry_weight"
const CORNER := "secret:foundry_corner"
const FATE := "secret:bell_fate"
const SEVERIN := "kill:boss_severin"
const SPEED := 118.0                       # точек в секунду: столько бежит струя
const HOT := 7000                          # мс: столько жёлоб жжётся после струи
const REST := 12000                        # мс от плавки до плавки
const SINGE := 0.06                        # доля здоровья за касание горячего жёлоба
const FLOOD := 0.16                        # металл, пролитый в яму
const LEAST := 0.1                         # плавка по неосторожности не добивает
const SLAM := 4600                         # мс между ударами прессов
const SLAM_WARN := 1.3
const BUILD := 26000                       # мс между машинами
const VOTE := 30000
const CHOICES := ["recast", "smash", "ring"]
const TONGUE := "secret:tongue"                 # без языка колокола третьего пути нет

var last := 0
var turned := [0, 0, 0, 0, 0]
var flow := {}                             # откуда, куда, когда дойдёт
var hot: Array = []                        # [откуда, куда, до какого времени]
var rest_until := 0
var open := false                          # решётка поднята противовесом
var slam_at := 0                           # когда упадёт пресс
var slam_i := 0
var slam_next := 0
var build_at := 0
var vote := {}                             # until, who, picked
var read := false


func welcome(pid: int) -> void:
	_read()
	host._to(pid, "c_secret", ["foundry", state()])


func state() -> Dictionary:
	return {"turned": turned.duplicate(), "chains": F.chains(world_seed()), "open": open, "bell": World.bell, "rest": maxi(0, rest_until - last)}


func _share_state() -> void:
	host._all("c_secret", ["foundry", state()])


## Судьба колокола одна на весь мир и лежит рядом с его сохранением.
func _read() -> void:
	if not read:
		read = true
		var saved := str(Save.load_world().get("bell", ""))
		World.bell = saved if saved in CHOICES else ""


func boss() -> Dictionary:
	for e in host.enemies.values():
		if e.kind == Moves.BOSS:
			return e
	return {}


func fighting() -> bool:
	var e := boss()
	return not e.is_empty() and int(e.hp) < int(e.max_hp)


func heroes() -> Array:
	return host.players.keys().filter(func(pid):
		var p: Dictionary = host.players[pid]
		return p.has("hp") and int(p.hp) > 0 and F.inside(p.pos))


func tick(t: int) -> void:
	last = t
	_read()
	World.shut["pit_gate"] = Rect2() if open else F.GATE
	if not flow.is_empty() and t >= int(flow.at):
		_reached(str(flow.to))
	hot = hot.filter(func(h): return t < int(h[2]))
	if not hot.is_empty():
		_scald()
	_presses(t)
	if not vote.is_empty():
		_count(t)


# ---------- отливка ----------

func _run(from: Vector2, to: String) -> void:
	var at := F.point(to)
	var ms := int(from.distance_to(at) / SPEED * 1000.0)
	flow = {"from": from, "to": to, "at": last + ms}
	hot.append([from, at, last + ms + HOT])
	host._all("c_secret", ["fd_flow", [from, at, ms / 1000.0, HOT / 1000.0]])


## Струя дошла до заслонки или формы. Куда смотрит заслонка, решается в этот миг: её можно повернуть перед самой струёй.
func _reached(id: String) -> void:
	flow = {}
	if id.begins_with("g"):
		var i := int(id.substr(1))
		_run(F.GATES[i], F.FORK[i][int(turned[i])])
		return
	var at := F.point(id)
	host._all("c_world_pulse", [at, 40.0, Color(1.0, 0.7, 0.3)])
	match id:
		"weight":
			if not open:
				open = true
				_share_state()
			_all(WEIGHT, "Противовес", 220, {"ingot": 4}, "Чугунный груз лёг на цепь, и решётка над ямой поползла вверх. Там Северин.", "Груз отлит, решётка поднята.")
		"corner":
			_all(CORNER, "Угол путевого камня", 180, {"ingot": 3}, "Угол вышел чистым, по краю проступил знак дороги. Приставь его к камню у воздуховода.", "Ещё один угол. Камню хватит и первого.")
		"pigs":
			_all("secret:foundry_pigs", "Полный поддон чушек", 120, {"ingot": 8, "star_iron": 2}, "Чушки остыли ровными рядами. Лишнее железо всегда пригодится.", "Обычные чушки. Их здесь и так хватает.")
		"parts":
			if host.enemies.values().filter(func(o): return o.get("cast", false)).size() >= 2:
				_news("Детали легли на склад: сборка занята.")
				return
			_news("Детали ушли на сборку. Из-за стены отвечает скрежет: там собрали машину!", Color.ORANGE)
			var e: Dictionary = host.enemies[host.host_enemies.spawn_at("furnace_machine", World.move(F.YARD, Vector2(randf_range(-40, 40), 0)), 25, "warrior", true)]
			e.cast = true
			e.expires = Time.get_ticks_msec() + 60000
		"drain":
			_news("Металл ушёл в сток и застыл коркой. Ничего не вышло.")
		"pit":
			_news("Металл пошёл в яму! Жёлоб всегда ведёт туда, если его не отвести.", Color.ORANGE)
			host._all("c_secret", ["fd_lanes", [[0, 1, 2], 0.2, 1.8]])
			for pid in heroes():
				if F.in_pit(host.players[pid].pos):
					_burn(pid, FLOOD)


func _news(text: String, color := Color.WHEAT) -> void:
	for pid in heroes():
		tell(pid, text, color)


## Отливка общая: плавку пускают вдвоём, поэтому доля положена всем, кто в цеху.
func _all(key: String, title: String, coins: int, mats: Dictionary, text: String, again: String) -> void:
	for pid in heroes():
		var p: Dictionary = host.players[pid]
		if Progress.first(host, pid, key, title, roundi(Rules.typical_xp(int(p.level)) * 8.0)):
			_give(pid, p, coins, mats)
			tell(pid, text, GOLD)
		else:
			tell(pid, again)


func _scald() -> void:
	for pid in heroes():
		var p: Dictionary = host.players[pid]
		for h in hot:
			if last >= int(h[2]) - HOT - 200 and p.pos.distance_to(Geometry2D.get_closest_point_to_segment(p.pos, h[0], h[1])) < 9.0:
				_burn(pid, SINGE)
				break


func _burn(pid: int, part: float) -> void:
	var p: Dictionary = host.players[pid]
	var room := int(p.hp) - ceili(float(p.max_hp) * LEAST)
	if room > 0:
		Burnt.scorch(host, pid, mini(room, maxi(1, roundi(float(p.max_hp) * part))), -1)


func _tap(pid: int) -> void:
	if fighting():
		tell(pid, "Северин держит летку закрытой: металл нужен ему самому.")
	elif not flow.is_empty():
		tell(pid, "Плавка уже идёт. Смотри за струёй и крути колёса.")
	elif last < rest_until:
		tell(pid, "Печь набирает жар. Ещё %d с." % ceili((rest_until - last) / 1000.0))
	else:
		rest_until = last + REST
		host._all("c_world_pulse", [F.TAP, 60.0, GOLD])
		_run(F.SPOUT, "g0")
		_share_state()


func _turn(i: int) -> void:
	turned[i] = 1 - int(turned[i])
	var other: int = F.chains(world_seed())[i]
	if other >= 0:
		turned[other] = 1 - int(turned[other])
	host._all("c_world_pulse", [F.GATES[i], 18.0, Color(0.8, 0.85, 0.9)])
	_share_state()


# ---------- бой ----------

func pour_lanes(which: Array, warn: float) -> void:
	host._all("c_secret", ["fd_lanes", [which, warn, 1.3]])


## Прессы оживают, когда Северин ранен. Они бьют всех, и его машины тоже.
func _presses(t: int) -> void:
	var e := boss()
	if e.is_empty() or float(e.hp) > float(e.max_hp) * 0.7:
		slam_at = 0
		slam_next = 0
		build_at = 0
		return
	if build_at == 0:
		build_at = t + 2500
		slam_next = t + 3000
		_news("Северин стучит молотом по трубе, и прессы в яме оживают.", Color.ORANGE)
	if t >= build_at:
		build_at = t + BUILD
		if _machines().is_empty():
			var m: Dictionary = host.moves.spawn_mini("furnace_machine", World.move(e.pos, Vector2(60 if e.pos.x < F.BOSS.x else -60, 10)), e)
			m.built = true
			m.expires = Time.get_ticks_msec() + 90000
			_news("Он собрал машину. Замани её под пресс!", Color.ORANGE)
	if slam_at > 0 and t >= slam_at:
		slam_at = 0
		_slam(e)
	elif slam_at == 0 and t >= slam_next:
		slam_i = 1 - slam_i
		slam_at = t + int(SLAM_WARN * 1000.0)
		slam_next = slam_at + SLAM
		var stats: Dictionary = Items.ENEMIES[e.kind]
		host.moves._zone(e, "circle", plate(slam_i), SLAM_WARN, {"r": 32.0, "look": "rock", "press": true, "dmg": maxi(1, roundi(float(stats.dmg) * host.combat.dmg_mult(e) * 1.6))})
		host._all("c_secret", ["fd_press", [slam_i, SLAM_WARN]])


static func plate(i: int) -> Vector2:
	return F.PRESSES[i] + Vector2(0, -4)


func _machines() -> Array:
	return host.enemies.values().filter(func(o): return o.get("built", false))


func _slam(e: Dictionary) -> void:
	for m in _machines():
		if m.pos.distance_to(plate(slam_i)) <= 36.0:
			host._all("c_world_pulse", [m.pos, 60.0, Color(1.0, 0.75, 0.4)])
			host.host_enemies.despawn(int(m.id))
			host.moves.cancel(e)
			e.stun_until = maxi(int(e.get("stun_until", 0)), Time.get_ticks_msec() + 3000)
			_news("Пресс раздавил машину! Северин оглушён.", GOLD)


func boss_down() -> void:
	for m in _machines():
		host.host_enemies.despawn(int(m.id))
	_presses(last)


# ---------- судьба колокола ----------

func _fate(pid: int, p: Dictionary) -> void:
	if World.bell != "":
		tell(pid, "Судьба колокола уже решена.")
		return
	if SEVERIN not in p.get("firsts", []) or not boss().is_empty():
		return
	if vote.is_empty():
		vote = {"until": last + VOTE, "who": heroes().filter(func(o): return SEVERIN in host.players[o].get("firsts", [])), "picked": {}}
	elif pid not in vote.who:
		vote.who.append(pid)
	_show_vote()


func _show_vote() -> void:
	host._all("c_secret", ["fd_vote", {} if vote.is_empty() else {"left": maxf(0.0, (int(vote.until) - last) / 1000.0), "who": vote.who.duplicate(), "picked": vote.picked.duplicate(), "ring": _can_ring()}])


## Хватит одного, кто нашёл язык: позвонить смогут все, кто здесь.
func _can_ring() -> bool:
	return vote.get("who", []).any(func(o): return host.players.has(o) and TONGUE in host.players[o].get("firsts", []))


func _pick(pid: int, i: int) -> void:
	if vote.is_empty() or pid not in vote.who or i < 0 or i >= CHOICES.size() or vote.picked.has(pid) or CHOICES[i] == "ring" and not _can_ring():
		return
	vote.picked[pid] = i
	_show_vote()


func _count(t: int) -> void:
	vote.who = vote.who.filter(func(o): return host.players.has(o))
	for o in vote.picked.keys():
		if o not in vote.who:
			vote.picked.erase(o)
	if vote.picked.size() < vote.who.size() and t < int(vote.until):
		return
	var sums := CHOICES.map(func(_c): return 0)
	for i in vote.picked.values():
		sums[i] += 1
	var most: int = sums.max()
	vote = {}
	_show_vote()
	if most == 0:
		_news("Никто не решился. Колокол подождёт.")
		return
	var top := range(CHOICES.size()).filter(func(i): return sums[i] == most)
	_settle(CHOICES[top.pick_random()], top.size() > 1)


func _settle(what: String, tie: bool) -> void:
	World.bell = what
	Save.store_world({"bell": what, "bell_at": Time.get_unix_time_from_system()})
	host.land.riddles.deeds.bell_at = Time.get_unix_time_from_system()
	_share_state()
	if tie:
		_news("Голоса поделились поровну. Старый Ив бросил монету.")
	for pid in heroes():
		var p: Dictionary = host.players[pid]
		if SEVERIN not in p.get("firsts", []):
			continue
		if Progress.first(host, pid, FATE, "Судьба колокола", roundi(Rules.typical_xp(int(p.level)) * 12.0)):
			_give(pid, p, 400, {"gem": 3, "star_iron": 4})
		Story.show(host, pid, "story:" + what)
		if what == "ring":
			p.firsts.append("title:ringer")
			tell(pid, "Теперь тебя зовут Звонарём. На поясе у тебя маленький колокольчик.", GOLD)
			host._send_self(pid)
	host.land.riddles.ringer.welcome(0)
	host._all("c_world_pulse", [F.BELL, 220.0, GOLD])


# ---------- кнопки ----------

func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	var firsts: Array = p.get("firsts", [])
	var near := func(at: Vector2, k := 1.2) -> bool: return p.pos.distance_to(at) <= REACH * k and int(p.hp) > 0
	match what:
		"tap":
			if near.call(F.TAP):
				_tap(pid)
		"gate":
			if i >= 0 and i < F.GATES.size() and near.call(F.GATES[i]):
				_turn(i)
		"til":
			if near.call(F.BROTHER, 1.3):
				talk(pid, "Тиль", "«%s»" % _til(firsts), "Тиль пишет мелом")
		"plans":
			if near.call(F.PLANS, 1.3):
				_share(pid, F.PLANS, "secret:foundry_plans", "Чертёжная Северина", 200, {"gem": 1}, "На столе чертежи всех, кто сторожил осколки: где стоят, как бьют. На полях: «Уши залил. Звон больше не уговорит».")
		"shift":
			if near.call(F.SHIFT, 1.3):
				_share(pid, F.SHIFT, "secret:foundry_shift", "Доска последней смены", 120, {"rich_cloth": 2}, "Сорок имён, против каждого палочки за день. В последний день палочек нет, только мел: «Северин сказал лить дальше».")
		"fate":
			if near.call(F.BELL, 1.5):
				_fate(pid, p)
		"vote":
			if p.pos.distance_to(F.BELL) <= 420.0:
				_pick(pid, i)
		"ivbell":
			if SEVERIN in firsts and World.bell == "" and near.call(F.IV, 1.3):
				tell(pid, "Старый Ив: «Я и был тем звонарём. Мне двадцать шесть, остальные годы взял третий удар. Этот осколок держал тебя всё время. Решай, куда его»")


func _til(firsts: Array) -> String:
	if FATE in firsts:
		return "Мира написала! Зовёт домой. Скажи ей, что я приду, как остынут печи"
	if SEVERIN in firsts:
		return "Не слышу, но чувствую: пол больше не дрожит. Идите к колоколу, решайте"
	if WEIGHT in firsts:
		return "Решётка вверху. Он калит пол и роняет прессы. Его машина под прессом сплющится, как все"
	return "Мира думает, меня держат. А я сам остался: кто-то должен знать, как его остановить. Он в яме за решёткой, её поднимет груз. Отлей: первая заслонка прямо, вторая на главном жёлобе в отвод, дальше прямо"
