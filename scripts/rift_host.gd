extends RefCounted
## Хост: событие «Разлом». Внутри круга живёт Тень: она ходит по следу героя и повторяет его удары
## с опозданием. Трижды за бой в Разломе меняется странное правило. Правила выбираются случайно.
## Проиграть можно, потерять от этого нельзя ничего.

const R := 190.0                  # круг Разлома
const DOOR := 70.0                # подошёл ближе — Разлом открылся
const WAIT := 80.0                # столько секунд ждёт первого героя
const TIME := 210.0
const TURN := 70.0                # правило сменится и само, если Тень ещё цела
const DELAY := 1200               # на столько мс Тень отстаёт от героя
const IDLE := 2400                # герой не бьёт — Тень бьёт сама
const LEAP := 95.0
const EMPTY := 14.0               # секунд без героев до закрытия
const COLOR := Color(0.72, 0.55, 1.0)
const RULES := {
	"still": {"name": "Земля жжётся", "text": "Не стой: под ногами вспыхнет", "icon": Vector2i(9, 3)},
	"blood": {"name": "Кровь утекает", "text": "Здоровье тает, удары его возвращают", "icon": Vector2i(0, 3)},
	"pull": {"name": "Тяга", "text": "Тянет в середину, а там вспышка", "icon": Vector2i(1, 16), "beat": 5.0},
	"swap": {"name": "Мена", "text": "Ты и Тень меняетесь местами", "icon": Vector2i(6, 2), "beat": 8.0},
	"frail": {"name": "Хрупкость", "text": "Все удары в полтора раза сильнее", "icon": Vector2i(3, 3)},
	"spark": {"name": "Горячий след", "text": "Рывок оставляет взрыв. Замани Тень", "icon": Vector2i(13, 3)},
	"burst": {"name": "Последний вздох", "text": "Убитые звери взрываются. Подведи Тень", "icon": Vector2i(12, 10), "beat": 9.0},
	"haste": {"name": "Спешка", "text": "Умения вдвое быстрее, и Тень тоже", "icon": Vector2i(15, 10)},
}

var host
var booms := []                   # взрывы, которые ранят и врагов: {at, pos, r, pid, part, mult}


func now() -> int:
	return Time.get_ticks_msec()


func event() -> Dictionary:
	var ev: Dictionary = host.events.event
	return ev if ev.get("kind", "") == "rift" else {}


func shade() -> Dictionary:
	return host.enemies.get(int(event().get("eid", -1)), {})


## Правило, которое действует прямо сейчас.
func rule() -> String:
	var ev := event()
	return str(ev.rules[int(ev.phase) - 1]) if not ev.is_empty() and int(ev.phase) > 0 else ""


func inside(pid: int) -> bool:
	var ev := event()
	var p: Dictionary = host.players.get(pid, {})
	return not ev.is_empty() and not p.is_empty() and World.region_at(p.pos) == ev.region and p.pos.distance_to(ev.pos) <= R


# ---------- ход события ----------

func begin(ev: Dictionary, hero_level: int) -> void:
	var pool := RULES.keys()
	pool.shuffle()
	ev.rules = pool.slice(0, 3)
	ev.left = WAIT
	ev.wild = int(ev.level)                              # звери остаются местными, растёт только Тень
	var weakest := hero_level                            # Тень ровня герою, но не отрывается от слабого друга рядом
	for p in host.players.values():
		if World.region_at(p.pos) == ev.region:
			weakest = mini(weakest, int(p.level))
	ev.level = maxi(int(ev.level), mini(hero_level, weakest + 10))
	ev.empty = 0.0
	ev.beat = 0.0
	booms = []


