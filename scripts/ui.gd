extends CanvasLayer
## Окна интерфейса: сумка с куклой, обмен, приглашение, меню. HUD — в hud.gd.
## Внешний API (refresh, add_feed, open_trade…) используется из game.gd.

const Kit := preload("res://scripts/ui_kit.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")
const Hud := preload("res://scripts/hud.gd")
const DollView := preload("res://scripts/doll_view.gd")
const UiShop := preload("res://scripts/ui_shop.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const CharWindow := preload("res://scripts/char_window.gd")

var game
var root: Control
var hud
var inv_panel: PanelContainer
var doll
var equip_slots := {}
var inv_slots: Array = []
var bag_stats := {}          # значок → надпись с числом
var trade_panel: PanelContainer
var trade_title: Label
var give_grid: GridContainer
var get_grid: GridContainer
var my_status: Label
var their_status: Label
var invite_panel: PanelContainer
var invite_label: Label
var menu_panel: PanelContainer
var invite_from := -1
var adventure_panel := preload("res://scripts/adventure_panel.gd").new()
var inv_grid: GridContainer
var res_grid: GridContainer      # мешок ресурсов: материалы ремёсел
var res_label: Label
var res_slots: Array = []
var res_keys: Array = []
var market
var shop                         # окна хранилища/лавки/доски/разговора
var trading := false
var charwin                      # окно героя (C)
var admin                        # админка (F1, только хост)
var skillwin                     # окно «Умения» (K)
var bookwin                      # книга врагов (B)
var my_offer: Array = []


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Kit.make_theme()
	add_child(root)
	hud = Hud.new()
	hud.game = game
	hud.ui = self
	root.add_child(hud)
	hud.build()
	_build_inventory()
	_build_trade()
	_build_invite()
	_build_menu()
	shop = UiShop.new()
	shop.game = game
	shop.ui = self
	root.add_child(shop)
	shop.build()
	market = preload("res://scripts/ui_market.gd").new()
	market.game = game
	root.add_child(market)
	market.build()
	charwin = CharWindow.new()
	charwin.game = game
	add_child(charwin)
	charwin.build(root)
	skillwin = preload("res://scripts/skills_window.gd").new()
	skillwin.game = game
	add_child(skillwin)
	skillwin.build(root)
	bookwin = preload("res://scripts/book_window.gd").new()
	bookwin.game = game
	add_child(bookwin)
	bookwin.build(root)
	admin = preload("res://scripts/admin_panel.gd").new()
	admin.game = game
	add_child(admin)
	admin.build(root)
	adventure_panel.game = game
	add_child(adventure_panel)
	adventure_panel.build(root)


# ---------- для game.gd ----------

func refresh_hp() -> void:
	if not game.me.is_empty():
		hud.refresh(game.me)


func refresh() -> void:
	var me: Dictionary = game.me
	if me.is_empty():
		return
	hud.refresh(me)
	charwin.refresh(me)
	skillwin.refresh(me)
	bookwin.refresh(me)
	doll.look = me.get("look", {})
	doll.equip = me.equip
	var jackpots := 0
	for it in me.inv + me.equip.values():
		if it is Dictionary and Items.is_jackpot(it):
			jackpots += 1
	bag_stats.dmg.text = "%.0f" % Rules.damage(me)
	bag_stats.armor.text = str(Rules.armor(me))
	bag_stats.jackpot.text = str(jackpots)
	for key in ["dmg", "armor"]:
		bag_stats[key].get_parent().tooltip_text = preload("res://scripts/item_guide.gd").stat(key, me)
	bag_stats.jackpot.get_parent().tooltip_text = "Мега-находки\nЛегендарные, мифические, сияющие и золотые вещи в сумке и на герое."
	shop.refresh()
	market.refresh_inventory()
	adventure_panel.refresh()
	for slot in equip_slots:
		equip_slots[slot].set_item(me.equip.get(slot))
	var capacity := maxi(me.inv.size(), Items.bag_capacity(me))
	_fill_inv_slots(capacity)
	for i in inv_slots.size():
		inv_slots[i].visible = i < capacity
		var it = me.inv[i] if i < me.inv.size() else null
		inv_slots[i].set_item(it, it is Dictionary and my_offer.has(it.uid))
	_refresh_resources(me)


## Мешок ресурсов: каждый материал — ячейка со значком, числом и подсказкой.
func _refresh_resources(me: Dictionary) -> void:
	var stock: Dictionary = me.get("materials", {})
	res_keys = []
	var total := 0
	for k in stock:
		if int(stock[k]) > 0 and Items.BASES.has(k):
			res_keys.append(k)
			total += int(stock[k])
	while res_slots.size() < res_keys.size():
		var s = ItemSlot.new()
		s.clicked.connect(_on_res_pressed.bind(res_slots.size()))
		res_grid.add_child(s)
		res_slots.append(s)
	for i in res_slots.size():
		res_slots[i].visible = i < res_keys.size()
		if i < res_keys.size():
			res_slots[i].set_item({"uid": "res:" + str(res_keys[i]), "base": res_keys[i], "rarity": 0, "shiny": false,
				"dmg": 0, "armor": 0, "finder": "", "found": "", "serial": 0, "count": int(stock[res_keys[i]])})
	var cap: int = floori(150 * Rules.Gifts.factor(me, "carry"))
	res_label.text = "Ресурсы %d / %d" % [total, cap]


func _on_res_pressed(i: int) -> void:
	if i < res_keys.size():
		game.eco("unpack", str(res_keys[i]))
		Sfx.play("pickup")


func add_feed(text: String, color: Color) -> void:
	hud.add_line(text, color)


func is_typing() -> bool:
	return hud.is_typing() or (market != null and market.is_typing())


func open_chat() -> void:
	hud.open_chat()


func close_panels() -> void:
	adventure_panel.close()
	if game.burnt_view != null and game.burnt_view.close():
		return
	if hud.big_map.visible:
		hud.toggle_map()
	elif shop.mode != "":
		shop.close_all()
	elif trading:
		game.cancel_trade()
	elif inv_panel.visible:
		toggle_inventory()
	elif charwin.panel.visible:
		charwin.toggle()
	elif skillwin.panel.visible:
		skillwin.toggle()
	elif bookwin.panel.visible:
		bookwin.toggle()
	else:
		toggle_menu()


# ---------- сумка ----------

func _build_inventory() -> void:
	var w := Kit.window("Сумка", toggle_inventory)
	inv_panel = w[0]
	var body: VBoxContainer = w[1]
	inv_panel.anchor_left = 1.0
	inv_panel.anchor_right = 1.0
	inv_panel.offset_left = -252
	inv_panel.offset_right = -6
	inv_panel.offset_top = 6                     # поверх мини-карты: иначе низ окна уходил за экран и закрывал умения
	inv_panel.visible = false
	root.add_child(inv_panel)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	body.add_child(top)
	# кукла: слоты вокруг персонажа
	var paper := Control.new()
	paper.custom_minimum_size = Vector2(118, 118)
	top.add_child(paper)
	doll = DollView.new()
	doll.position = Vector2(27, 24)
	paper.add_child(doll)
	var spots := {"head": Vector2(46, 0), "weapon": Vector2(0, 46), "body": Vector2(92, 46), "feet": Vector2(46, 92), "offhand": Vector2(92, 92), "back": Vector2(0, 0), "neck": Vector2(92, 0)}
	for slot in Items.SLOTS:
		var s = ItemSlot.new()
		s.placeholder = Items.icon_at(Items.SLOT_ICONS[slot])
		s.position = spots[slot]
		s.clicked.connect(_on_equip_pressed.bind(slot))
		paper.add_child(s)
		equip_slots[slot] = s
	var numbers := VBoxContainer.new()
	numbers.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(numbers)
	for d in [["dmg", Icons.STAT.dmg, "Урон"], ["armor", Icons.STAT.armor, "Броня"], ["jackpot", Vector2i(5, 0), "Мега-находки"]]:
		var line := Icons.chip(Items.icon_at(d[1]), d[2], "", Kit.DIM, 16, 9)
		line.add_child(Kit.label("0", 11))
		bag_stats[d[0]] = line.get_child(2)
		numbers.add_child(line)
	body.add_child(Kit.divider())
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	var bag_scroll := ScrollContainer.new()
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bag_scroll.custom_minimum_size = Vector2(220, 78)
	body.add_child(bag_scroll)
	bag_scroll.add_child(grid)
	inv_grid = grid
	_fill_inv_slots(Items.MAX_INV)
	body.add_child(Kit.label("ПКМ — замок · Q — выбросить", 9, Kit.DIM))
	var res_head := Icons.chip(Items.icon_at(Vector2i(6, 12)), "", "Мешок ресурсов\nСобирай у источников [E].\nНажми значок, чтобы переместить стопку между сумкой и мешком.", Kit.GOLD, 14)
	res_label = Kit.label("", 9, Kit.GOLD)
	res_head.add_child(res_label)
	body.add_child(res_head)
	res_grid = GridContainer.new()
	res_grid.columns = 8
	res_grid.add_theme_constant_override("h_separation", 0)
	res_grid.add_theme_constant_override("v_separation", 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 56
	body.add_child(scroll)
	scroll.add_child(res_grid)


## Добавляет ячейки сумки на героев с увеличенной вместимостью.
func _fill_inv_slots(capacity: int) -> void:
	while inv_slots.size() < capacity:
		var s = ItemSlot.new()
		s.clicked.connect(_on_inv_pressed.bind(inv_slots.size()))
		s.alt_clicked.connect(_on_inv_lock.bind(inv_slots.size()))
		s.tossed.connect(_on_inv_toss.bind(inv_slots.size()))
		inv_grid.add_child(s)
		inv_slots.append(s)


func toggle_inventory() -> void:
	if trading:
		inv_panel.show()
		return
	inv_panel.visible = not inv_panel.visible
	Sfx.play("open" if inv_panel.visible else "close")
	refresh()


## Правый клик: закрыть или открыть замок на вещи.
func _on_inv_lock(i: int) -> void:
	if i < game.me.inv.size() and not trading:
		game.eco("lock", game.me.inv[i].uid)
		Sfx.play("toggle")


## Q над вещью: выбросить её на землю.
func _on_inv_toss(i: int) -> void:
	if i < game.me.inv.size() and not trading:
		game.eco("toss", game.me.inv[i].uid)
		Sfx.play("toggle")


func _on_inv_pressed(i: int) -> void:
	var me: Dictionary = game.me
	if i >= me.inv.size():
		return
	var uid: String = me.inv[i].uid
	if trading:
		if my_offer.has(uid):
			my_offer.erase(uid)
		elif ItemSlot.Guard.locked(me.inv[i]):
			add_feed(ItemSlot.Guard.refuse(me.inv[i]), Color(1, 0.84, 0.45))
		elif my_offer.size() < 8:
			my_offer.append(uid)
		Sfx.play("toggle")
		game.send_trade_offer(my_offer)
		refresh()
	elif shop.bag_click(me.inv[i]):
		pass
	elif Items.slot_of(me.inv[i]) == "material":
		game.eco("pack", uid)                         # стопку ресурса — обратно в мешок
		Sfx.play("pickup")
	elif Items.slot_of(me.inv[i]) == "use":
		game.eco("use", uid)
		Sfx.play("pickup")
	else:
		game.request_equip(uid)


func _on_equip_pressed(slot: String) -> void:
	if not trading and game.me.equip.has(slot):
		game.request_unequip(slot)


# ---------- обмен ----------

func _build_trade() -> void:
	var w := Kit.window("Обмен", func(): game.cancel_trade())
	trade_panel = w[0]
	var body: VBoxContainer = w[1]
	trade_title = w[2]
	trade_panel.anchor_left = 0.5
	trade_panel.anchor_right = 0.5
	trade_panel.offset_left = -250
	trade_panel.offset_right = -20
	trade_panel.offset_top = 70
	trade_panel.visible = false
	root.add_child(trade_panel)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	body.add_child(cols)
	var a := _trade_column(cols, "Ты отдаёшь", Icons.GIVE)
	give_grid = a[0]
	my_status = a[1]
	var b := _trade_column(cols, "Ты получаешь", Icons.TAKE)
	get_grid = b[0]
	their_status = b[1]
	body.add_child(Kit.divider())
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 6)
	body.add_child(btns)
	btns.add_child(Icons.mark(true, "Подтвердить", func(): game.confirm_trade()))
	btns.add_child(Icons.mark(false, "Отмена", func(): game.cancel_trade()))
	body.add_child(Icons.hint("Клик по вещи в сумке — положить / убрать.\nЛюбое изменение снимает подтверждения."))


func _trade_column(parent: Control, title: String, cell: Vector2i) -> Array:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	parent.add_child(col)
	col.add_child(Icons.chip(Items.icon_at(cell), title, "", Kit.DIM, 18, 9))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 0)
	g.add_theme_constant_override("v_separation", 0)
	col.add_child(g)
	for i in 8:
		g.add_child(ItemSlot.new())
	var st := Kit.label("…", 9)
	col.add_child(st)
	return [g, st]


