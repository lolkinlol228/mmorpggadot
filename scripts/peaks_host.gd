extends RefCounted
## Хост: туры проводника, подъёмник и тихий склон Седых пиков, листы журнала литейщиков.

const P := preload("res://scripts/peaks.gd")
const Progress := preload("res://scripts/progress.gd")
const Story := preload("res://scripts/story.gd")
const GOLD := Color(1, 0.85, 0.4)
const REACH := 60.0
const SHARE := 220.0                 # кто рядом, тот тоже получает свою долю
const OPEN := 90000                  # мс: столько ждёт последний тур и корзина, потом всё сначала
const WAKE := 380.0                  # отсюда звери слышат, как рассыпался тур
const CRACK_GAP := 900               # мс: один шум — одна трещина
const MEND := 10000                  # мс тишины — и трещина смерзается
const BURIED := 40000                # мс: столько ящик лежит под сошедшим снегом
const DIG := 7000                    # мс: столько откапывать ящик
const DIG_NEAR := 46.0
const DROP_EVERY := 1300             # мс: комья падают на каждого, кто под карнизом
const DROP_FALL := 1000              # мс от тени до удара
const DROP_R := 15.0
const DROP_HURT := 0.07
const SLIDE_HURT := 0.25

var host
var step := 0                        # сколько туров уже тронули верно (общее для всех)
var cairns_until := 0
var on := [false, false, false, false]   # какие камни лежат на площадке
var hoist_until := 0
var cracks := 0
var crack_at := 0
var buried_until := 0
var drops: Array = []                # {"at", "when"}
var drop_at := 0
var inside := {}                     # pid -> последние метки шума того, кто под карнизом
var dig := {}                        # pid -> сколько мс уже откопал
var warned := {}
var last := 0
var shown := {}                      # pid -> какой отрезок раскопок герой уже видит


func world_seed() -> int:
	return int(host.burnt.plan().seed)


func tell(pid: int, text: String, color := Color.WHEAT) -> void:
	host._to(pid, "c_announce", [text, color])


func state() -> Dictionary:
	return {"step": step, "route": P.route(world_seed()).slice(0, step), "point": P.pointers(world_seed()), "on": on.duplicate(),
		"load": P.load_of(world_seed()), "open": hoist_until > 0, "cracks": cracks, "buried": buried_until > 0}


func send() -> void:
	host._all("c_secret", ["peaks", state()])


func welcome(pid: int) -> void:
	host._to(pid, "c_secret", ["peaks", state()])


func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	match what:
		"peaks":
			if p.pos.distance_to(P.BOARD) <= REACH:
				_board(pid, p)
		"cairn":
			if i >= 0 and i < P.CAIRNS.size() and p.pos.distance_to(P.CAIRNS[i]) <= REACH:
				_cairn(pid, p, i)
		"weight":
			if i >= 0 and i < P.STONES.size() and p.pos.distance_to(P.STONES[i]) <= REACH:
				_weight(pid, i)
		"basket":
			if p.pos.distance_to(P.HOIST + P.BASKET) <= REACH:
				_basket(pid)
		"niche":
			if p.pos.distance_to(P.NICHE) <= DIG_NEAR:
				_niche(pid, p)


## Доска напоминает, что ещё не сделано, а когда журнал собран — последнюю запись.
func _board(pid: int, p: Dictionary) -> void:
	var firsts: Array = p.get("firsts", [])
	var left := []
	if P.PAGES[0] not in firsts:
		left.append("туры: иди от красной ленты, куда смотрит верхний камень")
	if P.PAGES[1] not in firsts:
		left.append("подъёмник: камни должны весить столько же, сколько корзина")
	if P.PAGES[2] not in firsts:
		left.append("ящик под карнизом: ходи тихо, снег не любит шума")
	if left.is_empty():
		tell(pid, str(Story.SCENES["story:page3"][1]), Story.VOICE)
	else:
		tell(pid, "Пост литейщиков. Листов журнала у тебя: %d из 3. Где искать: %s." % [P.pages(firsts), "; ".join(left)])


# ---------- туры ----------

