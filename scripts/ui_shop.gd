extends Control
## Окна взаимодействия: хранилище (банк), лавка, доска заказов, разговор с жителем.
## Пока открыто хранилище или лавка, клик по вещи в сумке кладёт её в хранилище / продаёт.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")

var game
var ui
var talk_extra: VBoxContainer     # заказы у картографа
var mode := ""                 # "", "bank", "shop", "board", "talk"
var bank_win: PanelContainer
var bank_grid: GridContainer
var buy_prices := {}
var bank_slots: Array = []
var shop_win: PanelContainer
var shop_grid: GridContainer
var offer_grid: GridContainer
var offer_title: Label
var back_title: Label
var back_grid: GridContainer
var shop_stamp := ""
var board_win: PanelContainer
var board_list: VBoxContainer
var talk_win: PanelContainer
var talk_title: Label
var talk_text: Label


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_bank()
	_build_shop()
	_build_board()
	_build_talk()


func _place_left(p: PanelContainer) -> void:
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.offset_left = -300
	p.offset_right = -20
	p.offset_top = 60
	p.visible = false
	add_child(p)


func open(kind: String, spot: Dictionary) -> void:
	close_all()
	mode = kind
	match kind:
		"market":
			ui.market.open()
		"bank":
			bank_win.show()
			ui.inv_panel.show()
			_refresh_bank()
		"shop":
			shop_win.show()
			game.eco("look")
			_refresh_prices()
			ui.inv_panel.show()
		"board":
			board_win.show()
			_refresh_board()
		"talk":
			talk_title.text = spot.label
			talk_text.text = "«%s»" % (spot.lines as Array).pick_random()
			_fill_cartographer(str(spot.label) == "Лина")
			talk_win.show()
	Sfx.play("open")
	ui.refresh()


## Картограф: заказ карт местности. Цена — монеты и материалы для пергамента и красок.
func _fill_cartographer(on: bool) -> void:
	for ch in talk_extra.get_children():
		ch.queue_free()
	talk_win.offset_top = -210 if on else -120
	if not on:
		return
	talk_extra.add_child(Kit.label("Прочитай карту в сумке. Наведи на лагерь, чтобы узнать вид врага.", 9, Kit.GOLD))
	var me: Dictionary = ui.game.me
	var Prof := preload("res://scripts/host_professions.gd")
	for region in Prof.MAP_ORDERS:
		var o: Dictionary = Prof.MAP_ORDERS[region]
		var ok: bool = int(me.get("coins", 0)) >= int(o.coins)
		var parts := PackedStringArray([Items.format_coins(int(o.coins))])
		for m in o.mats:
			var have := int(me.get("materials", {}).get(m, 0))
			ok = ok and have >= int(o.mats[m])
			parts.append("%s %d/%d" % [Prof.NAMES[m], have, int(o.mats[m])])
		var known: bool = region in me.get("maps", [])
		var b := Kit.button("%s · %s%s" % [Items.BASES["map_" + region].name, ", ".join(parts), "  (уже изучена)" if known else ""],
			func(): ui.game.adventure("map", region))
		b.disabled = not ok
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		talk_extra.add_child(b)


func close_all() -> void:
	if mode != "":
		Sfx.play("close")
	mode = ""
	if ui.market:
		ui.market.close()
	for w in [bank_win, shop_win, board_win, talk_win]:
		w.hide()


func refresh() -> void:
	if mode == "bank":
		_refresh_bank()
	elif mode == "board":
		_refresh_board()
	elif mode == "shop":
		_refresh_prices()
	elif mode == "talk" and talk_title.text == "Лина":
		_fill_cartographer(true)                          # после заказа — обновить «есть/нужно»


## Клик по вещи в сумке, пока открыто хранилище/лавка. true — клик обработан здесь.
func bag_click(it: Dictionary) -> bool:
	if mode == "market":
		ui.market.select_item(it)
		return true
	if mode == "bank":
		game.eco("deposit", it.uid)
		Sfx.play("drop")
		return true
	if mode == "shop":
		game.eco("sell", it.uid)
		return true
	return false


# ---------- хранилище ----------

func _build_bank() -> void:
	var w := Kit.window("Хранилище", close_all)
	bank_win = w[0]
	var body: VBoxContainer = w[1]
	_place_left(bank_win)
	body.add_child(Icons.hint("Клик по вещи в сумке — положить, здесь — забрать."))
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	body.add_child(grid)
	bank_grid = grid
	_fill_bank_slots(Items.MAX_BANK)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(row)
	row.add_theme_constant_override("separation", 8)
	row.add_child(Icons.button(Items.icon_at(Icons.CHEST), "Сложить всё из сумки", "", func(): game.eco("deposit_all"), true, 20))


