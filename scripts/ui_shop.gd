extends Control
## Окна взаимодействия: хранилище (банк), лавка, доска заказов, разговор с жителем.
## Пока открыто хранилище или лавка, клик по вещи в сумке кладёт её в хранилище / продаёт.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const Economy := preload("res://scripts/host_economy.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")

var game
var ui
var talk_stamp := ""
var maps_open := false          # у Лины открыт список карт вместо вопросов
var talk_extra: VBoxContainer     # заказы у картографа
var mode := ""                 # "", "bank", "shop", "board", "talk"
const Questions := preload("res://scripts/town_questions.gd")
var bank_win: PanelContainer
var bank_grid: GridContainer
var buy_prices := {}
var bank_slots: Array = []
var bank_space: Label
var plain_btn: Button
var shop_win: PanelContainer
var shop_title: Label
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
	Kit.place(p, Kit.LEFT)
	p.visible = false
	add_child(p)


func _scroll(body: Control) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(s)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 3)
	s.add_child(v)
	return v


func open(kind: String, spot: Dictionary) -> void:
	close_all()
	ui.pages.clear()
	ui.adventure_panel.close()
	mode = kind
	match kind:
		"market":
			ui.market.open()
		"bank":
			bank_win.show()
			ui.inv_panel.show()
			_refresh_bank()
		"shop":
			shop_title.text = str(spot.get("label", "Лавка Миры"))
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
			maps_open = false
			talk_stamp = ""
			_fill_talk(str(spot.label))
			talk_win.show()
			_fit_talk.call_deferred()
	Sfx.play("open")
	ui.refresh()


