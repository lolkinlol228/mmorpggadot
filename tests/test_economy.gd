extends SceneTree
## Цены, редкий товар лавки, заказы на группу, рецепты для всех классов.

var Professions

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("FAIL: " + label)


func _run() -> void:
	assert(OS.get_cmdline_user_args().has("--autotest"))
	Professions = load("res://scripts/host_professions.gd")
	var items := root.get_node("Items")
	var rules := root.get_node("Rules")
	root.get_node("Net").player_name = "Торговец"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	await create_timer(0.4).timeout
	var h = game.host
	var p: Dictionary = h.players[1]

	# цена растёт с уровнем, но купить и продать или купить и разобрать невыгодно
	var low: int = items.value(items.sale_item("sword", 0, 1))
	var high: int = items.value(items.sale_item("sword", 0, 12))
	check(low == 12 and high == 45, "Цена зависит от уровня: %d %d" % [low, high])
	for base in items.COMMON_BASES + ["shield"]:
		for level in [1, 6, 12]:
			for rarity in 4:
				var it: Dictionary = items.sale_item(base, rarity, level)
				check(items.shop_price(p, it, false) < items.shop_price(p, it, true), "Лавка не печатает деньги")
				var y: Array = Professions.salvage_yield(it)
				check(int(y[1]) * items.VALUE[y[0]] <= items.shop_price(p, it, true), "Разбор дешевле покупки: " + base)
	for key in Professions.RECIPES:
		if items.BASES[key].slot in items.SLOTS:
			var made: Dictionary = items.sale_item(key, 1, Professions.craft_level(p, key, Professions.RECIPES[key][1]))
			check(int(Professions.salvage_yield(made)[1]) < int(Professions.RECIPES[key][2]), "Разбор меньше ковки: " + key)

	# каждый класс может сделать себе оружие, голову, тело и сапоги
	for cls in rules.CLASSES:
		var slots := {}
		for key in Professions.RECIPES:
			if rules.fits({"cls": cls, "gifts": []}, {"base": key}):
				slots[items.BASES[key].slot] = true
		for slot in ["weapon", "head", "body", "feet"]:
			check(slots.has(slot), "%s мастерит %s" % [cls, slot])

	# редкий товар
	p.level = 8
	p.coins = 100000
	p.inv = []                                           # герой сохраняется между запусками: сумка могла заполниться
	for spot in root.get_node("World").zones.interact:
		if spot.kind == "shop":
			p.pos = Vector2(spot.x, spot.y)
	h._send_self(1)
	var offers: Array = game.me.offers
	check(offers.size() == 3, "Три редких товара")
	for it in offers:
		check(rules.fits(p, it) and int(it.rarity) >= 1 and int(it.lvl) == 8, "Товар под класс и уровень")
	p.erase("offers_key")
	h._send_self(1)
	check(str(game.me.offers) == str(offers) or game.me.offers[0].uid == offers[0].uid, "Повторный вход не меняет товар")
	var want: Dictionary = offers[2]
	var cost: int = items.shop_price(p, want, true)
	var bag: int = p.inv.size()
	game.eco("buy", want.uid)
	var got: Dictionary = p.inv.back()
	check(p.inv.size() == bag + 1 and p.coins == 100000 - cost and game.me.offers.size() == 2, "Покупка списала цену и сняла товар")
	check(got.uid != want.uid and got.dmg == want.dmg and got.armor == want.armor and got.affixes == want.affixes, "Вещь та же, что на витрине")
	check(items.normalize(got).affixes == want.affixes, "Бонусы переживают сохранение")
	game.eco("buy", want.uid)
	check(p.inv.size() == bag + 1, "Второй раз купить нельзя")
	p.coins = 0
	game.eco("buy", game.me.offers[0].uid)
	check(p.inv.size() == bag + 1 and p.coins == 0, "Без денег не продают")
	p.coins = 1000
	game.eco("buy", "sword")
	check(int(p.inv.back().lvl) == 7, "Обычный товар на уровень ниже героя")

	# заказ засчитан союзнику рядом и не засчитан далёкому
	var near := p.duplicate(true)
	near.pos = p.pos + Vector2(60, 0)
	var far := p.duplicate(true)
	far.pos = p.pos + Vector2(5000, 0)
	h.players[77] = near
	h.players[78] = far
	for id in [1, 77, 78]:
		h.players[id].bounties = {}
	h.eco.on_kill(1, "bear", p.pos)
	check(p.bounties.get("bear3") == 1 and near.bounties.get("bear3") == 1 and not far.bounties.has("bear3"), "Заказ делится с теми, кто рядом")
	h.players.erase(77)
	h.players.erase(78)
	if failures == 0:
		print("OK economy: prices, offers, recipes, shared bounties")
	quit(failures)
