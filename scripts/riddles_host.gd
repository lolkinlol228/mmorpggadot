extends RefCounted
## Хост: загадки Волчьего леса, три жаровни перевала, эхо пещеры и имена на камнях Круга. Где что стоит — riddles.gd.

const R := preload("res://scripts/riddles.gd")
const Progress := preload("res://scripts/progress.gd")
const GOLD := Color(1, 0.85, 0.4)
const REACH := 60.0
const SPIDERS := 2                   # столько пауков выпускает не тот кокон
const WOLF := "Белый волк"
const WOLF_AGAIN := 300000           # мс: белый волк выходит не чаще раза в пять минут

var host:
	set(v):
		host = v
		mine.host = v
		peaks.host = v
		woods.host = v
		bog.host = v
		road.host = v
		cross.host = v
		sands.host = v
		sunken.host = v
		sky.host = v
		foundry.host = v
		ringer.host = v
		deeds.host = v
		feats.host = v
		eve.host = v
var mine = preload("res://scripts/mine_riddles.gd").new()   # заслонки и немой колокольчик
var peaks = preload("res://scripts/peaks_host.gd").new()    # туры, подъёмник и тихий склон Седых пиков
var woods = preload("res://scripts/woods_host.gd").new()    # брёвна, медведь и светлячок Дальнего бора
var bog = preload("res://scripts/bog_host.gd").new()        # огоньки, сундуки и гать Гнилых топей, кормёжка Матки
var cross = preload("res://scripts/cross_host.gd").new()    # напёрсточник, мастера и кулачный круг Перекрёстка
var road = preload("res://scripts/tract_host.gd").new()     # засады, обоз и пропавшая повозка Западного тракта
var sands = preload("res://scripts/sands_host.gd").new()    # жар, водоносы, камень и дверь Стеклянных песков
var sunken = preload("res://scripts/sunken_host.gd").new()  # вода, воздух и водолазный колокол Утонувшего города
var sky = preload("res://scripts/sky_host.gd").new()        # ветер, полёты и третий мастер Парящих скал
var foundry = preload("res://scripts/foundry_host.gd").new()   # отливка, прессы и судьба колокола в Литейной
var ringer = preload("res://scripts/ringer_host.gd").new()  # семь колокольчиков и комната звонаря
var deeds = preload("res://scripts/deeds_host.gd").new()    # решения героя и то, чем они оборачиваются
var feats = preload("res://scripts/feats_host.gd").new()    # вехи героя: привычка, наборы умений, пробуждение
var eve = preload("res://scripts/eve_host.gd").new()        # Изнанка: вечер перед третьим ударом
var wolf_at := -WOLF_AGAIN           # когда белый волк выходил в последний раз
var lit := [false, false, false]     # жаровни перевала: общие для всех
var fire_from := 0                   # мс: когда зажгли первую из горящих
var open_until := 0                  # мс: до каких пор открыт пост гильдии
var echo_step := 0                   # сколько нот эха уже повторили верно (общее для всех)
var echo_dead: Array = []            # мертвецы, которых подняли ошибки: живых не больше ECHO_DEAD
const ECHO_DEAD := 3                 # больше не встаёт, но и подбирать мелодию перебором дорого
var echo_play_at := -10000           # мс: когда пещера играла мелодию в последний раз
const ECHO_NEAR := 320.0             # кто ближе к трубам, тот слышит и делит награду
var names_step := 0                  # сколько столбов Круга уже тронули верно
var names_wait := 0                  # мс: после ошибки камни остывают
var cracked := false                 # Голем выйдет с треснувшей бронёй, пока его не победят
const NAMES_COOL := 5000
const RING_NEAR := 420.0


func world_seed() -> int:
	return int(host.burnt.plan().seed)


func tell(pid: int, text: String, color := Color.WHEAT) -> void:
	host._to(pid, "c_announce", [text, color])


## Что видит игрок: какая нить не дрожит и какие коконы он уже вскрыл.
func state(pid: int) -> Dictionary:
	return {"still": R.still(world_seed()), "torn": host.players[pid].get("torn", []).duplicate()}


func welcome(pid: int) -> void:
	host._to(pid, "c_secret", ["riddles", state(pid)])
	host._to(pid, "c_secret", ["braziers", fire()])
	host._to(pid, "c_secret", ["names", names()])
	mine.welcome(pid)
	peaks.welcome(pid)
	woods.welcome(pid)
	bog.welcome(pid)
	road.welcome(pid)
	cross.welcome(pid)
	sands.welcome(pid)
	sunken.welcome(pid)
	sky.welcome(pid)
	foundry.welcome(pid)
	ringer.welcome(pid)
	eve.welcome(pid)


