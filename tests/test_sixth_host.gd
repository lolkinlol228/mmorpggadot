extends SceneTree
## Чужие приёмы на настоящем хосте: выгода и цена каждого, боссы, стены, отказы до оплаты.
## Вода, пустота, круг на Перекрёстке и уборка — test_sixth_places.gd, путь к приёму и окна — test_sixth.gd.
var n := 0
var bad := 0
var h
var p: Dictionary
var S                                # sixth.gd
var X                                # sixth_host.gd
var R: Node
var world: Node
var items: Node
var game
var field := Vector2.ZERO            # чистая поляна


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	R = root.get_node("Rules")
	items = root.get_node("Items")
	world = root.get_node("World")
	S = load("res://scripts/sixth.gd")
	root.get_node("Net").player_name = "Приём"
	root.get_node("Save").WORLD_PATH = "user://autotest/sixth_world.json"
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	h.set_physics_process(false)
	world.zones.camps = []
	p = h.players[1]
	X = h.skills.sixth
	field = open_field()
	check(field != Vector2.ZERO, "поляна нашлась")
	parts()
	print("OK sixth host: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


func parts() -> void:
	golem()
	ataman()
	mirror()
	choir()
	storm()
	severin()
	refusals()


# ---------- помощники ----------

func open_field() -> Vector2:
	var r: Rect2 = world.regions["meadow"].rect
	for y in range(int(r.position.y) + 300, int(r.end.y) - 300, 40):
		for x in range(int(r.position.x) + 300, int(r.end.x) - 300, 40):
			var at := Vector2(x, y)
			if h.Sites.is_safe(world, at, 320.0):
				continue
			var ok := true
			for i in range(-12, 13):
				for j in range(-6, 7):
					var q := at + Vector2(i, j) * 20.0
					if ok and (world.blocked(q, 16.0) or h.Sites.water(q)):
						ok = false
			if ok:
				return at
	return Vector2.ZERO


func fresh(cls: String, id: String) -> void:
	for eid in h.enemies.keys():
		h.enemies.erase(eid)
	world.shut.erase("test")
	X.later.clear()
	X.circles.clear()
	X.strips.clear()
	p.cls = cls
	p.look = {"race": "human"}
	p.level = 40
	p.gifts = []
	p.temp_gifts = {}
	p.gift_state = {"fate_blade": 0, "devourer": 0, "pet": false, "sixth": "feat:sixth:" + id}
	p.firsts = []
	p.loadout = []
	p.skill_uses = {}
	p.skill_focus = {}
	p.skill_form = {}
	p.stats = {"spi": 20}
	p.buffs = {}
	p.cds = {}
	p.erase("_copy")
	p.equip = {}
	for base in R.CLASSES[cls].kit:
		var it: Dictionary = items.sale_item(base, 2, 26)
		it.affixes = []                                          # случайные свойства мешают мерить
		p.equip[items.slot_of(it)] = it
	p.max_hp = 1000
	p.hp = 1000
	p.shield = 0
	p.res_max = 5000
	p.res = 5000.0
	p.gift_crit_chain = -9.0                                    # без случайных критов числа видны
	p.pos = field
	p.forced_from_until = 0
	p.invuln_until = 0
	p.stunned_until = 0


## Враг, который не уклоняется и не умирает.
func foe(kind: String, at: Vector2, elite := false) -> Dictionary:
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at(kind, at, 20)]
	e.max_hp = 1000000
	e.hp = 1000000
	e.home = at
	e.roam = 300.0
	e.stun_until = Time.get_ticks_msec() + 600000
	e.elite = elite
	return e


func use(id: String, dir := Vector2.RIGHT) -> void:
	p.cds.erase(id)
	h.skills.use(id, dir)


func later(ms: int) -> void:
	X.tick(Time.get_ticks_msec() + ms)


## Сколько урона снято, в долях основного урона героя.
func took(e: Dictionary) -> float:
	var k: float = (1000000 - int(e.hp)) / (R.base_damage(p) * h.gifts.attack_factor(1, e.id, true, {"eid": e.id, "enemy": e, "skill": true}))
	return k