func _cairn(pid: int, p: Dictionary, i: int) -> void:
	var way: Array = P.route(world_seed())
	if step >= way.size():
		if i == way[-1]:
			_finish_cairns(pid)
		else:
			tell(pid, "Путь уже пройден: тайник под последним туром, где камень лежит плашмя.")
		return
	if i == way[step]:
		step += 1
		host._all("c_world_pulse", [P.CAIRNS[i], 26.0, GOLD])
		if step == way.size():
			cairns_until = Time.get_ticks_msec() + OPEN
			_finish_cairns(pid)
		else:
			tell(pid, "Камень встал на место. Иди туда, куда он смотрит." if step == 1 else "Верно, %d из %d. Иди дальше по камню." % [step, way.size()])
		send()
	elif i in way.slice(0, step):
		tell(pid, "Этот тур уже отмечен. Верхний камень смотрит на следующий.")
	elif step == 0:
		tell(pid, "Проводники начинали с тура, на котором красная лента.")
	else:
		step = 0
		send()
		tell(pid, "Не тот тур: камни с грохотом осыпались, и кто-то их услышал. Начни с красной ленты.", Color.ORANGE)
		for e in host.enemies.values():
			if e.pos.distance_to(p.pos) < WAKE and int(e.get("target", -1)) == -1:
				e.target = pid
				e.alert_until = Time.get_ticks_msec() + 6000


func _finish_cairns(pid: int) -> void:
	_share(pid, P.CAIRNS[P.route(world_seed())[-1]], P.PAGES[0], "Туры проводника", 70, {"rich_cloth": 2, "coal": 3}, "Под последним туром сухой свёрток проводника: монеты и шёлк.")


# ---------- подъёмник ----------

func _weight(pid: int, i: int) -> void:
	if hoist_until > 0:
		tell(pid, "Корзина внизу: открывай её, пока верёвка держит.")
		return
	on[i] = not on[i]
	var diff: int = P.weigh(on) - P.load_of(world_seed())
	if diff == 0:
		hoist_until = Time.get_ticks_msec() + OPEN
		tell(pid, "Весы замерли ровно, засов корзины щёлкнул. Открывай!", GOLD)
		host._all("c_world_pulse", [P.HOIST, 44.0, GOLD])
	send()


func _basket(pid: int) -> void:
	if hoist_until == 0:
		tell(pid, "На корзине зарубок: %d. На камнях тоже есть зарубки. Положи на площадку столько же." % P.load_of(world_seed()))
		return
	_share(pid, P.HOIST, P.PAGES[1], "Подъёмник литейщиков", 80, {"silver": 1, "ingot": 2}, "В корзине слитки, которые так и не подняли наверх.")


# ---------- тихий склон ----------

func _niche(pid: int, p: Dictionary) -> void:
	if P.PAGES[2] in p.get("firsts", []):
		tell(pid, "Ящик пуст: свою долю ты уже забрал.")
	elif buried_until > 0:
		tell(pid, "Ящик завалило снегом. Подожди, пока снег осядет.")
	elif not dig.has(pid):
		dig[pid] = 0
		tell(pid, "Ты начинаешь откапывать ящик. Держись рядом и отходи от падающего снега шагом.")


func tick(t: int) -> void:
	if cairns_until > 0 and t >= cairns_until:
		cairns_until = 0
		step = 0
		send()
	if hoist_until > 0 and t >= hoist_until:
		hoist_until = 0
		on = [false, false, false, false]
		send()
	if buried_until > 0 and t >= buried_until:
		buried_until = 0
		send()
	var dt := clampi(t - last, 0, 200)
	last = t
	_slope(t, dt)


## Склон живёт, только пока под ним есть тот, кто ещё не открыл ящик: остальных снег не трогает.
func _slope(t: int, dt: int) -> void:
	var here := []
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if int(p.hp) > 0 and P.SLOPE.has_point(p.pos):
			here.append(pid)
	var live: bool = buried_until == 0 and here.any(func(pid): return P.PAGES[2] not in host.players[pid].get("firsts", []))
	if not live:
		here = []
		drops.clear()
	for pid in inside.keys():
		if pid not in here:
			inside.erase(pid)
			_stop_dig(pid)
	if cracks > 0 and t - crack_at >= MEND:
		cracks -= 1
		crack_at = t
		send()
	if not live:
		return
	var loud := false
	for pid in here:
		var p: Dictionary = host.players[pid]
		var marks := [int(p.get("atk_at", 0)), int(p.get("loud_at", 0)), int(p.get("hurt_at", 0)), int(p.gift_dash.last_at)]
		if not inside.has(pid):
			if t - int(warned.get(pid, -60000)) >= 60000:
				warned[pid] = t
				tell(pid, "Снег над головой скрипит. Ступай шагом: бег, рывок, удар или рана добавят трещину. Третья уронит карниз.")
		elif p.get("sprinting", false) or marks != inside[pid]:
			loud = true
		inside[pid] = marks
	if loud and t - crack_at >= CRACK_GAP:
		crack_at = t
		cracks += 1
		if cracks >= P.CRACKS:
			_slide(here, t)
			return
		send()
	_drop(here, t)
	for pid in dig.keys():
		if not host.players.has(pid):
			dig.erase(pid)
		elif host.players[pid].pos.distance_to(P.NICHE) <= DIG_NEAR:
			dig[pid] += dt
			if int(dig[pid]) >= DIG:
				_stop_dig(pid)
				_share(pid, P.NICHE, P.PAGES[2], "Тихий склон", 80, {"silver": 1, "rich_hide": 2}, "В ящике запас дозорных: шкуры, монеты и слиток серебра.")
				return
			_show_dig(pid, int(dig[pid]) * 20 / DIG)


