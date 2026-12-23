extends "res://scripts/riddle_base.gd"
## Хост: семь колокольчиков по порядку, вода в колодце, тетрадь звонаря и язык колокола. Где что стоит — ringer.gd.

const R := preload("res://scripts/ringer.gd")
const Secrets := preload("res://scripts/secrets.gd")
const PAGES := ["story:iv1", "story:iv2", "story:iv3", "story:iv4"]
const TONGUE := "secret:tongue"
const EARS := 230.0                  # на звон ночью сбегаются те, кто ближе

var step := 0                        # сколько колокольчиков уже гудят
var until := 0.0                     # до какого времени (unix) они ждут следующего
var open := false                    # вода ушла: это навсегда
var phase := Callable(Secrets, "phase")
var _was := false


func _read() -> void:
	if _was:
		return
	_was = true
	var saved = Save.load_world().get("ringer", {})
	if saved is Dictionary:
		open = saved.get("open", false) == true
		step = clampi(int(saved.get("step", 0)), 0, R.BELLS.size() - 1)
		until = float(saved.get("until", 0.0))


func _keep() -> void:
	Save.store_world({"ringer": {"open": open, "step": step, "until": until}})
	host._all("c_secret", ["ringer", state()])


func state() -> Dictionary:
	var order := R.order(world_seed())
	return {"order": order, "hum": [] if open else order.slice(0, step), "open": open,
		"ringers": host.players.keys().filter(func(o): return "title:ringer" in host.players[o].get("firsts", []))}


func welcome(_pid: int) -> void:
	_read()
	host._all("c_secret", ["ringer", state()])                # остальным тоже: звонарей стало больше


func tick(_t: int) -> void:
	_read()
	if step > 0 and not open and Time.get_unix_time_from_system() > until:
		step = 0
		_keep()


func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	if int(p.hp) <= 0:
		return
	match what:
		"guild":
			if i >= 0 and i < R.BELLS.size() and p.pos.distance_to(R.BELLS[i]) <= REACH:
				_ring(pid, p, i)
		"well":
			if p.pos.distance_to(R.WELL) <= REACH:
				_well(pid)
		"up":
			if p.pos.distance_to(R.LADDER) <= REACH:
				host.talents.travel(pid, R.UP)
		"diary":
			if p.pos.distance_to(R.DESK) <= REACH:
				_diary(pid, p)
		"tongue":
			if p.pos.distance_to(R.TONGUE) <= REACH:
				_tongue(pid, p)


func _ring(pid: int, p: Dictionary, i: int) -> void:
	_read()
	host._all("c_secret", ["ringer_ring", i])
	if open:
		return
	if not R.night(phase.call()):
		tell(pid, "Колокольчик звякнул и смолк. Днём за птицами его и не слышно.")
		return
	_wake(pid, p)
	var order := R.order(world_seed())
	if i in order.slice(0, step):
		tell(pid, "Этот ещё гудит.")
		return
	if order[step] != i:
		tell(pid, "Колокольчик звякнул, и гул по всей долине оборвался." if step > 0 else "Колокольчик звякнул и смолк.")
		step = 0
		if order[0] != i:
			_keep()
			return
	step += 1
	until = Time.get_unix_time_from_system() + R.WAIT
	if step < order.size():
		tell(pid, "Колокольчик гудит и не смолкает.", GOLD)
	else:
		step = 0
		open = true
		for other in host.players:
			Story.show(host, other, "story:seven")
	_keep()


## Ночью звон слышат не только замки.
func _wake(pid: int, p: Dictionary) -> void:
	for e in host.enemies.values():
		if int(e.get("target", -1)) == -1 and e.pos.distance_to(p.pos) <= EARS and World.region_at(e.pos) == World.region_at(p.pos):
			host.combat.provoked(e, pid)


func _well(pid: int) -> void:
	if not open:
		tell(pid, "Вода стоит по самый край, а из щели между камнями тянет сухим.")
		return
	host.professions.stop_work(pid)
	host.talents.travel(pid, R.DOWN)


## Каждый раз открывается следующая страница; прочитанное остаётся в журнале истории.
func _diary(pid: int, p: Dictionary) -> void:
	for key in PAGES:
		if key not in p.get("firsts", []):
			Story.show(host, pid, key)
			host._send_self(pid)
			return
	tell(pid, "Дальше пустые листы. Всё прочитанное есть в журнале истории [B].")


func _tongue(pid: int, p: Dictionary) -> void:
	if not Progress.first(host, pid, TONGUE, "Комната звонаря", roundi(Rules.typical_xp(int(p.level)) * 12.0)):
		tell(pid, "Он твой. Поднять его ты не сможешь, но дорогу к нему теперь знаешь.")
		return
	_give(pid, p, 300, {"gem": 2})
	Story.show(host, pid, "story:tongue")
	host._all("c_world_pulse", [R.TONGUE, 60.0, GOLD])
