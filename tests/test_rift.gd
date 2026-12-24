extends SceneTree
## Событие «Разлом»: Тень, восемь странных правил, награда. И вещь из него — «Запасная минута».
var n := 0
var bad := 0
var game
var h
var V
var R
var p: Dictionary
var world: Node
var items: Node


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func heal(hp := 100000) -> void:
	p.max_hp = hp
	p.hp = hp
	p.shield = 0
	p.invuln_until = 0


func wait(sec: float) -> void:                            # мир идёт настоящими часами: тикаем Разлом, врага и зоны
	var until := Time.get_ticks_msec() + int(sec * 1000.0)
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() < until:
		await process_frame
		var t := Time.get_ticks_usec()
		step((t - last) / 1000000.0)
		last = t


func step(delta: float) -> void:
	if not V.event.is_empty():
		V.tick(delta)
	var e: Dictionary = R.shade()
	if not e.is_empty():
		R.brain(e, delta)
	h.moves.update()
	h.shots.tick(delta)


func open(rules: Array) -> Dictionary:
	if not V.event.is_empty():
		V.finish(false, "")
	V._clear_foes()
	h.moves.zones.clear()
	h.shots.shots.clear()
	p.pos = load("res://scripts/adventure_sites.gd").open_point(world, Vector2(1330, 4360))
	game.my_pos = p.pos
	check(V.begin("rift", 1), "Разлом открылся")
	V.event.rules = rules.duplicate()
	move(V.event.pos + Vector2(40, 0))
	step(0.01)
	V._clear_foes()                                       # зверей проверяем отдельно
	return R.shade()


func move(at: Vector2) -> void:
	p.pos = at
	p.moved_at = Time.get_ticks_msec()
	game.my_pos = at


