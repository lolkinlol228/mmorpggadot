extends "res://scripts/riddle_base.gd"
## Хост: засады в кустах, проводка обоза к путевому камню, пропавшая повозка и метки боя с Атаманом.

const C := preload("res://scripts/caravan.gd")
const Tract := preload("res://scripts/tract.gd")
const Wake := preload("res://scripts/stone_wake.gd")
const SPRING := 46.0                 # подошёл так близко — засада выскочила
const SPOT := 96.0                   # с такого расстояния удар в сторону куста застаёт их врасплох
const DAZE := 2600
const HIDE := 180000                 # мс: через столько в кусты садятся новые
const SPEED := 46.0                  # пикселей в секунду
const GUARD := 135.0                 # обоз идёт, пока рядом есть охрана
const ROB := 78.0
const DRAIN := 5.0                   # груза в секунду с каждого разбойника у повозки
const LONELY := 20000
const FINE := 100                    # вира за напрасное обвинение

var hide := []                       # когда в куст вернётся засада; 0 — сидит сейчас
var cart := {}                       # walked, cargo, raid, foes, seen
var cart_ready := 0
var guilty := -1
var found := {}                      # pid -> [номера осмотренных улик]
var last := 0
var _sent := 0


func _init() -> void:
	for b in C.BUSHES:
		hide.append(0)


func welcome(pid: int) -> void:
	send(pid)


func state(pid: int) -> Dictionary:
	return {"bush": hide.map(func(at): return at == 0), "found": found.get(pid, []).duplicate(), "cart": _cart()}


func send(pid: int) -> void:
	host._to(pid, "c_secret", ["road", state(pid)])


func _send_all() -> void:
	for pid in host.players:
		send(pid)


func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	match what:
		"convoy":
			if p.pos.distance_to(C.CONVOY[0]) <= REACH * 1.5:
				_start(pid)
		"clue":
			if i >= 0 and i < C.CLUES.size() and p.pos.distance_to(C.CLUES[i]) <= REACH:
				_clue(pid, i)
		"suspect":
			if i >= 0 and i < C.TOWN.size() and p.pos.distance_to(C.TOWN[i]) <= REACH:
				tell(pid, "%s: %s" % [C.NAMES[i], C.SAYS[i]])
				if _all(pid):
					tell(pid, "Твои записи: %s." % "; ".join(_notes()), GOLD)
		"accuse":
			if i >= 0 and i < C.TOWN.size() and p.pos.distance_to(C.TOWN[i]) <= REACH:
				_accuse(pid, p, i)


func tick(t: int) -> void:
	var delta := clampf((t - last) / 1000.0, 0.0, 0.5) if last > 0 else 0.0
	last = t
	_bushes(t)
	_move(t, delta)


# ---------- засады ----------

func _bushes(t: int) -> void:
	for i in hide.size():
		if hide[i] > 0:
			if t >= hide[i] and not host.players.values().any(func(p): return p.pos.distance_to(C.BUSHES[i]) < 420.0):
				hide[i] = 0
				_send_all()
			continue
		for pid in host.players:
			var p: Dictionary = host.players[pid]
			var d: float = p.pos.distance_to(C.BUSHES[i])
			if d > SPOT or int(p.hp) <= 0:
				continue
			var struck: bool = Time.get_ticks_msec() - int(p.get("atk_at", -9999)) < 350 and Vector2(p.get("facing", Vector2.ZERO)).dot(p.pos.direction_to(C.BUSHES[i])) > 0.5
			if struck or d <= SPRING:
				_spring(pid, i, struck, t)
				break


