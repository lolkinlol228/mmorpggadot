extends RefCounted
## Хост: кулачный круг Перекрёстка. Поединок двух героев и бой с наёмниками.
## Здесь никто не умирает и ничего не теряет: проигравший просто выходит, здоровье возвращается.

const Cross := preload("res://scripts/crossroads.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
const Progress := preload("res://scripts/progress.gd")
const GOLD := Color(1, 0.85, 0.4)
const CALL := 60000                  # мс: столько ждут соперника после гонга
const READY := 3000
const LONG := 120000
const SHARE := 0.07                  # доля здоровья соперника за обычный удар
const LOW := 0.3                     # ниже этой доли бой с наёмниками останавливают
const RANKS := [["shield_bandit"], ["shield_bandit", "bow_bandit"], ["shield_bandit", "bow_bandit", "shield_bandit"]]
const PRIZE := [80, 120, 200]

var host
var waiting := -1
var until := 0
var fight := {}                      # kind: duel | bout; who: [pid...]; start; end; hp: {pid: прежнее}; foes; rank


func _init() -> void:
	Sites.bout = false


func gong(pid: int, t: int) -> void:
	if not fight.is_empty():
		_say(pid, "Круг занят. Дождись конца боя.")
	elif waiting == pid:
		_say(pid, "Вызов уже звучит. Нужен второй герой: пусть тоже ударит в гонг.")
	elif waiting != -1 and host.players.has(waiting) and host.players[waiting].pos.distance_to(Cross.RING) < 320.0 and int(host.players[waiting].hp) > 0:
		_begin("duel", [waiting, pid], t)
	else:
		waiting = pid
		until = t + CALL
		for other in host.players:
			if Cross.inside(host.players[other].pos):
				_say(other, "Ты вызываешь любого. Ждём минуту: второй герой должен ударить в гонг." if other == pid else "%s вызывает на поединок! Ударь в гонг у кулачного круга." % host.players[pid].name, GOLD)
	host._all("c_world_pulse", [Cross.GONG, 60.0, GOLD])


func bout(pid: int, t: int) -> void:
	if not fight.is_empty():
		_say(pid, "Круг занят. Дождись конца боя.")
		return
	_begin("bout", [pid], t)


func rank(p: Dictionary) -> int:
	for i in RANKS.size():
		if "secret:arena%d" % i not in p.get("firsts", []):
			return i
	return RANKS.size() - 1


func _begin(kind: String, who: Array, t: int) -> void:
	waiting = -1
	fight = {"kind": kind, "who": who, "start": t + READY, "end": t + READY + LONG, "hp": {}, "foes": [], "on": false}
	for i in who.size():
		var p: Dictionary = host.players[who[i]]
		fight.hp[who[i]] = int(p.hp)
		p.hp = int(p.max_hp)
		p.pos = Cross.CORNERS[i]
		p.facing = p.pos.direction_to(Cross.RING)
		host._to(who[i], "c_teleport", [p.pos, true])
		host._to(who[i], "c_hero_effect", ["root", READY / 1000.0, Vector2.ZERO])
		host._all("c_hp", [who[i], p.hp, p.max_hp, 0])
		_say(who[i], "Готовься: бой через три секунды. Выйдешь за верёвки — сдался." if kind == "duel" else "Готовься. Бой остановят, если тебе станет совсем худо.", GOLD)
	if kind == "bout":
		fight.rank = rank(host.players[who[0]])
	_show()


func tick(t: int) -> void:
	if waiting != -1 and (t > until or not host.players.has(waiting)):
		waiting = -1
	if fight.is_empty():
		return
	for pid in fight.who:                                        # вышел из игры, упал или шагнул за верёвки
		if not host.players.has(pid) or int(host.players[pid].hp) <= 0 or not Cross.in_ring(host.players[pid].pos, 26.0):
			_end(_other(pid), "Бой окончен: соперник вышел из круга.")
			return
	for pid in host.players:                                     # зрители стоят за верёвками
		var q: Dictionary = host.players[pid]
		if pid not in fight.who and Cross.in_ring(q.pos):
			q.pos = Cross.OUT
			host._to(pid, "c_teleport", [q.pos, true])
	if t < int(fight.start):
		return
	if not fight.on:
		fight.on = true
		host._all("c_world_pulse", [Cross.RING, 90.0, GOLD])
		if fight.kind == "bout":
			_foes()
	if t > int(fight.end):
		_end(-1, "Время вышло: ничья.")
	elif fight.kind == "bout":
		fight.foes = fight.foes.filter(func(id): return host.enemies.has(id))
		var p: Dictionary = host.players[fight.who[0]]
		if fight.foes.is_empty():
			_end(fight.who[0], "Победа! Зрители стучат по скамьям.")
		elif float(p.hp) < float(p.max_hp) * LOW:
			_end(-1, "Марта бьёт в гонг: хватит. Передохни и приходи ещё.")


func _foes() -> void:
	Sites.bout = true
	var p: Dictionary = host.players[fight.who[0]]
	var kinds: Array = RANKS[fight.rank]
	for i in kinds.size():
		var at := Cross.RING + Vector2(44, -26 + 26 * i)
		var id: int = host.host_enemies.spawn_at(kinds[i], at, maxi(15, int(p.level)), "warrior", true)
		var e: Dictionary = host.enemies[id]
		e.max_hp = roundi(float(e.max_hp) / host.moves.MINI_HP)      # наёмник в полную силу, но без добычи
		e.hp = e.max_hp
		e.home = Cross.RING
		e.bout = fight.who[0]
		e.roam = 80.0
		host._all("c_enemy_elite", [id, e.hp, e.max_hp])
		host.combat.provoked(e, fight.who[0])
		fight.foes.append(id)


func _other(pid: int) -> int:
	for id in fight.who:
		if id != pid and host.players.has(id):
			return id
	return -1


func _end(winner: int, text: String) -> void:
	var f := fight
	fight = {}
	Sites.bout = false
	for id in f.foes:
		if host.enemies.has(id):
			host.host_enemies.despawn(id)
	for pid in f.who:
		if not host.players.has(pid):
			continue
		var p: Dictionary = host.players[pid]
		if int(p.hp) > 0:
			p.hp = clampi(int(f.hp[pid]), 1, int(p.max_hp))
			host._all("c_hp", [pid, p.hp, p.max_hp, 0])
		_say(pid, text, GOLD if winner == pid else Color.WHEAT)
	if f.kind == "duel" and winner != -1:
		for other in host.players:
			if Cross.inside(host.players[other].pos):
				_say(other, "%s побеждает в круге!" % host.players[winner].name, GOLD)
	elif f.kind == "bout" and winner != -1:
		_prize(winner, int(f.rank))
	host._all("c_world_pulse", [Cross.RING, 90.0, GOLD])
	host.land.riddles.cross.arena_view({})


## Награда за каждую ступень одна, дальше бои только для удовольствия.
func _prize(pid: int, step: int) -> void:
	var p: Dictionary = host.players[pid]
	if not Progress.first(host, pid, "secret:arena%d" % step, "Кулачный круг, бой %d из %d" % [step + 1, RANKS.size()], roundi(Rules.typical_xp(int(p.level)) * (3.0 + step * 2.0))):
		return
	p.coins += PRIZE[step]
	if step == RANKS.size() - 1:
		p.materials.gem = mini(999, int(p.materials.get("gem", 0)) + 1)
	host._send_self(pid)


## В круге не умирают: последний удар оставляет единицу здоровья.
func spare(pid: int, dmg: int) -> int:
	return mini(dmg, int(host.players[pid].hp) - 1) if not fight.is_empty() and pid in fight.who else dmg


func _show() -> void:
	host.land.riddles.cross.arena_view({"kind": fight.kind, "who": fight.who, "wait": READY / 1000.0, "left": LONG / 1000.0})


func _say(pid: int, text: String, color := Color.WHEAT) -> void:
	host._to(pid, "c_announce", [text, color])


# ---------- удары героев друг по другу ----------

## Соперник героя в идущем поединке или -1.
func foe(pid: int) -> int:
	return _other(pid) if not fight.is_empty() and fight.kind == "duel" and fight.on and pid in fight.who else -1


## Взмах или взрыв героя: задел ли соперника.
func swing(pid: int, center: Vector2, radius: float, mult: float, crit: float) -> bool:
	var id := foe(pid)
	if id == -1 or host.players[id].pos.distance_to(center) > radius + 9.0:
		return false
	hit(pid, id, mult, crit)
	return true


## Летящий снаряд: true — долетел и кончился.
func shot(s: Dictionary) -> bool:
	var id := foe(int(s.pid))
	if id == -1 or host.players[id].pos.distance_to(s.pos) > 12.0:
		return false
	if float(s.aoe) > 0.0:
		s.boom = float(s.aoe)
	hit(int(s.pid), id, float(s.mult), float(s.crit))
	return true


## Урон считается от здоровья соперника, а не от вещей: сила важна, но уровень не решает всё.
func hit(pid: int, id: int, mult: float, crit: float) -> void:
	var p: Dictionary = host.players[pid]
	var q: Dictionary = host.players[id]
	var now := Time.get_ticks_msec()
	if now < int(q.get("invuln_until", 0)):
		return
	if now < int(q.get("parry_until", 0)):
		q.parry_until = 0
		q.parry_ready = now + 600
		q.riposte_until = now + int(Rules.PARRY.riposte_time * 1000.0)
		host._all("c_parried", [id, p.pos])
		return
	var power := sqrt(clampf(float(Rules.base_damage(p)) / maxf(1.0, float(Rules.base_damage(q))), 0.6, 1.7))
	var lucky := randf() < clampf(Rules.base_crit_chance(p) + crit, 0.0, 0.5)
	var dmg := maxi(1, roundi(float(q.max_hp) * SHARE * clampf(mult, 0.2, 3.0) * power * (1.5 if lucky else 1.0) * randf_range(0.9, 1.1)))
	q.hp = maxi(1, int(q.hp) - dmg)
	q.hurt_at = now
	host._all("c_hp", [id, q.hp, q.max_hp, dmg])
	if int(q.hp) <= 1:
		_end(pid, "Поединок окончен.")
