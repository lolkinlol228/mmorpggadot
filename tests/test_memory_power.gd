extends SceneTree
## Память реликвий в бою и в окнах: у каждой вещи своя сила ×1,5 или ×0,7 на настоящем хосте, базовый урон и броня,
## подсказка, карточка у Горна, окно решения, знак на карте. Места и само решение — test_memory.gd.
var n := 0
var bad := 0
var h
var p: Dictionary
var M
var Awake
var Worn
var Skills
var Guard
var R: Node
var items: Node
var world: Node
var game
var now := 10000000
var at := Vector2(1000, 4400)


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
	M = load("res://scripts/relic_memory.gd")
	Awake = load("res://scripts/relic_awake.gd")
	Worn = load("res://scripts/relic_worn.gd")
	Skills = load("res://scripts/relic_skills.gd")
	Guard = load("res://scripts/item_guard.gd")
	root.get_node("Net").player_name = "Сила памяти"
	root.get_node("Save").WORLD_PATH = "user://autotest/memory_power_world.json"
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
	p = h.players[1]
	await parts()
	print("OK memory power: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


func parts() -> void:
	base()
	for id in M.LIST:
		for state in ["", "seen", "keep", "clean"]:
			power(id, state)
	poison()
	caps()
	await windows()
	await map()


# ---------- помощники ----------

func wear(id: String, memory := "", level := 45) -> Dictionary:
	p.level = level
	p.gifts = []
	p.temp_gifts = {}
	p.gift_state = {"fate_blade": 0, "devourer": 0, "pet": false}
	p.gift_buffs = {}
	p.firsts = []
	p.trade = 0
	p.inv = []
	p.bank = []
	var it: Dictionary = items.make(id, 4, "", false)
	it.affixes = []
	it.awake = true
	if memory != "":
		it.memory = memory
	Guard.fit(it, level)
	p.equip = {items.slot_of(it): it}
	p.max_hp = 1000
	p.hp = 1000
	p.shield = 0
	p.pos = at
	for key in p.keys():
		if str(key).begins_with("_"):
			p.erase(key)
	now += 60000
	return it


func clear() -> void:
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


func foe(shift := Vector2(20, 0)) -> Dictionary:
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at("slime", at + shift)]
	e.hp = 1000000
	e.max_hp = 1000000
	e.elite = false
	e.erase("leader")
	return e


func lost(e: Dictionary) -> int:
	return 1000000 - int(e.hp)


func near(a: float, b: float, room := 1.0) -> bool:
	return absf(a - b) <= room


func skill(e: Dictionary, crit := false, dealt := 1000) -> float:
	return Skills.contact(h, 1, e.id, dealt, crit, now)


# ---------- проверки ----------

## Забывшая вещь: урон или броня больше, у остальных числа прежние; уровень героя учтён.
func base() -> void:
	for id in M.LIST:
		var field: String = "dmg" if items.BASES[id].slot == "weapon" else "armor"
		for level in [20, 45]:
			var plain := float(wear(id, "", level)[field])
			for state in ["seen", "keep"]:
				check(int(wear(id, state, level)[field]) == int(plain), "%s %s: базовое число прежнее" % [id, state])
			var it := wear(id, "clean", level)
			check(near(it[field], plain * M.tame(it)) and it[field] > plain, "%s забыла: %d из %d" % [id, it[field], plain])
			var again := int(it[field])
			Guard.fit(it, level)
			check(int(it[field]) == again, "повторная подгонка не копит: " + id)
			check(int(it["armor" if field == "dmg" else "dmg"]) == int(wear(id, "", level)["armor" if field == "dmg" else "dmg"]), "второе число не тронуто: " + id)


