extends Node
## Админка (F1, только у хоста): быстро проверить что угодно — уровни, класс, дары, предметы,
## материалы, рецепты, монеты, бессмертие, призыв врагов, телепорт. Всё уходит хосту командой h_admin.

const Kit := preload("res://scripts/ui_kit.gd")
const Gifts := preload("res://scripts/gifts.gd")

var game
var panel: PanelContainer
var target: OptionButton
var cls: OptionButton
var item_base: OptionButton
var item_rarity: OptionButton
var item_count: SpinBox
var mat: OptionButton
var mat_count: SpinBox
var gift: OptionButton
var enemy: OptionButton
var enemy_count: SpinBox
var _bases: Array = []
var _mats: Array = []
var _gifts: Array = []
var _enemies: Array = []


func build(parent: Control) -> void:
	var w := Kit.window("Админка (F1)", toggle)
	panel = w[0]
	var body: VBoxContainer = w[1]
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -338
	panel.offset_right = -6
	panel.offset_top = 14
	panel.offset_bottom = 340
	panel.visible = false
	parent.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(308, 270)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)

	_head(v, "Цель")
	target = OptionButton.new()
	v.add_child(target)

	_head(v, "Герой")
	_row(v, [["+1 уровень", func(): _send("level", {"n": 1})], ["+5 уровней", func(): _send("level", {"n": 5})],
		["−1 уровень", func(): _send("level", {"n": -1})]])
	_row(v, [["+10 очков", func(): _send("points", {"n": 10})], ["+1 зол.", func(): _send("coins", {"n": 200})],
		["+1 плат.", func(): _send("coins", {"n": 2000})]])
	_row(v, [["Вылечить всё", func(): _send("heal", {})], ["Бессмертие", func(): _send("god", {})],
		["Все рецепты", func(): _send("recipes_all", {})]])
	_row(v, [["Лучшие инструменты", func(): _send("tools_max", {})], ["Очистить сумку", func(): _send("clear_bag", {})],
		["Снять всё", func(): _send("strip", {})]])

	_head(v, "Класс")
	cls = OptionButton.new()
	for c in Rules.CLASSES:
		cls.add_item(Rules.CLASSES[c].name)
	_line(v, cls, "Сменить", func(): _send("class", {"cls": Rules.CLASSES.keys()[cls.selected]}))

	_head(v, "Предмет")
	item_base = OptionButton.new()
	for b in Items.BASES:
		if b != "coins":
			_bases.append(b)
			item_base.add_item("%s (%s)" % [Items.BASES[b].name, Items.SLOT_NAMES.get(Items.BASES[b].slot, Items.BASES[b].slot)])
	item_base.custom_minimum_size = Vector2(280, 0)
	v.add_child(item_base)
	item_rarity = OptionButton.new()
	for r in Items.RARITY_NAMES:
		item_rarity.add_item(r)
	var ilvl := _spin(1, 99, 1)
	_line(v, Kit.label("Уровень выдаваемой вещи"), "", Callable(), ilvl)
	item_count = _spin(1, 999, 1)
	_line(v, item_rarity, "", Callable(), item_count)
	v.add_child(Kit.button("Выдать предмет", func(): _send("give", {"base": _bases[item_base.selected],
		"level": int(ilvl.value), "rarity": item_rarity.selected, "count": int(item_count.value)})))

	v.add_child(Kit.button("Забрать из сумки по типу и редкости", func(): _send("take", {"base":_bases[item_base.selected], "rarity":item_rarity.selected, "count":int(item_count.value)})))
	_head(v, "Вложенные очки · без бонусов расы и класса")
	var attr := OptionButton.new()
	for k in Rules.STATS:
		attr.add_item(Rules.STAT_NAMES[k])
	var value := _spin(0, 300, 0)
	_line(v, attr, "Задать", func(): _send("stat", {"key":Rules.STATS[attr.selected],"n":int(value.value)}), value)
	_row(v, [["Ранги 5", func(): _send("ranks", {"maxed":true})], ["Ранги 1", func(): _send("ranks", {"maxed":false})]])
	_row(v, [["−10 очков", func(): _send("points", {"n":-10})], ["−1 зол.", func(): _send("coins", {"n":-200})], ["−1 плат.", func(): _send("coins", {"n":-2000})]])
	_head(v, "Материалы")
	mat = OptionButton.new()
	var names: Dictionary = preload("res://scripts/host_professions.gd").NAMES   # интерфейс строится раньше хоста
	for m in names:
		_mats.append(m)
		mat.add_item(str(names[m]))
	mat_count = _spin(1, 999, 10)
	_line(v, mat, "", Callable(), mat_count)
	_row(v, [["Выдать", func(): _send("mat", {"key": _mats[mat.selected], "n": int(mat_count.value)})],
		["Забрать", func(): _send("mat", {"key":_mats[mat.selected], "n":-int(mat_count.value)})],
		["Всех по 20", func(): _send("mat", {"key": "*", "n": 20})]])

	_head(v, "Дары судьбы")
	gift = OptionButton.new()
	for g in Gifts.all():
		_gifts.append(str(g.id))
		gift.add_item("%s · %s" % [g.name, Gifts.RARITY_NAMES[g.rarity]])
	gift.custom_minimum_size = Vector2(280, 0)
	v.add_child(gift)
	_row(v, [["Добавить дар", func(): _send("gift_add", {"id": _gifts[gift.selected]})],
		["Убрать все дары", func(): _send("gift_clear", {})]])

	_head(v, "Мир")
	_row(v, [["На перевал", func(): _send("teleport", {"pos":Vector2(2050,1340)})], ["К воротам", func(): _send("teleport", {"pos":Vector2(1240,1690)})]])
	enemy = OptionButton.new()
	for k in Items.ENEMIES:
		_enemies.append(k)
		enemy.add_item(str(Items.ENEMIES[k].name))
	enemy_count = _spin(1, 20, 1)
	_line(v, enemy, "", Callable(), enemy_count)
	_row(v, [["Призвать у курсора", func(): _send("spawn", {"kind": _enemies[enemy.selected], "n": int(enemy_count.value),
		"pos": game.get_global_mouse_position()})], ["Убить всех рядом", func(): _send("kill_near", {})]])
	_row(v, [["Слизень", func(): _send("event", {"kind": "gold"})], ["Звезда", func(): _send("event", {"kind": "star"})], ["Набег", func(): _send("event", {"kind": "pier"})]])
	v.add_child(Kit.button("Телепорт к курсору", func(): _send("teleport", {"pos": game.get_global_mouse_position()})))