func _spring(pid: int, i: int, caught: bool, t: int) -> void:
	hide[i] = t + HIDE
	for k in roundi(2 * preload("res://scripts/deeds.gd").factor(host.players[pid], "ambush")):        # выдал Атамана — ждут втроём
		var at: Vector2 = host.Sites.open_point(World, C.BUSHES[i] + Vector2(-20 + 40 * (k % 2), 12 + 22 * (k / 2)))
		var eid: int = host.host_enemies.spawn_at(["shield_bandit", "bow_bandit"][k % 2], at, maxi(Tract.MIN_LEVEL, int(host.players[pid].level)), "warrior", true)
		var e: Dictionary = host.enemies[eid]
		host.combat.provoked(e, pid)
		if caught:
			e.stun_until = Time.get_ticks_msec() + DAZE
	host._all("c_world_pulse", [C.BUSHES[i], 44.0, GOLD if caught else Color(1.0, 0.45, 0.35)])
	tell(pid, "Засада раскрыта! Разбойники вывалились из куста и не поймут, что случилось: бей." if caught else "Засада! Куст шевелился. В следующий раз ударь в его сторону издали, пока не подошёл.",
		GOLD if caught else Color.ORANGE)
	_send_all()


# ---------- обоз ----------

func _cart() -> Dictionary:
	return {} if cart.is_empty() else {"at": C.along(cart.walked), "go": cart.go, "cargo": cart.cargo}


func _start(pid: int) -> void:
	if not cart.is_empty():
		tell(pid, "Обоз уже в пути. Догоняй и держись рядом.")
	elif last < cart_ready:
		tell(pid, "Новую повозку ещё грузят. Подожди немного.")
	else:
		cart = {"walked": 0.0, "cargo": 100.0, "raid": 0, "foes": [], "seen": last, "go": true}
		_near("Обоз тронулся к путевому камню. Держись рядом: без охраны возчик не едет, а на дороге три засады.", GOLD)
		_send_all()


func _near(text: String, color: Color) -> void:
	var at := C.along(cart.walked)
	for pid in host.players:
		if host.players[pid].pos.distance_to(at) < 420.0:
			tell(pid, text, color)


func _move(t: int, delta: float) -> void:
	if cart.is_empty():
		return
	var at := C.along(cart.walked)
	var guards: Array = host.players.keys().filter(func(pid): return int(host.players[pid].hp) > 0 and host.players[pid].pos.distance_to(at) <= GUARD)
	if host.players.values().any(func(p): return int(p.hp) > 0 and p.pos.distance_to(at) < 420.0):
		cart.seen = t
	elif t - int(cart.seen) > LONELY:
		_lose(t, "")
		return
	cart.foes = cart.foes.filter(func(eid): return host.enemies.has(eid))
	for eid in cart.foes:
		if host.enemies[eid].pos.distance_to(at) < ROB and int(host.enemies[eid].get("stun_until", 0)) < Time.get_ticks_msec():
			cart.cargo -= DRAIN * delta
	if cart.cargo <= 0.0:
		_near("Разбойники растащили груз. Возчик повернул назад: попробуй ещё раз от заставы.", Color.ORANGE)
		_lose(t, "")
		return
	cart.go = not guards.is_empty() and cart.foes.is_empty()
	if cart.go:
		cart.walked += SPEED * delta
		if int(cart.raid) < C.RAIDS.size() and cart.walked >= C.RAIDS[cart.raid]:
			cart.raid += 1
			_raid(guards)
		if cart.walked >= C.length():
			_near("Обоз дошёл целым! Возчик постучал кнутовищем по камню, и камень ответил.", GOLD)
			for pid in host.players:
				if host.players[pid].pos.distance_to(C.along(cart.walked)) < SHARE:
					Wake.wake(host, pid, "tract")
			_lose(t, "")
			return
	if t - _sent >= 200:
		_sent = t
		host._all("c_secret", ["road_cart", _cart()])