func names() -> Dictionary:
	var f: Dictionary = R.founders(world_seed())
	f.step = names_step
	f.cracked = cracked
	return f


## Жаровни для всех: какие горят, сколько осталось огню и посту, куда дует ветер.
func fire() -> Dictionary:
	var t := Time.get_ticks_msec()
	return {"lit": lit.duplicate(), "wind": R.wind(world_seed()),
		"left": maxf(0.0, (fire_from + R.FIRE - t) / 1000.0) if lit.has(true) and open_until <= t else 0.0,
		"open": maxf(0.0, (open_until - t) / 1000.0)}


func tick(t: int) -> void:
	peaks.tick(t)
	woods.tick(t)
	bog.tick(t)
	road.tick(t)
	cross.tick(t)
	sands.tick(t)
	sunken.tick(t)
	sky.tick(t)
	foundry.tick(t)
	ringer.tick(t)
	deeds.tick(t)
	feats.tick(t)
	eve.tick(t)
	if cracked:
		for e in host.enemies.values():
			if e.kind == "golem" and not e.has("cracked"):
				e.cracked = R.CRACK
	if open_until > 0 and t >= open_until:
		_out("")
	elif lit.has(true) and open_until == 0 and t >= fire_from + R.FIRE:
		_out("Огонь в жаровнях прогорел. Все три надо зажечь за %d секунд." % (R.FIRE / 1000))


func _out(why: String) -> void:
	lit = [false, false, false]
	fire_from = 0
	open_until = 0
	if why != "":
		_near(why, Color.ORANGE)
	host._all("c_secret", ["braziers", fire()])


## Сказать всем, кто на перевале у жаровен.
func _near(text: String, color := Color.WHEAT) -> void:
	for pid in host.players:
		if host.players[pid].pos.distance_to(R.POST) < 600.0:
			tell(pid, text, color)


func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	match what:
		"ask":
			preload("res://scripts/town_questions.gd").ask(host, pid, i)
		"cocoon":
			if i >= 0 and i < R.COCOONS.size() and p.pos.distance_to(R.COCOONS[i]) <= REACH:
				_cocoon(pid, p, i)
		"hollow":
			if p.pos.distance_to(R.HOLLOW) <= REACH:
				_hollow(pid, p)
		"brazier":
			if i >= 0 and i < R.BRAZIERS.size() and p.pos.distance_to(R.BRAZIERS[i]) <= REACH:
				_brazier(pid, i)
		"post":
			if p.pos.distance_to(R.POST) <= REACH:
				_post(pid, p)
		"listen":
			if p.pos.distance_to(R.WORDS) <= REACH:
				_listen(pid)
		"pipe":
			if i >= 0 and i < R.PIPES.size() and p.pos.distance_to(R.PIPES[i]) <= REACH:
				_pipe(pid, p, i)
		"pillar":
			if i >= 0 and i < R.PILLARS.size() and p.pos.distance_to(R.PILLARS[i]) <= REACH:
				_pillar(pid, i)
		_:
			if not mine.handle(pid, what, i):
				peaks.handle(pid, what, i)
				woods.handle(pid, what, i)
				bog.handle(pid, what, i)
				road.handle(pid, what, i)
				cross.handle(pid, what, i)
				sands.handle(pid, what, i)
				sunken.handle(pid, what, i)
				sky.handle(pid, what, i)
				foundry.handle(pid, what, i)
				ringer.handle(pid, what, i)
				deeds.handle(pid, what, i)
				feats.handle(pid, what, i)
				eve.handle(pid, what, i)


