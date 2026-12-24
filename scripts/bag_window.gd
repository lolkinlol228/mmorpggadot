extends Node
## Снаряжение (I): кукла и числа героя, сумка с фильтром, мешки ресурсов и трофеев, карточка вещи.
## Рядом с лавкой, хранилищем и обменом остаётся только сумка: щелчок по вещи сразу продаёт, кладёт или предлагает её.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")
const DollView := preload("res://scripts/doll_view.gd")
const ItemCard := preload("res://scripts/item_card.gd")
const GatherTools := preload("res://scripts/gather_tools.gd")
const Skill := preload("res://scripts/gather_skill.gd")
const Guide := preload("res://scripts/item_guide.gd")
const FILTERS := [["all", "Всё"], ["weapon", "Оружие"], ["armor", "Броня"], ["other", "Прочее"]]
const SPOTS := {"head": Vector2(50, 2), "weapon": Vector2(2, 48), "body": Vector2(98, 48), "feet": Vector2(50, 96), "offhand": Vector2(98, 96), "back": Vector2(2, 2), "neck": Vector2(98, 2)}
const NARROW := 238.0

var wallet: HBoxContainer        # монеты: видны рядом с лавкой
var game
var ui
var panel: PanelContainer
var left: Control
var card
var doll
var equip_slots := {}
var inv_slots: Array = []
var inv_grid: GridContainer
var res_grid: GridContainer
var pouch_grid: GridContainer    # мешок трофеев: части реликвий и находки
var pouch_slots: Array = []
var cells := []                   # ячейка сумки → место вещи в общем списке
var pouch_cells := []             # то же для мешка трофеев
var low := "res"                 # какой мешок открыт внизу
var low_buttons := {}
var res_slots: Array = []
var res_keys: Array = []
var numbers := {}
var tool_cells := {}              # инструмент -> [ячейка, значок с числом, полоска]
var space: Label
var who: Label
var filter := "all"
var filter_buttons := {}
var picked := []                   # [место, ключ]: выбранная вещь
var hovered := []
var side := false


func build(parent: Control) -> void:
	var w := Kit.page()
	panel = w[0]
	parent.add_child(panel)
	left = VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	w[1].add_child(left)
	_build_doll()
	_build_bag(w[1])
	card = ItemCard.new()
	card.game = game
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w[1].add_child(card)
	card.build()
	card.act.connect(_act)
	panel.visibility_changed.connect(func():
		if panel.visible:
			_open())


func _build_doll() -> void:
	var well := Kit.well(3)
	left.add_child(well)
	var paper := Control.new()
	paper.custom_minimum_size = Vector2(126, 124)
	well.add_child(paper)
	doll = DollView.new()
	doll.position = Vector2(31, 26)
	paper.add_child(doll)
	for slot in Items.SLOTS:
		var s = ItemSlot.new()
		s.placeholder = Items.icon_at(Items.SLOT_ICONS[slot])
		s.position = SPOTS[slot]
		s.clicked.connect(func():
			if side:
				_take_off(slot)
			else:
				_pick(["equip", slot]))
		s.activated.connect(_take_off.bind(slot))
		s.pointed.connect(_point.bind(["equip", slot]))
		paper.add_child(s)
		equip_slots[slot] = s
	who = Kit.label("", 9, Kit.GOLD)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(who)
	var stats := Kit.well(5)
	stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(stats)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 0)
	stats.add_child(g)
	for d in [["dmg", Icons.STAT.dmg, "Урон"], ["armor", Icons.STAT.armor, "Броня"], ["hp", Vector2i(6, 0), "Здоровье"], ["crit", Vector2i(11, 3), "Крит"], ["skill", Vector2i(8, 0), "Умения"], ["speed", Vector2i(13, 3), "Бег"]]:
		var v := VBoxContainer.new()
		v.custom_minimum_size.x = 57
		v.add_theme_constant_override("separation", -4)
		v.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_child(Icons.chip(Items.icon_at(d[1]), d[2], "", Kit.DIM, 12, 9))
		var n := Kit.label("0", 18, Kit.TEXT)
		v.add_child(n)
		g.add_child(v)
		numbers[d[0]] = n