func near(value: float, want: float, part := 0.17) -> bool:
	return absf(value - want) <= want * part + 0.01


func share(count: int) -> float:
	return h.combat.splash_mult(count, true)


# ---------- приёмы ----------

func golem() -> void:
	fresh("warrior", "golem")
	var e := foe("bear", field + Vector2(100, 0))
	var far := foe("bear", field + Vector2(100, 90))
	var boss := foe("boss_ataman", field + Vector2(120, 10))
	var sk: Dictionary = S.SKILLS.own_golem
	var start := Time.get_ticks_msec()
	use("own_golem", Vector2(100, 0))
	check(int(p.buffs.own_golem) - start >= 800 and int(p.buffs.own_golem) - start < 900 + Time.get_ticks_msec() - start, "ноги в камне 0,8 с")
	check(took(e) == 0.0, "камни поднимаются не сразу")
	check(X.held(p), "герой держит камни и сам стоит")
	var was: Vector2 = p.pos
	h.dash(Vector2.RIGHT)
	check(int(p.invuln_until) < Time.get_ticks_msec(), "рывок не срабатывает")
	check(p.pos == was, "и с места не сходит")
	later(400)
	check(near(took(e), sk.mult * share(2)) and near(took(boss), sk.mult * share(2)), "урон кольца %.2f, боссу %.2f" % [took(e), took(boss)])
	check(took(far) == 0.0, "за кольцом урона нет")
	var now := Time.get_ticks_msec()
	check(absi(int(e.held_until) - now - 2500) < 60, "враг заперт на 2,5 с")
	check(not boss.has("held_until") and absi(int(boss.slow_until) - now - 625) < 60, "босс только замедлен, вчетверо короче")
	var at: Vector2 = e.pos
	h._step(e, Vector2(20, 0), items.ENEMIES.bear)
	check(e.pos == at, "шаг из кольца не выходит")
	check(h.combat.landing(e, items.ENEMIES.bear, p.pos) == at and h.moves.path(e, p.pos) == at, "и прыжком не выбраться")
	e.held_until = 0
	h._step(e, Vector2(4, 0), items.ENEMIES.bear)
	check(e.pos != at, "потом снова ходит")
	# запертый враг бьёт того, кто подошёл
	fresh("warrior", "golem")
	e = foe("bear", field + Vector2(30, 0))
	e.stun_until = 0
	use("own_golem", Vector2(30, 0))
	later(400)
	at = e.pos
	var until := Time.get_ticks_msec() + 2300
	while Time.get_ticks_msec() < until and int(p.hp) == 1000:
		h._enemy_ai(0.05)
		OS.delay_msec(20)
	check(int(p.hp) < 1000 and e.pos == at, "запертый бьёт вблизи, но стоит")


