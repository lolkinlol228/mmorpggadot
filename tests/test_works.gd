extends SceneTree
## Материалы дальних земель: вещи 20–26 уровня, бронзовые инструменты, туша грифона.
## Хост тратит ровно то, что подтвердил герой, а дешёвое сырьё в новое не превращается.
var n := 0
var bad := 0
var h
var p: Dictionary
var game
var world: Node
var items: Node
var pro
var Prof
var T
var Tools
const NEW := ["guild_bronze", "bog_oak", "sailcloth", "griffin_hide"]


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	world = root.get_node("World")
	items = root.get_node("Items")
	Prof = load("res://scripts/host_professions.gd")
	T = load("res://scripts/craft_tiers.gd")
	Tools = load("res://scripts/gather_tools.gd")
	root.get_node("Net").player_name = "Литейщик"
	root.get_node("Save").WORLD_PATH = "user://autotest/works_world.json"
	for row in [["t_bronze", "bronze_waste", "ore", "guild_bronze"], ["t_beam", "sunk_beam", "wood", "bog_oak"], ["t_sail", "torn_sail", "cloth", "sailcloth"]]:
		world.nodes[row[0]] = {"id": row[0], "sprite": row[1], "res": row[2], "yield_base": row[3], "tier": 4, "x": 1050.0, "y": 1100.0}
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
	p.temp_gifts = {}
	p.hp = 5000
	p.max_hp = 5000
	pro = h.professions
	reset()
	tables()
	forging()
	confirm()
	tools()
	nodes()
	griffin()
	cheap()
	await card()
	print("OK works: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(1 if bad else 0)


func reset(mats := {}) -> void:
	p.gifts = []
	p.materials = mats.duplicate()
	p.inv = []
	p.professions = {}
	p.erase("work")


func finish() -> void:
	if p.has("work"):
		p.work.done = 0
		pro.update()


func tables() -> void:
	var Guide = load("res://scripts/item_guide.gd")
	for key in NEW:
		check(items.BASES.has(key) and items.BASES[key].slot == "material" and items.BASES[key].stack == 99, "вещь есть: " + key)
		check(Prof.NAMES.get(key, "") == items.BASES[key].name, "имя одно и то же: " + key)
		check(int(items.VALUE.get(key, 0)) == 90 and Guide.FROM.has(key), "цена и откуда: " + key)
		check("20 уровня" in Guide.uses(key), "на что идёт: " + key)
		check(items.icon({"base": key, "rarity": 0}) != null, "иконка: " + key)
	check("бронзовые" in Guide.uses("guild_bronze") and "бронзовая удочка" in Guide.uses("sailcloth"), "инструменты в справке")
	for base in T.BETTER:
		var last := 99
		for key in T.BETTER[base]:
			check(T.level_of(key, base) < last and items.BASES.has(key), "от лучшего к простому: " + key)
			last = T.level_of(key, base)
	for row in [["ingot", "rich_ore", "cobalt_ore", "star_iron", "guild_bronze"], ["wood", "rich_wood", "ironwood", "ancient_wood", "bog_oak"],
			["cloth", "rich_cloth", "", "moon_silk", "sailcloth"], ["linen", "silk", "", "moon_weave", "sailcloth"], ["hide", "rich_hide", "thick_hide", "prime_hide", "griffin_hide"]]:
		for i in 5:
			if row[i] != "":
				check(T.level_of(row[i], row[0]) == [3, 6, 9, 12, 20][i], "уровень материала: " + row[i])
	check(T.best({"star_iron": 2, "guild_bronze": 1, "cobalt_ore": 9}, "ingot", 2) == "star_iron", "бронзы мало — берётся звёздное железо")
	check(T.best({"star_iron": 2, "guild_bronze": 2}, "ingot", 2) == "guild_bronze", "бронза лучше всех")
	check(T.best({"rich_cloth": 3}, "cloth", 3) == "rich_cloth" and T.best({}, "hide", 2) == "" and T.best({"fish": 9}, "fish", 2) == "", "нечего взять")


func forging() -> void:
	p.gifts = ["steady_craft"]
	for skill in 7:
		p.professions = {"smith": skill * 50.0}
		check(Prof.craft_level(p, "sword", "guild_bronze") == 20 + skill and Prof.craft_level(p, "sword", "star_iron") == 12 + skill, "мастерство %d" % skill)
	for row in [["sword", "guild_bronze", 2], ["bow", "bog_oak", 3], ["robe", "sailcloth", 3], ["boots", "griffin_hide", 2]]:
		reset({row[1]: row[2]})
		p.gifts = ["steady_craft"]
		pro.craft(1, row[0] + ":fine")
		check(p.has("work") and p.materials[row[1]] == row[2], "до конца работы ничего не списано: " + row[0])
		finish()
		check(p.materials[row[1]] == 0 and p.inv.size() == 1 and int(p.inv[0].lvl) == 20 and int(p.inv[0].rarity) >= 1, "скована вещь 20 уровня: " + row[0])
	# слабый герой раскрывает её не полностью, как и любую найденную
	var worn: float = load("res://scripts/item_guard.gd").worn({"lvl": 26}, 5)
	check(worn < 1.0 and is_equal_approx(load("res://scripts/item_guard.gd").worn({"lvl": 26}, 21), 1.0), "вещь не по силам слабеет")


func confirm() -> void:
	reset({"star_iron": 2})
	p.gifts = ["steady_craft"]
	p.materials.guild_bronze = 2                              # пока герой думал, собралась бронза
	pro.craft(1, "sword:fine:star_iron")
	finish()
	check(p.materials.star_iron == 0 and p.materials.guild_bronze == 2 and int(p.inv[0].lvl) == 12, "потрачено то, что подтверждено")
	pro.craft(1, "sword:fine:star_iron")
	check(not p.has("work") and p.materials.guild_bronze == 2, "подтверждённое кончилось — другое не берётся")
	for wrong in ["sword:fine:gem", "sword:fine:bog_oak", "sword:fine:ingot", "sword:fine:", "sword:fine:guild_bronze:x", "sword:best", "sword:", ":fine:guild_bronze",
			"map_mine:fine:guild_bronze", "sword:guild_bronze", "sword:fine:fine", "meal:fine:guild_bronze", "meal:fine", "sword:FINE"]:
		p.materials = {"gem": 9, "bog_oak": 9, "ingot": 9, "guild_bronze": 9, "fish": 9}
		pro.craft(1, wrong)
		check(not p.has("work"), "неверная заявка: " + wrong)
		p.erase("work")
	p.materials = {"ingot": 2}
	check("Серебряная руда" in pro.craft(1, "sword:fine"), "не хватает — названа простая замена")
	pro.craft(1, "sword")
	check(p.work.material == "ingot", "обычная ковка прежняя")
	p.erase("work")


func tools() -> void:
	var save: Node = root.get_node("Save")
	for tool in Tools.TOOLS:
		var second := "sailcloth" if tool == "rod" else "star_iron"
		var price := {"guild_bronze": 4, second: 2, "ancient_wood": 2}
		reset(price)
		p.tools[tool] = 4
		p.professions = {load("res://scripts/gather_skill.gd").OF[tool]: 9000.0}
		p.coins = 319
		pro.craft(1, "tool:" + tool)
		check(not p.has("work"), "монет не хватает: " + tool)
		p.coins = 320
		check(Tools.forge_cost(p, tool).mats == price, "цена: " + tool)
		check(Tools.BRONZE[tool] in pro.craft(1, "tool:" + tool), "названо то, что куётся: " + tool)
		finish()
		check(p.tools[tool] == 5 and p.coins == 0 and p.materials.values().all(func(v): return v == 0), "оплата точная: " + tool)
		check(Tools.title(p, tool) == Tools.BRONZE[tool] and Tools.forge_cost(p, tool).is_empty(), "лучший тир: " + tool)
	var kept: Dictionary = save.sanitize_char(JSON.parse_string(JSON.stringify({"name": "Герой", "tools": p.tools, "materials": {"guild_bronze": 7, "bog_oak": 6, "sailcloth": 5, "griffin_hide": 4}})))
	check(Tools.TOOLS.keys().all(func(t): return kept.tools[t] == 5) and kept.materials.guild_bronze == 7 and kept.materials.griffin_hide == 4, "сохранились")
	check(Tools.sanitize({"axe": 99}).axe == 5, "тир в сохранении ограничен")
	check(Tools.double_chance(2) == 0.0 and Tools.double_chance(3) == 0.2 and Tools.double_chance(4) == 0.2 and Tools.double_chance(5) == 0.35, "шанс двойной добычи")
	check(Tools.name_of("pick", 6) == Tools.BRONZE.pick and Tools.name_of("pick", 2) == "Кирка рудокопа", "имя по тиру")


func nodes() -> void:
	p.firsts = ["gather:ore4", "gather:wood4", "gather:cloth4"]          # всё прежнее уже найдено
	for row in [["t_bronze", "ore", "guild_bronze"], ["t_beam", "wood", "bog_oak"], ["t_sail", "cloth", "sailcloth"]]:
		var tool: String = Tools.FOR_KIND[row[1]]
		reset()
		pro.ready_at = {}
		p.pos = Vector2(1050, 1100)
		p.tools[tool] = 3
		p.tools["wear_" + tool] = 0.0
		var said: String = pro.start_gather(1, row[1], "n:" + row[0], 4, p.pos)
		check(not p.has("work") and Tools.COBALT[tool] in said, "серебряным не взять: " + row[2])
		p.tools[tool] = 4
		check(Prof.NAMES[row[2]] in pro.start_gather(1, row[1], "n:" + row[0], 4, p.pos), "названо верно: " + row[2])
		finish()
		check(int(p.materials.get(row[2], 0)) >= 1 and "gather:" + row[2] in p.firsts, "добыто впервые: " + row[2])
		check(not h.veins.is_vein(row[0]) and world.nodes[row[0]].x == 1050.0 and pro.ready_at.has("n:" + row[0]), "место прежнее, источник пуст: " + row[2])
	p.tools.pick = 5
	reset()
	p.tools.pick = 3
	check(Tools.BRONZE.pick in pro.start_gather(1, "ore", "far", 5, p.pos) and Tools.BRONZE.pick in pro.start_gather(1, "ore", "far", 7, p.pos), "отказ для тира выше четвёртого не падает")


func griffin() -> void:
	reset()
	pro.carcasses = {}
	var at := Vector2(1050, 1100)
	p.pos = at
	pro.add_carcass(901, {"kind": "griffin", "pos": at, "level": 22, "elite": true})
	var id := "hide_griffin_901"
	check(int(pro.carcasses[id].tier) == 4, "туша грифона")
	p.tools.knife = 3
	p.tools.wear_knife = 0.0
	check(Tools.COBALT.knife in pro.field(1) and not p.has("work"), "серебряный нож не берёт")
	p.tools.knife = 4
	p.firsts = ["gather:hide4"]
	check("Шкура грифона" in pro.field(1), "разделка началась")
	finish()
	check(int(p.materials.get("griffin_hide", 0)) >= 1 and not p.materials.has("prime_hide") and "gather:griffin_hide" in p.firsts, "шкура грифона, своя находка")
	check(not pro.carcasses.has(id), "туша убрана")
	pro.add_carcass(902, {"kind": "bear", "pos": at, "level": 12, "leader": "Шатун"})
	pro.field(1)
	finish()
	check(int(p.materials.get("prime_hide", 0)) >= 1, "Шатун даёт прежнее")
	# над пустотой туша не остаётся
	var Sky = load("res://scripts/sky.gd")
	var camp: Array = Sky.CAMPS.filter(func(c): return c[0] == "griffin")[0]
	var home: Vector2 = Sky.O + Vector2(camp[1], camp[2])
	var gap := Vector2.INF
	for i in 400:
		var to := home + Vector2.from_angle(i * 0.7) * (i * 2.0)
		if Sky.inside(to) and not Sky.solid(to):
			gap = to
			break
	check(gap != Vector2.INF and Sky.solid(home), "рядом с гнездом есть пустота")
	pro.add_carcass(903, {"kind": "griffin", "pos": gap, "home": home})
	check(Sky.solid(pro.carcasses.hide_griffin_903.pos), "туша легла на остров")
	pro.remove_carcass("hide_griffin_903")
	# гибель настоящего врага: туша у грифона есть, у каменной птицы и Буревестника нет
	for kind in ["griffin", "stone_bird", "boss_stormbird"]:
		h.host_enemies.spawn_at(kind, home)
		var eid: int = h.enemies.keys().max()
		check(h.enemies[eid].kind == kind, "враг появился: " + kind)
		h.enemies[eid].hp = 0
		h.host_enemies._kill(eid, 1)
		check(pro.carcasses.has("hide_%s_%d" % [kind, eid]) == (kind == "griffin"), "туша: " + kind)


func cheap() -> void:
	reset()
	p.gifts = ["transmuter"]
	for key in Prof.NAMES:
		p.materials = {key: 5}
		pro.transmute(1, key)
		check(NEW.all(func(k): return k == key or not p.materials.has(k)), "преобразование не даёт нового: " + key)
	for base in items.BASES:
		if items.BASES[base].slot in items.SLOTS:
			for rarity in 6:
				check(Prof.salvage_yield({"base": base, "rarity": rarity, "lvl": 26})[0] not in NEW, "разбор не даёт нового: " + base)
	# разбор вещи дешевле того, что на неё ушло
	for key in Prof.RECIPES:
		var base: String = Prof.RECIPES[key][1]
		if T.BETTER.has(base) and items.BASES[key].slot in items.SLOTS:
			var back: Array = Prof.salvage_yield({"base": key, "rarity": 5, "lvl": 26})
			check(int(back[1]) * 2 * int(items.VALUE[back[0]]) < int(Prof.RECIPES[key][2]) * 90, "разбор не окупает ковку: " + key)


func button(node: Node, text: String) -> Button:
	for b in node.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and b.text == text:
			return b
	return null


## Карточка: вопрос держится за свой материал, даже если появился лучше.
func card() -> void:
	reset({"star_iron": 2})
	var spot: Dictionary = pro.spot_of("workshop")
	p.pos = Vector2(spot.x, spot.y)
	game.my_pos = p.pos
	game.me = p.duplicate(true)
	var panel = game.ui.adventure_panel
	panel.show_page(true)
	button(panel.rows, "Сделать лучше").pressed.emit()
	p.materials.guild_bronze = 2
	game.me = p.duplicate(true)
	panel.refresh()
	while Time.get_ticks_msec() - panel.shop.asked_at < 320:          # по настоящим часам, как и защита
		await process_frame
	var yes := button(panel.rows, "Да, сделать")
	check(yes != null and "Звёздное железо" in yes.tooltip_text, "вопрос прежний")
	yes.pressed.emit()
	await process_frame
	check(p.has("work") and p.work.material == "star_iron", "в работу ушло подтверждённое")
	p.erase("work")
	panel.refresh()
	button(panel.rows, "Сделать лучше").pressed.emit()
	yes = button(panel.rows, "Да, сделать")
	check(yes != null and "Гильдейская бронза" in yes.tooltip_text, "новый вопрос — уже про бронзу")
	panel.shop._open("tools")
	await process_frame
	panel.close()
