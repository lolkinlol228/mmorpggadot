extends "res://scripts/riddle_base.gd"
## Хост Парящих скал: ветер по часам, полёты по струям, падение со страховкой, парусина, вентили и третий мастер.

const S := preload("res://scripts/sky.gd")
const Cross := preload("res://scripts/crossroads.gd")
const CLOTH := "secret:sky_cloth"
const MILL := "secret:sky_mill"
const WINDS := "secret:sky_winds"
const STORM := "kill:boss_stormbird"
const MASTER := "secret:third_master"
const CHUNK := "secret:sky_chunk"
const EVERY := 16000                       # мс от порыва до порыва
const WARN := 2500                         # сколько флаги предупреждают
const BLOW := 3500
const FALL := 0.12                         # столько здоровья стоит падение
const LEAST := 0.1                         # ниже этой доли страховка не роняет
const FLY := 0.95                          # секунд в воздухе
const SPENT := 12000                       # мс: столько сгоревшая мачта не держит

var last := 0
var next_wind := 0
var turned: Array = []                     # вентили, открытые в этой попытке
var safe := {}                             # pid -> где герой стоял твёрдо
var torn := -1                             # оторванный кусок вышки
var tear_at := 0
var tear_end := 0
var dropped := false
var charged := -1                          # мачта с гнездом молний
var charge_end := 0
var charge_by := -1
var charge_dmg := 0
var spent := {}                            # мачта -> до какого времени не держит


func welcome(pid: int) -> void:
	host._to(pid, "c_secret", ["sky", state()])


func state() -> Dictionary:
	return {"torn": torn, "tear": maxi(0, tear_at - last), "stay": maxi(0, tear_end - last), "charged": charged, "left": maxi(0, charge_end - last), "spent": spent.keys(), "turned": turned}


func _share_state() -> void:
	host._all("c_secret", ["sky", state()])


func boss() -> Dictionary:
	for e in host.enemies.values():
		if e.kind == "boss_stormbird":
			return e
	return {}


func tick(t: int) -> void:
	last = t
	_wind(t)
	for i in spent.keys():
		if t >= int(spent[i]):
			spent.erase(i)
			_share_state()
	if torn >= 0:
		if not dropped and t >= tear_at:
			dropped = true
			World.shut["sky_torn"] = S.PIECES[torn]
			for pid in host.players:
				var p: Dictionary = host.players[pid]
				if p.has("hp") and int(p.hp) > 0 and S.PIECES[torn].has_point(p.pos):
					fall(pid, p.pos)
		if t >= tear_end:
			calm_piece()
	if charged >= 0 and t >= charge_end:
		_burst()
	for pid in safe.keys():
		if not host.players.has(pid):
			safe.erase(pid)
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if p.has("hp") and S.inside(p.pos) and int(p.hp) > 0 and firm(p.pos):
			safe[pid] = p.pos


## Ветер один на все острова: сначала поворачиваются флаги, потом дует.
func _wind(t: int) -> void:
	if t < next_wind:
		return
	next_wind = t + EVERY
	if host.players.values().any(func(p): return p.has("pos") and S.inside(p.pos)):
		host._all("c_secret", ["sky_wind", [randi_range(0, 7), WARN / 1000.0, BLOW / 1000.0, 62.0 if fighting() else 46.0]])


func fighting() -> bool:
	var e := boss()
	return not e.is_empty() and int(e.hp) < int(e.max_hp)


## Стоит ли герой твёрдо: вокруг на два шага земля.
func firm(at: Vector2) -> bool:
	if World.blocked(at, 6.0) or (torn >= 0 and S.PIECES[torn].grow(14.0).has_point(at)):
		return false
	for i in 8:
		if not S.solid(at + Vector2.from_angle(i * TAU / 8.0) * 24.0):
			return false
	return true


func void_at(at: Vector2) -> bool:
	return not S.solid(at) or (torn >= 0 and dropped and S.PIECES[torn].has_point(at))


