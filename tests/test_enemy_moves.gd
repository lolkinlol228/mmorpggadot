extends SceneTree
## Особые атаки врагов на настоящем хосте: урон в зоне, безопасно вне её, последствия, защита, малыши.
## Запуск: -- --autotest --day
var failures := 0
var h
var m
var hero: Dictionary
var rules
var items
var world


func _initialize() -> void:
	call_deferred("_run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("FAIL: " + label)


func clear() -> void:
	h.enemies.clear()
	m.zones.clear()
	h.shots.shots.clear()


func spawn(kind: String, at: Vector2, role := "warrior") -> Dictionary:
	var eid: int = h.host_enemies.spawn_at(kind, at, 0, role)
	return h.enemies[eid]


## Мгновенно довести атаку и все её зоны до конца.
func play(e: Dictionary) -> void:
	for z in m.zones.values():
		z.at = 0
	m.update()
	if e.has("move"):
		if e.move.has("dash"):
			e.move.dash.at = -100000
		e.move.until = 0
		m.tick(e)


func heal() -> void:
	hero.max_hp = 1000000
	hero.hp = 1000000
	hero.parry_until = 0
	hero.invuln_until = 0


func _run() -> void:
	rules = root.get_node("Rules")
	items = root.get_node("Items")
	world = root.get_node("World")
	root.get_node("Net").player_name = "Атаки"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.3).timeout
	h = game.host
	m = h.moves
	h.set_process(false)
	h.set_physics_process(false)
	hero = h.players[1]
	hero.gifts = []
	hero.equip = {}
	hero._vel = Vector2.ZERO                             # герой переставляется прыжком: без упреждения, иначе итог зависит от скорости машины
	hero._vt = 1 << 40
	var count := {}
	for id in m.MOVES:
		var who: String = m.MOVES[id].who + ":" + str(m.MOVES[id].get("role", ""))
		count[who] = int(count.get(who, 0)) + 1
	print(count)
	var field: Vector2 = world.regions.forest.rect.get_center()
	for id in m.MOVES:
		every(id, field)
	extras(field)
	if failures == 0:
		print("OK enemy moves: ", m.MOVES.size())
	quit(failures)


func open_field(kind: String, field: Vector2, need: float) -> Vector2:
	for i in 4000:
		var at := field + Vector2(randf_range(-900, 900), randf_range(-700, 700))
		var probe := {"pos": at, "home": at, "kind": kind, "fly": false}
		if world.region_at(at) == "forest" and not h.Sites.is_safe(world, at, 300.0) and not world.blocked(at, 20.0) and m.path(probe, at + Vector2(need, 0)).distance_to(at + Vector2(need, 0)) < 1.0:
			return at
	check(false, "нет открытого места")
	return field


func every(id: String, field: Vector2) -> void:
	clear()
	heal()
	var mv: Dictionary = m.MOVES[id]
	var mine: bool = mv.who in ["shell", "ringer", "warden"]
	var at: Vector2 = Vector2(3400, 300) if mine else open_field(mv.who, field, 150.0)
	var e := spawn(mv.who, at, mv.get("role", "warrior"))
	var dist := (float(mv.range[0]) + minf(130.0, float(mv.range[1]))) * 0.5
	hero.pos = at + Vector2(-dist if mine else dist, 0)   # в зале Стража место есть только слева
	if id == "bat_drain":
		e.hp = 1
	m.start(id, e, 1, items.ENEMIES[mv.who], 1.0)
	check(e.has("move"), id + " начата")
	var shot: bool = id in ["boar_clods", "dead_fan", "dead_shield"]
	if float(mv.mult) > 0.0 and not shot:
		check(not m.zones.is_empty(), id + " показывает зону заранее")
		for z in m.zones.values():
			check(float(z.warn) >= 0.35, id + " предупреждает не меньше 0,35 с")
		var hit := 0
		for attempt in 12:                                   # уклонение героя случайно — пробуем несколько раз
			heal()
			var kept: Dictionary = m.zones.duplicate(true)
			for z in m.zones.values():
				if z.shape == "ring" and id == "dead_bones":
					hero.pos = z.pos + Vector2(40, 0)
				elif id in ["golem_wall", "golem_rain", "warden_drips", "spider_drop"]:
					hero.pos = z.pos
			for z in m.zones.values():
				z.at = 0
			m.update()
			hit = 1000000 - int(hero.hp)
			if hit > 0:
				break
			m.zones = kept
		check(hit > 0, id + " ранит в зоне")
		clear_hits(id, e, at)
	else:
		play(e)
		if shot:
			check(not h.shots.shots.is_empty(), id + " выпускает снаряд")
	if e.has("move"):
		play(e)
	check(not e.has("move"), id + " закончена")