func tick(ev: Dictionary, delta: float) -> void:
	_booms()
	if event().is_empty():                                # взрыв добил Тень: Разлом уже закрыт
		return
	if int(ev.phase) == 0:
		if not host.events.near(DOOR).is_empty():
			_open(ev)
		elif float(ev.left) <= 0.0:
			host.events.finish(false, "Разлом затянулся: никто не вошёл.")
		return
	var e := shade()
	if e.is_empty():
		host.events.finish(false, "Разлом закрылся.")
		return
	var heroes: Array = host.events.near(R + 40.0)
	ev.empty = float(ev.empty) + delta if heroes.is_empty() else 0.0
	if heroes.is_empty():                                # ушли — Тень затягивает раны
		e.heal = float(e.get("heal", 0.0)) + float(e.max_hp) * 0.05 * delta
		if e.heal >= 1.0 and int(e.hp) < int(e.max_hp):
			e.hp = mini(int(e.max_hp), int(e.hp) + int(e.heal))
			e.heal = 0.0
			host._all("c_enemy_hit", [e.id, e.hp, 0, false])
	ev.t = float(ev.t) + delta
	var part := float(e.hp) / float(e.max_hp)
	var stage := clampi(maxi(1 + int(ev.t / TURN), 1 if part > 0.667 else (2 if part > 0.334 else 3)), int(ev.phase), 3)
	if stage > int(ev.phase):
		_turn(ev, e, int(ev.phase) + 1)
	e.hp_floor = int(float(e.max_hp) * [0.666, 0.333, 0.0][int(ev.phase) - 1])
	ev.progress = part
	_rule(ev, e, heroes.filter(func(pid): return inside(pid)), delta)
	if float(ev.left) <= 0.0:
		host.events.finish(false, "Разлом закрылся. Тень ушла с твоими ударами.")
	elif float(ev.empty) >= EMPTY:
		host.events.finish(false, "Разлом закрылся: внутри никого не осталось.")


func _open(ev: Dictionary) -> void:
	ev.left = TIME
	ev.t = 0.0
	ev.eid = host.host_enemies.spawn_at("shade", ev.pos, int(ev.level))
	var e: Dictionary = host.enemies[ev.eid]
	e.elite = true
	host._all("c_enemy_elite", [e.id, e.hp, e.max_hp])
	host._all("c_world_pulse", [ev.pos, 120.0, COLOR])
	host._all("c_announce", ["Из Разлома вышла Тень. Она повторяет твои удары: бей и сразу уходи.", COLOR])
	_turn(ev, e, 1)


## Новая треть боя: другое правило и свежие звери.
func _turn(ev: Dictionary, e: Dictionary, stage: int) -> void:
	ev.phase = stage
	ev.beat = float(RULES[ev.rules[stage - 1]].get("beat", 0.0))
	ev.t = maxf(float(ev.t), TURN * (stage - 1))
	var law: Dictionary = RULES[ev.rules[stage - 1]]
	if stage > 1:
		_drop(e)
		e.echo = []
		e.busy_until = now() + 900
		host._all("c_world_pulse", [e.pos, 80.0, COLOR])
	host._all("c_announce", ["Правило %d из 3 · %s. %s." % [stage, law.name, law.text], COLOR])
	_beasts(ev, maxi(1, host.events.near(R + 40.0).size()))
	host.events._send()


func _beasts(ev: Dictionary, count: int) -> void:
	for i in count:
		var at: Vector2 = host.events.spot(ev.pos, ev.region, 110.0, R - 20.0)
		if at != Vector2.INF:
			host.events._foe(host.events._kinds(ev.region).pick_random(), at, int(ev.wild)).echo_beast = true


## Событие кончилось: Тень уходит вместе с ним.
func close(ev: Dictionary) -> void:
	booms = []
	var e: Dictionary = host.enemies.get(int(ev.eid), {})
	if not e.is_empty() and int(e.hp) > 0:
		host._all("c_world_pulse", [e.pos, 60.0, COLOR])
		_drop(e)
		host.host_enemies.despawn(e.id)


func state(ev: Dictionary, out: Dictionary) -> void:
	out.rules = ev.rules.duplicate()
	out.beat = ev.beat
	out.copy = int(shade().get("copy", -1))
	out.beasts = host.events.foes.filter(func(id): return host.enemies.has(id))


