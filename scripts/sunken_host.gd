extends "res://scripts/riddle_base.gd"
## Хост Утонувшего города: уровень воды, воздух героев, пузырь для камня, склад, баржа и водолазный колокол.

const S := preload("res://scripts/sunken.gd")
const Cross := preload("res://scripts/crossroads.gd")
const Stones := preload("res://scripts/way_stones.gd")
const Wake := preload("res://scripts/stone_wake.gd")
const CRANK := "secret:sunk_crank"
const PIN := "secret:sunk_pin"             # второй штифт ворота и загубник от ученика
const CHOIR := "kill:boss_choir"
const MASTER := "secret:second_master"
const WARN := 3000                         # мс от скрипа ворота до первой воды
const FLOW := 0.17                         # уступов в секунду: один уровень примерно за шесть секунд
const AGAIN := 15000                       # мс: чаще ворот не крутят
const AIR := 20.0                          # секунд под водой; с загубником вдвое больше
const BREATH := 60.0                       # набирают в пузыре и на суше, долей в секунду
const LEAST := 0.1                         # ниже этой доли здоровья вода не топит
const BUBBLE := 14000                      # мс: столько живёт пузырь в руках
const VENT_R := 28.0
const HALL_DEEP := 0.8
const HALL_SPEED := 0.35

var target := 2                            # куда крутили ворот: 0 гавань, 1 набережная, 2 улицы
var flow: float = S.LEVELS[2]
var start_at := 0
var turned_at := -AGAIN
var hall := 0.0                            # сколько воды хор нагнал в свой дом
var stolen := 0                            # до этого времени пузыри в доме молчат
var loose := false                         # цепь водолазного колокола снята
var air := {}                              # pid -> 0..100
var shown := {}
var choke := {}
var bubbles := {}                          # pid -> [с какого времени, до какого]
var last := 0
var sent := []


func welcome(pid: int) -> void:
	host._to(pid, "c_secret", ["sunken", state()])


func state() -> Dictionary:
	return {"target": target, "flow": flow, "wait": maxi(0, start_at - last), "hall": hall_goal(), "loose": loose, "stolen": stolen > last, "bubbles": bubbles.keys()}


func _share_state() -> void:
	var now := [target, start_at, hall_goal(), loose, stolen > last, bubbles.keys()]
	if now != sent:
		sent = now
		host._all("c_secret", ["sunken", state()])


func calm() -> bool:
	return is_equal_approx(flow, S.LEVELS[target])


func boss() -> Dictionary:
	for e in host.enemies.values():
		if e.kind == "boss_choir":
			return e
	return {}


## Хор бьётся: ранен и рядом есть живой герой.
func fighting() -> bool:
	var e := boss()
	return not e.is_empty() and int(e.hp) < int(e.max_hp) and host.players.values().any(func(p): return p.has("hp") and int(p.hp) > 0 and S.in_hall(p.pos))


func hall_goal() -> float:
	var e := boss()
	return HALL_DEEP if fighting() and float(e.hp) / float(e.max_hp) <= 0.7 else 0.0


func tick(t: int) -> void:
	var delta := clampf((t - last) / 1000.0, 0.0, 0.5) if last > 0 else 0.0
	last = t
	if t >= start_at:
		flow = move_toward(flow, S.LEVELS[target], FLOW * delta)
	hall = move_toward(hall, hall_goal(), HALL_SPEED * delta)
	World.shut["choir"] = S.GATE if target > 0 or not calm() else Rect2()
	World.shut["dive_bell"] = Rect2() if risen() else Rect2(S.BELL + Vector2(-26, -30), Vector2(48, 22))
	for pid in air.keys():
		if not host.players.has(pid):
			for d in [air, shown, choke, bubbles]:
				d.erase(pid)
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if p.has("hp"):
			_breathe(pid, p, t, delta)
			_carry(pid, p, t)
	_jellies()
	_share_state()


