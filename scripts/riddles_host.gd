extends RefCounted
## Хост: загадки Волчьего леса и три жаровни перевала. Где что стоит — riddles.gd.

const R := preload("res://scripts/riddles.gd")
const Progress := preload("res://scripts/progress.gd")
const GOLD := Color(1, 0.85, 0.4)
const REACH := 60.0
const SPIDERS := 2                   # столько пауков выпускает не тот кокон
const WOLF := "Белый волк"
const WOLF_AGAIN := 300000           # мс: белый волк выходит не чаще раза в пять минут

var host
var wolf_at := -WOLF_AGAIN           # когда белый волк выходил в последний раз
var lit := [false, false, false]     # жаровни перевала: общие для всех
var fire_from := 0                   # мс: когда зажгли первую из горящих
var open_until := 0                  # мс: до каких пор открыт пост гильдии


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


## Жаровни для всех: какие горят, сколько осталось огню и посту, куда дует ветер.
func fire() -> Dictionary:
	var t := Time.get_ticks_msec()
	return {"lit": lit.duplicate(), "wind": R.wind(world_seed()),
		"left": maxf(0.0, (fire_from + R.FIRE - t) / 1000.0) if lit.has(true) and open_until <= t else 0.0,
		"open": maxf(0.0, (open_until - t) / 1000.0)}


func tick(t: int) -> void:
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
