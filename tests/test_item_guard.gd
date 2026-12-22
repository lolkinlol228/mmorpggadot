extends SceneTree
## Всё, что можно случайно сделать с ценной вещью: продать, разобрать, отдать, испортить, потерять при сохранении.
const W := preload("res://scripts/gear_work.gd")
var n := 0
var bad := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		print("FAIL ", what)


func _run() -> void:
	assert(OS.get_cmdline_user_args().has("--autotest"))
	var G = load("res://scripts/item_guard.gd")
	var R = load("res://scripts/relics.gd")
	var items = root.get_node("Items")
	var rules = root.get_node("Rules")
	var save = root.get_node("Save")
	root.get_node("Net").player_name = "Тест замка"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	await create_timer(0.4).timeout
	var h = game.host
	var p: Dictionary = h.players[1]
	p.level = 14
	p.inv = []
	p.bank = []
	p.buyback = []
	p.coins = 5000
	# Что заперто само
	var relic: Dictionary = items.make("acid_blade", 4, "", false)
	var legend: Dictionary = items.make("armor", 4, "", false)
	var plain: Dictionary = items.make("sword", 1, "", false)
	for row in [[relic, true], [legend, true], [items.make("abyss_blade", 5, "", false), true], [items.make("boots", 0, "", true), true],
			[items.make("golem_heart", 0, "", false), true], [plain, false], [items.make("slime_gel", 0, "", false), false], [items.make("helm", 3, "", false), false]]:
		check(G.locked(row[0]) == row[1], "замок по умолчанию: " + row[0].base)
	p.inv = [relic, legend, plain]
	# Лавка
	for it in [relic, legend]:
		h.eco._shop(p, "sell", it.uid)
	check(p.inv.size() == 3 and p.coins == 5000, "запертое не продаётся")
	h.eco._shop(p, "sell", plain.uid)
	var paid: int = p.coins - 5000
	check(p.inv.size() == 2 and paid > 0 and p.buyback.size() == 1, "обычное продаётся и ждёт выкупа")
	G.buyback(h, p, plain.uid)
	check(p.coins == 5000 and p.inv.size() == 3 and p.buyback.is_empty(), "выкуп по той же цене")
	G.buyback(h, p, plain.uid)
	check(p.inv.size() == 3, "выкупить дважды нельзя")
	for i in 12:
		G.remember(p, items.make("boots", 0, "", false), 1)
	check(p.buyback.size() == G.BUYBACK, "список выкупа ограничен")
	# Разбор
	var bag: Array = p.inv.duplicate()
	for it in [relic, legend]:
		h.professions.salvage(1, it.uid)
	check(p.inv == bag, "запертое не разбирается")
	plain.lock = true
	h.professions.salvage_all(1)
	check(plain in p.inv, "закрытое вручную не уходит в общий разбор")
	G.toggle(h, p, legend.uid)
	check(not G.locked(legend), "замок открывается")
	h.professions.salvage(1, legend.uid)
	check(legend not in p.inv, "после открытия разбор работает")
	# Рынок и обмен
	check(not h.market.post(1, relic.uid, 1).ok and relic in p.inv, "запертое не уходит на рынок за медяк")
	h.trader.trades[5] = {"a": 1, "b": 1, "offer": {1: []}, "ok": {1: false}}
	p.trade = 5
	h.trader.trade_offer([relic.uid])
	check(h.trader.trades[5].offer[1].is_empty(), "запертое не попадает в обмен")
	h.trader.trades.erase(5)
	p.trade = 0
	# Замена бонуса: особое не трогается, возврат стоит как замена
	var spot: Dictionary = h.professions.spot_of("workshop")
	p.pos = Vector2(spot.x, spot.y)
	p.inv = []
	relic.affixes = ["frost", "edge", "cast"]
	p.equip = {"weapon": relic}
	p.materials = {"ingot": 50, "gem": 1}
	for grant in items.BASES.acid_blade.grants:
		h.professions.handle(1, "smith", W.request(relic, "weapon", grant, "venom"))
	check(relic.affixes == ["frost", "edge", "cast"] and p.materials.gem == 1, "дар реликвии заменить нельзя")
	h.professions.handle(1, "smith", W.request(relic, "weapon", "frost", "venom"))
	check(relic.affixes[0] == "venom" and p.materials.gem == 0, "обычный бонус меняется")
	var stored: Dictionary = items.normalize(JSON.parse_string(JSON.stringify(relic)))
	check(stored.get("was") == ["frost", "venom"], "прежний бонус помнится после сохранения")
	h.professions.handle(1, "smith", W.request(relic, "weapon", "venom", "frost"))
	check(relic.affixes[0] == "venom", "вернуть бонус бесплатно нельзя")
	p.materials.gem = 1
	var had: int = p.materials.ingot
	h.professions.handle(1, "smith", W.request(relic, "weapon", "venom", "frost"))
	check(relic.affixes[0] == "frost" and p.materials.gem == 0 and p.materials.ingot < had, "возврат бонуса стоит как замена")
	# Реликвия растёт с героем и не убивает всё с одного удара
	var last := 0
	for lvl in [1, 5, 13, 25, 50, 75, 100]:
		G.fit(relic, lvl)
		check(int(relic.dmg) > last, "реликвия растёт на %d" % lvl)
		last = relic.dmg
		var rare: Dictionary = items.sale_item("sword", 2, lvl)
		check(int(relic.dmg) > int(rare.dmg), "реликвия не хуже редкой на %d" % lvl)
		if lvl >= 13:
			var hero := {"cls": "warrior", "level": lvl, "gifts": [], "stats": {"str": int((lvl - 1) * 2.4)}, "equip": {"weapon": relic}}
			var wolf: float = 40 * 2.2 * (1.0 + 0.30 * (lvl - 1))
			check(wolf / rules.damage(hero) > 2.5, "волк не падает быстрее трёх ударов на %d" % lvl)
	check(items.normalize(JSON.parse_string(JSON.stringify({"base": "sword", "dmg": 1400, "lvl": 100}))).dmg == 1400, "сохранение не режет урон поздних вещей")
	# Подарок от сильного друга
	var gift: Dictionary = items.sale_item("sword", 5, 50)
	var young := {"cls": "warrior", "level": 5, "gifts": [], "stats": {}, "equip": {"weapon": gift}}
	var own := young.duplicate(true)
	own.equip.weapon = items.sale_item("sword", 5, 10)
	check(absf(rules.damage(young) - rules.damage(own)) < 3.0, "вещь не по уровню раскрывается частично")
	# Реликвия при полной сумке
	p.level = 14
	p.inv = [items.make("acid_essence", 0, "", false)]
	p.inv[0].count = 2
	while items.bag_used(p.inv) < items.bag_capacity(p):
		p.inv.append(items.make("boots", 0, "", false))
	p.materials = {"star_iron": 5}
	p.recipes = ["acid_blade"]
	R.craft(h, 1, "acid_blade")
	check(p.materials.star_iron == 5 and h.loots.is_empty(), "нет места: ничего не потрачено и не выпало на землю")
	# Находка при полной сумке остаётся на земле, лишнее выбрасывает сам игрок
	h.drop(items.make("dawn_crown", 5, "", false), p.pos)
	var crown: int = h.loots.keys()[0]
	h.pickup(crown)
	check(p.bank.is_empty() and h.loots.has(crown), "при полной сумке находка лежит на земле")
	var junk: Dictionary = p.inv[-1]
	h.eco.handle("toss", junk.uid)
	check(junk not in p.inv and h.loots.size() == 2, "лишнее выброшено на землю")
	h.pickup(crown)
	check(p.inv.any(func(it): return it.base == "dawn_crown") and h.loots.size() == 1, "на свободное место находка поднимается")
	h.eco.handle("toss", p.inv[-1].uid)
	check(h.loots.size() == 1, "запертое не выбрасывается")
	p.inv.remove_at(1)                                   # в начале лежит эссенция: она в мешке и места не занимает
	h.pickup(h.loots.keys()[0])
	check(junk in p.inv and not junk.has("tossed") and h.loots.is_empty(), "выброшенное можно поднять снова")
	# Предел уровня
	# Продажа простого одной кнопкой и порядок в сумке
	var keep := [items.make("acid_blade", 4, "", false), items.make("sword", 1, "", false), items.make("boots", 0, "", true)]
	var shut: Dictionary = items.make("sword", 0, "", false)
	shut.lock = true
	var was: Dictionary = p.equip.duplicate(true)
	p.equip.weapon = items.make("sword", 4, "", false)
	p.inv = keep + [shut]
	for i in 11:
		p.inv.append(items.make("sword", 0, "", false))
	p.buyback = []
	p.coins = 100
	h.eco._sell_plain(p)
	check(p.buyback.size() == G.BUYBACK and p.inv.size() == 15 - G.BUYBACK, "за раз уходит не больше, чем можно выкупить")
	check(keep.all(func(it): return p.inv.has(it)) and p.inv.has(shut), "редкое, сияющее и запертое остаётся")
	for lot in p.buyback.duplicate():
		G.buyback(h, p, lot.item.uid)
	check(p.coins == 100 and p.inv.size() == 15, "продать всё и выкупить не приносит денег")
	var ids: Array = p.inv.map(func(it): return it.uid)
	h.eco._sort(p)
	var after: Array = p.inv.map(func(it): return it.uid)
	ids.sort()
	var same: Array = after.duplicate()
	same.sort()
	check(ids == same and int(p.inv[0].rarity) == 4 and p.inv[-1].base == "boots", "раскладка ничего не теряет, лучшее впереди")
	p.equip = was
	p.level = 99
	p.xp = 0
	h.skills.give_xp(1, 9000000)
	check(p.level == 100 and save.sanitize_char(p).level == 100, "сотый уровень сохраняется и не растёт дальше")
	# Файл героя
	var hero: Dictionary = save.sanitize_char(p)
	hero.name = "Тест сбоя"
	var path: String = save._char_path(hero.name)
	for tail in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + tail))
	save._backed_up.clear()
	save.store_char(hero)
	hero.coins = 77
	save.store_char(hero)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{\"name\": \"Тест сб")
	f.close()
	var back: Dictionary = save.load_char(hero.name)
	check(int(back.level) == 100 and back.inv.size() == hero.inv.size(), "испорченный файл героя восстановлен из копии")
	hero.inv = []
	for i in 60:
		hero.inv.append(items.make("boots", 0, "", false))
	check(save.sanitize_char(hero).inv.size() == 60, "уменьшенная сумка не съедает вещи")
	print("OK item guard: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)