# ---------- правила ----------

func _rule(ev: Dictionary, e: Dictionary, heroes: Array, delta: float) -> void:
	var key := rule()
	var t := now()
	var ring := false
	if RULES[key].has("beat"):
		var before := float(ev.beat)
		ev.beat = before - delta
		if key == "swap" and before > 1.0 and float(ev.beat) <= 1.0:
			for at in [e.pos, host.players.get(int(e.get("copy", -1)), e).pos]:
				host._all("c_world_pulse", [at, 34.0, COLOR])
		if float(ev.beat) <= 0.0:
			ev.beat = float(RULES[key].beat)
			ring = true
	match key:
		"still":
			for pid in heroes:
				var p: Dictionary = host.players[pid]
				if t - int(p.get("moved_at", t)) > 900 and t >= int(p.get("_rift_burn", 0)):
					p._rift_burn = t + 1400
					_zone(e, "circle", p.pos, 0.6, {"r": 24.0, "dmg": hurt(e, 1.0), "look": "fire"})
		"blood":
			ev.drain = float(ev.get("drain", 0.0)) + delta
			if ev.drain >= 0.5:
				for pid in heroes:
					var p: Dictionary = host.players[pid]
					var low := int(p.max_hp * 0.25)      # само здоровье до смерти не утечёт
					if int(p.hp) > low and t >= int(p.get("invuln_until", 0)):
						p.hp = maxi(low, int(p.hp) - maxi(1, roundi(p.max_hp * 0.02 * ev.drain)))
						host._all("c_hp", [pid, p.hp, p.max_hp, 0])
				ev.drain = 0.0
		"pull":
			if ring:
				for pid in heroes:
					var to: Vector2 = ev.pos - host.players[pid].pos
					host._to(pid, "c_hero_effect", ["shove", 0.4, to.limit_length(80.0)])
				host._all("c_world_pulse", [ev.pos, 70.0, COLOR])
				_zone(e, "circle", ev.pos, 1.25, {"r": 58.0, "dmg": hurt(e, 1.6)})
		"swap":
			if ring and inside(int(e.get("copy", -1))):
				var pid := int(e.copy)
				var p: Dictionary = host.players[pid]
				var from: Vector2 = p.pos
				_drop(e)
				host.talents.travel(pid, e.pos)
				e.pos = from
				e.trail = [[t, p.pos]]
				_zone(e, "circle", p.pos, 0.85, {"r": 34.0, "dmg": hurt(e, 1.3)})
		"burst":
			if ring and host.events.alive() < 3 + heroes.size():
				_beasts(ev, 1 + heroes.size())


## Во сколько раз сильнее удары внутри Разлома — и героя, и по герою.
func power(pid: int) -> float:
	return 1.5 if rule() == "frail" and inside(pid) else 1.0


func leech(pid: int) -> float:
	return 0.12 if rule() == "blood" and inside(pid) else 0.0


## Рывок героя: «Горячий след» рвётся там, откуда он начался.
func dash(pid: int, from: Vector2) -> void:
	if rule() != "spark" or not inside(pid) or shade().is_empty():
		return
	_boom(from, 46.0, 0.6, pid, 0.0, 1.1)


## Зверь пал: «Последний вздох» ранит всех рядом, и Тень сильнее прочих.
func killed(e: Dictionary, party: Array) -> void:
	if event().is_empty():
		return
	if int(e.id) == int(event().eid):
		host.events.finish(true, "Тень рассеялась. Разлом закрыт!", party)
	elif e.get("echo_beast", false) and rule() == "burst" and not shade().is_empty():
		_boom(e.pos, 48.0, 0.9, int(party[0]) if not party.is_empty() else -1, 0.05, 0.0)


func _boom(at: Vector2, r: float, after: float, pid: int, part: float, mult: float) -> void:
	_zone(shade(), "circle", at, after, {"r": r, "dmg": hurt(shade(), 1.2), "look": "fire"})
	booms.append({"at": now() + int(after * 1000.0), "pos": at, "r": r, "pid": pid, "part": part, "mult": mult})