func ataman() -> void:
	fresh("rogue", "ataman")
	var line := [foe("bear", field + Vector2(60, 5)), foe("bear", field + Vector2(110, -8)), foe("bear", field + Vector2(150, 0)), foe("bear", field + Vector2(175, 0))]
	var side := foe("bear", field + Vector2(100, 60))
	use("own_ataman")
	for i in 3:
		check(near(took(line[i]), S.SKILLS.own_ataman.mult * share(3)), "кнут достал %d: %.2f" % [i, took(line[i])])
		check(line[i].pos.distance_to(p.pos) < 32.0 and line[i].pos.x > p.pos.x, "притянут к герою: %d, %.0f" % [i, line[i].pos.distance_to(p.pos)])
	check(took(line[3]) == 0.0 and took(side) == 0.0, "не больше трёх и только на прямой")
	check(p.pos == field, "герой на месте")
	# цена: три секунды враги бьют больнее
	var plain := hurt_mean(false)
	var open := hurt_mean(true)
	check(near(open / plain, 1.2, 0.03), "удар больнее на 20%%: %.2f" % (open / plain))
	check(absi(int(p.buffs.own_ataman) - Time.get_ticks_msec() - 3000) < 400, "три секунды")
	# босс: летит сам герой
	fresh("warrior", "ataman")
	var boss := foe("boss_ataman", field + Vector2(170, 0))
	var small := foe("bear", field + Vector2(185, 4))
	var stood: Vector2 = small.pos
	use("own_ataman")
	check(boss.pos == field + Vector2(170, 0) and small.pos == stood, "босса и тех, кто за ним, не сдвинуть")
	check(p.pos.distance_to(boss.pos) < 45.0 and int(p.forced_from_until) > Time.get_ticks_msec(), "к боссу летит герой: %.0f" % p.pos.distance_to(boss.pos))
	check(near(took(boss), S.SKILLS.own_ataman.mult * share(2)), "урон по боссу")
	fresh("warrior", "ataman")
	var chief := foe("bear", field + Vector2(120, 0), true)
	use("own_ataman")
	check(chief.pos == field + Vector2(120, 0) and p.pos.x > field.x + 60.0, "вожака тоже")
	# стена останавливает кнут и того, кого тянут
	fresh("warrior", "ataman")
	world.shut["test"] = Rect2(field + Vector2(80, -60), Vector2(16, 120))
	var hid := foe("bear", field + Vector2(130, 0))
	use("own_ataman")
	check(took(hid) == 0.0, "сквозь стену кнут не бьёт")
	world.shut["test"] = Rect2(field + Vector2(80, 14), Vector2(16, 60))
	hid.pos = field + Vector2(130, 12)
	use("own_ataman")
	check(took(hid) > 0.0 and not world.blocked(hid.pos, 5.0) and hid.pos.x > field.x + 90.0, "застрял перед углом, а не в стене")
	# поводок
	fresh("warrior", "ataman")
	var guard := foe("bear", field + Vector2(170, 0))
	guard.home = field + Vector2(400, 0)
	guard.roam = 150.0
	use("own_ataman")
	check(guard.pos.distance_to(guard.home) <= 240.0, "за поводок не вытащить: %.0f" % guard.pos.distance_to(guard.home))


## Средний удар врага: броня и дары одинаковы, меняется только открытая спина.
func hurt_mean(open: bool) -> float:
	if not open:
		p.buffs.erase("own_ataman")
	else:
		X._mark(p, "own_ataman", 3.0)
	p.stats = {}
	var sum := 0.0
	for i in 40:
		p.max_hp = 100000
		p.hp = 100000
		h._hurt_player(1, 1000, h.enemies.keys()[0], "melee")
		if int(p.hp) < 100000:
			sum = maxf(sum, 100000 - int(p.hp))
	p.max_hp = 1000
	p.hp = 1000
	return sum