func _raid(guards: Array) -> void:
	var at := C.along(cart.walked)
	for k in mini(5, 2 + guards.size()):
		var spot: Vector2 = host.Sites.open_point(World, at + Vector2(-60 + 40 * k, 62 if k % 2 else -58))
		var pid: int = guards[k % guards.size()]
		var eid: int = host.host_enemies.spawn_at("bow_bandit" if k % 3 == 1 else "shield_bandit", spot, maxi(Tract.MIN_LEVEL, int(host.players[pid].level)), "warrior", true)
		host.combat.provoked(host.enemies[eid], pid)
		cart.foes.append(eid)
	host._all("c_world_pulse", [at, 70.0, Color(1.0, 0.45, 0.35)])
	_near("Засада %d из %d! Отгони разбойников от повозки, они тащат груз." % [cart.raid, C.RAIDS.size()], Color.ORANGE)


func _lose(t: int, _why: String) -> void:
	for eid in cart.foes:
		if host.enemies.has(eid):
			host.host_enemies.despawn(eid)
	cart = {}
	cart_ready = t + 15000
	_send_all()


# ---------- пропавшая повозка ----------

func _all(pid: int) -> bool:
	return found.get(pid, []).size() >= C.CLUES.size()


func _notes() -> Array:
	return range(C.CLUES.size()).map(func(i): return C.clue(i, guilty))


func _clue(pid: int, i: int) -> void:
	if guilty < 0:
		guilty = randi_range(0, C.NAMES.size() - 1)
	var have: Array = found.get_or_add(pid, [])
	var fresh := i not in have
	if fresh:
		have.append(i)
		send(pid)
	tell(pid, "%s: %s. Улик: %d из %d." % [C.CLUE_NAMES[i], C.clue(i, guilty), have.size(), C.CLUES.size()], GOLD if fresh else Color.WHEAT)
	if fresh and _all(pid):
		tell(pid, "Кто-то из Брода навёл разбойников на обоз. У западных ворот трое: возчик, меняла и сапожник. Расспроси их и сверь приметы.", GOLD)


func _accuse(pid: int, p: Dictionary, i: int) -> void:
	if "secret:wagon" in p.get("firsts", []):
		tell(pid, "Наводчика уже увела стража.")
	elif guilty < 0 or not _all(pid):
		tell(pid, "Сначала осмотри всё место засады на тракте. Улик у тебя: %d из %d." % [found.get(pid, []).size(), C.CLUES.size()])
	elif i != guilty:
		p.coins = maxi(0, int(p.coins) - FINE)
		host._send_self(pid)
		guilty = (guilty + randi_range(1, C.NAMES.size() - 1)) % C.NAMES.size()
		found.clear()
		_send_all()
		tell(pid, "%s ни при чём: ты заплатил за обиду %d монет. Пока ты спорил, наводчик подменил улики. Осмотри место заново." % [C.NAMES[i], FINE], Color.ORANGE)
	else:
		_share(pid, C.TOWN[i], "secret:wagon", "Пропавшая повозка", 160, {"gem": 1, "rich_hide": 2}, "%s побледнел и всё выложил: повозку он сдал Атаману, а за груз платила Мира." % C.NAMES[i])


func _page(pid: int, p: Dictionary) -> void:
	host.rewards.reserve(Items.make("caravan_seal", 0, "", false), p.pos + Vector2(0, 16), pid, 120, false)
	Story.show(host, pid, "story:store")


# ---------- метки боя с Атаманом ----------

func marked(pid: int) -> void:
	host._all("c_secret", ["road_mark", [pid, 2.8]])
	tell(pid, "Кошель упал к твоим ногам: теперь Атаман метит в тебя!", Color.ORANGE)


func duel(e: Dictionary, pid: int, seconds: float) -> void:
	host._all("c_secret", ["road_duel", [e.id, pid, seconds]])
	for other in host.players:
		if host.players[other].pos.distance_to(e.pos) < 420.0:
			tell(other, "Атаман вызвал тебя на поединок! Бей: сейчас его ранит только твоя рука." if other == pid else "Атаман дерётся один на один. Чужие удары его почти не ранят: займись его людьми.", GOLD)
