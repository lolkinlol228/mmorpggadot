extends RefCounted
## Вкладка «Улучшение»: ряд надетых вещей → усиление и бонусы выбранной. Значок, короткая подпись и число; подробности — в подсказках.
## Цены и прибавку считает gear_work.gd — те же, что у хоста.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const Guide := preload("res://scripts/item_guide.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")
const GearWork := preload("res://scripts/gear_work.gd")
const Professions := preload("res://scripts/host_professions.gd")
const BRIGHT := Color(0.6, 1.0, 0.6)

var shop                 # workshop_page.gd: owner, mat()
var slot := "weapon"
var old := ""            # бонус, который меняем
var fresh := ""          # выбранная замена
var uid := ""


func build(p: Dictionary) -> void:
	var worn := Items.SLOTS.filter(func(s): return p.equip.get(s) is Dictionary and not p.equip[s].is_empty())
	if worn.is_empty():
		shop.owner.rows.add_child(Icons.chip(Items.icon_at(Vector2i(5, 7)), "Надень вещь", "", Kit.GOLD, 24))
		return
	if slot not in worn:
		slot = worn[0]
	var it: Dictionary = p.equip[slot]
	if uid != it.uid or old not in it.get("affixes", []) or fresh in it.get("affixes", []):
		old = ""
		fresh = ""
		uid = it.uid
	var material: String = Professions.salvage_yield(it)[0]
	if old != "":                      # замена бонуса — отдельный экран, чтобы ничего не отвлекало
		_swap(p, it, GearWork.price(material, 0, true, int(it.rarity)))
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	for s in worn:
		var cell := ItemSlot.new()
		cell.custom_minimum_size = Vector2(34, 34)
		cell.set_item(p.equip[s], s == slot)
		cell.clicked.connect(func():
			Sfx.play("click")
			slot = s
			shop.owner.refresh())
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		cell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(cell)
		var under := Kit.label(Items.SLOT_NAMES[s], 9, Kit.GOLD if s == slot else Kit.DIM)
		under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(under)
		row.add_child(col)
	shop.owner.rows.add_child(row)
	if ItemSlot.Guard.kept(it):
		shop.owner.rows.add_child(Icons.chip(Items.icon(it), Items.display_name(it), ItemSlot.Guard.KEEP, Items.color(it), 20, 11))
		shop.owner.rows.add_child(Kit.label("Это подарок. Горн его не переделывает.", 9, Kit.DIM))
		return
	_power(p, it, material)
	_fixed(it)
	if not it.get("affixes", []).is_empty():
		_bonuses(p, it)


func _power(p: Dictionary, it: Dictionary, material: String) -> void:
	var rank := int(it.get("temper", 0))
	var stat: String = GearWork.stat_of(slot)
	var now := int(it[stat])
	var cost := GearWork.price(material, rank, false, int(it.rarity))
	var v := _block()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	h.add_child(Icons.chip(Items.icon_at(Icons.STAT[stat]), "%s %d" % ["Урон" if stat == "dmg" else "Броня", now], Guide.stat(stat, p), Kit.TEXT, 20, 14))
	if not cost.is_empty():
		h.add_child(Kit.label("→ %d" % (now + GearWork.gain(it, slot)), 14, BRIGHT))
	var steps := HBoxContainer.new()
	steps.add_theme_constant_override("separation", 0)
	steps.tooltip_text = "Усиление %d из %d\nКаждая ступень добавляет около 6%%. Неудач не бывает." % [rank, GearWork.LIMIT]
	steps.add_child(Kit.label("Усиление %d/%d" % [rank, GearWork.LIMIT], 9, Kit.DIM))
	steps.mouse_filter = Control.MOUSE_FILTER_PASS
	steps.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	for i in GearWork.LIMIT:
		var arrow := Icons.picture(Items.icon_at(Icons.UP), 16)
		arrow.modulate = Color.WHITE if i < rank else Color(0.35, 0.35, 0.42, 0.7)
		steps.add_child(arrow)
	h.add_child(steps)
	if cost.is_empty():
		return
	var foot := _cost(p, cost)
	var ok := GearWork.enough(p, cost)
	foot.add_child(_main(Icons.button(Items.icon_at(Icons.ANVIL), "Усилить", "Усилить\n" + ("Материалы спишутся сразу, вещь станет сильнее навсегда." if ok else "Не хватает материалов."),
		func(): shop.owner.game.adventure("smith", GearWork.request(it, slot)), ok, 20)))
	v.add_child(foot)


func _bonuses(p: Dictionary, it: Dictionary) -> void:
	var v := _block()
	v.add_child(Kit.label("Бонусы вещи", 9, Kit.GOLD))
	v.add_child(_list(it.affixes.filter(func(k): return GearWork.Affixes.TIER[k] < 2), "", "\nНажми, чтобы поменять на другой", func(key):
		old = key
		fresh = ""
		shop.owner.refresh()))
	var was: Array = it.get("was", [])
	if was.size() == 2:
		v.add_child(Icons.button(Items.icon_at(Icons.BACK), "Вернуть: " + _effect(was[0]), "Вернуть прежний бонус\nЦена как у обычной замены. Уйдёт: " + _effect(was[1]),
			func():
				old = was[1]                               # откроется экран замены: видно цену, ничего не спишется само
				fresh = was[0]
				shop.owner.refresh(), was[1] in it.affixes and was[0] not in it.affixes, 14))
	else:
		v.add_child(Kit.label("Нажми на бонус, чтобы поменять его на другой.", 9, Kit.DIM))