## Мачта, за которую держится герой, или -1. Сгоревшая не держит.
func mast_at(at: Vector2) -> int:
	for i in S.MASTS.size():
		if at.distance_to(S.MASTS[i]) <= S.HOLD and not spent.has(i) and i != charged:
			return i
	return -1


## Порыв: у мачты держит страховка, у стены останавливает стена, за краем начинается падение.
func blow(pid: int, dir: Vector2, length: float) -> void:
	var p: Dictionary = host.players[pid]
	if int(p.hp) <= 0 or Time.get_ticks_msec() < int(p.get("invuln_until", 0)) or p.get("admin_god", false):
		return
	if mast_at(p.pos) >= 0:
		host._all("c_world_pulse", [p.pos, 20.0, Color(0.8, 0.95, 1.0)])
		return
	var far := length * clampf(1.0 - float(host.gifts.mod(pid, "cc_resist")), 0.0, 1.0)
	var at: Vector2 = p.pos
	for i in ceili(far / 4.0):
		var to := at + dir * 4.0
		if void_at(to) or World.blocked(to, 5.0):             # край или стена: за краем через два шага уже пусто
			if void_at(at + dir * 18.0) and void_at(at + dir * 26.0):
				fall(pid, at + dir * 22.0)
				return
			break
		at = to
	if at.distance_to(p.pos) > 2.0:
		host._to(pid, "c_hero_effect", ["shove", 0.35, at - p.pos])


## Упал: страховочный канат Яны вытягивает туда, где герой стоял твёрдо.
func fall(pid: int, at: Vector2) -> void:
	var p: Dictionary = host.players[pid]
	var now := Time.get_ticks_msec()
	if now < int(p.get("invuln_until", 0)) or p.get("admin_god", false):
		return
	var back: Vector2 = _back(pid, p.pos)
	var least := ceili(float(p.max_hp) * LEAST)
	if int(p.hp) > least:
		var loss := mini(int(p.hp) - least, maxi(1, roundi(float(p.max_hp) * FALL)))
		p.hp -= loss
		p.hurt_at = now
		host._all("c_hp", [pid, p.hp, p.max_hp, -loss])
	_carry(pid, p, back, 900)
	host._to(pid, "c_teleport", [back, true])
	host._all("c_secret", ["sky_fall", [pid, at, back]])


func _back(pid: int, from: Vector2) -> Vector2:
	var at: Vector2 = safe.get(pid, Vector2.INF)
	if at != Vector2.INF and at.distance_to(from) < 260.0 and firm(at):
		return at
	var i: Array = S.ISLES[S.isle(from)]
	return host.Sites.open_point(World, S.O + Vector2(i[0], i[1] + 20))


func _carry(pid: int, p: Dictionary, to: Vector2, ms: int) -> void:
	var now := Time.get_ticks_msec()
	p.pos = to
	p.moved_at = now
	p.forced_from_until = now + ms
	p.invuln_until = maxi(int(p.get("invuln_until", 0)), now + ms + 600)
	safe[pid] = to


# ---------- бой ----------

func tear(i: int, warn: int, stay: int) -> void:
	torn = i
	dropped = false
	tear_at = last + warn
	tear_end = tear_at + stay
	_share_state()


func calm_piece() -> void:
	torn = -1
	dropped = false
	World.shut["sky_torn"] = Rect2()
	_share_state()


func charge(i: int, ms: int, e: Dictionary, dmg: int) -> void:
	charged = i
	charge_end = last + ms
	charge_by = int(e.id)
	charge_dmg = dmg
	_share_state()


func _burst() -> void:
	var at: Vector2 = S.MASTS[charged]
	var e: Dictionary = host.enemies.get(charge_by, {})
	spent[charged] = last + SPENT
	charged = -1
	_share_state()
	if not e.is_empty():
		host.moves._zone(e, "circle", at, 0.5, {"r": 170.0, "look": "spark", "dmg": charge_dmg})