func mirror() -> void:
	fresh("mage", "mirror")
	check(R.class_skills(p)[5] == "own_mirror", "приём на шестой клавише")
	p.loadout = ["", "", "", "", "", "", "", "", "", ""]
	var strike: String = ""
	for id in R.class_skills(p):
		if R.SKILLS[id].kind == "strike" and not R.SKILLS[id].has("delay"):
			strike = id
	check(strike != "", "у мага есть удар по кругу")
	var e := foe("bear", field + Vector2(20, 0))
	use(strike, Vector2(20, 0))
	var one := took(e)
	var full: int = roundi(R.skill_cooldown(p, strike, 0.0) * 1000.0)
	var ready: int = Time.get_ticks_msec() + 1000
	p.cds[strike] = ready
	var uses: int = p.skill_uses[strike]
	use("own_mirror", Vector2(20, 0))
	check(absi(int(p.cds[strike]) - ready - int(full * S.SKILLS.own_mirror.longer)) < 5, "то умение готовится дольше на часть своей перезарядки")
	check(took(e) == one, "двойник бьёт не сразу")
	p.pos = field + Vector2(-150, 0)
	later(700)
	check(near(took(e) - one, one * S.SKILLS.own_mirror.part, 0.4), "двойник бьёт со своего места: %.2f после %.2f" % [took(e) - one, one])
	check(int(p.skill_uses[strike]) == uses and p.last_skill == strike and p._copy == strike, "это не новое применение")
	check(p.pos == field + Vector2(-150, 0), "героя не переносит")
	p.cds[strike] = 0
	use("own_mirror", Vector2(20, 0))
	check(int(p.cds[strike]) - Time.get_ticks_msec() >= int(full * S.SKILLS.own_mirror.longer) - 40, "готовое умение тоже уходит в перезарядку")
	check(X.copied(p) == strike, "второй раз повторит то же, а не само отражение")
	# снаряд
	fresh("mage", "mirror")
	h.shots.shots.clear()
	use("fireball")
	later(0)
	var shots: int = h.shots.shots.size()
	p.pos = field + Vector2(0, 80)
	use("own_mirror")
	p.pos = field + Vector2(-100, 0)
	later(700)
	var last: Dictionary = h.shots.shots.values()[-1]
	check(h.shots.shots.size() == shots * 2 and last.pos == field + Vector2(0, 80) and near(last.mult, float(R.SKILLS.fireball.mult) * S.SKILLS.own_mirror.part, 0.01), "огненный шар летит от двойника")
	h.shots.shots.clear()
	# лечение
	fresh("rogue", "mirror")
	p._copy = "fireball"
	check(X.copied(p) == "", "чужого умения двойник не помнит")
	p.gifts = [h.gifts.Gifts.all().filter(func(g): return g.get("flag", "") == "cross_skill")[0].id]
	p.cross_skill = "holy_light"
	check(R.class_skills(p).size() == 7 and R.class_skills(p)[6] == "holy_light", "с даром седьмое умение")
	p.hp = 100
	use("holy_light")
	var healed := int(p.hp) - 100
	p.hp = 100
	use("own_mirror")
	later(700)
	check(healed > 0 and near(int(p.hp) - 100, healed * S.SKILLS.own_mirror.part, 0.1), "лечение слабее: %d из %d" % [int(p.hp) - 100, healed])
	# форма «эхо» не множится, а бесплатный повтор от дара второго двойника не зовёт
	fresh("mage", "mirror")
	p._copy = strike
	p.skill_uses[strike] = 100000
	p.skill_form[strike] = "echo"
	use("own_mirror")
	later(700)
	check(X.later.is_empty(), "эхо двойник не повторяет")
	h.skills.perform(1, "own_mirror", Vector2.RIGHT, true)
	check(X.later.is_empty(), "повтор от дара двойника не зовёт")


func choir() -> void:
	fresh("priest", "choir")
	var e := foe("bear", field + Vector2(50, 0))
	var out := foe("bear", field + Vector2(110, 0))
	p.hp = 200
	var q: Dictionary = p.duplicate(true)
	q.pos = field + Vector2(40, 20)
	q.hp = 200
	h.players[2] = q
	use("own_choir")
	var speed: float = game.client_input.move_mult()
	check(X.circles.has(1) and h.skills.has_buff(p, "own_choir"), "круг запел")
	p.pos = field + Vector2(0, 30)
	var now := Time.get_ticks_msec()
	for i in 60:
		X.tick(now + i * 100)
	var spi: float = R.stat(p, "spi")
	var each := int((4.0 + spi * 0.6) * (1.0 + spi * 0.04) * h.gifts.factor(1, "heal"))
	check(near(took(e), S.SKILLS.own_choir.mult * 5), "урон за пять секунд: %.2f" % took(e))
	check(took(out) == 0.0, "вне круга тихо")
	check(int(e.slow_until) > Time.get_ticks_msec(), "враг замедлен")
	check(int(p.hp) - 200 == each * 5 and int(q.hp) - 200 == each * 5, "лечит себя и друга: %d по %d" % [int(p.hp) - 200, each])
	check(not X.circles.has(1), "через пять секунд круг молчит")
	h.players.erase(2)
	p.buffs = {}
	h._send_self(1)
	var plain: float = game.client_input.move_mult()
	p.buffs = {"own_choir": Time.get_ticks_msec() + 3000}
	h._send_self(1)
	check(near(game.client_input.move_mult() / plain, 0.7, 0.01) and speed > 0.0, "шаг на 30% медленнее, и клиент это знает")
	use("own_choir")
	use("own_choir", Vector2.LEFT)
	check(X.circles.size() == 1, "круг у героя один")


