extends CanvasLayer
## Окна интерфейса: сумка с куклой, обмен, приглашение, меню. HUD — в hud.gd.
## Внешний API (refresh, add_feed, open_trade…) используется из game.gd.

const Kit := preload("res://scripts/ui_kit.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")
const Hud := preload("res://scripts/hud.gd")
const UiShop := preload("res://scripts/ui_shop.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const CharWindow := preload("res://scripts/char_window.gd")

var game
var root: Control
var hud
var bag                          # снаряжение (I)
var pages                        # вкладки большого окна
var inv_panel: PanelContainer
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
var market
var shop                         # окна хранилища/лавки/доски/разговора
var trading := false
var charwin                      # окно героя (C)
var admin                        # админка (F1, только хост)
var skillwin                     # окно «Умения» (K)
var bookwin                      # книга врагов (B)
var story                        # листок со сценой сюжета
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
	bag = preload("res://scripts/bag_window.gd").new()
	bag.game = game
	bag.ui = self
	add_child(bag)
	bag.build(root)
	inv_panel = bag.panel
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
	pages = preload("res://scripts/pages.gd").new()
	pages.game = game
	pages.ui = self
	root.add_child(pages)
	root.move_child(pages, 0)                      # вкладки и рамка карты — под страницами
	pages.build()
	root.move_child(hud, 1)
	admin = preload("res://scripts/admin_panel.gd").new()
	admin.game = game
	add_child(admin)
	admin.build(root)
	adventure_panel.game = game
	add_child(adventure_panel)
	adventure_panel.build(root)
	story = preload("res://scripts/story_card.gd").new()
	story.ui = self
	root.add_child(story)
	story.build()
	var voice := preload("res://scripts/boss_voice.gd").new()
	voice.game = game
	root.add_child(voice)
	voice.build()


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
	pages.update_tabs()
	bag.refresh(me)
	shop.refresh()
	market.refresh_inventory()
	adventure_panel.refresh()


func add_feed(text: String, color: Color) -> void:
	hud.add_line(text, color)


func is_typing() -> bool:
	return hud.is_typing() or (market != null and market.is_typing())


func open_chat() -> void:
	hud.open_chat()


func close_panels() -> void:
	if adventure_panel.panel.visible:
		adventure_panel.close()
		return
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

func toggle_inventory() -> void:
	bag.toggle()


## Положить вещь в обмен или убрать оттуда.
func offer(it: Dictionary) -> void:
	if my_offer.has(it.uid):
		my_offer.erase(it.uid)
	elif ItemSlot.Guard.locked(it):
		add_feed(ItemSlot.Guard.refuse(it), Color(1, 0.84, 0.45))
	elif my_offer.size() < 8:
		my_offer.append(it.uid)
	Sfx.play("toggle")
	game.send_trade_offer(my_offer)
	refresh()


# ---------- обмен ----------

func _build_trade() -> void:
	var w := Kit.window("Обмен", func(): game.cancel_trade())
	trade_panel = w[0]
	var body: VBoxContainer = w[1]
	trade_title = w[2]
	Kit.place(trade_panel, Kit.LEFT)
	trade_panel.visible = false
	root.add_child(trade_panel)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 6)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	var a := _trade_column(cols, "Ты отдаёшь", Icons.GIVE)
	give_grid = a[0]
	my_status = a[1]
	var b := _trade_column(cols, "Ты получаешь", Icons.TAKE)
	get_grid = b[0]
	their_status = b[1]
	body.add_child(Icons.hint("Клик по вещи в сумке кладёт её на стол или убирает.\nПосле любой перемены подтверждать нужно заново."))
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 6)
	body.add_child(btns)
	btns.add_child(Kit.primary(Kit.button("Подтвердить", func(): game.confirm_trade())))
	btns.add_child(Icons.mark(false, "Отмена", func(): game.cancel_trade()))


func _trade_column(parent: Control, title: String, cell: Vector2i) -> Array:
	var side := Kit.well(8)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(side)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	side.add_child(col)
	col.add_child(Icons.chip(Items.icon_at(cell), title, "", Kit.DIM, 18, 9))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 0)
	g.add_theme_constant_override("v_separation", 0)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
	pages.clear()
	adventure_panel.close()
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
	my_status.text = "✓ ты готов" if my_ok else "ты думаешь…"
	their_status.text = "✓ партнёр готов" if their_ok else "партнёр думает…"
	my_status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.5) if my_ok else Kit.DIM)
	their_status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.5) if their_ok else Kit.DIM)
	refresh()


func close_trade(msg: String) -> void:
	trading = false
	my_offer = []
	trade_panel.hide()
	inv_panel.hide()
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
	h.add_child(Kit.primary(Kit.button("Принять", func(): _answer(true))))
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
	menu_panel = preload("res://scripts/pause_menu.gd").build(self)


## Открыто ли меню, настройки или список клавиш.
func menu_open() -> bool:
	return menu_panel != null and (menu_panel.visible or menu_panel.get_meta("parts").any(func(w): return w.visible))


func toggle_menu() -> void:
	for w in menu_panel.get_meta("parts"):
		if w.visible:                              # из настроек Esc возвращает в меню
			w.hide()
			menu_panel.show()
			Sfx.play("close")
			return
	menu_panel.visible = not menu_panel.visible
	Sfx.play("open" if menu_panel.visible else "close")