## Под словами жителя — о чём его можно спросить; у картографа ещё и заказы карт.
func _fill_talk(who: String) -> void:
	var stamp := str([who, Questions.of(who, game.me.get("firsts", [])), game.me.get("coins", 0), game.me.get("materials", {}), game.me.get("maps", [])] if who == "Лина" else [who, Questions.of(who, game.me.get("firsts", []))])
	if stamp == talk_stamp and talk_win.visible:      # строить заново на каждое обновление нельзя: щелчок не дойдёт до кнопки
		return
	talk_stamp = stamp
	if maps_open:
		_fill_cartographer(true)
		return
	for ch in talk_extra.get_children():
		talk_extra.remove_child(ch)
		ch.queue_free()
	var firsts: Array = game.me.get("firsts", [])
	for i in Questions.of(who, firsts):
		var row: Dictionary = Questions.LIST[i]
		var old: bool = Questions.asked(row, firsts)
		var b := Kit.button("— " + str(row.q), _ask.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = "Ты уже спрашивал\nОтвет записан в книге [B], журнал истории." if old else "Спросить\nОтвет останется в журнале истории."
		b.add_theme_color_override("font_color", Kit.DIM if old else Kit.GOLD)
		talk_extra.add_child(b)
	_fill_cartographer(false)
	if who == "Лина":
		talk_extra.add_child(Kit.primary(Icons.button(Items.icon({"base": "map_meadow", "rarity": 0}), "Карты местности", "Карты местности
Лина нарисует карту за монеты и материалы. На ней видны пути и лагеря зверей.", _show_maps.bind(true), true, 16)))


func _show_maps(on: bool) -> void:
	maps_open = on
	talk_stamp = ""
	Sfx.play("click")
	_fill_talk(talk_title.text)
	_fit_talk.call_deferred()


func _ask(i: int) -> void:
	Sfx.play("click")
	talk_text.text = "«%s»" % str(Questions.LIST[i].a)
	_fit_talk.call_deferred()
	game.adventure("land", "riddle:ask:%d" % i)


## Картограф: заказ карт местности. Цена — монеты и материалы для пергамента и красок.
func _fill_cartographer(on: bool) -> void:
	talk_win.offset_left = -270 if on else -180
	talk_win.offset_right = -talk_win.offset_left
	if not on:
		return
	talk_extra.add_child(Kit.label("Прочитай карту в сумке. Наведи на лагерь, чтобы узнать вид врага.", 9, Kit.GOLD))
	var me: Dictionary = ui.game.me
	var Prof := preload("res://scripts/host_professions.gd")
	var grid := GridContainer.new()
	grid.columns = 2
	talk_extra.add_child(grid)
	for region in Prof.MAP_ORDERS:
		var o: Dictionary = Prof.MAP_ORDERS[region]
		var ok: bool = int(me.get("coins", 0)) >= int(o.coins)
		var parts := PackedStringArray([Items.format_coins(int(o.coins))])
		for m in o.mats:
			var have := int(me.get("materials", {}).get(m, 0))
			ok = ok and have >= int(o.mats[m])
			parts.append("%s %d/%d" % [Prof.NAMES[m], have, int(o.mats[m])])
		var known: bool = region in me.get("maps", [])
		var b := Kit.card(Icons.button(Items.icon({"base": "map_" + region, "rarity": 0}), "%s%s\n%s" % [Items.BASES["map_" + region].name, " · уже изучена" if known else "", ", ".join(parts)],
			"Заказать карту" if ok else "Не хватает монет или материалов", func(): ui.game.adventure("map", region), ok, 20))
		b.add_theme_stylebox_override("disabled", Kit.box("card", 3))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.x = 256
		b.clip_text = true
		grid.add_child(b)
	talk_extra.add_child(Kit.button("Назад к разговору", _show_maps.bind(false)))


func close_all() -> void:
	if mode != "":
		Sfx.play("close")
	if mode in ["bank", "shop"]:
		ui.inv_panel.hide()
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
	elif mode == "talk":
		_fill_talk(talk_title.text)                          # после заказа — обновить «есть/нужно»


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
	body.add_child(Icons.hint("Клик по вещи в сумке кладёт её сюда, клик здесь возвращает."))
	var grid := GridContainer.new()
	grid.columns = 13
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	_scroll(body).add_child(grid)
	bank_grid = grid
	_fill_bank_slots(Items.MAX_BANK)
	var row := HBoxContainer.new()
	body.add_child(row)
	bank_space = Kit.label("", 9, Kit.DIM)
	bank_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bank_space)
	row.add_child(Kit.primary(Icons.button(Items.icon_at(Icons.CHEST), "Сложить всё из сумки", "Сложить всё из сумки\nВещи под замком, зелья и мешок трофеев останутся у тебя.", func(): game.eco("deposit_all"), true, 16)))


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
	bank_space.text = "Занято %d из %d" % [bank.size(), capacity]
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
	shop_title = shop_win.find_children("*", "Label", true, false)[0]
	var body: VBoxContainer = w[1]
	_place_left(shop_win)
	var goods := _scroll(body)
	offer_title = Kit.label("Редкий товар", 9, Kit.GOLD)
	goods.add_child(offer_title)
	offer_grid = _shop_grid(goods)
	goods.add_child(Kit.label("Обычный товар", 9, Kit.GOLD))
	shop_grid = _shop_grid(goods)
	back_title = Kit.label("Выкупить проданное", 9, Kit.GOLD)
	back_title.tooltip_text = "Продал случайно? Мира вернёт вещь за ту же цену."
	back_title.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(back_title)
	back_grid = GridContainer.new()
	back_grid.columns = 8
	body.add_child(back_grid)
	var row := HBoxContainer.new()
	body.add_child(row)
	var help := Icons.hint("Товар — купить, вещь в сумке — продать.")
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(help)
	plain_btn = Kit.primary(Icons.button(Items.icon_at(Icons.GIVE), "Продать простое", "Продать простое\nУйдут обычные вещи, которые хуже надетых. Редкие, сияющие и вещи под замком останутся.\nВсё проданное можно сразу выкупить за ту же цену.", func(): game.eco("sell_plain"), true, 14))
	row.add_child(plain_btn)


func _shop_grid(body: Control) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 3)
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
	var buy := func():
		Sfx.play("click")
		game.eco("buy", base)
	var frame := PanelContainer.new()                      # покупает щелчок по всей карточке, не только по картинке
	frame.add_theme_stylebox_override("panel", Kit.box("card", 2))
	frame.custom_minimum_size.x = 114
	frame.mouse_entered.connect(func(): frame.add_theme_stylebox_override("panel", Kit.box("card_hover", 2)))
	frame.mouse_exited.connect(func(): frame.add_theme_stylebox_override("panel", Kit.box("card", 2)))
	frame.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			buy.call())
	var cell := HBoxContainer.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(cell)
	var s = ItemSlot.new()
	s.set_item(it)
	s.clicked.connect(buy)
	cell.add_child(s)
	var price := HBoxContainer.new()
	price.mouse_filter = Control.MOUSE_FILTER_PASS
	buy_prices[base] = [it, price, frame]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Kit.label(str(Items.BASES[it.base].name), 9, Items.color(it)))
	v.add_child(price)
	cell.add_child(v)
	grid.add_child(frame)