func storm() -> void:
	fresh("ranger", "storm")
	var e := foe("bear", field + Vector2(50, 0))
	var back := foe("bear", field + Vector2(-60, 0))
	var boss := foe("boss_ataman", field + Vector2(90, 20))
	use("own_storm")
	check(near(took(e), S.SKILLS.own_storm.mult * share(2)) and near(took(boss), S.SKILLS.own_storm.mult * share(2)), "ветер бьёт: %.2f" % took(e))
	check(took(back) == 0.0, "за спиной ветра нет")
	check(near(e.pos.x - field.x, 120.0, 0.02) and boss.pos == field + Vector2(90, 20), "врага уносит на 70, босса нет: %.0f" % (e.pos.x - field.x))
	check(near(field.x - p.pos.x, 50.0, 0.02), "героя отбросило: %.0f" % (field.x - p.pos.x))
	fresh("ranger", "storm")
	world.shut["test"] = Rect2(field + Vector2(80, -60), Vector2(16, 120))
	e = foe("bear", field + Vector2(50, 0))
	e.stun_until = 0
	e.kind = "slime"                                            # слизень не уклоняется
	use("own_storm")
	check(near(took(e), S.SKILLS.own_storm.mult + 1.0) and absi(int(e.stun_until) - Time.get_ticks_msec() - 1000) < 60, "об стену ещё 100%% и глухота: %.2f" % took(e))
	check(not world.blocked(e.pos, 5.0), "в стену не вдавило")
	world.shut["test"] = Rect2(field + Vector2(-40, -60), Vector2(16, 120))
	p.pos = field
	use("own_storm")
	check(p.pos.x > field.x - 24.0 and not world.blocked(p.pos, 4.0), "и героя тоже")


func severin() -> void:
	fresh("mage", "severin")
	var e := foe("bear", field + Vector2(100, 4))
	var side := foe("bear", field + Vector2(100, 50))
	p.shield = 500
	use("own_severin")
	check(int(p.hp) == 920 and int(p.shield) == 500, "цена 8% здоровья мимо щита")
	var now := Time.get_ticks_msec()
	p.pos = field + Vector2(-60, 40)
	for i in 70:
		X.tick(now + i * 100)
	check(near(took(e), S.SKILLS.own_severin.mult * 10, 0.1) and took(side) == 0.0, "десять ожогов за пять секунд: %.2f" % took(e))
	check(not X.strips.has(1), "полоса остыла")
	fresh("mage", "severin")
	world.shut["test"] = Rect2(field + Vector2(80, -60), Vector2(16, 120))
	use("own_severin")
	check(X.strips[1].to.x < field.x + 82.0, "стена обрезает полосу")


# ---------- отказы ----------

func refusals() -> void:
	for row in [["mirror", "mage", "own_mirror"], ["severin", "ranger", "own_severin"]]:
		fresh(row[1], row[0])
		p.hp = 80
		use(row[2])
		check(float(p.res) == 5000.0 and not p.cds.has(row[2]) and p.skill_uses.is_empty() and int(p.hp) == 80, "отказ до оплаты: " + row[0])
	p.hp = 81
	use("own_severin")
	check(int(p.hp) == 1, "на последней капле ещё можно")
	fresh("warrior", "golem")
	p.loadout = ["", "charge", "", "", "", "", "", "", "", ""]
	var step: String = R.class_skills(p).filter(func(id): return R.SKILLS[id].kind == "blink")[0] if R.class_skills(p).any(func(id): return R.SKILLS[id].kind == "blink") else "charge"
	p.loadout[4] = step
	use("own_golem")
	var res: float = p.res
	if step in R.class_skills(p):
		use(step)
		check(p.pos == field and float(p.res) == res, "из камня и умением не выпрыгнуть")
	fresh("mage", "mirror")
	use("own_golem")
	use("own_severin")
	check(p.skill_uses.is_empty(), "чужой приём не применить")
	p.level = 39
	p._copy = "fireball"
	use("own_mirror")
	check(p.skill_uses.is_empty(), "до 40 уровня рано")
	# последнее умение для Зеркального
	fresh("mage", "severin")
	use("fireball")
	use("own_severin")
	check(p.last_skill == "fireball" and p._copy == "fireball", "Зеркальный помнит обычное умение")