## Медузы живут только в воде: ушла вода — ушли и они, вернулась — их принесло обратно.
func _jellies() -> void:
	for e in host.enemies.values():
		if e.kind == "jellyfish" and S.inside(e.pos):
			if S.wet(e.pos, flow, hall):
				e.sea = e.pos
			elif S.wet(e.get("sea", e.pos), flow, hall):
				e.pos = e.sea
			else:
				host.host_enemies.despawn(e.id)


func _flooded() -> void:
	var camps: Array = World.zones.camps
	for i in camps.size():
		if camps[i].kind == "jellyfish" and S.inside(Vector2(camps[i].x, camps[i].y)):
			for n in int(camps[i].n) - host.host_enemies._camp_alive(i):
				host.host_enemies.spawn_in_camp(i, false)


## Здесь ли может появиться враг: медузе нужна вода.
func can_live(kind: String, at: Vector2) -> bool:
	return kind != "jellyfish" or not S.inside(at) or S.wet(at, flow, hall)


# ---------- воздух ----------

func vent(at: Vector2) -> int:
	for i in S.VENTS.size():
		if at.distance_to(S.VENTS[i]) <= VENT_R and not (i in S.HALL_VENTS and stolen > last):
			return i
	return -1


func _breathe(pid: int, p: Dictionary, t: int, delta: float) -> void:
	if not S.inside(p.pos):
		air.erase(pid)
		if shown.has(pid):
			shown.erase(pid)
			host._to(pid, "c_secret", ["sunken_air", []])
		return
	var under := S.wet(p.pos, flow, hall)
	var was := float(air.get(pid, 100.0))
	var piped := under and vent(p.pos) != -1
	var longer: bool = PIN in p.get("firsts", [])
	var gain := BREATH if not under or piped else -100.0 / (AIR * (2.0 if longer else 1.0))
	var now := clampf(was + gain * delta, 0.0, 100.0) if int(p.hp) > 0 else 100.0
	air[pid] = now
	if under and now <= 0.0 and int(p.hp) > 0 and t >= int(choke.get(pid, 0)):
		choke[pid] = t + 1200
		var least := ceili(float(p.max_hp) * LEAST)
		if int(p.hp) > least:
			var loss := mini(int(p.hp) - least, maxi(1, roundi(float(p.max_hp) * 0.05)))
			p.hp -= loss
			host._all("c_hp", [pid, p.hp, p.max_hp, -loss])
		if was > 0.0:
			tell(pid, "Воздух кончился! Встань на пузыри или поднимись на ступени.", Color.ORANGE)
	var view := [ceili(now), under, piped, longer]
	if shown.get(pid, []) != view:
		shown[pid] = view
		host._to(pid, "c_secret", ["sunken_air", view])


## Пузырь от утопца держит героя, но воздух в нём есть.
func fill(pid: int) -> void:
	air[pid] = 100.0


func hold(pid: int, seconds: float) -> void:
	fill(pid)
	host._all("c_secret", ["sunken_hold", [pid, seconds]])


## Хор забрал пузыри из труб своего дома.
func mute(ms: int) -> void:
	stolen = last + ms


func drain(pid: int, part: float) -> void:
	if air.has(pid):
		air[pid] = maxf(0.0, float(air[pid]) - part)


# ---------- камень ----------

func _carry(pid: int, p: Dictionary, t: int) -> void:
	if not bubbles.has(pid):
		return
	var b: Array = bubbles[pid]
	if p.pos.distance_to(S.STONE) <= Stones.NEAR:
		bubbles.erase(pid)
		Wake.wake(host, pid, "sunken")
		tell(pid, "Пузырь обнял камень, и огонь в нём вздохнул.", GOLD)
	elif int(p.hp) <= 0 or t > int(b[1]) or int(p.get("hurt_at", -1)) > int(b[2]):
		bubbles.erase(pid)
		tell(pid, "Пузырь лопнул. Возьми новый у трубы.", Color.ORANGE)