## То, что делает вещь особенной. Видно, но заменить нельзя: случайно испортить редкую вещь невозможно.
func _fixed(it: Dictionary) -> void:
	var rows := []
	for g in Items.BASES[it.base].get("grants", []):
		var gift: Dictionary = preload("res://scripts/gifts.gd").get_gift(g)
		rows.append([Items.icon(it), str(gift.get("name", g)), str(gift.get("desc", ""))])
	if GearWork.Affixes.signature(it, slot, Items.BASES):
		rows.append([Items.icon_at(Icons.SIGNATURE[slot]), str(GearWork.Affixes.SIGNATURE[slot]), ""])
	for key in it.affixes.filter(func(k): return GearWork.Affixes.TIER[k] == 2):
		rows.append([Items.icon_at(Icons.AFFIX[key]), str(GearWork.Affixes.DETAILS[key]) + " · Уникальное", "Две вещи с ним работают как одна", GearWork.Affixes.TIER_COLORS[2]])
	if rows.is_empty():
		return
	var v := _block()
	v.add_child(Kit.label("Особое · всегда остаётся с вещью", 9, Items.SHINY_COLOR))
	for r in rows:
		v.add_child(Icons.chip(r[0], r[1], r[1] + ("\n" + r[2] if r[2] != "" else "") + "\nЭто нельзя заменить.", r[3] if r.size() > 3 else Kit.TEXT, 14, 9))


## Отдельный экран замены: что уйдёт → что придёт, ниже выбор и цена.
func _swap(p: Dictionary, it: Dictionary, cost: Dictionary) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(Icons.button(Items.icon_at(Icons.BACK), "Назад", "Назад\nНичего не потратится.", func():
		old = ""
		fresh = ""
		shop.owner.refresh(), true, 14))
	head.add_child(Icons.picture(Items.icon(it), 18))
	head.add_child(Kit.label("%s: замена бонуса" % Items.display_name(it), 9, Items.color(it)))
	shop.owner.rows.add_child(head)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 5)
	pair.add_child(_side("Сейчас", old, Kit.RED))
	pair.add_child(Kit.label("→", 14, Kit.GOLD))
	pair.add_child(_side("Станет", fresh, BRIGHT))
	shop.owner.rows.add_child(pair)
	var v := _block()
	v.add_child(Kit.label("Выбери новый бонус", 9, Kit.GOLD))
	v.add_child(Kit.label("Только той же редкости или проще", 9, Kit.DIM))
	v.add_child(_list(GearWork.Affixes.DETAILS.keys().filter(func(k): return k == fresh or GearWork.Affixes.can_swap(it, old, k)), fresh, "", func(key):
		fresh = key
		shop.owner.refresh()))
	var ok := GearWork.enough(p, cost)
	var why := "Сначала выбери новый бонус." if fresh == "" else ("Материалы спишутся сразу. Вернуть старый бонус можно за ту же цену." if ok else "Не хватает материалов.")
	var foot := _cost(p, cost)
	foot.add_child(Kit.label("Цена", 9, Kit.GOLD))
	foot.move_child(foot.get_child(-1), 0)
	foot.add_child(_main(Icons.button(Items.icon_at(Icons.SWAP), "Заменить", "Заменить\n" + why,
		func(): shop.owner.game.adventure("smith", GearWork.request(it, slot, old, fresh)), ok and fresh != "", 14)))
	foot.add_child(Control.new())
	shop.owner.rows.add_child(foot)


## Половина сравнения «Сейчас → Станет»: крупный значок и действие бонуса словами.
func _side(title: String, key: String, color: Color) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Kit.box("card", 4))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size = Vector2(0, 28)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	box.add_child(h)
	if key != "":
		h.add_child(Icons.picture(Items.icon_at(Icons.AFFIX[key]), 22))
		box.tooltip_text = Guide.affix(key)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Kit.label(title, 9, Kit.DIM))
	var text := Kit.label(_effect(key) if key != "" else "выбери ниже", 9, color if key != "" else Kit.DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(text)
	h.add_child(v)
	return box


## Главная кнопка выделена, только когда её можно нажать.
func _main(b: Button) -> Button:
	return b if b.disabled else Kit.primary(b)


func _effect(key: String) -> String:
	return str(GearWork.Affixes.DETAILS[key]).get_slice(" · ", 1)


## Бонусы кнопками в два столбца: на кнопке сразу написано, что он делает.
func _list(keys: Array, chosen: String, hint: String, cb: Callable) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 1)
	for key in keys:
		var b := Icons.button(Items.icon_at(Icons.AFFIX[key]), _effect(key), Guide.affix(key) + hint, cb.bind(key), true, 12)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_pressed = key == chosen
		b.add_theme_color_override("font_pressed_color", Kit.GOLD)
		if GearWork.Affixes.TIER[key] > 0:
			b.add_theme_color_override("font_color", GearWork.Affixes.TIER_COLORS[GearWork.Affixes.TIER[key]])
		grid.add_child(b)
	return grid


func _cost(p: Dictionary, cost: Dictionary) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	for key in cost:
		h.add_child(shop.need(shop.mat(p, key, int(cost[key])), 14))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(gap)
	return h


func _block() -> VBoxContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Kit.box("card", 6))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	box.add_child(v)
	shop.owner.rows.add_child(box)
	return v
