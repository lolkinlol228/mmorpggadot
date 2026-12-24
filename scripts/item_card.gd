extends PanelContainer
## Карточка вещи: что это, что изменится, если надеть, и кнопки действий.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")
const Gifts := preload("res://scripts/gifts.gd")
const W := 144.0

signal act(what: String)

var game
var box: VBoxContainer
var buttons: VBoxContainer
var scroll: ScrollContainer
var stamp := ""


func build() -> void:
	add_theme_stylebox_override("panel", Kit.box("well", 5))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	add_child(v)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.x = W + 4
	v.add_child(scroll)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	buttons = VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 2)
	v.add_child(buttons)


## place: "inv" — в сумке, "equip" — надето, "res" — в мешке ресурсов.
func show_item(it, place: String, me: Dictionary) -> void:
	var now := str([hash(it), place, me.get("level", 1), me.get("stats", {}), hash(me.get("equip", {})), me.get("gift_state", {}).get("charm", "")])
	if now == stamp:
		return
	stamp = now
	for c in box.get_children() + buttons.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	scroll.scroll_vertical = 0
	if it == null:
		_empty()
		return
	_head(it)
	if place == "inv" and Items.slot_of(it) in Items.SLOTS:
		_changes(it, me)
	var lines := Items.tooltip(it).split("\n")
	for i in range(2, lines.size()):
		var color := Kit.TEXT
		if lines[i].begins_with("★") or lines[i].begins_with("Уникальный"):
			color = Items.SHINY_COLOR
		elif lines[i].begins_with("Найден") or lines[i].begins_with("Серийный"):
			color = Kit.DIM
		elif lines[i].begins_with("Цена: "):
			color = ItemSlot.PRICE
		elif lines[i].begins_with("Для класса"):
			color = Kit.OK if ItemSlot._fits_me(it) else Kit.RED
		_put(ItemSlot._line(lines[i], color, Items.slot_of(it)))
	_actions(it, place)


func _put(row: Control) -> void:
	box.add_child(row)
	var l = row if row is Label else (row.get_child(-1) if row.get_child_count() > 0 else null)
	if l is Label:
		Kit.wrap(l, 9, W - (0.0 if row is Label else 16.0))


func _empty() -> void:
	for text in ["Наведи на вещь: здесь появится всё о ней.", "Двойной щелчок сразу надевает или пьёт.", "Правый щелчок ставит замок: вещь не продашь и не выбросишь случайно.", "Зелёная стрелка: вещь лучше надетой."]:
		_put(Icons.hint(text))


func _head(it: Dictionary) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	box.add_child(h)
	var s = ItemSlot.new()
	s.quiet = true
	s.set_item(it)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(s)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var lines := Items.tooltip(it).split("\n")
	var name := Kit.label(lines[0], 11, Items.color(it))
	v.add_child(name)
	Kit.wrap(name, 11, W - 32)
	var kind := Kit.label(lines[1], 9, Kit.DIM)
	v.add_child(kind)
	Kit.wrap(kind, 9, W - 32)
	box.add_child(Kit.divider())


## [значок, подпись, было, стало, доля ли это]
static func compare(it: Dictionary, me: Dictionary) -> Array:
	var after := me.duplicate()
	after.equip = me.equip.duplicate()
	var slot := Items.slot_of(it)
	after.equip[slot] = it
	var out := []
	if slot == "weapon":
		var worn = me.equip.get("weapon")
		out.append([Icons.STAT.dmg, "Урон в сек.", Rules.gear_power(me, worn) if worn is Dictionary else 0.0, Rules.gear_power(me, it), false])
	else:
		out.append([Icons.STAT.dmg, "Урон", Rules.damage(me), Rules.damage(after), false])
	out.append([Icons.STAT.armor, "Броня", float(Rules.armor(me)), float(Rules.armor(after)), false])
	out.append([Vector2i(6, 0), "Здоровье", float(Rules.max_hp(me)), float(Rules.max_hp(after)), false])
	out.append([Vector2i(11, 3), "Крит", Rules.crit_chance(me), Rules.crit_chance(after), true])
	out.append([Vector2i(8, 0), "Умения", Rules.skill_power(me), Rules.skill_power(after), true])
	out.append([Vector2i(13, 3), "Бег", Rules.speed_mult(me), Rules.speed_mult(after), true])
	return out.filter(func(r): return absf(r[3] - r[2]) >= (0.005 if r[4] else 0.5))


func _changes(it: Dictionary, me: Dictionary) -> void:
	box.add_child(Kit.label("Если надеть", 9, Kit.GOLD))
	var rows := compare(it, me)
	if rows.is_empty():
		_put(Kit.label("Главные числа не изменятся", 9, Kit.DIM))
	for r in rows:
		var up: bool = r[3] > r[2]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 3)
		h.add_child(Kit.icon(r[0], 12))
		var name := Kit.label(r[1], 9, Kit.DIM)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(name)
		var k := 100.0 if r[4] else 1.0
		var tail := "%" if r[4] else ""
		h.add_child(Kit.label("%d → %d%s" % [roundi(r[2] * k), roundi(r[3] * k), tail], 9))
		var d := Kit.label("%+d%s" % [roundi(r[3] * k) - roundi(r[2] * k), tail], 9, Kit.OK if up else Kit.RED)
		d.custom_minimum_size.x = 26
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(d)
		box.add_child(h)
	box.add_child(Kit.divider())


func _actions(it: Dictionary, place: String) -> void:
	var slot := Items.slot_of(it)
	var base: Dictionary = Items.BASES.get(it.base, {})
	var word := ""
	if place == "equip":
		word = "Снять"
	elif place == "res":
		word = "Взять в сумку"
	elif slot in Items.SLOTS:
		word = "Надеть"
	elif slot == "material":
		word = "Убрать в мешок"
	elif slot == "use":
		word = "Изучить" if base.has("map") or base.has("teaches") else ("Выпить" if it.base == "potion" else "Использовать")
	if word != "":
		var b := Kit.primary(Kit.button(word, func(): act.emit("main")))
		b.custom_minimum_size.y = 20
		buttons.add_child(b)
	if place != "inv" or ItemSlot.Guard.kept(it):           # у подарка замок не открыть и бросить его нельзя
		return
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	buttons.add_child(h)
	var shut := ItemSlot.Guard.locked(it)
	var lock := Kit.button("Снять замок" if shut else "Замок", func(): act.emit("lock"))
	lock.tooltip_text = "Замок [правый щелчок]\nЗапертую вещь нельзя продать, разобрать или выбросить."
	var toss := Kit.button("Бросить", func(): act.emit("toss"))
	toss.tooltip_text = "Выбросить [Q]\nВещь упадёт на землю. Её может поднять друг."
	toss.disabled = shut
	for b in [lock, toss]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Kit.tight(b)
		h.add_child(b)
