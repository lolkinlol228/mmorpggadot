extends "res://tests/test_charms.gd"
## Подарок соседа как вещь: не продать, не потерять и не получить дважды; сохранение, карточка и окна решений.


func parts() -> void:
	keepsake()
	never()
	saved()
	lost()
	await windows()


func keepsake() -> void:
	for id in ALL:
		wear(id)
		var it: Dictionary = p.equip.neck
		var relic: Dictionary = items.make("hive_amulet", 4, "", false)
		Guard.fit(relic, 35)
		check(it.armor > 0 and it.armor < relic.armor, "брони меньше, чем у реликвии")
		p.materials = {"ingot": 900, "coal": 900, "silver": 900, "gem": 900, "rich_ore": 900}
		p.pos = place("Горн, кузнец")
		var work = load("res://scripts/gear_work.gd")
		check(work.apply(h, 1, work.request(it, "neck")) == Guard.KEEP and int(it.get("temper", 0)) == 0 and p.materials.ingot == 900, "Горн не усиливает: " + id)
		p.equip = {}
		p.inv = [it]
		check(Guard.toggle(h, p, it.uid) == Guard.KEEP and Guard.locked(it), "замок не открыть")
		it.lock = false
		check(Guard.locked(it) and Guard.refuse(it) == Guard.KEEP, "замок не подделать")
		p.pos = Vector2(root.get_node("World").zones.interact.filter(func(s): return s.kind == "shop")[0].x, root.get_node("World").zones.interact.filter(func(s): return s.kind == "shop")[0].y)
		h.eco.handle("lock", it.uid)
		h.eco.handle("toss", it.uid)
		h.eco.handle("sell", it.uid)
		h.eco.handle("sell_plain", "")
		check(p.inv.size() == 1 and h.eco.plain(p).is_empty() and p.buyback.is_empty(), "не продать и не выбросить: " + id)
		check(not h.market.post(1, it.uid, 100).ok and p.inv.size() == 1, "на рынок не выставить")
		check(h.professions.salvage(1, it.uid) == Guard.KEEP and "Обычных" in h.professions.salvage_all(1) and p.inv.size() == 1, "не разобрать")
		h.professions.infuse(1, it.uid)
		check(load("res://scripts/relic_awake.gd").craft(h, 1, str(it.uid)) != "" and not it.get("awake", false) and p.inv.size() == 1, "не пробудить")
		check(not R.is_upgrade(p, it), "сам себя не навязывает")
		h.trader.trades[77] = {"a": 1, "b": 2, "offer": {1: [], 2: []}, "ok": {1: false, 2: false}}
		h.players[2] = p.duplicate(true)
		p.trade = 77
		h.trader.trade_offer([it.uid])
		check(h.trader.trades[77].offer[1].is_empty(), "не обменять: " + id)
		h.trader.trades.erase(77)
		h.players.erase(2)
		p.trade = 0
		h.talents.death(1)
		check(p.inv.size() == 1, "после смерти остаётся")
		h.equip(it.uid)
		check(C.worn(p), "надевается: " + id)
		check(not R.is_upgrade(p, items.apply_level(items.make("hive_amulet", 4, "", false), 90)), "лучшая броня не вытесняет подарок")
		h.unequip("neck")
		check(p.inv.size() == 1 and not C.worn(p), "снимается")
		p.pos = Vector2(root.get_node("World").zones.interact.filter(func(s): return s.kind == "bank")[0].x, root.get_node("World").zones.interact.filter(func(s): return s.kind == "bank")[0].y)
		h.eco.handle("deposit_all", "")
		check(p.inv.size() == 1, "сам в хранилище не уходит")
		h.eco.handle("deposit", it.uid)
		check(p.bank.size() == 1 and p.inv.is_empty(), "в хранилище можно")
		clock += 5000
		W.tick(clock)
		check(have().size() == 1, "из-за хранилища второй не появится")


func never() -> void:
	var relics = load("res://scripts/relics.gd")
	var recipes: Dictionary = load("res://scripts/host_professions.gd").RECIPES
	var stock = load("res://scripts/shop_stock.gd")
	for id in ALL:
		var base: String = "charm_" + id
		check(base not in items.COMMON_BASES and base not in items.UNIQUE_BASES and base not in items.SHOP_STOCK, "не в добыче и не в лавке: " + id)
		check(not relics.RELICS.has(base) and not relics.COMPONENTS.has(base) and not recipes.has(base) and not load("res://scripts/finds.gd").OF.values().has(base), "нет рецепта и находки: " + id)
		check(R.CLASSES.keys().all(func(cls): return base not in items.class_bases(cls)), "не вещь класса: " + id)
	for i in 400:
		check(not Guard.kept(items.roll_drop(i % 2 == 0, {}, 0, R.CLASSES.keys()[i % 6], i % 3 == 0)), "не выпадает")
	for lvl in 40:
		p.level = lvl + 1
		check(not stock.offers(items, p).any(func(o): return Guard.kept(o) or Guard.kept(o.get("item"))), "Мира таким не торгует")