## Добавляет ячейки хранилища для увеличенной вместимости.
func _fill_bank_slots(capacity: int) -> void:
	while bank_slots.size() < capacity:
		var s = ItemSlot.new()
		s.clicked.connect(_on_bank_slot.bind(bank_slots.size()))
		bank_grid.add_child(s)
		bank_slots.append(s)


func _refresh_bank() -> void:
	var bank: Array = game.me.get("bank", [])
	var capacity := maxi(bank.size(), Items.bank_capacity(game.me))
	_fill_bank_slots(capacity)
	for i in bank_slots.size():
		bank_slots[i].visible = i < capacity
		bank_slots[i].set_item(bank[i] if i < bank.size() else null)


func _on_bank_slot(i: int) -> void:
	var bank: Array = game.me.get("bank", [])
	if i < bank.size():
		game.eco("withdraw", bank[i].uid)
		Sfx.play("pickup")


# ---------- лавка ----------

func _build_shop() -> void:
	var w := Kit.window("Лавка Миры", close_all)
	shop_win = w[0]
	var body: VBoxContainer = w[1]
	_place_left(shop_win)
	body.add_child(Icons.hint("Клик по товару — купить. Клик по вещи в сумке — продать."))
	offer_title = Kit.label("Редкий товар", 9, Kit.GOLD)
	body.add_child(offer_title)
	offer_grid = _shop_grid(body)
	body.add_child(Kit.label("Обычный товар", 9, Kit.GOLD))
	shop_grid = _shop_grid(body)
	back_title = Kit.label("Выкупить проданное", 9, Kit.GOLD)
	back_title.tooltip_text = "Продал случайно? Мира вернёт вещь за ту же цену."
	back_title.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(back_title)
	back_grid = GridContainer.new()
	back_grid.columns = 8
	body.add_child(back_grid)


func _shop_grid(body: Control) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 2)
	body.add_child(grid)
	return grid


## Витрина строится заново, когда вырос герой или сменился редкий товар.
func _fill_shop() -> void:
	var offers: Array = game.me.get("offers", [])
	var stamp := str([int(game.me.level), offers.map(func(it): return it.uid)])
	if stamp == shop_stamp:
		return
	shop_stamp = stamp
	for old in shop_grid.get_children() + offer_grid.get_children():
		old.queue_free()
	buy_prices.clear()
	offer_title.text = "Редкий товар для твоего класса" if not offers.is_empty() else "Редкий товар раскуплен · скоро будет новый"
	offer_title.tooltip_text = "Меняется каждые полчаса и с новым уровнем героя."
	offer_title.mouse_filter = Control.MOUSE_FILTER_PASS
	for it in offers:
		_goods(offer_grid, it.uid, it)
	for base in Items.SHOP_STOCK + ["rare_shield"]:
		_goods(shop_grid, base, Items.shop_item(base, int(game.me.level)))


func _goods(grid: GridContainer, base: String, it: Dictionary) -> void:
	var cell := HBoxContainer.new()
	var s = ItemSlot.new()
	s.set_item(it)
	s.clicked.connect(func():
		Sfx.play("click")
		game.eco("buy", base))
	cell.add_child(s)
	var price := HBoxContainer.new()
	price.mouse_filter = Control.MOUSE_FILTER_PASS
	price.custom_minimum_size.x = 56
	buy_prices[base] = [it, price, cell]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Kit.label(str(Items.BASES[it.base].name), 9, Items.color(it)))
	v.add_child(price)
	cell.add_child(v)
	grid.add_child(cell)


## Показывает цену покупки для текущего героя.
func _refresh_prices() -> void:
	_fill_shop()
	for old in back_grid.get_children():
		old.queue_free()
	var sold: Array = game.me.get("buyback", [])
	back_title.visible = not sold.is_empty()
	shop_win.offset_top = 60 if sold.is_empty() else 8       # с выкупом окно выше, поднимаем его
	shop_win.reset_size()
	for lot in sold:
		var s = ItemSlot.new()
		s.set_item(lot.item)
		s.clicked.connect(func(): game.eco("buyback", lot.item.uid))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.add_child(s)
		v.add_child(Kit.label(Items.format_coins(int(lot.price)), 9, Kit.DIM))
		back_grid.add_child(v)
	for key in buy_prices:
		var entry: Array = buy_prices[key]
		entry[2].visible = key != "rare_shield" or Rules.Gifts.has_flag(game.me, "shop_extra")
		Icons.money(Items.shop_price(game.me, entry[0], true), entry[1])