func _booms() -> void:
	for b in booms.duplicate():
		if now() < int(b.at):
			continue
		booms.erase(b)
		if not host.players.has(b.pid):
			continue
		var e := shade()
		if float(b.part) > 0.0 and not e.is_empty() and e.pos.distance_to(b.pos) <= float(b.r) + 10.0:
			host.gifts.deal(b.pid, e.id, maxi(1, roundi(float(e.max_hp) * float(b.part))))
		if float(b.mult) > 0.0:
			host.skills.strike(b.pid, b.pos, float(b.r), float(b.mult), 0.0, {})


# ---------- Тень ----------

func hurt(e: Dictionary, mult: float) -> int:
	return maxi(1, roundi(float(Items.ENEMIES.shade.dmg) * host.combat.dmg_mult(e) * mult))


func _zone(e: Dictionary, shape: String, at: Vector2, warn: float, args: Dictionary) -> void:
	var z := {"look": "shade"}
	z.merge(args, true)
	host.moves._zone(e, shape, at, warn, z)


## Замах сбит: недобитые удары исчезают.
func _drop(e: Dictionary) -> void:
	host.combat.cancel(e)
	host.moves.drop_zones(e.id)
	e.erase("swing")
	e.erase("leap")


func _late() -> int:
	return roundi(DELAY * (0.65 if rule() == "haste" else 1.0))


## Герой ударил (hit), выстрелил (shot) или применил умение (skill): Тень запомнила.
func blow(pid: int, kind: String, id := "") -> void:
	for e in host.enemies.values():
		if e.kind != "shade" or int(e.get("copy", -1)) != pid:
			continue
		var echo: Array = e.get_or_add("echo", [])
		var t := now()
		if not echo.is_empty() and t - int(echo[-1].from) < 600:   # частые удары складываются в один сильный
			echo[-1].n = int(echo[-1].n) + 1
			if kind == "skill":
				echo[-1].kind = kind
		elif echo.size() < 2:
			echo.append({"kind": kind, "n": 1, "from": t, "at": t + _late()})
	if id != "" and rule() == "haste" and inside(pid):
		var p: Dictionary = host.players[pid]
		p.cds[id] = now() + maxi(0, int(p.cds.get(id, 0)) - now()) / 2


func brain(e: Dictionary, delta: float) -> void:
	var t := now()
	if t < int(e.get("stun_until", 0)):
		if e.has("swing") or e.has("leap"):
			_drop(e)
		return
	if e.has("swing") and not e.has("windup"):           # замах сорвали: парирование или Кинжал Тишины
		_drop(e)
		e.busy_until = t + 500
	_choose(e, t)
	if e.has("leap"):
		var l: Dictionary = e.leap
		e.pos = Vector2(l.from).lerp(l.to, clampf(float(t - int(l.at)) / 220.0, 0.0, 1.0))
	if e.has("swing"):
		if t < int(e.swing.until):
			return
		if e.swing.kind == "shot":
			var p: Dictionary = host.players.get(int(e.copy), {})
			if not p.is_empty():
				for i in mini(3, int(e.swing.n)):
					var side: float = [0.0, 0.38, -0.38][i]           # между снарядами можно встать
					host.shots.enemy_shot(e.id, e.pos, e.pos + (p.pos - e.pos).rotated(side), hurt(e, 0.85), "arcane")
		e.erase("swing")
		e.erase("windup")
		e.erase("leap")
		e.busy_until = t + 650                           # раскрылась: лучшее время ударить
	var p: Dictionary = host.players.get(int(e.get("copy", -1)), {})
	if p.is_empty():
		e.pos = e.pos.move_toward(e.home, 90.0 * delta)
		return
	var late := _late() + (500 if t < int(e.get("slow_until", 0)) else 0)
	var trail: Array = e.trail
	if trail.is_empty() or trail[-1][1].distance_to(p.pos) > 2.0:
		trail.append([t, p.pos])
	while trail.size() > 1 and int(trail[1][0]) <= t - late:
		trail.pop_front()
	if t < int(e.get("busy_until", 0)):
		return
	if e.pos.distance_to(p.pos) > 20.0 or trail[0][1].distance_to(p.pos) > e.pos.distance_to(p.pos):   # не встаёт прямо на героя
		var step: Vector2 = e.pos.move_toward(trail[0][1], 270.0 * delta)
		if e.pos.distance_to(p.pos) > 20.0 and step.distance_to(p.pos) < 20.0:   # долгий кадр не проносит её за черту
			step = p.pos + p.pos.direction_to(e.pos) * 20.0
		e.pos = step
	var echo: Array = e.get_or_add("echo", [])
	if not echo.is_empty() and t >= int(echo[0].at):
		_swing(e, p, echo.pop_front(), t)
	elif echo.is_empty() and t - int(e.get("swung_at", t)) > IDLE * (0.65 if rule() == "haste" else 1.0):
		_swing(e, p, {"kind": "skill" if randf() < 0.35 else "hit", "n": 1}, t)