## Показывает цену покупки для текущего героя.
func _refresh_prices() -> void:
	_fill_shop()
	for old in back_grid.get_children():
		old.queue_free()
	var sold: Array = game.me.get("buyback", [])
	back_title.visible = not sold.is_empty()
	var spare: int = Economy.plain(game.me).size()
	plain_btn.text = "Продать простое · %d" % spare
	plain_btn.disabled = spare == 0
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
	Kit.place(board_win, Kit.PAGE)
	board_list = w[1]


## Сверху куда идти, ниже три листка с заказами: готовые, затем ближайшие к уровню героя.
func _refresh_board() -> void:
	for c in board_list.get_children():
		board_list.remove_child(c)
		c.queue_free()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	board_list.add_child(top)
	var guide: String = preload("res://scripts/progression_guide.gd").text(game.me)
	top.add_child(Icons.chip(Items.icon_at(Vector2i(7, 10)), guide.get_slice("\n", 0).replace(" · рекомендуем", ","),
		"Куда идти и что добывать\n" + guide, Kit.GOLD, 16, 9))
	var quest := preload("res://scripts/mine_quest.gd")
	top.add_child(Icons.chip(Items.icon_at(Vector2i(2, 10)), "Шахта: " + quest.objective(game.me.quests) if game.me.get("mine_open", false) else "Шахта: победите Каменного Голема",
		"Затопленная шахта", Kit.TEXT, 16, 9))
	var notes := HBoxContainer.new()
	notes.add_theme_constant_override("separation", 8)
	notes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_list.add_child(notes)
	var prog: Dictionary = game.me.get("bounties", {})
	var rank := func(b): return -1 if int(prog.get(b.id, 0)) >= int(b.need) else absi(int(b.lvl) - int(game.me.level))
	var list: Array = Items.BOUNTIES.duplicate()
	list.sort_custom(func(a, b): return rank.call(a) < rank.call(b) or (rank.call(a) == rank.call(b) and a.lvl < b.lvl))
	for b in list.slice(0, 3):
		notes.add_child(_note(b, mini(int(prog.get(b.id, 0)), int(b.need))))


const TROPHY := {"founder": "founder_ladle", "furnace_machine": "machine_valve", "boss_severin": "severin_chalk", "griffin": "griffin_quill", "stone_bird": "stone_heart", "boss_stormbird": "storm_crest", "drowned": "drowned_watch", "jellyfish": "jelly_lamp", "boss_choir": "choir_candle", "scorpion": "glass_sting", "glass_double": "blank_face", "boss_mirror": "mirror_shard", "shield_bandit": "caravan_seal", "bow_bandit": "red_fletching", "boss_ataman": "ataman_coin", "leech": "blood_pearl", "bogman": "bog_iron", "boss_bog_mother": "crooked_shard", "slime": "slime_gel", "wolf": "wolf_fang", "golem": "golem_shard", "boar": "hide", "spider": "rich_cloth", "bear": "thick_hide",
	"bat": "echo_dust", "undead": "echo_dust", "looter": "recipe_scrap", "ember_dog": "coal", "warden": "bell_tongue"}