func _show_dig(pid: int, part: int) -> void:
	if int(shown.get(pid, -1)) != part:
		shown[pid] = part
		host._to(pid, "c_secret", ["peaks_dig", part / 20.0])


func _stop_dig(pid: int) -> void:
	if dig.erase(pid) and host.players.has(pid):
		shown.erase(pid)
		host._to(pid, "c_secret", ["peaks_dig", -1.0])


## Комья падают туда, где герой стоит сейчас: иди дальше, и они лягут за спиной.
func _drop(here: Array, t: int) -> void:
	if t >= drop_at:
		drop_at = t + DROP_EVERY
		for pid in here:
			var at: Vector2 = host.players[pid].pos + Vector2(randf_range(-6, 6), randf_range(-4, 4))
			drops.append({"at": at, "when": t + DROP_FALL})
			host._all("c_secret", ["peaks_drop", at])
	for d in drops.duplicate():
		if t < int(d.when):
			continue
		drops.erase(d)
		for pid in here:
			var p: Dictionary = host.players[pid]
			if p.pos.distance_to(d.at) <= DROP_R:
				host._hurt_player(pid, maxi(1, roundi(float(p.max_hp) * DROP_HURT)), -1, "snow")


func _slide(here: Array, t: int) -> void:
	cracks = 0
	buried_until = t + BURIED
	drops.clear()
	for pid in dig.keys():
		_stop_dig(pid)
	inside.clear()
	send()
	host._all("c_secret", ["peaks_slide", true])
	for pid in here:
		var p: Dictionary = host.players[pid]
		tell(pid, "Карниз рухнул! Ящик под снегом, подожди, пока он осядет.", Color.ORANGE)
		host._to(pid, "c_hero_effect", ["slow", 3.0, Vector2.ZERO])
		host._hurt_player(pid, maxi(1, roundi(float(p.max_hp) * SLIDE_HURT)), -1, "snow")


# ---------- награды ----------

## Награда один раз каждому, кто рядом с местом. Кто уже получал, слышит об этом, только если открывал сам.
func _share(pid: int, at: Vector2, key: String, title: String, coins: int, mats: Dictionary, text: String) -> void:
	for other in host.players:
		var p: Dictionary = host.players[other]
		if p.pos.distance_to(at) > SHARE or int(p.hp) <= 0:
			continue
		if not Progress.first(host, other, key, title, roundi(Rules.typical_xp(int(p.level)) * 8.0)):
			if other == pid:
				tell(pid, "Здесь пусто: свою долю ты уже забрал.")
			continue
		_give(other, p, coins, mats)
		tell(other, text, GOLD)
		_page(other, p)
	host._all("c_world_pulse", [at, 40.0, GOLD])


## Листы читаются по порядку, какую бы загадку герой ни решил первой.
func _page(pid: int, p: Dictionary) -> void:
	var n: int = P.pages(p.firsts)
	Story.show(host, pid, "story:page%d" % n)
	if n == P.PAGES.size() and Progress.first(host, pid, "secret:journal", "Журнал литейщиков", roundi(Rules.typical_xp(int(p.level)) * 12.0)):
		_give(pid, p, 120, {"gem": 1})
		var gear: Dictionary = Items.apply_level(Items.roll_drop(false, {"rare_find": 2.0}, 1, str(p.cls)), int(p.level))
		host.rewards.reserve(gear, p.pos + Vector2(0, 16), pid, 120, false)
		tell(pid, "Журнал собран! Между листами самоцвет, рядом лежит вещь дозорного. Покажи журнал Старому Иву.", GOLD)


func _give(pid: int, p: Dictionary, coins: int, mats: Dictionary) -> void:
	p.coins += coins
	for m in mats:
		p.materials[m] = mini(999, int(p.materials.get(m, 0)) + int(mats[m]))
	host._send_self(pid)