# ---------- кнопки ----------

func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	var firsts: Array = p.get("firsts", [])
	match what:
		"fekla":
			if p.pos.distance_to(S.FEKLA) <= REACH * 1.3:
				talk(pid, "Фёкла", "«%s»" % _fekla(p))
		"tim":
			if PIN in firsts and p.pos.distance_to(S.TIM) <= REACH * 1.3:
				talk(pid, "Тим", "«%s»" % ("Второй мастер учит меня отливать стекло для шлемов. Фёкла ворчит, но рада." if MASTER in firsts else "Три дня под крышей, и воздуха на локоть. Больше без верёвки не нырну. Ну, почти."))
		"balcony":
			if p.pos.distance_to(S.TOWER) <= REACH * 1.2:
				_balcony(pid, p)
		"wheel":
			if i in [0, 1] and p.pos.distance_to(S.WHEEL) <= REACH * 1.3:
				_wheel(pid, p, 1 if i == 1 else -1)
		"vent":
			if i >= 0 and i < S.VENTS.size() and p.pos.distance_to(S.VENTS[i]) <= REACH:
				if not S.wet(S.VENTS[i], flow, hall):
					tell(pid, "Труба шипит. Без воды воздух сразу уходит, пузыря не выйдет.")
				elif not Stones.awake(p, "sunken") and not bubbles.has(pid):
					bubbles[pid] = [last, last + BUBBLE, Time.get_ticks_msec()]
					tell(pid, "Пузырь в руках. %d секунд, чтобы донести его до камня на площади. Одна рана, и он лопнет." % (BUBBLE / 1000), Color(0.7, 0.95, 1.0))
		"store":
			if p.pos.distance_to(S.STORE) <= REACH * 1.2:
				_store(pid)
		"cargo":
			if p.pos.distance_to(S.BARGE) <= REACH * 1.3:
				_share(pid, S.BARGE, "secret:sunk_cargo", "Последняя баржа", 180, {"star_iron": 2, "gem": 1}, "В трюме накладная: «Колокол малый, для дома в Броде. Осколок внутри язычка». Осколка нет, а отлив остался.")
		"chain":
			if not risen() and p.pos.distance_to(S.BELL) <= REACH * 1.2:
				_chain(pid, CHOIR in firsts)
		"rise":
			if risen() and p.pos.distance_to(S.FLOAT) <= REACH * 1.6:
				_master(pid)


func _balcony(pid: int, p: Dictionary) -> void:
	if CRANK in p.get("firsts", []):
		tell(pid, "Рукоять ты уже снял. Неси её к вороту плотины.")
	elif not S.wet(p.pos, flow, hall):
		tell(pid, "До балкона два роста, лестницу унесло. Высокая вода сама подняла бы наверх.")
	else:
		_share(pid, S.TOWER, CRANK, "Рукоять ворота", 120, {"ingot": 3}, "Вода подняла тебя на балкон. На стене висела рукоять от ворота плотины: звонарь снял её, чтобы никто не открыл шлюз при полной реке.")


func _wheel(pid: int, p: Dictionary, way: int) -> void:
	var firsts: Array = p.get("firsts", [])
	var to := target + way
	if CRANK not in firsts:
		tell(pid, "На оси ворота нет рукояти. Фёкла говорит, её унёс звонарь.")
	elif to < 0 or to > 2:
		tell(pid, "Ниже некуда: в гавани всегда вода." if to < 0 else "Выше нельзя: вода и так у верхней стенки.")
	elif not calm() or last - turned_at < AGAIN:
		tell(pid, "Цепь ещё идёт. Подожди, пока вода встанет.")
	elif fighting():
		tell(pid, "Хор поёт, и ворот не идёт. Сначала закончите бой в Певческом доме.")
	elif to == 0 and PIN not in firsts:
		tell(pid, "Второй ряд цепи держит штифт. Он был у ученика водолазов, а ученик пропал на торговом уступе.")
	else:
		turned_at = last
		start_at = last + WARN
		target = to
		for other in host.players:
			if S.inside(host.players[other].pos):
				tell(other, ["Вода уходит с набережной. Певческий дом скоро откроется.", "Вода уходит с улиц." if way < 0 else "Вода возвращается на набережную!", "Вода поднимается на улицы!"][to], Color(0.6, 0.9, 1.0))
		if way > 0:
			_wash_out()
			_flooded.call_deferred()