func power(id: String, state: String) -> void:
	clear()
	var it := wear(id, state)
	var f: float = {"keep": 1.5, "clean": 0.7}.get(state, 1.0)
	var tag := "%s %s" % [id, state]
	var e := foe()
	var by := foe(Vector2(45, 0))
	var hit: float = R.damage(p)
	check(M.force(it) == f, "множитель: " + tag)
	match id:
		"acid_blade":
			e.gift_dots = [{"pid": 1, "key": "poison", "dps": 100.0, "expiry": now + 3000}]
			skill(e)
			check(near(by.gift_dots[0].dps, 100.0 * f) and by.gift_dots[0].expiry == now + 3000, "яд соседу: " + tag)
			by.gift_dots = []
			Worn.kill(h, 1, e, now)
			check(near(by.gift_dots[0].dps, hit * 0.2 * f), "яд после смерти: " + tag)
		"moon_bow":
			e.slow_until = now + 1000
			skill(e)
			check(near(lost(by), 350 * f), "рикошет: " + tag)
			for i in 4:
				skill(e)
			check(near(lost(e), hit * 0.5 * f) and near(lost(by), 350 * f + hit * 0.5 * f, 2.0), "волк: " + tag)
		"tusk_axe":
			Worn.dash(h, 1, at, now)
			skill(e)
			check(near(lost(e), 600 * f) and near(lost(by), 500 * f), "после рывка: " + tag)
		"weaver_cloak":
			var t := Time.get_ticks_msec()
			Worn.dash(h, 1, at, now)
			check(near(int(e.stun_until) - t, 1000 * f, 60.0), "сковывает: %s %d" % [tag, int(e.stun_until) - t])
			check(roundi(M.part(it) * 2.0) - 1 == {"keep": 8, "clean": 3}.get(state, 5), "паутина держится: " + tag)
		"hive_amulet":
			p.hp = 500
			Worn.hurt(h, 1, e.id, 10, now)
			check(near(lost(e), hit * 0.4 * f) and near(p.hp, 500 + 2 * 20 * f, 2.0), "жало: " + tag)
		"winter_plate":
			Worn.hurt(h, 1, e.id, 200, now)
			check(near(p.shield, 100 * f) and near(lost(by), hit * 0.8 * f), "лёд: " + tag)
		"silent_dagger":
			var sk: String = R.class_skills(p)[0]
			p.cds[sk] = now + 9000
			e.windup = {"mode": "claw"}
			skill(e)
			check(near(lost(e), 500 * f) and near(p.cds[sk], now + 9000 - 1500 * f), "замах: " + tag)
			p.cds.clear()
		"storm_feather":
			var run: float = h.gifts.buff_value(p, "speed")
			Worn.dash(h, 1, at, now)
			skill(e)
			check(near(lost(e), hit * 0.8 * f) and near(lost(by), hit * 0.8 * f), "молния: " + tag)
			check(near(h.gifts.buff_value(p, "speed") - run, 0.15 * f, 0.001), "скорость: " + tag)
		"deep_shield":
			Worn.parry(h, 1, now)
			check(near(lost(e), hit * 0.8 * f) and near(p.shield, 60 * f), "звон щита: " + tag)
			Worn.parry(h, 1, now + 5000)
			Worn.parry(h, 1, now + 10000)
			check(near(p.shield, 120 * f), "предел щита: " + tag)
		"dawn_scepter":
			Skills.on_heal(h, 1, 1, 200)
			check(near(p.shield, 50 * f) and near(lost(e), 100 * f), "лечение: " + tag)
			for i in 9:
				Skills.on_heal(h, 1, 1, 200)
			check(near(p.shield, 150 * f), "предел щита: " + tag)
		"soul_lantern":
			p.hp = 500
			p.res = 0.0
			p.res_max = 100
			skill(e, true)
			check(near(p.res, 5 * f, 0.01) and near(p.hp, 500 + 40 * f), "душа: " + tag)
		"shadow_fang":
			e.wounds = [1]
			check(near(skill(e), 0.12 * f, 0.001) and 0.12 * 1.5 < R.Gifts.CAPS.lifesteal, "вампиризм: " + tag)
		"mountain_hammer":
			e.slow_until = now + 1000
			for i in 4:
				skill(e)
			check(near(lost(by), hit * 0.6 * f) and near(int(e.stun_until) - now, 600 * f), "обвал: " + tag)
		"bell_hammer":
			skill(e)
			check(near(e.weaken[0], 0.2 * f, 0.001), "оглохли: " + tag)
		"backwater_charm":
			Worn.dash(h, 1, at, now)
			check(near(p.shield, 60 * f), "щит от рывка: " + tag)
			Worn.dash(h, 1, at, now + 8000)
			check(near(p.shield, 100 * f), "предел щита: " + tag)
		"master_apron":
			for i in 3:
				Worn.hurt(h, 1, e.id, 10, now + i * 600)
			now += 2000
			p.hp = 500
			skill(e)
			check(near(lost(by), hit * 0.45 * 3 * f) and near(p.hp, 500 + 60 * f), "жар: " + tag)
		"choir_fork":
			p.hp = 500
			for i in 3:
				skill(e)
			check(near(lost(by), hit * 0.8 * f) and near(p.hp, 500 + 30 * f), "звон: " + tag)
		"mirror_visor":
			p.hp = 500
			Worn.hurt(h, 1, e.id, 20, now)
			check(near(lost(e), 20 * f) and near(p.hp, 500 + 10 * f), "отражение: " + tag)
			Worn.hurt(h, 1, e.id, 900000, now + 9000)
			check(near(lost(e), 20 * f + hit * 1.5 * f, 2.0), "предел ответа: " + tag)
		"ataman_cloak":
			var before: float = h.gifts.buff_value(p, "dmg")
			Worn.dash(h, 1, at, now)
			check(near(h.gifts.buff_value(p, "dmg") - before, 0.2 * f, 0.001), "дым: " + tag)
		"bog_boots":
			var before: float = h.gifts.buff_value(p, "speed")
			Worn.dash(h, 1, at, now)
			check(near(h.gifts.buff_value(p, "speed") - before, 0.2 * f, 0.001), "бег: " + tag)
		"spare_minute":
			p._past = [[0, at, 500]]
			p.hp = 10
			check(load("res://scripts/spare_minute.gd").save(h, 1, e.id) and near(p.hp, 500 * f) and near(lost(e), hit * 1.2 * f), "минута: " + tag)
			wear(id, state)
			p._past = [[0, at, 1000]]
			load("res://scripts/spare_minute.gd").save(h, 1, e.id)
			check(int(p.hp) == mini(1000, roundi(1000 * f)), "не больше полного здоровья: " + tag)
			wear(id, state)
			p._past = [[0, at, 1]]
			load("res://scripts/spare_minute.gd").save(h, 1, e.id)
			check(near(p.hp, 1000 * load("res://scripts/spare_minute.gd").LEAST), "нижняя граница прежняя: " + tag)
		_:
			check(false, "вещь не проверена: " + id)