## Герой далеко в стороне не получает урона от той же атаки.
func clear_hits(id: String, e: Dictionary, at: Vector2) -> void:
	m.zones.clear()
	e.erase("move")
	e.erase("guard")
	heal()
	hero.pos = at + Vector2(90, 0)
	m.start(id, e, 1, items.ENEMIES[e.kind], 1.0)
	hero.pos = at + Vector2(-40, 250)
	for z in m.zones.values():
		z.at = 0
	m.update()
	check(int(hero.hp) == 1000000, id + " не достаёт далёкого героя")


func extras(field: Vector2) -> void:
	# сбитая атака убирает зоны
	clear()
	heal()
	var at := open_field("golem", field, 150.0)
	var e := spawn("bear", at)
	hero.pos = at + Vector2(50, 0)
	m.start("bear_smash", e, 1, items.ENEMIES.bear, 1.0)
	h.combat.cancel(e)
	check(not e.has("move") and m.zones.is_empty(), "Сбитый удар не ранит")
	# рывок спасает и от урона, и от хватки
	hero.invuln_until = Time.get_ticks_msec() + 5000
	m.start("bear_smash", e, 1, items.ENEMIES.bear, 1.0)
	play(e)
	check(int(hero.hp) == 1000000, "Неуязвимость рывка")
	# немота
	clear()
	heal()
	e = spawn("ringer", Vector2(3400, 300))
	for i in 12:
		heal()
		hero.silenced_until = 0
		hero.pos = e.pos + Vector2(30, 0)
		m.start("ringer_deaf", e, 1, items.ENEMIES.ringer, 1.0)
		play(e)
		if int(hero.silenced_until) > 0:
			break
	check(int(hero.silenced_until) > Time.get_ticks_msec(), "Глухой звон лишает умений")
	# ядро Голема: спереди крепко, сзади слабое место
	clear()
	e = spawn("golem", at)
	hero.pos = at + Vector2(60, 0)
	m.start("golem_core", e, 1, items.ENEMIES.golem, 1.0)
	check(m.guard(e, at + Vector2(40, 0)) < 0.2 and m.guard(e, at + Vector2(-40, 0)) > 1.0, "Закрытое ядро бьётся со спины")
	e.guard.until = 0
	check(m.guard(e, at + Vector2(40, 0)) == 1.0 and not e.has("guard"), "Защита кончается")
	# таран в валун оглушает Голема, валун рассыпается
	clear()
	e = spawn("golem", at)
	m.boulder(e, at + Vector2(90, 0))
	hero.pos = at + Vector2(140, 0)
	m.start("golem_charge", e, 1, items.ENEMIES.golem, 1.0)
	check(e.move.dash.to.x < at.x + 75, "Валун на пути тарана")
	play(e)
	check(int(e.get("stun_until", 0)) > Time.get_ticks_msec() and m._boulders().is_empty(), "Голем врезался в валун")
	# трещина не проходит за валун
	clear()
	e = spawn("golem", at)
	m.boulder(e, at + Vector2(70, 0))
	hero.pos = at + Vector2(110, 0)
	heal()
	m.start("golem_cracks", e, 1, items.ENEMIES.golem, 1.0)
	play(e)
	check(int(hero.hp) == 1000000, "За валуном трещина не достаёт")
	# малыши: меньше здоровья, без добычи и без нового деления
	clear()
	h.loots.clear()
	e = spawn("slime", at)
	e.leader = "Проба"
	h._kill(e.id, 1)
	var kids: Array = h.enemies.values()
	check(kids.size() == 2 and kids.all(func(k): return k.get("mini", false) and k.hp < e.max_hp), "Вожак слизней делится на двух малышей")
	var loot: int = h.loots.size()
	var xp: int = hero.xp
	for k in kids:
		h._kill(k.id, 1)
	check(h.enemies.is_empty() and h.loots.size() == loot and int(hero.xp) == xp, "Малыши не дают ни опыта, ни вещей")
	# обычный удар первым, особая — потом и без повтора подряд
	clear()
	e = spawn("golem", at)
	e.hp = 1
	check(not m.try_start(e, 1, items.ENEMIES.golem, 60.0, 1.0), "Бой начинается с обычного удара")
	var seen := {}
	var last := ""
	for i in 60:
		e.move_at = 0
		e.move_cd = {}
		check(m.try_start(e, 1, items.ENEMIES.golem, 80.0, 1.0), "Особая атака готова")
		var now_id: String = e.move.id
		check(now_id != last, "Одна атака не идёт дважды подряд")
		last = now_id
		seen[now_id] = true
		h.combat.cancel(e)
	check(seen.size() == 7, "Раненый Голем показывает все семь особых атак: %d" % seen.size())
	e.hp = e.max_hp
	check(m.list_for(e).filter(func(x): return m._can(x, e, 80.0, 1 << 60)).size() == 1, "Здоровый Голем знает меньше")
