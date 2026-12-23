extends SceneTree
## Баланс классов: главная характеристика, разброс урона, угроза танка и вызов на настоящем хосте.
## Запуск: -- --autotest --day
var LEVEL := 14
var rules
var items
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("FAIL: " + label)


## Герой LEVEL уровня в синих вещах своего уровня: 60% очков в stat, остальные в Живучесть.
func hero(cls: String, stat: String) -> Dictionary:
	var pts: int = rules.POINTS_PER_LEVEL * (LEVEL - 1)
	var p := {"cls": cls, "look": {"race": "human"}, "level": LEVEL, "gifts": [], "equip": {}, "skill_uses": {}, "loadout": [],
		"stats": {stat: roundi(pts * 0.6), "vit": pts - roundi(pts * 0.6)}}
	for base in rules.CLASSES[cls].kit:
		var it: Dictionary = items.sale_item(base, 2, LEVEL)
		p.equip[items.slot_of(it)] = it
	return p


## Урон в секунду по одной цели за 40 с: удары и боевые умения с перезарядкой и ресурсом.
func dps(p: Dictionary) -> float:
	var w: Dictionary = p.equip.weapon
	var st: Array = items.attack_profile(items.style_of(w), w)
	var crit := func(extra: float) -> float:
		return 1.0 + clampf(rules.base_crit_chance(p) + extra, 0.0, 0.75) * (rules.crit_mult(p) - 1.0)
	var rage: bool = rules.res_kind(p) == "rage"
	var res := 0.0 if rage else float(rules.res_max(p))
	var ready := {}
	var swing := 0.0
	var total := 0.0
	for step in 800:
		var t := step * 0.05
		for id in rules.class_skills(p):
			var sk: Dictionary = rules.SKILLS[id]
			if sk.kind not in ["strike", "bolt", "multi"] or float(ready.get(id, 0.0)) > t or res < rules.skill_cost(p, id):
				continue
			res -= rules.skill_cost(p, id)
			ready[id] = t + rules.skill_cooldown(p, id)
			total += float(sk.mult) * (1.0 + rules.skill_power(p)) * crit.call(float(sk.get("crit", 0.0)))
		if t >= swing:
			swing = t + float(st[0]) / 1000.0 / rules.attack_speed(p)
			total += float(st[1]) * crit.call(float(st[3]))
			res += 6.0 if rage else 0.0
		res = minf(rules.res_max(p), res + rules.res_regen(p) * 0.05)
	return total * rules.base_damage(p) / 40.0


func _run() -> void:
	rules = root.get_node("Rules")
	items = root.get_node("Items")
	var by_class := {}
	for cls in rules.CLASSES:
		var main: String = rules.CLASSES[cls].main
		by_class[cls] = dps(hero(cls, main))
		for other in ["str", "agi", "int", "luk", "spi"]:
			check(other == main or dps(hero(cls, other)) < by_class[cls], "%s: %s полезнее, чем %s" % [cls, main, other])
	print(by_class)
	for level in [14, 20, 26, 30, 40, 50]:
		LEVEL = level
		var values: Array = rules.CLASSES.keys().map(func(cls): return dps(hero(cls, rules.CLASSES[cls].main)))
		print(level, " ", values.map(func(v): return roundi(v)))
		check(values.max() / values.min() < 1.6, "Классы расходятся по урону меньше чем в 1,6 раза: уровень %d" % level)
	LEVEL = 14
	await threat()
	if failures == 0:
		print("OK balance: main stats, class damage, tank threat and taunt")
	quit(failures)


## Танк рядом отвлекает врага от друга, а вызов держит всех вокруг, пока не кончится.
func threat() -> void:
	root.get_node("Net").player_name = "Баланс"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.3).timeout
	var h = game.host
	h.set_process(false)
	h.set_physics_process(false)
	for id in h.enemies.keys():
		h.enemies.erase(id)
	var camp: Dictionary = root.get_node("World").zones.camps[0]
	var at := Vector2(camp.x, camp.y)
	h.host_enemies.spawn_at("slime", at)
	var e: Dictionary = h.enemies[h.enemies.keys().max()]
	e.pos = at
	var k: Dictionary = items.ENEMIES.slime
	var tank: Dictionary = h.players[1]
	tank.cls = "warrior"
	tank.pos = at + Vector2(50, 0)
	var friend: Dictionary = tank.duplicate(true)
	friend.cls = "mage"
	friend.pos = at + Vector2(0, 35)
	h.players[2] = friend
	var pick := func() -> int: return h.enemy_gift_ai.target(e, k)
	check(pick.call() == 1, "Враг выбирает танка, хотя маг ближе")
	friend.pos = at + Vector2(0, 15)
	check(pick.call() == 2, "Вплотную к врагу маг всё же рискует")
	tank.level = 14
	tank.equip = {"weapon": items.make("sword", 0, "", false)}
	tank.pos = at + Vector2(60, 0)
	h.skills.perform(1, "bulwark", Vector2.LEFT)
	check(pick.call() == 1, "Глухая оборона вызывает врага на танка")
	e.taunt[1] = 0
	check(pick.call() == 2, "Вызов кончается")
	tank.hp = 0
	e.taunt = [1, h.gifts.now() + 5000]
	check(pick.call() == 2, "Павший танк никого не держит")
	h.players.erase(2)
