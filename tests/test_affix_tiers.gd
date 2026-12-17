extends SceneTree
## Редкость зачарований: как выпадают, как держатся в сохранении и перековке, что делают уникальные и насколько они сильнее.
const A := preload("res://scripts/gear_affixes.gd")
const W := preload("res://scripts/gear_work.gd")
var n := 0
var bad := 0
var items
var h
var p: Dictionary


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	items = root.get_node("Items")
	root.get_node("Net").player_name = "Тест редкости"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	p = h.players[1]
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	table()
	drops()
	keep()
	smith()
	await effects()
	measure()
	print("OK affix tiers: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func table() -> void:
	check(A.TIER.size() == A.DETAILS.size(), "у каждого свойства есть редкость")
	for key in A.DETAILS:
		check(root.get_node("/root/Items") != null and load("res://scripts/ui_icons.gd").AFFIX.has(key), "значок: " + key)
		check(load("res://scripts/item_guide.gd").AFFIX.has(key), "подсказка: " + key)
		check(A.TIER_NAMES[A.TIER[key]] in load("res://scripts/item_guide.gd").affix(key), "подсказка называет редкость: " + key)
	for t in 3:
		check(A.TIER.values().count(t) >= 4, "в каждой редкости есть выбор")
	for key in ["frost", "edge", "echo"]:
		var row: Control = load("res://scripts/item_slot.gd")._line("◆ " + A.DETAILS[key], Color.WHITE, "weapon")
		var text: Label = row.find_children("*", "Label", true, false)[0]
		var tier: int = A.TIER[key]
		check((A.TIER_NAMES[tier] in text.text) == (tier > 0), "подсказка вещи называет редкость: " + key)
		check(text.get_theme_color("font_color") == (A.TIER_COLORS[tier] if tier > 0 else Color.WHITE), "и красит её цветом: " + key)
		row.free()


func drops() -> void:
	var seen := [0, 0, 0]
	var total := 0
	for i in 3000:
		var it: Dictionary = items.make("sword", 3, "", false)
		check(it.affixes.filter(func(k): return A.TIER[k] == 2).size() <= 1, "не больше одного уникального") if i < 50 else null
		for key in it.affixes:
			seen[A.TIER[key]] += 1
			total += 1
		if it.affixes.filter(func(k): return A.TIER[k] == 2).size() > 1:
			check(false, "два уникальных на одной вещи")
	var share := seen.map(func(x): return float(x) / total)
	print("доли редкостей: ", share)
	check(absf(share[0] - 0.70) < 0.04 and absf(share[1] - 0.25) < 0.04 and share[2] > 0.03 and share[2] < 0.07, "доли близки к задуманным")
	var low := 0
	for i in 2000:
		low += items.make("sword", 1, "", false).affixes.filter(func(k): return A.TIER[k] == 2).size()
	check(low == 0, "на простых вещах уникальных нет")
	var offers: Array = load("res://scripts/shop_stock.gd").roll(items, "warrior", 10, "x")
	check(offers.all(func(o): return o.affixes.size() == mini(3, int(o.rarity))), "в лавке свойства тоже по редкости")


func keep() -> void:
	# старые вещи без списка не меняются и уникальных не получают
	var old: Dictionary = items.make("sword", 3, "", false)
	old.erase("affixes")
	var a: Array = items.normalize(old).affixes
	check(a == items.normalize(old).affixes and a.all(func(k): return k in A.LEGACY), "старая вещь та же")
	# подделка: два уникальных, уникальное на простой вещи
	var fake: Dictionary = items.make("sword", 3, "", false)
	fake.affixes = ["echo", "spark", "edge"]
	var fixed: Array = items.normalize(JSON.parse_string(JSON.stringify(fake))).affixes
	check(fixed.size() == 3 and fixed.filter(func(k): return A.TIER[k] == 2).size() == 1 and fixed[0] == "echo", "второе уникальное отброшено: %s" % [fixed])
	var plain: Dictionary = items.make("sword", 1, "", false)
	plain.affixes = ["echo"]
	check(A.TIER[items.normalize(plain).affixes[0]] < 2, "уникальное на простой вещи отброшено")
	var real: Dictionary = items.make("sword", 3, "", false)
	real.affixes = ["frost", "venom", "echo"]
	check(items.normalize(JSON.parse_string(JSON.stringify(real))).affixes == ["frost", "venom", "echo"], "настоящая вещь сохраняется как есть")
	# цена
	var cheap: Dictionary = real.duplicate(true)
	cheap.affixes = ["frost", "venom", "blood"]
	check(items.value(real) > items.value(cheap) * 1.8, "уникальное заметно дороже: %d и %d" % [items.value(real), items.value(cheap)])


func smith() -> void:
	var spot: Dictionary = h.professions.spot_of("workshop")
	p.pos = Vector2(spot.x, spot.y)
	var sword: Dictionary = items.apply_level(items.make("sword", 3, "", false), 5)
	sword.affixes = ["frost", "edge", "echo"]
	p.equip = {"weapon": sword}
	p.materials = {"ingot": 99, "silver": 99, "star_iron": 99, "coal": 99, "gem": 99}
	var go := func(old: String, fresh: String): h.professions.handle(1, "smith", W.request(p.equip.weapon, "weapon", old, fresh))
	go.call("echo", "venom")
	check(sword.affixes == ["frost", "edge", "echo"] and p.materials.gem == 99, "уникальное не перековать")
	go.call("frost", "cast")
	check(sword.affixes[0] == "frost" and p.materials.gem == 99, "обычное в редкое нельзя")
	go.call("frost", "spark")
	check(sword.affixes[0] == "frost", "уникальное не выбрать")
	go.call("edge", "focus")
	check(sword.affixes == ["frost", "focus", "echo"] and p.materials.gem == 98, "редкое на редкое можно")
	go.call("focus", "venom")
	check(sword.affixes == ["frost", "venom", "echo"], "редкое на обычное можно")
	go.call("venom", "focus")
	check(sword.affixes == ["frost", "focus", "echo"] and p.materials.gem == 96, "вернуть прежнее можно, платно")
	go.call("focus", "venom")
	go.call("venom", "harvest")
	check(sword.affixes[1] == "venom", "но только прежнее, не любое редкое")


func effects() -> void:
	var now := Time.get_ticks_msec()
	var foe := {"hp": 100, "max_hp": 100}
	var ring: Dictionary = items.make("amulet", 3, "", false) if items.BASES.has("amulet") else items.make("sword", 3, "", false)
	var sword: Dictionary = items.make("sword", 3, "", false)
	sword.affixes = ["frost", "venom", "patience"]
	p.equip = {"weapon": sword}
	p.hp = p.max_hp
	p.hurt_at = now - 5000
	check(is_equal_approx(A.damage(p, foe, false, now), 0.18), "Терпение: не ранен 3 с")
	p.hurt_at = now - 1000
	check(A.damage(p, foe, false, now) == 0.0, "Терпение: ранен недавно")
	# две вещи с одним уникальным — работает одно
	var twin: Dictionary = items.make("helm", 3, "", false)
	twin.affixes = ["frost", "venom", "patience"]
	p.equip.head = twin
	p.hurt_at = now - 5000
	check(is_equal_approx(A.damage(p, foe, false, now), 0.18), "две вещи с Терпением — как одна")
	p.equip.erase("head")
	# Попутный ветер
	sword.affixes = ["frost", "venom", "tailwind"]
	A.parry(h, 1, now)
	check(h.gifts.buff_value(p, "speed") >= 0.25 and is_equal_approx(A.damage(p, foe, false, now + 100), 0.15), "Ветер: бег и урон после парирования")
	check(A.damage(p, foe, false, now + 3100) == 0.0, "Ветер проходит")
	# Эхо: пятый удар повторяется
	sword.affixes = ["frost", "venom", "echo"]
	p.erase("_echo_n")
	var e: Dictionary = dummy()
	var dir: Vector2 = p.pos.direction_to(e.pos)
	for i in 4:
		A.swing(p, dir, [400, 1.0, 30.0, 0.0, 22.0], false, "", Time.get_ticks_msec())
	check(not p.has("_echo"), "четыре удара — без эха")
	A.swing(p, dir, [400, 1.0, 30.0, 0.0, 22.0], false, "", Time.get_ticks_msec())
	var before: int = e.hp
	A.tick(h, 1)
	check(int(e.hp) == before and p.has("_echo"), "эхо не сразу")
	await until(func(): return not p.has("_echo"))
	check(int(e.hp) < before, "эхо ударило")
	# Искра: крит оставляет искру, не чаще раза в 1,2 с
	sword.affixes = ["frost", "venom", "spark"]
	p.erase("_spark_at")
	A.critical(h, p, e, Time.get_ticks_msec())
	A.critical(h, p, e, Time.get_ticks_msec())
	check(p._sparks.size() == 1, "одна искра за раз")
	before = e.hp
	await until(func(): return p._sparks.is_empty())
	check(int(e.hp) < before, "искра обожгла")
	# смерть стирает отложенное
	A.swing(p, dir, [400, 1.0, 30.0, 0.0, 22.0], false, "", 0)
	p._echo = [0, dir, [400, 1.0, 30.0, 0.0, 22.0], false, ""]
	p.hp = 0
	A.tick(h, 1)
	check(not p.has("_echo"), "мёртвый эхом не бьёт")
	p.hp = p.max_hp
	h.host_enemies.despawn(e.id)


func dummy() -> Dictionary:
	var at: Vector2 = load("res://scripts/adventure_sites.gd").open_point(root.get_node("World"), Vector2(1330, 4360))
	p.pos = at
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at("slime", at + Vector2(20, 0), 5)]
	e.max_hp = 10000000
	e.hp = e.max_hp
	e.home = e.pos
	return e


func until(done: Callable) -> void:
	var stop := Time.get_ticks_msec() + 2000
	while not done.call() and Time.get_ticks_msec() < stop:
		await process_frame
		A.tick(h, 1)


## Сила считается по правилам, а не короткой дракой: в 15 секундах боя разброс урона больше самих бонусов.
## Долгий замер ботом — отдельно. Редкое (Грань) даёт +3%; уникальное должно давать больше, но не больше +20%.
func measure() -> void:
	var hits_per_s := 1.3
	var crit := 0.2
	var gain := {
		"echo": A.ECHO_POWER / A.ECHO_EVERY,
		"spark": A.SPARK_POWER * minf(hits_per_s * crit, 1000.0 / A.SPARK_GAP) / hits_per_s,
		"patience": 0.18 * 0.6,                         # ранят примерно 40% времени боя
		"tailwind": 0.15 * 3.0 / 8.0,                   # парирование раз в 8 с; плюс бег
	}
	for key in gain:
		print("%s: около %+.0f%% урона" % [key, 100.0 * gain[key]])
		check(gain[key] > 0.03 and gain[key] <= 0.20, "%s сильнее редкого, но в меру" % key)
