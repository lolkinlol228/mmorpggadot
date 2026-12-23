extends "res://scripts/riddle_base.gd"
## Хост: вечер в Изнанке. Пять вещей со стола надо отнести к своим дверям, пока не ударил колокол. Удар отбрасывает к входу,
## но дом, который вспомнили, уже не гаснет. Потом приходит Тень героя, а за шестой дверью ждёт Вера. Где что стоит — eve.gd.

const E := preload("res://scripts/eve.gd")
const FATE := "secret:bell_fate"
const SHUT := "deed:eve:shut"
const SCENES := ["story:eve_shoe", "story:eve_key", "story:eve_fish", "story:eve_ear", "story:eve_sun"]
const SMOKE := Color(0.72, 0.55, 1.0)

var lit := [false, false, false, false, false]
var open := false                    # Тень рассеялась, дверь мастера открыта: это навсегда
var left := E.EVENING
var carry := {}                      # герой -> какую вещь несёт
var shade := -1                      # номер Тени среди врагов
var _was := false
var _at := 0
var _sent := 0


func _read() -> void:
	if _was:
		return
	_was = true
	var saved = Save.load_world().get("eve", {})
	if saved is Dictionary:
		open = saved.get("open", false) == true
		for i in lit.size():
			lit[i] = open or i in saved.get("lit", []).map(func(v): return int(v))


func _keep() -> void:
	Save.store_world({"eve": {"open": open, "lit": range(lit.size()).filter(func(i): return lit[i])}})
	_send()


func heroes() -> Array:
	return host.players.keys().filter(func(o): return host.players[o].has("hp") and int(host.players[o].hp) > 0 and World.region_at(host.players[o].pos) == "eve")


## Часы идут, только пока кого-то не вспомнили.
func ticking() -> bool:
	return not open and lit.has(false)


func state() -> Dictionary:
	return {"lit": lit.duplicate(), "open": open, "left": left if ticking() else -1.0, "carry": carry.duplicate()}


func _send() -> void:
	_sent = Time.get_ticks_msec()
	host._all("c_secret", ["eve", state()])


func welcome(_pid: int) -> void:
	_read()
	_send()


func tick(t: int) -> void:
	_read()
	var delta := clampf((t - _at) / 1000.0, 0.0, 0.5) if _at > 0 else 0.0
	_at = t
	var here := heroes()
	for pid in carry.keys():
		if pid not in here:                                    # унести отсюда нельзя: вещь снова на столе
			carry.erase(pid)
			_send()
	if here.is_empty():
		left = E.EVENING
		_gone()
		return
	if ticking():
		left -= delta
		if left <= 0.0:
			_strike(here)
		elif t - _sent > 5000:
			_send()
	elif not open:
		_duel(here)


## Удар: кто не стоит у горящего окна, тот снова у входа, и вечер начинается заново.
func _strike(here: Array) -> void:
	left = E.EVENING
	host._all("c_secret", ["eve_strike", true])
	for pid in here:
		var p: Dictionary = host.players[pid]
		if range(lit.size()).any(func(i): return lit[i] and p.pos.distance_to(E.porch(i)) <= E.SHELTER):
			tell(pid, "Удар прошёл мимо: этот дом тебя помнит.", GOLD)
			continue
		carry.erase(pid)
		host.talents.travel(pid, E.START)
		if not Story.show(host, pid, "story:eve_strike"):
			tell(pid, "Вечер начинается заново.")
	_send()