## Вода идёт вверх: ворота Певческого дома закрываются, и всех, кто внутри, выносит наружу.
func _wash_out() -> void:
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if S.in_hall(p.pos) or S.GATE.grow(10.0).has_point(p.pos):
			p.pos = S.OUTSIDE
			p.moved_at = Time.get_ticks_msec()
			host._to(pid, "c_teleport", [p.pos, true])
			tell(pid, "Вода вынесла тебя из Певческого дома.", Color(0.6, 0.9, 1.0))


func _store(pid: int) -> void:
	if S.wet(S.STORE, flow, hall):
		tell(pid, "Вода держит створки. Изнутри кто-то стучит: три раза и пауза. Опусти воду ниже улиц.")
	else:
		_share(pid, S.STORE, PIN, "Ученик водолазов", 160, {"rich_hide": 2, "gem": 1}, "Тим сидел под самой крышей, там остался воздух. Он отдал штифт от ворота и медный загубник: теперь воздуха под водой вдвое больше, навсегда.")


func _chain(pid: int, key: bool) -> void:
	if loose:
		tell(pid, "Цепь снята. Колокол полон воздуха, но держит его пустая гавань. Подними воду до верха.")
	elif not key:
		tell(pid, "За стеклом горит лампа, внутри кто-то есть! Цепь колокола заперта на замок в виде камертона. Такой ключ носит Хор.")
	else:
		loose = true
		host._all("c_world_pulse", [S.BELL, 44.0, Color(0.6, 0.95, 1.0)])
		for other in host.players:
			if S.inside(host.players[other].pos):
				tell(other, "Цепь упала. Колокол качнулся: подними воду до верха, и он всплывёт у лагеря.", GOLD)


func risen() -> bool:
	return loose and target == 2 and calm()


func _master(pid: int) -> void:
	var who: String = Cross.MASTERS[Cross.masters(world_seed())[2]]
	_share(pid, S.FLOAT, MASTER, "Второй мастер: " + who, 300, {"gem": 2, "star_iron": 4}, "Люк откинулся. %s щурится на солнце и протягивает сухой свёрток: второй кусок чертежа колокола." % who)
	for other in host.players:
		if MASTER in host.players[other].get("firsts", []):
			Story.show(host, other, "story:second_master")
			Story.show(host, other, "story:vera")


func _fekla(p: Dictionary) -> String:
	var firsts: Array = p.get("firsts", [])
	if MASTER in firsts:
		return "Двенадцать лет стучали снизу, а мы думали, это цепь бьётся. Спасибо тебе"
	if CHOIR in firsts:
		return "Ключ от Хора у тебя? На дне гавани водолазный колокол на цепи. Отцепи его и дай полную воду: сам всплывёт к нам, к стенке"
	if PIN in firsts:
		return "Тим жив! Со штифтом ворот пойдёт и на второй ряд. Спустишь воду с набережной, и откроется Певческий дом. Там поют. Когда один сбивается, бей его"
	if CRANK in firsts:
		return "Рукоять к вороту, он на востоке, у плотины. Опусти воду с улиц и послушай Счётный склад: там стучат"
	return "Воздуха хватает на двадцать секунд. Пузыри бьют из старых труб, вставай на них и дыши. Рукоять от ворота висит на балконе Звонницы, при этой воде до него доплывёшь"