## Босс погиб или ушёл: вышка снова цела.
func calm_down() -> void:
	calm_piece()
	charged = -1
	spent.clear()
	_share_state()


func _discharge(pid: int, i: int) -> void:
	if i != charged:
		return
	charged = -1
	host._all("c_world_pulse", [S.MASTS[i], 60.0, Color(0.7, 0.95, 1.0)])
	var e: Dictionary = host.enemies.get(charge_by, {})
	if not e.is_empty():
		host.moves.cancel(e)
		e.stun_until = maxi(int(e.get("stun_until", 0)), Time.get_ticks_msec() + 1800)
	tell(pid, "Молнии ушли по цепи в землю. Птица оглушена!", GOLD)
	_share_state()


# ---------- кнопки ----------

func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	var firsts: Array = p.get("firsts", [])
	var near := func(at: Vector2, k := 1.2) -> bool: return p.pos.distance_to(at) <= REACH * k
	match what:
		"yana":
			if near.call(S.YANA, 1.3):
				talk(pid, "Яна", "«%s»" % _yana(firsts))
		"mitya":
			if near.call(S.MITYA, 1.3):
				talk(pid, "Митя", "«%s»" % ("Козы на Верхнем доме уже пасутся. Как они туда попали, не спрашивай" if MASTER in firsts else "Грифоны коз не едят, они их стерегут. А вот чужих скидывают с края: встань к мачте и держись. Рыбу на столбе видел? Дед говорил, она ловит свой ветер, и зарубки на ней не зря"))
		"master3":
			if MASTER in firsts and near.call(S.MASTER, 1.3):
				talk(pid, "Третий мастер", "«Три куска у тебя. Литейная ждёт на севере, и Северин тоже. Только не торопись: он чует спешку»", third())
		"cloth":
			if near.call(S.CLOTH):
				_share(pid, S.CLOTH, CLOTH, "Парусина с чердака", 170, {"rich_hide": 2}, "Дом треснул пополам, а сундук на чердаке цел. В нём запасная парусина для ветродуя: мельник берёг её на чёрный день.")
		"sail":
			if near.call(S.FANS[0]):
				if CLOTH in firsts:
					_share(pid, S.FANS[0], MILL, "Ветродуй мельницы", 170, {"ingot": 3}, "Парусина натянута, лопасти пошли! Струя бьёт прямо к Мачтовому двору. Раскрой парус и лети.")
				else:
					tell(pid, "На лопастях одни рейки: парусину сорвало, когда гора треснула. Яна говорит, запасная была у мельника дома, в деревне.")
		"vane":
			if i in [0, 1, 2] and near.call(S.VANES[i][1]):
				var n: int = S.winds(world_seed()).find(i)
				host._to(pid, "c_secret", ["sky_vane", [i, n]])
				tell(pid, "%s. На столбе %s." % [S.VANES[i][2], ["одна зарубка: первый ветер", "две зарубки: второй ветер", "три зарубки: третий ветер"][n]], Color(0.8, 0.95, 1.0))
		"valve":
			if i in [0, 1, 2] and near.call(S.VALVES, 1.5):
				_valve(pid, i, firsts)
		"chunk":
			if i in [0, 1, 2] and near.call(S.CHUNKS[i]):
				_share(pid, S.CHUNKS[i], CHUNK + str(i), "Осколок путевого камня", 40, {}, "Осколок тёплый и тянет вниз, к подъёмнику. Там лежит основание камня.")
		"griffnest":
			if near.call(S.NEST):
				_share(pid, S.NEST, "secret:sky_nest", "Гнездо грифона", 220, {"gem": 2, "star_iron": 2}, "Среди перьев почтовая сумка. Письма о том, как Литейная просила мельников дуть сильнее, хотя горны уже трескались.")
		"fly":
			if i >= 0 and i < S.FLIGHTS.size() and near.call(S.FLIGHTS[i][0]):
				_fly(pid, p, i, firsts)
		"mast":
			if i >= 0 and i < S.ARENA_MASTS and near.call(S.MASTS[i]):
				_discharge(pid, i)