## Яд переходит дальше по цепочке с одной и той же силой, а не растёт с каждым врагом.
func poison() -> void:
	clear()
	wear("acid_blade", "keep")
	var row := [foe(Vector2(-300, 0)), foe(Vector2(-240, 0)), foe(Vector2(-180, 0)), foe(Vector2(-120, 0))]
	row[0].gift_dots = [{"pid": 1, "key": "poison", "dps": 100.0, "expiry": now + 3000}]
	for i in 3:
		skill(row[i])
		if i > 0:                                                 # ближайший мог оказаться сзади
			row[i - 1].pos = at + Vector2(500, 0)
			skill(row[i])
	check(row.slice(1).all(func(e): return e.has("gift_dots") and near(e.gift_dots[0].dps, 150.0)), "цепочка яда не растёт: %s" % [row.map(func(e): return e.get("gift_dots", []).map(func(d): return d.dps))])


## Две вещи считают каждая себя; снятая молчит; в сумке не работает.
func caps() -> void:
	clear()
	var it := wear("backwater_charm", "keep")
	p.equip.erase("neck")
	p.inv = [it]
	foe()
	Worn.dash(h, 1, at, now)
	check(int(p.shield) == 0 and M.toll(p) == 0.0, "снятая вещь молчит")
	wear("moon_bow", "keep")
	var other: Dictionary = items.make("bog_boots", 4, "", false)
	other.merge({"awake": true, "memory": "clean"})
	p.equip.feet = other
	check(M.force(p.equip.weapon) == 1.5 and M.force(other) == 0.7 and is_equal_approx(M.toll(p), 0.08), "у каждой вещи своё")