## Столб Круга. Верный по году — загорается; все шесть — броня Голема трескается. Ошибка гасит все.
func _pillar(pid: int, i: int) -> void:
	var t := Time.get_ticks_msec()
	if t < names_wait:
		tell(pid, "Камни ещё не остыли после ошибки. Подожди пару секунд.")
		return
	if cracked:
		tell(pid, "Знаки уже горят: броня Голема треснула. Победи его, и камни уснут до следующего.")
		return
	var order: Array = R.founder_order(world_seed())
	if order[names_step] != i:
		names_step = 0
		names_wait = t + NAMES_COOL
		_ring("Знаки гаснут: не тот мастер. Старший отлил первым — смотри годы на доске у входа.", Color.ORANGE)
	else:
		names_step += 1
		host._all("c_world_pulse", [R.PILLARS[i], 22.0, GOLD])
		if names_step == order.size():
			names_step = 0
			cracked = true
			for e in host.enemies.values():
				if e.kind == "golem":
					e.cracked = R.CRACK
			host._all("c_world_pulse", [R.RING, 90.0, GOLD])
			for other in host.players:
				var q: Dictionary = host.players[other]
				if q.pos.distance_to(R.RING) <= RING_NEAR:
					Progress.first(host, other, "secret:names", "Имена на камнях", roundi(Rules.typical_xp(int(q.level)) * 8.0))
			_ring("Все шесть знаков горят. По броне Голема бежит трещина: бить его теперь легче.", GOLD)
	host._all("c_secret", ["names", names()])


func _ring(text: String, color: Color) -> void:
	for other in host.players:
		if host.players[other].pos.distance_to(R.RING) <= RING_NEAR:
			tell(other, text, color)


## Надпись у труб, и пещера играет мелодию. Не чаще, чем она успевает доиграть.
func _listen(pid: int) -> void:
	tell(pid, "На камне выбито: «Эхо начинает с конца». Из глубины отвечают трубы.", Color(0.75, 0.85, 1.0))
	var t := Time.get_ticks_msec()
	if t - echo_play_at < int(R.NOTE * 1000.0 * 5):
		return
	echo_play_at = t
	echo_step = 0
	_echo({"play": R.melody(world_seed())})


## Удар в трубу. Верная нота — шаг вперёд, все четыре — награда тем, кто рядом. Ошибка поднимает мертвеца.
func _pipe(pid: int, p: Dictionary, i: int) -> void:
	var want: Array = R.melody(world_seed())
	want.reverse()
	var ok: bool = want[echo_step] == i
	_echo({"hit": i, "ok": ok})
	if not ok:
		echo_step = 0
		echo_dead = echo_dead.filter(func(eid): return host.enemies.has(eid))
		if echo_dead.size() >= ECHO_DEAD:
			tell(pid, "Эхо сбилось. Начни заново с конца мелодии.", Color.ORANGE)
			return
		var eid: int = host.host_enemies.spawn_at("undead", host.Sites.open_point(World, R.PIPES[i] + Vector2(-30 + 30 * echo_dead.size(), 40)), int(p.level))
		echo_dead.append(eid)
		host.enemies[eid].target = pid
		host.enemies[eid].alert_until = Time.get_ticks_msec() + 8000
		tell(pid, "Эхо сбилось, и из темноты поднимается мертвец!", Color.ORANGE)
		return
	echo_step += 1
	if echo_step < want.size():
		return
	echo_step = 0
	host._all("c_world_pulse", [R.PIPES[1].lerp(R.PIPES[2], 0.5), 50.0, GOLD])
	for other in host.players:
		var q: Dictionary = host.players[other]
		if q.pos.distance_to(R.PIPES[1]) > ECHO_NEAR:
			continue
		if Progress.first(host, other, "secret:echo", "Эхо повторяет", roundi(Rules.typical_xp(int(q.level)) * 8.0)):
			_give(other, q, 60, {"gem": 1})
			tell(other, "Эхо замолкает. В нише за трубами блестит самоцвет и чей-то кошель.", GOLD)
		else:
			tell(other, "Эхо замолкает. Ниша за трубами пуста: свою долю ты уже взял.")


func _echo(data: Dictionary) -> void:
	for other in host.players:
		if host.players[other].pos.distance_to(R.PIPES[1]) <= ECHO_NEAR * 1.5:
			host._to(other, "c_secret", ["echo", data])


## Зажечь жаровню. Если раньше неё должна гореть другая, ветер гасит все.
func _brazier(pid: int, i: int) -> void:
	var t := Time.get_ticks_msec()
	if lit[i]:
		tell(pid, "Эта жаровня уже горит.")
		return
	var order: Array = R.order(world_seed())
	var before: Array = order.slice(0, order.find(i))
	if before.any(func(k): return not lit[k]):
		var side := "восток" if R.wind(world_seed()) == 1 else "запад"
		_out("Ветер задул огонь. Снег летит на %s: начинай с той жаровни, куда он летит." % side)
		return
	if not lit.has(true):
		fire_from = t
	lit[i] = true
	host._all("c_world_pulse", [R.BRAZIERS[i], 26.0, Color(1, 0.6, 0.2)])
	if lit.all(func(v): return v):
		open_until = t + R.OPEN
		_near("Горят все три жаровни. Дверь поста гильдии открыта, но ненадолго!", GOLD)
		host._all("c_world_pulse", [R.POST, 40.0, GOLD])
	host._all("c_secret", ["braziers", fire()])