func _valve(pid: int, i: int, firsts: Array) -> void:
	if WINDS in firsts:
		tell(pid, "Все три ветра открыты. Струя к вышке ждёт у ветродуя.")
		return
	if i in turned:
		tell(pid, "Этот вентиль уже открыт.")
		return
	if int(S.winds(world_seed())[turned.size()]) != i:
		turned = []
		_share_state()
		tell(pid, "Ветры столкнулись, и трубы плюнули обратно! Порядок знают флюгеры: зарубки на их столбах.", Color.ORANGE)
		fall(pid, S.VALVES + Vector2(0, 130))
		return
	turned.append(i)
	host._all("c_world_pulse", [S.VALVES + Vector2(-32 + 32 * i, 0), 26.0, Color(0.7, 0.95, 1.0)])
	if turned.size() < 3:
		tell(pid, "Труба загудела ровно. Осталось вентилей: %d." % (3 - turned.size()), Color(0.8, 0.95, 1.0))
	else:
		turned = []
		_share(pid, S.VALVES, WINDS, "Три ветра", 200, {"gem": 1}, "Три ветра сошлись в один. Второй ветродуй гонит струю к Ветряной вышке. Там гнездится Буревестник.")
	_share_state()


func _fly(pid: int, p: Dictionary, i: int, firsts: Array) -> void:
	var f: Array = S.FLIGHTS[i]
	if f[3] != "" and f[3] not in firsts:
		tell(pid, ["Ветродуй стоит: на лопастях нет парусины.", "Струи нет. Три вентиля посреди двора открывают ветер, но порядок знают только флюгеры.", "Над вышкой кружит Буревестник: в бурю к Верхнему дому не долететь. Сначала победи птицу."][i])
		return
	if int(p.hp) <= 0 or not host.can_act(p) or Time.get_ticks_msec() < int(p.get("forced_from_until", 0)):
		return
	var from: Vector2 = p.pos
	_carry(pid, p, f[1], int(FLY * 1000.0))
	host._all("c_secret", ["sky_fly", [pid, from, f[1], FLY, i]])
	if i == 2:
		_master.call_deferred(pid)


func third() -> String:
	return Cross.MASTERS[Cross.masters(world_seed())[1]]


## Третий мастер встречает того, кто долетел до Верхнего дома.
func _master(pid: int) -> void:
	_share(pid, S.FLIGHTS[2][1], MASTER, "Третий мастер: " + third(), 350, {"gem": 3, "star_iron": 4}, "%s снимает с карниза самый тихий колокольчик и разворачивает третий кусок чертежа." % third())
	for other in host.players:
		if MASTER in host.players[other].get("firsts", []):
			Story.show(host, other, "story:third_master")


func _yana(firsts: Array) -> String:
	if MASTER in firsts:
		return "Долетел до Верхнего дома? Двенадцать лет туда никто не летал. Скажу внукам, что держала твой канат"
	if STORM in firsts:
		return "Буря стихла! С вышки теперь можно лететь к Верхнему дому. Третий ветродуй смотрит прямо на него"
	if WINDS in firsts:
		return "Вышку держит Буревестник. Когда сменит ветер, хватайся за мачту. И не стой под мачтой, когда она трещит"
	if MILL in firsts:
		return "На Мачтовом дворе три вентиля. Порядок вырезан на флюгерах: кот у мельницы, рыба на выпасе, петух у камнерезов"
	if CLOTH in firsts:
		return "Парусина у тебя? Неси к ветродую за мельницей, на западный остров, и натягивай"
	return "Пристегнись! С моим канатом упадёшь, но не пропадёшь. К дальним островам летают на ветродуе, а парусину с него сорвало. Запасная была в деревне, в расколотом доме"