func _note(b: Dictionary, n: int) -> Control:
	var done := n >= int(b.need)
	var sheet := Kit.paper(9)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	sheet.add_child(v)
	var pic := Icons.picture(Items.icon({"base": TROPHY.get(b.kind, "elite_mark"), "rarity": 0}), 48)
	v.add_child(pic)
	var title := Kit.ink(b.title, 11)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var why := Kit.ink(preload("res://scripts/lore.gd").why(str(b.kind)), 9)           # зачем это нужно, а не только сколько
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(why)
	var text := Kit.ink(b.text, 9, Kit.INK_DIM)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(text)
	var bar := Kit.bar(145, 13, Color("#6fae5c") if done else Color("#c08a3e"))
	bar[1].size.x = bar[2] * n / float(b.need)
	bar[0].size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var count := Kit.label("Готово" if done else "%d из %d" % [n, int(b.need)], 9)
	count.position = Vector2(0, -1)
	count.size = Vector2(145, 15)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar[0].add_child(count)
	v.add_child(bar[0])
	var prize := PanelContainer.new()                      # награда на тёмной плашке: монеты на пергаменте теряются
	prize.add_theme_stylebox_override("panel", Kit.box("tooltip", 4))
	v.add_child(prize)
	var sums := VBoxContainer.new()
	sums.add_theme_constant_override("separation", 0)
	prize.add_child(sums)
	var reward := Icons.money(int(b.reward))
	reward.add_child(Kit.label("Награда", 9, Kit.DIM))
	reward.move_child(reward.get_child(-1), 0)
	sums.add_child(reward)
	sums.add_child(Icons.chip(Items.icon_at(Vector2i(0, 21)), "%d опыта" % preload("res://scripts/progress.gd").bounty_xp(b, int(game.me.level)), "Опыт за заказ\nЗаказы слабее твоего уровня почти не учат.", Kit.TEXT, 12, 9))
	var btn := Icons.button(Items.icon_at(Icons.TAKE), "Забрать", "Забрать награду" if done else "Сначала выполни заказ", func(): game.eco("claim", b.id), done, 16)
	v.add_child(Kit.primary(btn) if done else btn)
	return sheet


# ---------- разговор ----------

## Разговор с картографом широкий: заказы карт.
func wide_talk() -> bool:
	return mode == "talk" and talk_win.offset_right > 200


## Высота по тексту: окно растёт вверх от нижней панели.
func _fit_talk() -> void:
	talk_win.offset_bottom = -72
	talk_win.offset_top = -72


func _build_talk() -> void:
	var w := Kit.window("", close_all)
	talk_win = w[0]
	talk_title = w[2]
	var body: VBoxContainer = w[1]
	talk_win.anchor_left = 0.5
	talk_win.anchor_right = 0.5
	talk_win.anchor_top = 1.0
	talk_win.anchor_bottom = 1.0
	talk_win.offset_left = -180
	talk_win.offset_right = 180
	talk_win.offset_top = -72
	talk_win.offset_bottom = -72
	talk_win.grow_vertical = Control.GROW_DIRECTION_BEGIN
	talk_win.visible = false
	add_child(talk_win)
	var sheet := Kit.paper(8)
	body.add_child(sheet)
	talk_text = Kit.ink("", 11)
	talk_text.custom_minimum_size = Vector2(300, 0)
	sheet.add_child(talk_text)
	talk_text.resized.connect(func(): _fit_talk.call_deferred())
	talk_extra = VBoxContainer.new()
	talk_extra.add_theme_constant_override("separation", 2)
	body.add_child(talk_extra)
	body.add_child(Kit.button("До встречи", close_all))