func windows() -> void:
	var shop = game.ui.shop
	var Slot = load("res://scripts/item_slot.gd")
	var smith: Dictionary = h.professions.spot_of("workshop")
	for id in M.LIST:
		for state in ["", "seen", "keep", "clean"]:
			var it := wear(id, state)
			var text: String = items.tooltip(it)
			var line: String = {"": "Отнеси на место: " + M.LIST[id].where, "seen": "решать у Горна"}.get(state, M.WAYS.get(state, {"title": ""}).title + " · " + M.brief(it))
			check(line in text and M.lines(it).size() == 1, "строка в подсказке: %s %s" % [id, state])
			game.me = h._private(1)
			var tip: Control = Slot.make_item_tooltip(it)
			tip.theme = load("res://scripts/ui_kit.gd").make_theme()                 # как внутри игры: мелкий шрифт
			root.add_child(tip)
			await process_frame
			await process_frame
			check(tip.get_combined_minimum_size().x <= 300.0 and tip.get_combined_minimum_size().y <= 340.0, "подсказка на экране: %s %s %s" % [id, state, tip.get_combined_minimum_size()])
			tip.queue_free()
		p.materials = {}
		var it := wear(id, "seen")
		for rich in [false, true]:
			p.materials = M.COST.keep.merged(M.COST.clean) if rich else {}
			var row: Dictionary = M.row(it, p)
			check(row.lack == [not rich, not rich] and row.send == [["relic", "memory:keep:" + it.uid], ["relic", "memory:clean:" + it.uid]], "окно знает вещь и материалы: " + id)
			shop.deed.show_row(row, "", 0)
			await process_frame
			await process_frame
			var win: Control = shop.deed.get_child(0)
			check(win.size.x <= 624.0 and win.size.y <= 344.0, "окно на экране 640×360: %s %s" % [id, win.size])
			for card in shop.deed.cards:
				for l in card.find_children("*", "Label", true, false):
					check(card.get_global_rect().grow(-3).encloses(l.get_global_rect()), "слова внутри карточки: %s «%s»" % [id, l.text])
			shop.deed._choose(0)
			check(shop.deed.ok.disabled == (not rich), "подтвердить без материалов нельзя: " + id)
			shop.deed.hide()
	check(items.tooltip(items.make("moon_bow", 4, "", false)).count("Отнеси на место") == 0, "спящая вещь никуда не просится")
	# страница Горна: карточки по порядку, «Решить» открывает окно, подтверждение решает
	var it := wear("bog_boots", "seen")
	for extra in ["moon_bow", "weaver_cloak", "hive_amulet"]:
		var more: Dictionary = items.make(extra, 4, "", false)
		more.awake = true
		if extra != "moon_bow":
			more.memory = "keep" if extra == "weaver_cloak" else "clean"
		p.inv.append(more)
	p.pos = Vector2(smith.x, smith.y)
	game.my_pos = p.pos
	p.materials = M.COST.keep.duplicate()
	game.me = h._private(1)
	var panel = game.ui.adventure_panel
	panel.shop.tab = "relics"
	panel.show_page(true)
	await process_frame
	await process_frame
	var seen: Array = panel.rows.find_children("*", "Label", true, false).filter(func(l): return not l.is_queued_for_deletion())
	var words: Array = seen.map(func(l): return l.text)
	check("Чья это вещь · память пробуждённых" in words and "Вспомнила место" in words and M.WAYS.keep.title in words and M.WAYS.clean.title in words and str(M.LIST.moon_bow.where) in words, "карточки у Горна: %s" % [words.slice(0, 40)])
	for l in seen:
		check(l.get_global_rect().end.x <= 640.0, "карточка не вылезла: " + l.text)
	panel.shop._decide("нет")
	check(not shop.deed.visible, "чужую вещь окно не решает")
	panel.shop._decide(it.uid)
	check(shop.deed.visible and not panel.panel.visible, "открылось окно решения")
	shop.close_all()
	check(not shop.deed.visible and it.memory == "seen", "закрыть окно ничего не решает")
	panel.shop._decide(it.uid)
	shop.deed._send()
	check(it.memory == "seen", "без выбора не отправить")
	shop.deed._choose(0)
	shop.deed._send()
	check(it.memory == "keep" and not shop.deed.visible and p.materials.sailcloth == 0, "подтвердили: решено")


func map() -> void:
	wear("bog_boots")
	game.me = h._private(1)
	game.my_pos = M.LIST.bog_boots.at + Vector2(60, 0)
	var maps: Array = root.find_children("*", "Control", true, false).filter(func(c): return c.get_script() and "minimap.gd" in c.get_script().resource_path)
	check(not maps.is_empty(), "карта есть")
	for m in maps:
		m.show()
		m.queue_redraw()
	await process_frame
	await process_frame
	check(maps.any(func(m): return m._asks.size() == 1 and "Сапоги Дозорного: отнеси на место. " + M.LIST.bog_boots.where == m._asks[0][1]), "место отмечено на карте")
	# картинки другого файла: есть — годятся, нет — игра обходится без них
	for sign in ["seen", "keep", "clean"]:
		var t: Texture2D = M.mark(sign)
		check(t == null or t.get_size() == Vector2(11, 11), "знак 11×11: " + sign)
	M.recall(game, "bog_boots", M.LIST.bog_boots.at)
	for id in M.LIST:
		M.recall(game, id, M.LIST[id].at)
	game.player_views[1].equip = {"weapon": wear("moon_bow", "keep")} if "equip" in game.player_views[1] else {}
	for i in 30:
		await process_frame
	check(true, "воспоминание и огонёк рисуются без ошибок")
