extends "res://tests/test_sixth_host.gd"
## Чужие приёмы в особых местах: вода, край скал, кулачный круг, арены боссов, Тень и стражи шахты, смерть и уход героя.


func parts() -> void:
	places()
	duel()
	everywhere()
	cleanup()


func places() -> void:
	# вода: врага не топим, героя не бросаем
	var shore := Vector2.ZERO
	var r: Rect2 = world.regions["meadow"].rect
	for y in range(int(r.position.y) + 60, int(r.end.y) - 60, 12):
		for x in range(int(r.position.x) + 90, int(r.end.x) - 90, 12):
			var at := Vector2(x, y)
			if shore == Vector2.ZERO and not h.Sites.is_safe(world, at, 200.0) and h.Sites.water(at) and not h.Sites.water(at + Vector2(20, 0)) and range(3, 12).all(func(i): return not h.Sites.water(at + Vector2(i * 10, 0)) and not world.blocked(at + Vector2(i * 10, 0), 12.0)):
				shore = at + Vector2(40, 0)
	if shore != Vector2.ZERO:
		fresh("ranger", "storm")
		p.pos = shore
		use("own_storm", Vector2.RIGHT)
		check(not h.Sites.water(p.pos), "в воду героя не бросает")
	else:
		print("берега не нашлось, вода не проверена")
	# пустота Парящих скал
	var sky = h.land.riddles.sky
	var S2 = load("res://scripts/sky.gd")
	var edge := Vector2.ZERO
	for y in range(int(S2.RECT.position.y) + 60, int(S2.RECT.end.y) - 60, 10):
		for x in range(int(S2.RECT.position.x) + 90, int(S2.RECT.end.x) - 90, 10):
			var at := Vector2(x, y)
			if edge == Vector2.ZERO and sky.void_at(at) and range(5, 13).all(func(i): return not sky.void_at(at + Vector2(i * 6, 0)) and not world.blocked(at + Vector2(i * 6, 0), 8.0)):
				edge = at + Vector2(36, 0)                       # между краем и полем бывает полоса обрыва
	check(edge != Vector2.ZERO, "край скалы нашёлся")
	fresh("ranger", "storm")
	p.pos = edge
	use("own_storm", Vector2.RIGHT)
	check(not sky.void_at(p.pos), "в пустоту героя не бросает")
	fresh("ranger", "storm")
	p.pos = edge + Vector2(40, 0)
	var e := foe("bear", edge + Vector2(5, 0))
	use("own_storm", Vector2.LEFT)
	check(not sky.void_at(e.pos) and near(took(e), S.SKILLS.own_storm.mult + 1.0), "край скалы держит врага, и удар об него: %.2f" % took(e))
	# чужой наёмник
	fresh("rogue", "ataman")
	e = foe("bear", field + Vector2(100, 0))
	e.bout = 77
	use("own_ataman")
	check(took(e) == 0.0 and e.pos == field + Vector2(100, 0), "чужого наёмника не трогает")


func duel() -> void:
	var C = load("res://scripts/crossroads.gd")
	var A = h.land.riddles.cross.arena
	for row in [["warrior", "golem"], ["rogue", "ataman"], ["mage", "mirror"], ["priest", "choir"], ["priest", "storm"], ["mage", "severin"]]:
		fresh(row[0], row[1])
		var q: Dictionary = p.duplicate(true)
		q.name = "Второй"
		q.peer_id = 2
		h.players[2] = q
		p.pos = C.RING + Vector2(-20, 0)
		q.pos = C.RING + Vector2(20, 0)
		A.fight = {"kind": "duel", "who": [1, 2], "hp": {1: 1000, 2: 1000}, "start": 0, "end": Time.get_ticks_msec() + 90000, "on": true, "foes": []}
		var stood: Vector2 = q.pos
		q.hp = 990
		if row[1] == "mirror":
			p._copy = R.class_skills(p).filter(func(id): return R.SKILLS[id].kind == "strike" and not R.SKILLS[id].has("ground"))[0]
		use("own_" + row[1], Vector2(40, 0))
		var now := Time.get_ticks_msec()
		for i in 60:
			X.tick(now + i * 100)
		check(int(q.hp) < 990 and int(q.hp) > 0, "в круге ранит: %s, %d" % [row[1], int(q.hp)])
		check(q.pos == stood and not q.has("held_until") and int(q.get("stunned_until", 0)) == 0, "но не держит и не таскает: " + row[1])
		check(C.in_ring(p.pos, 26.0), "сам из круга не вылетает: " + row[1])
		A.fight = {}
		h.players.erase(2)


## Каждый приём против каждого босса на его месте, против Тени, стражей шахты и кладок: никто не сдвинут, ошибок нет.
func everywhere() -> void:
	var spots := {"golem": Vector2(world.zones.golem[0], world.zones.golem[1])}
	for kind in load("res://scripts/boss_kinds.gd").FULL + ["shade", "shell", "ringer", "leech"]:
		var at: Vector2 = spots.get(kind, field)
		for name in world.regions:
			if {"boss_mirror": "sands", "boss_choir": "sunken", "boss_stormbird": "sky", "boss_severin": "foundry", "boss_bog_mother": "swamp", "warden": "mine", "shell": "mine"}.get(kind, "") == name:
				at = h.Sites.open_point(world, world.regions[name].rect.get_center())
		for row in [["warrior", "golem"], ["rogue", "ataman"], ["mage", "mirror"], ["priest", "choir"], ["priest", "storm"], ["mage", "severin"]]:
			fresh(row[0], row[1])
			p.pos = at
			var e := foe(kind, at + Vector2(45, 0))
			if kind == "leech":
				e.role = "egg"
			if row[1] == "mirror":
				p._copy = "fireball" if "fireball" in R.class_skills(p) else R.class_skills(p)[0]
			var stood: Vector2 = e.pos
			use("own_" + row[1], Vector2(45, 0))
			var now := Time.get_ticks_msec()
			for i in 60:
				X.tick(now + i * 100)
			check(e.pos == stood, "%s не сдвинут: %s" % [kind, row[1]])
			check(not world.blocked(p.pos, 3.0) or p.pos == at, "герой не в стене: %s, %s" % [kind, row[1]])


func cleanup() -> void:
	for how in ["death", "region", "leave"]:
		for row in [["priest", "choir"], ["mage", "severin"], ["paladin", "golem"]]:
			fresh(row[0], row[1])
			var e := foe("bear", field + Vector2(40, 0))
			var boss := foe("boss_ataman", field + Vector2(60, 0))
			use("own_" + row[1], Vector2(40, 0))
			var kept: Dictionary = p
			match how:
				"death": p.hp = 0
				"region": p.pos = world.town.get_center()
				"leave": h.players.erase(1)
			var now := Time.get_ticks_msec()
			for i in 60:
				X.tick(now + i * 100)
			h.players[1] = kept
			check(X.circles.is_empty() and X.strips.is_empty() and X.later.is_empty() and took(e) == 0.0 and took(boss) == 0.0, "%s: %s убран" % [how, row[1]])
			if row[1] == "choir" and how != "leave":
				check(not p.buffs.has("own_choir"), "и шаг снова обычный")