func _build_bag(body: Control) -> void:
	var mid := VBoxContainer.new()
	mid.custom_minimum_size.x = 218
	mid.add_theme_constant_override("separation", 3)
	body.add_child(mid)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 2)
	mid.add_child(tabs)
	for f in FILTERS:
		var b := Kit.button(f[1], _filter.bind(f[0]))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
		filter_buttons[f[0]] = b
	inv_grid = _grid()
	mid.add_child(_scrolled(inv_grid, 104))
	var tools := HBoxContainer.new()
	mid.add_child(tools)
	var sort := Kit.button("Разложить", func(): game.eco("sort"))
	sort.tooltip_text = "Разложить сумку\nСначала зелья и свитки, потом оружие, броня и ресурсы. Лучшее впереди."
	tools.add_child(sort)
	space = Kit.label("", 9, Kit.DIM)
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tools.add_child(space)
	mid.add_child(Kit.divider())
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 2)
	mid.add_child(head)
	for d in [["res", Items.icon_at(Vector2i(6, 12)), "Мешок ресурсов\nСобирай у источников [E]. Для ремесла ресурсы берутся прямо отсюда.\nВзять стопку в сумку нужно только для обмена, рынка или продажи."],
			["pouch", Items.icon({"base": "wolf_fang", "rarity": 0}), "Мешок трофеев\nЧасти реликвий и редкие находки. Места в сумке не занимают.\nГорн берёт их прямо отсюда."]]:
		var b := Icons.button(d[1], " ", d[2], _open_low.bind(d[0]), true, 14)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(b)
		low_buttons[d[0]] = b
	res_grid = _grid()
	pouch_grid = _grid()
	for g in [res_grid, pouch_grid]:
		var s := _scrolled(g, 52)
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mid.add_child(s)
	_build_tools(mid)
	wallet = HBoxContainer.new()
	wallet.alignment = BoxContainer.ALIGNMENT_END
	mid.add_child(wallet)
	_fill_slots(inv_slots, inv_grid, cells, Items.MAX_INV)
	_filter("all")
	_open_low(low)


## Инструменты добычи: значок, уровень навыка, полоска до следующего.
func _build_tools(mid: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	mid.add_child(row)
	for tool in GatherTools.TOOLS:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 1)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		var chip := Icons.chip(GatherTools.icon(tool, 1), " ", "", Kit.TEXT, 20, 9)
		cell.add_child(chip)
		var bar := Kit.bar(56, 6, Kit.GOLD)
		cell.add_child(bar[0])
		row.add_child(cell)
		tool_cells[tool] = [cell, chip, bar]


func _show_tools(me: Dictionary) -> void:
	for tool in tool_cells:
		var c: Array = tool_cells[tool]
		c[0].tooltip_text = Skill.words(me, tool)
		c[1].get_child(0).texture = GatherTools.icon(tool, GatherTools.tier(me, tool))
		c[1].get_child(1).text = "%s\nур. %d" % [GatherTools.TOOLS[tool].name, Skill.level(me, tool)]
		c[2][1].size.x = c[2][2] * Skill.share(me, tool)


func _open_low(id: String) -> void:
	low = id
	for k in low_buttons:
		low_buttons[k].set_pressed_no_signal(k == id)
	res_grid.get_parent().visible = id == "res"
	pouch_grid.get_parent().visible = id == "pouch"


func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 8
	g.add_theme_constant_override("h_separation", 0)
	g.add_theme_constant_override("v_separation", 0)
	return g


func _scrolled(grid: Control, height: float) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.custom_minimum_size.y = height
	s.add_child(grid)
	return s


## Ячеек больше у героев с увеличенной сумкой.
func _fill_slots(slots: Array, grid: Control, places: Array, capacity: int) -> void:
	while slots.size() < capacity:
		var n := slots.size()
		var at := func() -> int: return places[n] if n < places.size() else game.me.inv.size()
		var s = ItemSlot.new()
		s.clicked.connect(func(): _on_item(at.call()))
		s.activated.connect(func(): _use(at.call()))
		s.alt_clicked.connect(func(): _send("lock", at.call()))
		s.tossed.connect(func(): _send("toss", at.call()))
		s.pointed.connect(func(on): _point(on, ["inv", _uid(at.call())]))
		grid.add_child(s)
		slots.append(s)


func _uid(i: int) -> String:
	return str(game.me.inv[i].uid) if i < game.me.get("inv", []).size() else ""


# ---------- открытие и обновление ----------

func toggle() -> void:
	if ui.trading:
		panel.show()
		return
	panel.visible = not panel.visible
	Sfx.play("open" if panel.visible else "close")
	refresh(game.me)