func run() -> void:
	world = root.get_node("World")
	items = root.get_node("Items")
	root.get_node("Net").player_name = "Разлом"
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	V = h.events
	R = V.rift
	p = h.players[1]
	h.set_process(false)
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	p.level = 8
	p.gifts = []
	heal()
	rules_table()
	door()
	await shade()
	await rules()
	await ending()
	await minute()
	print("OK rift: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func rules_table() -> void:
	var names := {}
	for key in R.RULES:
		var law: Dictionary = R.RULES[key]
		check(not names.has(law.name) and not names.has(law.text) and not names.has(law.icon), "правила не повторяются: " + key)
		names[law.name] = true
		names[law.text] = true
		names[law.icon] = true
		check(str(law.text).length() <= 42, "подпись короткая: " + key)
	check(R.RULES.size() >= 8, "выбор правил")


func door() -> void:
	p.pos = load("res://scripts/adventure_sites.gd").open_point(world, Vector2(1330, 4360))
	var sets := {}
	for i in 12:
		check(V.begin("rift", 1), "место нашлось")
		var picked: Array = V.event.rules
		check(not world.exits.any(func(x): return x.rect.grow(R.R + 59.0).has_point(V.event.pos)), "из Разлома не вывалиться в другую местность")
		check(picked.size() == 3 and picked[0] != picked[1] and picked[1] != picked[2] and picked[0] != picked[2], "три разных правила")
		sets[str(picked)] = true
		check(int(V.event.level) <= 8, "уровень не выше героя в слабом месте: %d" % V.event.level)
		check(R.shade().is_empty() and R.rule() == "", "до входа Тени нет")
		V.finish(false, "")
	check(sets.size() > 5, "наборы правил меняются")
	V.begin("rift", 1)
	V.event.left = 0.1
	V.tick(0.2)
	check(V.event.is_empty() and R.shade().is_empty(), "никто не вошёл — закрылся сам")
	p.level = 30
	V.begin("rift", 1)
	check(int(V.event.level) == 30 and int(V.event.wild) == V.level_of(V.event.region), "сильному герою Тень ровня, звери местные")
	V.finish(false, "")
	h.players[77] = {"pos": p.pos, "level": 6, "hp": 10}
	V.begin("rift", 1)
	check(int(V.event.level) == 16, "рядом новичок — Тень мягче: %d" % V.event.level)
	V.finish(false, "")
	h.players.erase(77)
	p.level = 2
	V.last = "gold"
	var seen := {}
	for i in 60:
		V.last = ""
		V.begin("", 1)
		seen[V.event.kind] = true
		if int(V.event.eid) != -1:
			h.host_enemies.despawn(V.event.eid)
		V.finish(false, "")
	check(not seen.has("rift"), "новичку до третьего уровня Разлом сам не выпадает")
	p.level = 8


func shade() -> void:
	var e := open(["frail", "still", "blood"])
	check(not e.is_empty() and e.kind == "shade" and int(V.event.phase) == 1, "Тень вышла")
	check(game.enemy_views[e.id].get_script().resource_path.ends_with("shade_view.gd"), "Тень рисуется героем")
	check(game.event_view.state.rules == ["frail", "still", "blood"] and game.event_view.rule_now() == "frail", "экран знает правило")
	# идёт по следу с опозданием
	var first: Vector2 = p.pos
	await wait(0.2)
	move(first + Vector2(60, 0))
	await wait(0.7)
	check(e.pos.distance_to(first) < 12.0, "стоит там, где герой был секунду назад: %s" % e.pos.distance_to(first))
	await wait(0.9)
	# порог с запасом: за один просевший кадр Тень проходит до 16 точек за свою черту в 20
	check(e.pos.distance_to(p.pos) < 26.0 and e.pos.distance_to(p.pos) > 4.0, "пришла по следу, но не встала на героя: %s" % e.pos.distance_to(p.pos))
	# повтор удара
	e.swung_at = Time.get_ticks_msec() + 100000
	heal()
	move(first + Vector2(120, 0))
	R.blow(1, "hit")
	check(e.echo.size() == 1 and not e.has("swing"), "запомнила, но бьёт не сразу")
	await wait(0.9)
	check(not e.has("swing") and p.hp == p.max_hp, "секунду после удара безопасно")
	await wait(0.5)
	check(e.has("swing") and not h.moves.zones.is_empty(), "замах виден на земле")
	await wait(0.7)
	check(p.hp < p.max_hp, "не ушёл — получил свой же удар")
	heal()
	e.swung_at = Time.get_ticks_msec() + 100000
	R.blow(1, "hit")
	while not e.has("swing"):
		await wait(0.02)
	move(e.leap.to + Vector2(0, 60))
	await wait(0.8)
	check(p.hp == p.max_hp, "ушёл — цел")
	# частые удары складываются, очередь не растёт бесконечно
	e.echo = []
	for i in 30:
		R.blow(1, "hit")
	check(e.echo.size() == 1 and int(e.echo[0].n) == 30, "серия — один ответ")
	e.echo = []
	# выстрел и умение
	h.shots.shots.clear()
	R.blow(1, "shot")
	while not e.has("swing"):
		await wait(0.02)
	await wait(0.7)
	check(not h.shots.shots.is_empty() or p.hp < p.max_hp, "выстрел возвращается выстрелом")
	h.shots.shots.clear()
	await wait(0.4)
	R.blow(1, "skill", "strike")
	while not e.has("swing"):
		await wait(0.02)
	check(e.swing.kind == "skill", "умение возвращается кругом")
	# парирование сбивает
	await wait(1.2)
	heal()
	move(e.pos + Vector2(26, 0))
	e.trail = [[Time.get_ticks_msec(), e.pos]]
	R._swing(e, p, {"kind": "hit", "n": 1}, Time.get_ticks_msec())
	await wait(0.45)
	p.parry_until = Time.get_ticks_msec() + 400
	await wait(0.3)
	check(int(e.get("stun_until", 0)) > Time.get_ticks_msec() and p.hp == p.max_hp, "парирование оглушает Тень")
	var held: Vector2 = e.pos
	move(p.pos + Vector2(40, 0))
	await wait(0.2)
	check(e.pos == held and not e.has("swing"), "оглушённая стоит")
	e.stun_until = 0
	# бездействие не спасает
	heal()
	e.swung_at = Time.get_ticks_msec()
	e.echo = []
	await wait(2.6)
	check(e.has("swing") or p.hp < p.max_hp, "не бьёшь — бьёт сама")
	# порог правил: за одно правило не больше трети
	e.erase("swing")
	heal()
	move(V.event.pos + Vector2(40, 0))
	h.gifts.deal(1, e.id, 10000000)
	check(h.enemies.has(e.id) and int(e.hp) > 0 and float(e.hp) / e.max_hp > 0.6, "одним ударом не убить")
	V.tick(0.01)
	check(int(V.event.phase) == 2 and R.rule() == "still", "вторая треть — второе правило")
	check(V.alive() >= 1, "пришли звери")
	h.gifts.deal(1, e.id, 10000000)
	V.tick(0.01)
	check(int(V.event.phase) == 3 and h.enemies.has(e.id), "третья треть")
	V.event.t = 0.0
	# ушёл из круга — Тень лечится, потом Разлом закрывается
	var hurt: int = e.hp
	p.pos = V.event.pos + Vector2(R.R + 90.0, 0)
	for i in 100:
		V.tick(0.05)
	check(int(e.hp) > hurt, "без героя Тень лечится")
	for i in 220:
		if not V.event.is_empty():
			V.tick(0.05)
	check(V.event.is_empty() and not h.enemies.has(e.id), "пустой Разлом закрылся и забрал Тень")


func rules() -> void:
	# земля жжётся
	var e := open(["still", "pull", "swap"])
	e.swung_at = Time.get_ticks_msec() + 100000
	await wait(1.7)
	check(p.hp < p.max_hp, "стоял — обжёгся")
	heal()
	for i in 24:
		move(V.event.pos + Vector2.from_angle(i * 0.5) * 70.0)
		await wait(0.08)
	check(p.hp == p.max_hp, "двигался — цел")
	# кровь утекает
	e = open(["blood", "pull", "swap"])
	e.swung_at = Time.get_ticks_msec() + 100000
	heal(1000)
	await wait(1.1)
	check(p.hp < 1000 and p.hp > 940, "здоровье тает: %d" % p.hp)
	p.hp = 251
	await wait(1.5)
	check(p.hp == 250, "но не ниже четверти: %d" % p.hp)
	check(R.leech(1) > 0.0, "удары лечат")
	p.pos = V.event.pos + Vector2(R.R + 20.0, 0)
	check(R.leech(1) == 0.0, "вне круга правила нет")
	# тяга
	heal()
	e = open(["pull", "still", "swap"])
	e.swung_at = Time.get_ticks_msec() + 100000
	move(V.event.pos + Vector2(20, 0))
	V.event.beat = 0.05
	await wait(0.2)
	check(game.client_input.shove != Vector2.ZERO, "тянет")
	game.client_input.shove_left = 0.0
	move(V.event.pos + Vector2(20, 0))
	await wait(1.4)
	check(p.hp < p.max_hp, "вспышка в середине")
	# мена
	heal()
	e = open(["swap", "still", "pull"])
	e.swung_at = Time.get_ticks_msec() + 100000
	move(V.event.pos + Vector2(60, 0))
	e.trail = [[Time.get_ticks_msec() + 100000, e.pos]]
	var mine: Vector2 = p.pos
	var hers: Vector2 = e.pos
	V.event.beat = 0.01
	V.tick(0.02)
	check(p.pos.distance_to(hers) < 12.0 and e.pos.distance_to(mine) < 1.0, "поменялись местами")
	check(not world.blocked(p.pos, 5.0), "не в стене")
	# хрупкость: и герой, и по герою
	e = open(["frail", "still", "pull"])
	check(R.power(1) == 1.5, "сильнее в полтора раза")
	var soft := 0
	var hard := 0
	p.equip = {}
	heal()
	h._hurt_player(1, 1000, e.id, "ranged")
	hard = 100000 - int(p.hp)
	V.event.rules = ["still", "frail", "pull"]
	heal()
	h._hurt_player(1, 1000, e.id, "ranged")
	soft = 100000 - int(p.hp)
	check(absf(float(hard) / soft - 1.5) < 0.05, "по герою: %d и %d" % [soft, hard])
	# горячий след: рывок взрывается и ранит Тень
	heal()
	e = open(["spark", "still", "pull"])
	e.trail = [[Time.get_ticks_msec(), e.pos]]
	var before: int = e.hp
	R.dash(1, e.pos)
	move(V.event.pos + Vector2(100, 0))
	await wait(0.8)
	check(int(e.hp) < before and p.hp == p.max_hp, "взрыв ранит Тень, а герой ушёл")
	before = e.hp
	p.pos = V.event.pos + Vector2(R.R + 30.0, 0)
	R.dash(1, e.pos)
	check(R.booms.is_empty(), "снаружи рывок обычный")
	# последний вздох
	heal()
	e = open(["burst", "still", "pull"])
	V._foe("slime", e.pos).echo_beast = true
	var beast: Dictionary = h.enemies[V.foes[-1]]
	e.trail = [[Time.get_ticks_msec() + 100000, e.pos]]
	before = e.hp
	h.host_enemies._kill(beast.id, 1)
	move(V.event.pos + Vector2(120, 0))
	await wait(1.1)
	check(before - int(e.hp) >= int(e.max_hp * 0.04), "взрыв зверя снял Тени часть здоровья: %d" % (before - int(e.hp)))
	V.event.beat = 0.01
	V.tick(0.02)
	check(V.alive() > 0, "новые звери приходят")
	# взрыв может и добить: Разлом закрывается победой без ошибок
	V.event.phase = 3
	e.hp_floor = 0
	e.hp = 1
	var wins := int(p.book.get("shade", {}).get("kills", 0))
	R._boom(e.pos, 48.0, 0.0, 1, 0.05, 0.0)
	V.tick(0.02)
	check(V.event.is_empty() and int(p.book.shade.kills) == wins + 1, "взрыв добил Тень")
	# спешка
	e = open(["haste", "still", "pull"])
	p.cds["strike"] = Time.get_ticks_msec() + 10000
	R.blow(1, "skill", "strike")
	var left: int = int(p.cds.strike) - Time.get_ticks_msec()
	check(left > 4500 and left < 5200, "перезарядка вдвое быстрее: %d" % left)
	check(R._late() < R.DELAY, "и Тень быстрее")
	# по времени правило сменится само
	V.event.t = 70.5
	V.tick(0.01)
	check(int(V.event.phase) == 2, "минута с лишним — новое правило")


func ending() -> void:
	var F = load("res://scripts/finds.gd")
	var e := open(["frail", "still", "pull"])
	V.event.left = 0.01
	V.tick(0.02)
	check(V.event.is_empty() and not h.enemies.has(e.id), "время вышло — Тень ушла")
	for id in h.loots.keys():                             # прошлая проверка могла уже уронить часы
		if h.loots[id].item.base == "spare_minute":
			h.loots.erase(id)
	var coins: int = p.coins
	p.book = {"shade": {"kills": 0, "luck": 0, "found": 0}}
	var got := 0
	var won_at := 0
	for i in 15:
		e = open(["frail", "still", "pull"])
		e.hp_floor = 0
		V.event.phase = 3
		var count: int = h.loots.size()
		won_at = int(V.event.level)
		h.host_enemies._kill(e.id, 1)
		check(V.event.is_empty() and h.loots.size() > count, "победа и добыча")
		got = int(p.book.shade.found)
		if got > 0:
			break
	check(int(p.coins) > coins, "монеты")
	check(got == 1, "Запасная минута точно к пятнадцатой победе")
	var found: Array = h.loots.values().filter(func(l): return l.item.base == "spare_minute")
	check(found.size() == 1 and int(found[0].item.rarity) == 4 and int(found[0].item.lvl) == won_at, "именная вещь уровня боя: %s, герой %d" % [found.map(func(l): return [l.item.rarity, l.item.lvl]), p.level])
	p.inv = []
	p.materials = {}
	check(F.craft(h, 1, "find:spare_minute") == "" and F.craft(h, 1, "dust:spare_minute") == "", "в пыль не идёт и за пыль не даётся")
	check(load("res://scripts/item_guide.gd").find_use("spare_minute") .begins_with("тебя самого"), "книга врагов говорит, зачем вещь")
	for kind in F.OF:
		check(load("res://scripts/enemy_view.gd").SPRITES.has(kind) and load("res://scripts/book_window.gd").TIPS.has(kind), "страница книги: " + kind)


func lethal() -> void:
	h._hurt_player(1, 10000000, -1, "ranged")


func past(sec: float) -> void:
	var until := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		h.SpareMinute.tick(h, 1)


func minute() -> void:
	var Guard = load("res://scripts/item_guard.gd")
	if not V.event.is_empty():
		V.finish(false, "")
	V._clear_foes()
	var it: Dictionary = items.make("spare_minute", 4, "", false)
	Guard.fit(it, 8)
	p.equip = {"neck": it}
	p.erase("_minute_used")
	heal(1000)
	var start: Vector2 = load("res://scripts/adventure_sites.gd").open_point(world, Vector2(1330, 4360))
	move(start)
	await past(0.5)
	p.hp = 300
	var there: Vector2 = load("res://scripts/adventure_sites.gd").open_point(world, start + Vector2(60, 0))
	move(there)
	await past(1.0)
	lethal()
	check(p.hp == 1000 and p.pos.distance_to(start) < 14.0, "вернулся с прежним здоровьем: %d" % p.hp)
	check(game.my_pos == p.pos, "экран героя тоже вернулся")
	check(int(p.invuln_until) > Time.get_ticks_msec(), "миг без урона")
	p.invuln_until = 0
	await past(0.4)
	lethal()
	check(p.hp == 0, "второй раз за бой не спасает")
	heal(1000)
	# вторая такая же вещь и переодевание второго раза не дают
	p.equip = {}
	await past(0.1)
	var twin: Dictionary = items.make("spare_minute", 4, "", false)
	p.equip = {"neck": twin}
	await past(0.5)
	check(not h.SpareMinute.ready(p), "запасной вещью счёт не обмануть")
	p._minute_used = Time.get_ticks_msec() - 61000
	p.hurt_at = Time.get_ticks_msec()
	await past(0.1)
	check(not h.SpareMinute.ready(p), "в бою не заводится")
	p.hurt_at = Time.get_ticks_msec() - 11000
	p.atk_at = p.hurt_at
	await past(0.3)
	check(h.SpareMinute.ready(p), "после боя заведена")
	# старое здоровье было почти на нуле
	p._past = [[0, start, 5]]
	lethal()
	check(p.hp == 200, "почти мёртвым не возвращает: %d" % p.hp)
	# другая местность
	p.erase("_minute_used")
	p.hp = 1000
	await past(0.3)
	p.pos = load("res://scripts/adventure_sites.gd").open_point(world, Vector2(4110, 1240))
	var far: String = world.region_at(p.pos)
	h.SpareMinute.tick(h, 1)
	p.invuln_until = 0
	lethal()
	check(world.region_at(p.pos) == far and p.hp > 0, "в прежнюю местность не выкидывает")
	# без вещи
	p.erase("_minute_used")
	p.equip = {}
	heal(1000)
	await past(0.3)
	lethal()
	check(p.hp == 0 and not p.has("_past"), "без вещи смерть обычная")
	heal(1000)
	# пробуждённая бьёт там, откуда вернуло
	it.awake = true
	p.equip = {"neck": it}
	move(start)
	await past(0.3)
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at("slime", p.pos + Vector2(20, 0), 5)]
	e.max_hp = 100000
	e.hp = 100000
	lethal()
	check(p.hp == 1000 and int(e.hp) < 100000, "пробуждённая ранит врагов рядом")
	h.host_enemies.despawn(e.id)
	# вещь бережётся как реликвия
	var kept: Dictionary = root.get_node("Save").sanitize_char({"equip": {"neck": it}, "level": 8})
	check(kept.equip.has("neck") and kept.equip.neck.get("awake", false), "сохраняется вместе с пробуждением")
	p.equip = {}
	p.inv = [it]
	p.erase("_minute_used")
	check(Guard.locked(it) and "замком" in Guard.toss(h, p, it.uid), "сама под замком: не продать и не выбросить случайно")
	check("3 с назад" in items.tooltip(it) and "лопается" in items.tooltip(it), "подсказка говорит простыми словами")
	check(ResourceLoader.exists("res://assets/custom/redesign/items/spare_minute.png"), "рисунок")
	check(load("res://scripts/relic_awake.gd").need({"base": "spare_minute"}) == 3, "испытание посильное")