func _head(v: VBoxContainer, text: String) -> void:
	v.add_child(Kit.divider())
	v.add_child(Kit.label(text, 9, Kit.GOLD))


func _row(v: VBoxContainer, buttons: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	for b in buttons:
		var btn := Kit.button(b[0], b[1])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(btn)
	v.add_child(h)


func _line(v: VBoxContainer, first: Control, caption: String, cb: Callable, extra: Control = null) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(first)
	if extra:
		h.add_child(extra)
	if caption != "":
		h.add_child(Kit.button(caption, cb))
	v.add_child(h)


func _spin(lo: int, hi: int, value: int) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.value = value
	s.custom_minimum_size = Vector2(64, 0)
	return s


func toggle() -> void:
	if not game.is_host:
		game.ui.add_feed("Админка доступна только хосту.", game.GREY)
		return
	panel.visible = not panel.visible
	if panel.visible:
		_fill_targets()


func _fill_targets() -> void:
	var keep := target.get_selected_id()
	target.clear()
	for pid in game.host.players:
		target.add_item("%s%s" % [game.host.players[pid].name, " (я)" if pid == game.my_id else ""], pid)
	if keep >= 0 and target.get_item_index(keep) >= 0:
		target.select(target.get_item_index(keep))


func _send(op: String, a: Dictionary) -> void:
	if target.item_count > 0:
		a.t = target.get_selected_id()
	game._to_host("h_admin", [op, a])