## При открытии карточка сразу показывает вещь, которая лучше надетой.
func _open() -> void:
	hovered = []
	picked = []
	for it in game.me.get("inv", []):
		if Rules.is_upgrade(game.me, it):
			picked = ["inv", it.uid]
			break
	refresh(game.me)


func layout() -> void:
	side = ui.pages != null and ui.pages.beside()
	left.visible = not side
	card.visible = not side
	wallet.visible = side
	var wide: float = NARROW if side else Kit.PAGE.size.x
	panel.custom_minimum_size = Vector2(wide, Kit.PAGE.size.y)
	panel.position = Vector2(640 - 8 - wide if side else Kit.PAGE.position.x, Kit.PAGE.position.y)
	panel.size = panel.custom_minimum_size


func refresh(me: Dictionary) -> void:
	if me.is_empty() or not panel.visible:
		return
	layout()
	Icons.money(int(me.get("coins", 0)), wallet, 14)
	wallet.add_child(Kit.label("Твои монеты", 9, Kit.DIM))
	wallet.move_child(wallet.get_child(-1), 0)
	doll.look = me.get("look", {})
	doll.equip = me.equip
	who.text = "%s · %s · %d ур." % [Rules.class_of(me).name, Rules.race_of(me).name, int(me.level)]
	numbers.dmg.text = "%.0f" % Rules.damage(me)
	numbers.armor.text = str(Rules.armor(me))
	numbers.hp.text = str(int(me.max_hp))
	numbers.crit.text = "%d%%" % roundi(Rules.crit_chance(me) * 100.0)
	numbers.skill.text = "%+d%%" % roundi((Rules.skill_power(me) + Rules.Gifts.mod(me, "skill_dmg")) * 100.0)
	numbers.speed.text = "%+d%%" % roundi((Rules.speed_mult(me) - 1.0) * 100.0)
	numbers.skill.get_parent().tooltip_text = "Умения\nПрибавка к урону умений. Растёт от интеллекта и даров."
	numbers.speed.get_parent().tooltip_text = "Бег\nПрибавка к скорости. Растёт от скорости и даров."
	for key in ["dmg", "armor"]:
		numbers[key].get_parent().tooltip_text = Guide.stat(key, me)
	numbers.hp.get_parent().tooltip_text = "Здоровье\nРастёт от живучести, уровня и даров."
	numbers.crit.get_parent().tooltip_text = "Крит\nШанс нанести усиленный удар. Растёт от ловкости и удачи."
	for slot in equip_slots:
		equip_slots[slot].quiet = not side
		equip_slots[slot].set_item(me.equip.get(slot))
		if equip_slots[slot].item == null:
			equip_slots[slot].tooltip_text = "%s\nПока пусто." % Items.SLOT_NAMES[slot]
	_show_items(me)
	_show_resources(me)
	_show_tools(me)
	_show_card()


func _show_items(me: Dictionary) -> void:
	cells.clear()
	pouch_cells.clear()
	for i in me.inv.size():
		(pouch_cells if Items.is_trophy(me.inv[i]) else cells).append(i)
	var capacity := Items.bag_capacity(me)
	var used := Items.bag_used(me.inv)
	_show_slots(me, inv_slots, inv_grid, cells, maxi(cells.size(), capacity), filter)
	_show_slots(me, pouch_slots, pouch_grid, pouch_cells, maxi(16, pouch_cells.size()), "all")
	space.text = "Занято %d из %d" % [used, capacity]
	space.add_theme_color_override("font_color", Kit.RED if used >= capacity else Kit.DIM)
	low_buttons.pouch.text = "Трофеи %d / %d" % [pouch_cells.size(), Items.POUCH]


func _show_slots(me: Dictionary, slots: Array, grid: Control, places: Array, capacity: int, only: String) -> void:
	_fill_slots(slots, grid, places, capacity)
	for i in slots.size():
		var it = me.inv[places[i]] if i < places.size() else null
		slots[i].visible = i < capacity and (only == "all" or (it != null and _fits(it)))
		slots[i].quiet = not side
		slots[i].picked = not side and it != null and picked == ["inv", it.uid]
		slots[i].set_item(it, it is Dictionary and ui.my_offer.has(it.uid))