func saved() -> void:
	var S := root.get_node("Save")
	for stage in ["", ":help", ":free"]:
		wear("yana", stage)
		var kept: Dictionary = S.sanitize_char(JSON.parse_string(JSON.stringify(p.duplicate(true))))
		check(kept.gift_state.get("charm", "") == p.gift_state.charm and C.worn(kept) and G.ids(kept) == G.ids(p), "сохраняется: " + stage)
		check(kept.equip.neck.armor == p.equip.neck.armor and kept.equip.neck.affixes.is_empty(), "вещь та же: " + stage)
	for junk in ["feat:charm:king", "feat:charm:yana:price", "feat:charm:yana:help:help", "charm", 7, null, ["feat:charm:yana"], {"a": 1}]:
		p.gift_state.charm = junk
		check(not S.sanitize_char(p.duplicate(true)).gift_state.has("charm"), "выдуманное не проходит: %s" % [junk])
	wear("til")
	var it: Dictionary = p.equip.neck
	it.merge({"rarity": 5, "affixes": ["frost", "echo"], "armor": 9999, "dmg": 9999, "shiny": true, "temper": 3, "lock": false}, true)
	p.inv = [items.make("charm_til", 3, "", false), items.make("charm_til", 3, "", false), items.make("sword", 0, "", false)]
	p.bank = [items.make("charm_til", 3, "", false)]
	p.buyback = [{"item": items.make("charm_til", 3, "", false), "price": 1}]
	var clean: Dictionary = S.sanitize_char(p.duplicate(true))
	var neck: Dictionary = clean.equip.neck
	check(neck.rarity == 3 and neck.affixes.is_empty() and neck.armor < 40 and neck.dmg == 0 and not neck.shiny and neck.temper == 0 and Guard.locked(neck), "подделка обнулена")
	check(clean.inv.size() == 1 and clean.bank.is_empty() and clean.buyback.is_empty(), "лишние копии пропали, меч остался")


func lost() -> void:
	for stage in ["", ":help", ":free"]:
		wear("savva", stage)
		p.equip = {}
		p.pos = place("Захра")                                     # вдали от города тоже
		while items.bag_used(p.inv) < items.bag_capacity(p):
			p.inv.append(items.make("sword", 0, "", false))
		clock += 5000
		W.tick(clock)
		check(have().is_empty(), "без места не возвращается")
		p.inv.clear()
		for i in 5:
			clock += 5000
			W.tick(clock)
		check(have().size() == 1 and p.inv[0].base == "charm_savva" and p.inv[0].lvl == 35, "пропавший вернулся один раз: " + stage)
	fresh([])
	clock += 5000
	W.tick(clock)
	check(have().is_empty(), "без подарка ничего не дают")


func windows() -> void:
	var shop = game.ui.shop
	for id in ALL:
		for stage in ["", ":help", ":free"]:
			wear(id, stage)
			game.me = h._private(1)
			var text: String = items.tooltip(p.equip.neck)
			var g: Dictionary = C.gift(p.gift_state.charm)
			check(C.LIST[id].who in text and g.desc.split("\n")[0] in text and "Подарок: не продаётся" in text and "Цена у торговки" not in text, "карточка: " + id + stage)
			check(("Цена: " in text) == (stage != ":free"), "цена в карточке: " + id + stage)
	game.ui.charwin.toggle()
	game.ui.charwin.refresh(game.me)
	check(game.ui.charwin.gifts_box.get_children().any(func(l): return not l.is_queued_for_deletion() and C.LIST.til.name in l.text), "оберег виден в окне героя")
	game.ui.charwin.toggle()
	check("Горна" in load("res://scripts/item_guide.gd").source("charm_til"), "справка знает, откуда вещь")
	fresh([])
	var rows := []
	for id in ALL:
		rows.append(C.favour(id, F.stuff(C.LIST[id].ask)))
	for trio in [["watch", "savva", "zahra"], ["fekla", "yana", "til"], ["zahra", "til", "yana"], ["watch", "til"]]:
		var firsts := []
		for id in trio:
			firsts.append(helped(id)[0])
		rows.append(C.row({"hid": "w", "firsts": firsts}))
	for cls in R.CLASSES:
		rows.append(F.row("habit", {"cls": cls}))
		rows.append(F.row("path", {"cls": cls}))
	rows.append(F.row("wake", {"cls": "mage", "hid": "w"}))
	rows.append_array(load("res://scripts/deeds.gd").LIST)
	for row in rows:
		shop.deed.show_row(row, "riddle:charm:", 0)
		await process_frame
		await process_frame
		var win: Control = shop.deed.get_child(0)
		check(win.size.x <= 624.0 and win.size.y <= 344.0, "окно на экране 640×360: %s %s" % [row.title, win.size])
		for card in shop.deed.cards:
			var inside: Rect2 = card.get_global_rect()
			for l in card.find_children("*", "Label", true, false):
				check(inside.grow(-3).encloses(l.get_global_rect()), "слова внутри карточки: %s «%s»" % [row.title, l.text])
	var mine: Dictionary = C.row({"hid": "w", "firsts": helped("fekla") + helped("yana")})
	shop.deed.show_row(mine, "riddle:charm:", 0)
	for k in mine.ways.size():
		check("feat:charm:" + C.LIST.keys()[int(shop.deed.codes[k])] == mine.ways[k][0], "окно отправляет тот оберег, что на карточке")
	shop.deed.show_row(rows[0], "riddle:favour:", 0)
	check(shop.deed.codes.is_empty(), "у других окон номера обычные")
	shop.deed.hide()