func handle(pid: int, what: String, i: int) -> void:
	if not what.begins_with("eve"):
		return
	_read()
	var p: Dictionary = host.players[pid]
	if int(p.hp) <= 0:
		return
	match what:
		"evedoor":
			if p.pos.distance_to(E.DOOR) <= REACH:
				_enter(pid, p)
		"eveexit":
			if p.pos.distance_to(E.EXIT) <= REACH:
				host.talents.travel(pid, E.DOOR + Vector2(0, 18))
		"evetake":
			if i >= 0 and i < E.THINGS.size() and p.pos.distance_to(E.thing(i)) <= REACH:
				_take(pid, i)
		"evehome":
			if i >= 0 and i < E.ART.size() and p.pos.distance_to(E.porch(i)) <= REACH:
				_knock(pid, i)
		"evevera":
			if open and p.pos.distance_to(E.porch(E.HOME)) <= REACH + 20.0:
				Story.show(host, pid, "story:eve_vera")
				host._send_self(pid)
				talk(pid, "Вера", _words(p.get("firsts", [])))


func _words(firsts: Array) -> String:
	return "Соседи заходят. Садятся на свои пороги и молчат. Я им чай рисую" if "deed:eve:open" in firsts else "Ты настоящий? У настоящих сапоги скрипят. У наших нет"


func _enter(pid: int, p: Dictionary) -> void:
	var firsts: Array = p.get("firsts", [])
	if FATE not in firsts:
		return
	if SHUT in firsts:
		tell(pid, "Заперто. Мелок в кармане тёплый.")
		return
	host.professions.stop_work(pid)
	host.talents.travel(pid, E.START)
	Story.show(host, pid, "story:eve")
	host._send_self(pid)
	_send()


func _take(pid: int, i: int) -> void:
	if lit[i] or i in carry.values():
		return
	carry[pid] = i                                             # прежняя вещь возвращается на стол сама
	_send()


func _knock(pid: int, i: int) -> void:
	if i == E.HOME:
		tell(pid, "За дверью кто-то рисует мелом. Тебя не слышат." if not open else "Дверь открыта.")
		return
	if lit[i]:
		tell(pid, "Окно горит. Здесь можно переждать удар.", GOLD)
		return
	if not carry.has(pid):
		tell(pid, "Дверь гладкая, знака на ней нет. Чей это дом, никто не помнит.")
		return
	var item: int = carry[pid]
	carry.erase(pid)
	if item != i:
		left = maxf(3.0, left - E.SLIP)
		tell(pid, "За дверью тихо: вещь не отсюда. Она снова на столе, а солнце стало ниже.", Color.ORANGE)
		_send()
		return
	lit[i] = true
	for other in heroes():
		Story.show(host, other, SCENES[i])
		host._send_self(other)
	host._all("c_world_pulse", [E.porch(i), 50.0, GOLD])
	_keep()


# ---------- Тень ----------

func _duel(here: Array) -> void:
	if shade >= 0:
		var e: Dictionary = host.enemies.get(shade, {})
		if e.is_empty() or int(e.hp) <= 0:
			shade = -1
			open = true
			for pid in here:
				tell(pid, "Тень рассеялась. На двери последнего дома щёлкнул замок.", GOLD)
			_keep()
			return
		var near: Array = here.duplicate()                      # от боя не уйти за край круга: Тень идёт следом по всей улице
		near.sort_custom(func(a, b): return host.players[a].pos.distance_to(e.pos) < host.players[b].pos.distance_to(e.pos))
		e.home = host.players[near[0]].pos
		return
	var level := 1
	for pid in here:
		level = maxi(level, int(host.players[pid].level))
		Story.show(host, pid, "story:eve_shade")
	shade = host.host_enemies.spawn_at("shade", E.FAR, level)
	var e: Dictionary = host.enemies[shade]
	e.elite = true
	host._all("c_enemy_elite", [e.id, e.hp, e.max_hp])
	host._all("c_world_pulse", [E.FAR, 90.0, SMOKE])


## Все ушли или пали: Тень ждёт следующего раза целой.
func _gone() -> void:
	if shade >= 0 and host.enemies.has(shade):
		host.events.rift._drop(host.enemies[shade])
		host.host_enemies.despawn(shade)
	shade = -1


## Решение о двери: закрыл — оказался снаружи.
func decided(pid: int, key: String) -> void:
	if key == SHUT:
		host.talents.travel(pid, E.DOOR + Vector2(0, 18))
