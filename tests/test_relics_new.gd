extends SceneTree
## Семь новых реликвий и пробуждение: ячейки, сила, откаты, испытание, отказы и сохранение.
var items
var h
var p: Dictionary
var n := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, text: String) -> void:
	n += 1
	if not ok:
		printerr("FAIL ", text)
		quit(1)
		assert(false, text)


func foe(kind: String, at: Vector2) -> Dictionary:
	var id: int = h.host_enemies.spawn_at(kind, at)
	var e: Dictionary = h.enemies[id]
	e.hp = 100000
	e.max_hp = 100000
	e.elite = false
	e.erase("leader")
	return e


func wear(base: String) -> Dictionary:
	var it: Dictionary = items.make(base, 4, "", false)
	load("res://scripts/item_guard.gd").fit(it, int(p.level))
	p.equip = {items.slot_of(it): it}
	p.max_hp = 1000
	p.hp = 1000
	p.shield = 0
	for key in p.keys():
		if str(key).begins_with("_trial_") or key in ["_web_at", "_hive_at", "_ice_at", "_toll_at", "_tusk_at", "_hush_at", "_dull_at", "_soul_at", "_awake_n"]:
			p.erase(key)
	return it


func clear() -> void:
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


func _run() -> void:
	assert(OS.get_cmdline_user_args().has("--autotest"))
	items = root.get_node("Items")
	var rules = root.get_node("Rules")
	var save = root.get_node("Save")
	var Worn = load("res://scripts/relic_worn.gd")
	var Awake = load("res://scripts/relic_awake.gd")
	var Skills = load("res://scripts/relic_skills.gd")
	var Relics = load("res://scripts/relics.gd")
	var Finds = load("res://scripts/finds.gd")
	var Gifts = load("res://scripts/gifts.gd")
	root.get_node("Net").player_name = "Новые реликвии"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	p = h.players[1]
	p.gifts = []
	p.temp_gifts = {}
	p.level = 13
	p.max_hp = 1000
	p.hp = 1000
	p.inv = []
	p.recipes = []
	clear()
	h.set_process(false)
	h.set_physics_process(false)

	# каталог: у каждой находки есть дело, у каждой реликвии — рецепт, эффект, пробуждение, рисунок
	var used := {}
	for component in Relics.COMPONENTS.values():
		for part in component.items:
			used[part] = true
	for key in Relics.RELICS:
		var b: Dictionary = items.BASES[key]
		check(b.get("relic", false) and Skills.TEXT.has(key) and Awake.TEXT.has(key) and items.BASES.has("recipe_" + key), key)
		check(items.BASES["recipe_" + key].teaches == key and items.VALUE.has(key) and items.VALUE.has("recipe_" + key), key + " цена")
		for g in b.grants:
			check(Gifts.exists(g), g)
		for part in Relics.RELICS[key].items:
			used[part] = true
		check(ResourceLoader.exists("res://assets/custom/redesign/items/%s.png" % key) and ResourceLoader.exists("res://assets/custom/redesign/items/recipe_%s.png" % key), key + " рисунок")
	check(Relics.RELICS.size() == 19, "девятнадцать")
	for kind in Finds.OF:
		check(used.has(Finds.OF[kind]) or Finds.OF[kind] == Awake.SEAL or Finds.wearable(Finds.OF[kind]), "находке нужно дело: " + Finds.OF[kind])
	var texts := {}
	for t in Skills.TEXT.values() + Awake.TEXT.values():
		check(not texts.has(t), "эффекты не повторяются")
		texts[t] = true

	# ковка каждой и честный размер
	for key in ["tusk_axe", "silent_dagger", "weaver_cloak", "hive_amulet", "winter_plate", "deep_shield", "backwater_charm", "bog_boots"]:
		p.recipes = [key]
		p.inv = []
		p.materials = Relics.RELICS[key].mats.duplicate()
		for part in Relics.RELICS[key].items:
			var stack: Dictionary = items.make(part, 0, "", false)
			stack.count = Relics.RELICS[key].items[part]
			p.inv.append(stack)
		check(Relics.craft(h, 1, key) == "" and p.inv.size() == 1 and p.inv[0].base == key, "выковать " + key)
		var made: Dictionary = p.inv[0]
		check(int(made.serial) > 0 and load("res://scripts/item_guard.gd").locked(made), "номер и замок")
		var slot: String = items.slot_of(made)
		p.equip = {}
		h.equip(made.uid)
		check(p.equip.get(slot, {}).get("uid", "") == made.uid, "надеть " + key)
		for g in items.BASES[key].grants:
			check(g in Gifts.ids(p), "дар работает: " + g)
		var tip: String = items.tooltip(made)
		check(Skills.TEXT[key] in tip and "Испытание · " in tip and "Пробуждение · " in tip, "подсказка " + key)
		check(root.get_node("Rules").armor(p) >= 0 and (int(made.dmg) > 0 or int(made.armor) > 0), "числа")
		check(load("res://scripts/host_professions.gd").NAMES.has(h.professions.salvage_yield(made)[0]), "усиление")
		var kept: Dictionary = save.sanitize_char({"equip": {slot: made}, "level": 13}) if save.has_method("sanitize_char") else {}
		if not kept.is_empty():
			check(kept.equip.has(slot), "сохранение " + slot)
		h.unequip(slot)
		check(p.equip.is_empty() and p.inv.size() == 1, "снять " + key)
	var myth: Dictionary = items.apply_level(items.make("armor", 5, "", false), 13)
	var plate := wear("winter_plate")
	check(plate.armor >= myth.armor * 0.9 and plate.armor <= myth.armor * 1.5, "латы не сильнее полутора мифических: %d и %d" % [plate.armor, myth.armor])

	# двуручное оружие и щит, в том числе реликвии
	p.equip = {"weapon": items.make("moon_bow", 4, "", false)}
	p.inv = [items.make("deep_shield", 4, "", false)]
	h.equip(p.inv[0].uid)
	check(not p.equip.has("offhand") and p.inv.size() == 1, "щит не надеть к луку-реликвии")
	p.equip = {"offhand": items.make("deep_shield", 4, "", false)}
	p.inv = [items.make("tusk_axe", 4, "", false)]
	h.equip(p.inv[0].uid)
	check(not p.equip.has("weapon"), "топор не взять со щитом")
	p.inv = []
	var now := Time.get_ticks_msec()

	# топор: только первое попадание после рывка
	var axe := wear("tusk_axe")
	var e := foe("slime", p.pos + Vector2(20, 0))
	Skills.contact(h, 1, e.id, 100, false, now)
	check(e.hp == 100000, "без рывка прибавки нет")
	Worn.dash(h, 1, p.pos, now)
	Skills.contact(h, 1, e.id, 100, false, now + 10)
	check(e.hp == 100000 - 60, "после рывка +60%")
	Skills.contact(h, 1, e.id, 100, false, now + 20)
	Worn.dash(h, 1, p.pos, now + 30)
	Skills.contact(h, 1, e.id, 100, false, now + 40)
	check(e.hp == 100000 - 60, "раз в 4 с")
	axe.awake = true
	var side := foe("slime", p.pos + Vector2(40, 0))
	Worn.dash(h, 1, p.pos, now + 5000)
	Skills.contact(h, 1, e.id, 100, false, now + 5001)
	check(side.hp == 100000 - 50, "пробуждённый топор задевает соседей")

	# кинжал: срывает замах, но не боссу
	clear()
	var dagger := wear("silent_dagger")
	e = foe("slime", p.pos + Vector2(20, 0))
	Skills.contact(h, 1, e.id, 100, false, now)
	check(e.hp == 100000, "без замаха прибавки нет")
	e.windup = {"mode": "claw"}
	Skills.contact(h, 1, e.id, 100, false, now)
	check(e.hp == 100000 - 50 and not e.has("windup"), "замах сорван")
	var boss := foe("golem", p.pos + Vector2(30, 0))
	boss.windup = {"mode": "claw"}
	var boss_hp: int = boss.hp
	Skills.contact(h, 1, boss.id, 100, false, now + 6000)
	check(boss.has("windup") and boss.hp < boss_hp, "боссу замах не сорвать")
	boss.erase("windup")
	dagger.awake = true
	var id: String = rules.class_skills(p)[0]
	p.cds[id] = now + 20000
	e.windup = {"mode": "claw"}
	Skills.contact(h, 1, e.id, 100, false, now + 12000)
	check(int(p.cds[id]) == now + 18500, "перезарядка короче на 1,5 с")
	p.cds = {}

	# Оберег срабатывает только при полезном рывке рядом с врагом.
	clear()
	var charm := wear("backwater_charm")
	now = Time.get_ticks_msec()
	Worn.dash(h, 1, p.pos, now)
	check(p.shield == 0 and not p.has("_backwater_at"), "вне боя нет щита и отката")
	e = foe("crab", p.pos + Vector2(60, 0))
	e.elite = true
	h.players[9001] = {"pos": p.pos + Vector2(90, 0), "hp": 500, "max_hp": 500, "shield": 0}
	Worn.dash(h, 1, p.pos, now)
	check(p.shield == 60 and h.players[9001].shield == 0 and Awake.trial(charm)[0] == 1, "щит и испытание")
	Worn.dash(h, 1, p.pos, now + 7999)
	check(p.shield == 60, "откат оберега")
	charm.awake = true
	Worn.dash(h, 1, p.pos, now + 8000)
	check(p.shield == 100 and h.players[9001].shield == 30, "лимит и щит напарника по его здоровью")
	h.players[9001].pos += Vector2(20, 0)
	p.shield = 150
	Worn.dash(h, 1, p.pos, now + 16000)
	check(p.shield == 150 and h.players[9001].shield == 30 and p._backwater_at == now + 16000, "дальний напарник и сильный щит")
	h.players.erase(9001)

	# плащ
	clear()
	var cloak := wear("weaver_cloak")
	e = foe("slime", p.pos + Vector2(20, 0))
	var far := foe("slime", p.pos + Vector2(90, 0))
	now = Time.get_ticks_msec()
	Worn.dash(h, 1, p.pos, now)
	check(int(e.slow_until) > now and not e.has("stun_until") and not far.has("slow_until"), "паутина замедляет только внутри")
	e.slow_until = 0
	Worn.dash(h, 1, p.pos, now + 100)
	check(int(e.slow_until) == 0, "паутина раз в 4 с")
	far.pos = p.pos
	await create_timer(0.7).timeout
	check(int(far.get("slow_until", 0)) > now, "вошедшего тоже держит")
	cloak.awake = true
	p.erase("_web_at")
	e.erase("stun_until")
	boss = foe("golem", p.pos + Vector2(30, 0))
	Worn.dash(h, 1, p.pos, Time.get_ticks_msec())
	check(e.has("stun_until") and not boss.has("stun_until") and int(boss.slow_until) - Time.get_ticks_msec() <= 260, "босса не сковать")

	# амулет
	clear()
	var amulet := wear("hive_amulet")
	var ring := []
	for i in 4:
		ring.append(foe("slime", p.pos + Vector2(20 + i * 8, 0)))
	p.hp = 500
	Worn.hurt(h, 1, ring[0].id, 10, now)
	check(ring.filter(func(x): return x.hp < 100000).size() == 3 and p.hp == 500, "три жала")
	check(ring[0].gift_dots.size() == 1 and ring[0].gift_dots[0].key == "poison", "яд")
	var hp0: int = ring[0].hp
	Worn.hurt(h, 1, ring[0].id, 10, now + 100)
	check(ring[0].hp == hp0, "раз в 6 с")
	amulet.awake = true
	Worn.hurt(h, 1, ring[0].id, 10, now + 7000)
	check(p.hp == 560, "жала лечат по 2%%: %d" % p.hp)
	p.hp = 0
	Worn.hurt(h, 1, ring[0].id, 10, now + 20000)
	check(p.hp == 0, "мёртвого рой не поднимает")
	p.hp = 1000

	# латы
	clear()
	plate = wear("winter_plate")
	p.shield = 0
	e = foe("slime", p.pos + Vector2(20, 0))
	Worn.hurt(h, 1, e.id, 100, now)
	check(int(p.shield) == 0, "слабый удар льда не зовёт")
	Worn.hurt(h, 1, e.id, 120, now)
	check(int(p.shield) == 100 and int(e.slow_until) > now, "щит и замедление")
	Worn.hurt(h, 1, e.id, 120, now + 11000)
	check(int(p.shield) == 100, "раз в 12 с")
	plate.awake = true
	Worn.hurt(h, 1, e.id, 120, now + 13000)
	check(e.hp < 100000, "стужа ранит")
	p.shield = 0

	# щит: настоящий путь через парирование
	clear()
	var shield := wear("deep_shield")
	e = foe("slime", p.pos + Vector2(20, 0))
	p.invuln_until = 0
	p.parry_until = Time.get_ticks_msec() + 1000
	h._hurt_player(1, 50, e.id)
	check(e.hp < 100000 and p.hp == 1000 and int(p.shield) == 0, "звон после парирования")
	shield.awake = true
	p.erase("_toll_at")
	Worn.parry(h, 1, Time.get_ticks_msec())
	check(int(p.shield) == 60, "щит союзникам")
	p.shield = 0

	# пробуждённые прежние реликвии
	clear()
	var sword := wear("acid_blade")
	sword.awake = true
	e = foe("slime", p.pos + Vector2(20, 0))
	var by := foe("slime", p.pos + Vector2(60, 0))
	now = Time.get_ticks_msec()
	e.gift_dots = [{"pid": 1, "key": "poison", "dps": 1.0, "expiry": now + 9000}]
	e.hp = 0
	h._kill(e.id, 1)
	check(by.get("gift_dots", []).any(func(d): return d.key == "poison"), "смерть отравленного травит рядом")
	var fang := wear("shadow_fang")
	fang.awake = true
	p.gift_dash.used.append(now + 99999)
	Worn.kill(h, 1, {"pos": p.pos, "wounds": [1]}, now)
	check(p.gift_dash.used.is_empty(), "рывок вернулся")
	for pair in [["moon_bow", 5], ["mountain_hammer", 4]]:
		clear()
		var w := wear(pair[0])
		w.awake = true
		e = foe("slime", p.pos + Vector2(20, 0))
		for i in pair[1] - 1:
			Skills.contact(h, 1, e.id, 100, false, now)
		check(e.hp == 100000, "ещё рано " + pair[0])
		Skills.contact(h, 1, e.id, 100, false, now)
		check(e.hp < 100000, "сработало " + pair[0])
	wear("bell_hammer").awake = true
	Skills.contact(h, 1, e.id, 100, false, now)
	check(float(e.weaken[0]) == 0.2, "оглох")
	wear("soul_lantern").awake = true
	p.hp = 500
	Skills.contact(h, 1, e.id, 100, true, now)
	check(p.hp == 540, "душа лечит")
	wear("dawn_scepter").awake = true
	p.hp = 500
	var before: int = e.hp
	h.skills._heal(1, 100, true, 1)
	check(e.hp < before, "лечение обжигает")

	# испытание: слабые враги не считаются, залп считается раз, босс обязателен, печать тратится один раз
	clear()
	sword = wear("acid_blade")
	var dmg0: int = sword.dmg
	e = foe("slime", p.pos + Vector2(20, 0))
	Skills.contact(h, 1, e.id, 1, false, now)
	check(Awake.trial(sword) == [0, 0], "обычный враг не в счёт")
	e.elite = true
	for i in 3:
		Skills.contact(h, 1, e.id, 1, false, now)
	check(Awake.trial(sword) == [1, 0], "залп считается один раз")
	for i in 60:
		Skills.contact(h, 1, e.id, 1, false, now + 1000 * (i + 1))
	check(Awake.trial(sword) == [Awake.HITS, 0] and not Awake.passed(sword), "без босса не пройдено")
	p.inv = [items.make(Awake.SEAL, 0, "", false)]
	check(Relics.craft(h, 1, "awake:" + sword.uid).begins_with("Сначала испытание") and Relics.count(p.inv, Awake.SEAL) == 1, "печать цела")
	boss = foe("golem", p.pos + Vector2(30, 0))
	boss.contrib = {}
	Awake.boss_down(h, 1)
	check(Awake.passed(sword), "испытание пройдено")
	var again: Dictionary = items.normalize(JSON.parse_string(JSON.stringify(sword)))
	check(Awake.passed(again), "счёт переживает сохранение")
	p.trade = 5
	check(Relics.craft(h, 1, "awake:" + sword.uid) != "" and not sword.get("awake", false), "не во время обмена")
	p.trade = 0
	check(Relics.craft(h, 1, "awake:чужая") != "" and Relics.craft(h, 1, "awake:" + sword.uid) == "", "пробуждение")
	check(sword.awake and Relics.count(p.inv, Awake.SEAL) == 0 and absi(sword.dmg - roundi(dmg0 * 1.1)) <= 1, "+10%% урона")
	p.inv = [items.make(Awake.SEAL, 0, "", false)]
	check(Relics.craft(h, 1, "awake:" + sword.uid) != "" and Relics.count(p.inv, Awake.SEAL) == 1, "второй раз печать не уйдёт")
	again = items.normalize(JSON.parse_string(JSON.stringify(sword)))
	load("res://scripts/item_guard.gd").fit(again, 13)
	check(again.awake and again.dmg == sword.dmg and items.display_name(again).begins_with("✦"), "пробуждение сохраняется")
	var fake: Dictionary = items.normalize({"base": "sword", "awake": true, "trial": [99, 1]})
	check(not fake.has("awake") and not fake.has("trial"), "обычный меч не пробудить")

	# настоящий бой с боссом засчитывается участнику
	clear()
	sword = wear("acid_blade")
	p.hp = 1000
	boss = foe("golem", p.pos + Vector2(30, 0))
	boss.hp = 1
	h.skills.hit_enemy(1, boss.id, 5.0, 0.0, {"skill": true, "cast_weapon": "acid_blade"})
	check(Awake.trial(sword)[1] == 1, "победа над Големом засчитана")

	# ни одного убийства с удара: волк своего уровня держит не меньше трёх обычных ударов
	p.gifts = []
	for key in Relics.RELICS:
		if items.BASES[key].slot != "weapon":
			continue
		var w := wear(key)
		w.awake = true
		load("res://scripts/item_guard.gd").fit(w, 13)
		var wolf: Dictionary = h.enemies[h.host_enemies.spawn_at("wolf", p.pos + Vector2(20, 0), 13)] if h.host_enemies.get_method_argument_count("spawn_at") > 2 else {}
		if not wolf.is_empty():
			var blow: float = rules.base_damage(p) * float(items.attack_profile(items.style_of(w), w)[1])
			check(wolf.max_hp / blow >= 2.5, "%s убивает волка слишком быстро: %.1f" % [key, wolf.max_hp / blow])
	p.equip = {}
	p.inv = []
	print("OK %d checks: %d relics, awakening" % [n, Relics.RELICS.size()])
	root.get_node("Net").leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