func _post(pid: int, p: Dictionary) -> void:
	if open_until <= Time.get_ticks_msec():
		tell(pid, "Сундук поста заперт. Он открывается, пока горят все три жаровни.")
		return
	if Progress.first(host, pid, "secret:braziers", "Три жаровни", roundi(Rules.typical_xp(int(p.level)) * 8.0)):
		_give(pid, p, 80, {"silver": 1, "oak": 3})
		tell(pid, "В сундуке поста жалованье дозорных и слиток серебра.", GOLD)
	else:
		tell(pid, "Сундук поста пуст: свою долю ты уже забрал.")


func _cocoon(pid: int, p: Dictionary, i: int) -> void:
	var torn: Array = p.get_or_add("torn", [])
	if "secret:threads" in p.get("firsts", []):
		tell(pid, "Коконы пусты: добычу ты уже забрал.")
		return
	if i in torn:
		tell(pid, "Этот кокон уже вскрыт.")
		return
	torn.append(i)
	if i == R.still(world_seed()):
		Progress.first(host, pid, "secret:threads", "Паучьи нити", roundi(Rules.typical_xp(int(p.level)) * 8.0))
		_give(pid, p, 50, {"rich_cloth": 2, "cloth": 4})
		tell(pid, "В коконе мешок с монетами и шёлк. Нить к нему не дрожала: по ней никто не полз.", GOLD)
		host._all("c_world_pulse", [R.COCOONS[i], 36.0, GOLD])
	else:
		for k in SPIDERS:
			var eid: int = host.host_enemies.spawn_at("spider", R.COCOONS[i] + Vector2(-14 + 28 * k, 14))
			host.enemies[eid].target = pid
			host.enemies[eid].alert_until = Time.get_ticks_msec() + 8000
		tell(pid, "Нить дрожала не зря: в коконе сидели пауки!", Color.ORANGE)
	host._to(pid, "c_secret", ["riddles", state(pid)])


func _hollow(pid: int, p: Dictionary) -> void:
	var t: int = Time.get_ticks_msec()
	if World.night > 0.5:
		if host.enemies.values().any(func(e): return e.get("leader", "") == WOLF):
			tell(pid, "Белый волк уже здесь.")
		elif t - wolf_at < WOLF_AGAIN:
			tell(pid, "У дупла пусто. Белый волк приходит не каждую ночь: загляни позже.")
		else:
			wolf_at = t
			_white_wolf(p)
		return
	if Progress.first(host, pid, "secret:hollow", "Дупло у волчьей тропы", roundi(Rules.typical_xp(int(p.level)) * 6.0)):
		_give(pid, p, 40, {"hide": 3})
		tell(pid, "В дупле клок белой шерсти и чья-то заначка. Шерсть свежая: хозяин приходит сюда ночью.", GOLD)
	else:
		tell(pid, "В дупле только белая шерсть. Хозяин приходит ночью.")


func _white_wolf(p: Dictionary) -> void:
	var at: Vector2 = host.Sites.open_point(World, R.HOLLOW + Vector2(46, 22))
	var eid: int = host.host_enemies.spawn_at("wolf", at, int(p.level))
	var e: Dictionary = host.enemies[eid]
	e.leader = WOLF
	e.elite = true
	host.combat.leader(e)
	host._all("c_enemy_elite", [eid, e.hp, e.max_hp])
	host._all("c_enemy_level", [eid, int(e.level)])
	host._all("c_announce", ["Из-за дерева выходит белый волк!", Color(0.85, 0.9, 1.0)])
	host._all("c_world_pulse", [at, 40.0, Color(0.85, 0.9, 1.0)])


func _give(pid: int, p: Dictionary, coins: int, mats: Dictionary) -> void:
	p.coins += coins
	for m in mats:
		p.materials[m] = mini(999, int(p.materials.get(m, 0)) + int(mats[m]))
	host._send_self(pid)