# ---------- доска заказов ----------

func _build_board() -> void:
	var w := Kit.window("Доска заказов", close_all)
	board_win = w[0]
	_place_left(board_win)
	board_list = w[1]


func _refresh_board() -> void:
	for c in board_list.get_children():
		c.queue_free()
	var guide: String = preload("res://scripts/progression_guide.gd").text(game.me)
	board_list.add_child(Icons.chip(Items.icon_at(Vector2i(7, 10)), guide.get_slice("\n", 0).replace(" · рекомендуем", ","),
		"Куда идти и что добывать\n" + guide, Kit.GOLD, 16, 11))
	var quest := preload("res://scripts/mine_quest.gd")
	board_list.add_child(Icons.chip(Items.icon_at(Vector2i(2, 10)), "Шахта: " + quest.objective(game.me.quests) if game.me.mine_open else "Победите Каменного Голема",
		"Затопленная шахта", Kit.TEXT, 16, 9))
	board_list.add_child(Kit.divider())
	var prog: Dictionary = game.me.get("bounties", {})
	var rank := func(b): return -1 if int(prog.get(b.id, 0)) >= int(b.need) else absi(int(b.lvl) - int(game.me.level))
	var list: Array = Items.BOUNTIES.duplicate()
	list.sort_custom(func(a, b): return rank.call(a) < rank.call(b) or (rank.call(a) == rank.call(b) and a.lvl < b.lvl))
	for b in list.slice(0, 3):                            # готовые, затем ближайшие к уровню героя
		var n := int(prog.get(b.id, 0))
		var done := n >= int(b.need)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var tip: String = "%s\n%s" % [b.title, b.text]
		var trophy: String = {"slime": "slime_gel", "wolf": "wolf_fang", "golem": "golem_shard", "boar": "hide", "spider": "rich_cloth", "bear": "thick_hide",
			"bat": "echo_dust", "undead": "echo_dust", "looter": "recipe_scrap", "ember_dog": "coal", "warden": "bell_tongue"}.get(b.kind, "elite_mark")
		row.add_child(Icons.picture(Items.icon({"base": trophy, "rarity": 0}), 26))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(Kit.label(b.title, 9, Kit.GOLD))
		v.add_child(Kit.label("%s · %d/%d" % [b.text, n, b.need], 9, Kit.OK if done else Kit.TEXT))
		var reward := Icons.money(int(b.reward))
		reward.add_child(Kit.label("Награда", 9, Kit.DIM))
		reward.move_child(reward.get_child(-1), 0)
		reward.add_child(Icons.chip(Items.icon_at(Vector2i(0, 21)), "%d опыта" % preload("res://scripts/progress.gd").bounty_xp(b, int(game.me.level)), "Опыт за заказ\nЗаказы слабее твоего уровня почти не учат.", Kit.TEXT, 12, 9))
		v.add_child(reward)
		var btn := Icons.button(Items.icon_at(Icons.TAKE), "Забрать", "Забрать награду" if done else tip, func(): game.eco("claim", b.id), done, 18)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(btn)
		board_list.add_child(row)
		board_list.add_child(Kit.divider())


# ---------- разговор ----------

func _build_talk() -> void:
	var w := Kit.window("", close_all)
	talk_win = w[0]
	talk_title = w[2]
	var body: VBoxContainer = w[1]
	talk_win.anchor_left = 0.5
	talk_win.anchor_right = 0.5
	talk_win.anchor_top = 1.0
	talk_win.anchor_bottom = 1.0
	talk_win.offset_left = -150
	talk_win.offset_right = 150
	talk_win.offset_top = -120
	talk_win.offset_bottom = -44
	talk_win.visible = false
	add_child(talk_win)
	talk_text = Kit.label("", 9)
	talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	talk_text.custom_minimum_size = Vector2(280, 0)
	body.add_child(talk_text)
	talk_extra = VBoxContainer.new()
	talk_extra.add_theme_constant_override("separation", 2)
	body.add_child(talk_extra)
	body.add_child(Kit.button("До встречи", close_all))