## Чей след держит Тень. В компании меняет героя каждые 12 секунд.
func _choose(e: Dictionary, t: int) -> void:
	var list: Array = host.players.keys().filter(func(pid):
		var p: Dictionary = host.players[pid]
		return int(p.hp) > 0 and World.region_at(p.pos) == World.region_at(e.pos) and p.pos.distance_to(e.home) <= R + 60.0 and not host.Sites.is_safe(World, p.pos))
	var old := int(e.get("copy", -1))
	if old in list and (list.size() == 1 or t < int(e.get("switch_at", 0))):
		return
	if list.size() > 1:
		list.erase(old)
	list.sort_custom(func(a, b): return host.players[a].pos.distance_to(e.pos) < host.players[b].pos.distance_to(e.pos))
	var next := int(list[0]) if not list.is_empty() else -1
	if next == old:
		return
	e.copy = next
	e.switch_at = t + 12000
	e.trail = []
	e.echo = []
	e.swung_at = t
	if next != -1:
		e.trail.append([t, host.players[next].pos])
		if not event().is_empty():
			host.events._send()


## Повтор: удар — прыжок и взмах, выстрел — снаряды, умение — круг под героем.
func _swing(e: Dictionary, p: Dictionary, b: Dictionary, t: int) -> void:
	var n := int(b.n)
	var cast := 0.7
	var aim: Vector2 = host.combat.predict(p, 0.35)
	e.swung_at = t
	if b.kind == "skill":
		cast = 0.9
		_zone(e, "circle", aim, cast, {"r": 38.0, "dmg": hurt(e, 1.45)})
	elif b.kind == "shot":
		cast = 0.65
		aim = p.pos
	else:
		var gap: float = e.pos.distance_to(aim)
		var to: Vector2 = e.pos + e.pos.direction_to(aim) * clampf(gap - 22.0, 0.0, LEAP)
		e.leap = {"from": e.pos, "to": to, "at": t + 120}
		var dir: Vector2 = to.direction_to(aim) if to.distance_to(aim) > 1.0 else Vector2.RIGHT
		if n >= 3:                                       # серия героя возвращается одним круговым ударом
			cast = 0.9
			_zone(e, "circle", to, cast, {"r": 48.0, "dmg": hurt(e, 1.5), "melee": true})
		else:
			_zone(e, "cone", to, cast, {"dir": dir, "r": 46.0, "half": 0.85, "dmg": hurt(e, 1.0 + 0.15 * (n - 1)), "melee": true})
	var until := t + int(cast * 1000.0)
	e.windup = {"at": until, "point": aim, "ranged": b.kind == "shot", "mode": "cast"}
	e.swing = {"kind": b.kind, "n": n, "until": until}
	host._all("c_enemy_windup", [e.id, cast, aim, "cast"])