## Мешок ресурсов: каждый материал — ячейка со значком и числом.
func _show_resources(me: Dictionary) -> void:
	var stock: Dictionary = me.get("materials", {})
	res_keys = []
	var total := 0
	for k in stock:
		if int(stock[k]) > 0 and Items.BASES.has(k):
			res_keys.append(k)
			total += int(stock[k])
	while res_slots.size() < res_keys.size():
		var i := res_slots.size()
		var s = ItemSlot.new()
		s.clicked.connect(func():
			if side:
				_unpack(i)
			else:
				_pick(["res", res_keys[i]]))
		s.activated.connect(_unpack.bind(i))
		s.pointed.connect(func(on): _point(on, ["res", res_keys[i] if i < res_keys.size() else ""]))
		res_grid.add_child(s)
		res_slots.append(s)
	for i in res_slots.size():
		res_slots[i].visible = i < res_keys.size()
		if i < res_keys.size():
			res_slots[i].quiet = not side
			res_slots[i].picked = not side and picked == ["res", res_keys[i]]
			res_slots[i].set_item(_resource(res_keys[i], int(stock[res_keys[i]])))
	low_buttons.res.text = "Ресурсы %d / %d" % [total, floori(150 * Rules.Gifts.factor(me, "carry"))]


func _resource(key: String, count: int) -> Dictionary:
	return {"uid": "res:" + key, "base": key, "rarity": 0, "shiny": false, "dmg": 0, "armor": 0, "finder": "", "found": "", "serial": 0, "count": count}


func _fits(it: Dictionary) -> bool:
	var slot := Items.slot_of(it)
	match filter:
		"weapon": return slot in ["weapon", "offhand"]
		"armor": return slot in Items.SLOTS and slot not in ["weapon", "offhand"]
		"other": return slot not in Items.SLOTS
	return true


func _filter(id: String) -> void:
	filter = id
	for f in filter_buttons:
		filter_buttons[f].set_pressed_no_signal(f == id)
	if game != null and not game.me.is_empty():
		refresh(game.me)


# ---------- карточка ----------

func _pick(what: Array) -> void:
	picked = what
	Sfx.play("toggle")
	refresh(game.me)


func _point(on: bool, what: Array) -> void:
	if on:
		hovered = what
	elif hovered == what:
		hovered = []
	_show_card()


func _find(what: Array):
	if what.size() < 2:
		return null
	match what[0]:
		"equip":
			return game.me.equip.get(what[1])
		"res":
			var n := int(game.me.get("materials", {}).get(what[1], 0))
			return _resource(what[1], n) if n > 0 else null
	for it in game.me.inv:
		if it.uid == what[1]:
			return it
	return null


func _show_card() -> void:
	if side or game.me.is_empty():
		return
	for what in [hovered, picked]:
		var it = _find(what)
		if it is Dictionary and not it.is_empty():
			card.show_item(it, what[0], game.me)
			return
	card.show_item(null, "", game.me)


## Кнопки карточки действуют на выбранную вещь.
func _act(what: String) -> void:
	var it = _find(picked)
	if not it is Dictionary:
		return
	if what in ["lock", "toss"]:
		game.eco(what, it.uid)
		Sfx.play("toggle")
	elif picked[0] == "equip":
		_take_off(picked[1])
	elif picked[0] == "res":
		game.eco("unpack", picked[1])
		Sfx.play("pickup")
	else:
		_apply(it)


# ---------- щелчки ----------

func _on_item(i: int) -> void:
	if i >= game.me.inv.size():
		return
	var it: Dictionary = game.me.inv[i]
	if ui.trading:
		ui.offer(it)
	elif side:
		ui.shop.bag_click(it)
	else:
		_pick(["inv", it.uid])


func _use(i: int) -> void:
	if side:
		_on_item(i)
	elif i < game.me.inv.size():
		_apply(game.me.inv[i])


func _apply(it: Dictionary) -> void:
	match Items.slot_of(it):
		"material":
			game.eco("pack", it.uid)                       # стопку ресурса — обратно в мешок
			Sfx.play("pickup")
		"use":
			game.eco("use", it.uid)
			Sfx.play("pickup")
		_:
			game.request_equip(it.uid)


func _take_off(slot: String) -> void:
	if not ui.trading and game.me.equip.has(slot):
		game.request_unequip(slot)


func _unpack(i: int) -> void:
	if i < res_keys.size():
		game.eco("unpack", str(res_keys[i]))
		Sfx.play("pickup")


func _send(op: String, i: int) -> void:
	if i < game.me.inv.size() and not ui.trading:
		game.eco(op, game.me.inv[i].uid)
		Sfx.play("toggle")