func _fill(grid: GridContainer, items: Array) -> void:
	for i in grid.get_child_count():
		grid.get_child(i).set_item(items[i] if i < items.size() else null)


func open_trade(other_name: String) -> void:
	trading = true
	my_offer = []
	invite_panel.hide()
	trade_title.text = "Обмен · " + other_name
	trade_panel.show()
	inv_panel.show()
	Sfx.play("open")
	set_trade_state([], [], false, false)


func set_trade_state(mine: Array, theirs: Array, my_ok: bool, their_ok: bool) -> void:
	my_offer = []
	for it in mine:
		my_offer.append(it.uid)
	_fill(give_grid, mine)
	_fill(get_grid, theirs)
	my_status.text = "✔ ты готов" if my_ok else "ты думаешь…"
	their_status.text = "✔ партнёр готов" if their_ok else "партнёр думает…"
	my_status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.5) if my_ok else Kit.DIM)
	their_status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.5) if their_ok else Kit.DIM)
	refresh()


func close_trade(msg: String) -> void:
	trading = false
	my_offer = []
	trade_panel.hide()
	Sfx.play("confirm" if msg.contains("завершён") else "error")
	add_feed(msg, Kit.GOLD)
	refresh()


# ---------- приглашение и меню ----------

func _build_invite() -> void:
	invite_panel = PanelContainer.new()
	invite_panel.anchor_left = 0.5
	invite_panel.anchor_right = 0.5
	invite_panel.offset_left = -100
	invite_panel.offset_right = 100
	invite_panel.offset_top = 80
	invite_panel.visible = false
	root.add_child(invite_panel)
	var v := VBoxContainer.new()
	invite_panel.add_child(v)
	invite_label = Kit.label("", 9, Kit.GOLD)
	invite_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(invite_label)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	h.add_child(Icons.mark(true, "Принять", func(): _answer(true)))
	h.add_child(Icons.mark(false, "Отклонить", func(): _answer(false)))


func show_invite(from: int, from_name: String) -> void:
	invite_from = from
	invite_label.text = "%s предлагает обмен" % from_name
	invite_panel.show()
	Sfx.play("invite")


func _answer(accept: bool) -> void:
	invite_panel.hide()
	game.answer_trade(invite_from, accept)


func _build_menu() -> void:
	var w := Kit.window("Меню", toggle_menu)
	menu_panel = w[0]
	var body: VBoxContainer = w[1]
	menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	menu_panel.offset_left = -80
	menu_panel.offset_right = 80
	menu_panel.offset_top = -50
	menu_panel.visible = false
	root.add_child(menu_panel)
	body.add_child(Icons.button(Items.icon_at(Vector2i(2, 2)), "Продолжить", "", toggle_menu))
	var settings: Control = preload("res://scripts/settings_panel.gd").build(root)
	body.add_child(Icons.button(Items.icon_at(Vector2i(4, 10)), "Настройки", "", func():
		menu_panel.visible = false
		settings.visible = true))
	body.add_child(Icons.button(Items.icon_at(Icons.PORTAL), "Выйти в главное меню", "", func(): game.leave_game()))


func toggle_menu() -> void:
	menu_panel.visible = not menu_panel.visible
	Sfx.play("open" if menu_panel.visible else "close")
