extends Node
## Окно персонажа (C): компактно, иконками. Название и пояснение каждой цифры — во всплывающей подсказке.
## Слева класс, опыт и дары, посередине 8 характеристик с «+», справа итоговые числа по смыслу: бой, защита, удача.

const Kit := preload("res://scripts/ui_kit.gd")
const Gifts := preload("res://scripts/gifts.gd")

const Icons := preload("res://scripts/ui_icons.gd")
const XP_W := 118.0
const TOTALS := [[["Бой", ["dmg", "skill", "crit", "crit_dmg", "aspd", "cd", "heal", "leech", "thorns"]]],
	[["Защита и движение", ["hp", "armor", "dodge", "res", "res_regen", "stam", "speed"]], ["Удача", ["loot", "find", "coin", "xp"]]]]
const STAT_ICONS := {"str": Vector2i(4, 1), "agi": Vector2i(12, 3), "vit": Vector2i(0, 1), "spi": Vector2i(0, 21),
	"int": Vector2i(3, 1), "def": Vector2i(2, 6), "luk": Vector2i(13, 13), "spd": Vector2i(13, 3)}
const SHORT := {"hp": "Здоровье", "res": "Ресурс", "res_regen": "Прирост", "dmg": "Удар", "skill": "Умения", "crit": "Крит",
	"crit_dmg": "Сила крита", "aspd": "Темп атак", "armor": "Броня", "dodge": "Уклонение", "cd": "Откат", "heal": "Лечение", "leech": "Вампиризм",
	"speed": "Бег", "stam": "Силы", "thorns": "Шипы", "loot": "Добыча", "find": "Находки", "coin": "Монеты", "xp": "Опыт"}
## От чего растёт параметр — последняя строка подсказки.
const GROWS := {"hp": "Живучесть, уровень, дары", "res": "Дух (для маны), дары", "res_regen": "дары", "dmg": "оружие, главная характеристика класса, усиление у Горна",
	"skill": "Интеллект, дары", "crit": "Ловкость, Удача, дары", "crit_dmg": "Удача, дары", "aspd": "Ловкость, дары", "armor": "вещи, Стойкость, усиление у Горна",
	"dodge": "Скорость, дары", "cd": "Дух, дары", "heal": "Дух, дары", "leech": "дары и реликвии", "speed": "Скорость, дары", "stam": "Живучесть, дары",
	"thorns": "дары и реликвии", "loot": "дары", "find": "Удача, дары", "coin": "раса, дары", "xp": "дары"}
const GAIN_KEYS := {"hp": "здоровье", "dmg": "урон ", "skill": "урон умений", "crit": "крит", "armor": "броня", "cd": "перезарядка", "crit_dmg": "сила крита", "speed": "бег",
	"aspd": "скорость атаки", "res": "мана", "stam": "выносливость", "find": "редкие находки", "heal": "лечение", "dodge": "уклонение"}
const RES_ICONS := {"mana": Vector2i(1, 18), "rage": Vector2i(0, 18), "energy": Vector2i(3, 18)}

var game
var panel: PanelContainer
var head: Label
var warn: TextureRect
var race_note: Label
var gifts_box: VBoxContainer
var shown_gifts := ["?"]
var xp_fill: Control
var xp_label: Label
var points_label: Label
var reset_button: Button
var reset_dialog: ConfirmationDialog
var stat_cells := {}         # stat -> [value label, + button, cell]
var cells := {}              # ключ параметра -> [value label, cell]


func build(parent: Control) -> void:
	var w := Kit.page()
	panel = w[0]
	parent.add_child(panel)
	_build_who(w[1])
	_build_stats(w[1])
	_build_totals(w[1])


func _column(parent: Control, width: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = width
	v.add_theme_constant_override("separation", 3)
	parent.add_child(v)
	return v


func _build_who(parent: Control) -> void:
	var v := _column(parent, 118)
	var top := HBoxContainer.new()
	v.add_child(top)
	head = Kit.label("", 11, Kit.GOLD)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_child(head)
	warn = Kit.icon(Vector2i(0, 0), 12)          # латы мешают колдовать
	warn.mouse_filter = Control.MOUSE_FILTER_PASS
	warn.modulate = Color(1, 0.5, 0.45)
	top.add_child(warn)
	v.add_child(Icons.chip(Items.icon_at(Vector2i(0, 21)), "Опыт", "", Kit.DIM, 12, 9))
	var bar := Kit.bar(XP_W, 14, Color("#8570c4"))
	xp_fill = bar[1]
	v.add_child(bar[0])
	xp_label = Kit.label("", 9)
	Kit.middle(xp_label, 9, Vector2(XP_W, 14))
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar[0].add_child(xp_label)
	v.add_child(Kit.divider())
	v.add_child(Icons.chip(Items.icon_at(Vector2i(13, 13)), "Дары судьбы", "Дары судьбы\nПолучены при создании героя и остаются с ним. Наведи на дар, чтобы узнать, что он делает.", Kit.GOLD, 12, 9))
	var well := Kit.well(4)
	well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(well)
	gifts_box = VBoxContainer.new()
	gifts_box.add_theme_constant_override("separation", 2)
	well.add_child(gifts_box)
	race_note = Kit.label("", 9, Kit.DIM)
	race_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(race_note)
	reset_button = Kit.tight(Kit.button("Сброс", func(): reset_dialog.popup_centered()))
	v.add_child(reset_button)
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = "Перераспределение характеристик"
	reset_dialog.confirmed.connect(func(): game.add_stat("reset"))
	panel.add_child(reset_dialog)


## 8 характеристик: значок, название, что даст следующее очко, число и «+».
func _build_stats(parent: Control) -> void:
	var v := _column(parent, 186)
	points_label = Kit.label("", 11, Kit.GOLD)
	points_label.mouse_filter = Control.MOUSE_FILTER_PASS
	points_label.tooltip_text = "Свободные очки: +%d за каждый уровень" % Rules.POINTS_PER_LEVEL
	v.add_child(points_label)
	for s in Rules.STATS:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", Kit.box("card", 3))
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		h.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(h)
		h.add_child(Kit.icon(STAT_ICONS[s], 16))
		var name := Kit.label(Rules.STAT_NAMES[s], 9, Kit.TEXT)
		name.custom_minimum_size.x = 52
		h.add_child(name)
		var value := Kit.label("", 11, Color.WHITE)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(value)
		var gain_icon := Kit.icon(Vector2i(6, 0), 10)      # что вырастет от очка: значок, подпись и прибавка
		h.add_child(gain_icon)
		var gain_name := Kit.label("", 9, Kit.DIM)
		h.add_child(gain_name)
		var preview := Kit.label("", 9, Kit.OK)
		h.add_child(preview)
		var b := Kit.primary(Kit.button("+", func(): game.add_stat(s)))
		b.custom_minimum_size = Vector2(20, 18)
		h.add_child(b)
		stat_cells[s] = [value, b, row, preview, gain_icon, gain_name, name]


func _build_totals(parent: Control) -> void:
	var well := Kit.well(6)
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(well)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 6)
	well.add_child(cols)
	var defs := {}
	for d in _derived_defs():
		defs[d[0]] = d
	for column in TOTALS:
		var v := _column(cols, 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 2)
		for group in column:
			if v.get_child_count() > 0:
				v.add_child(Kit.divider())
			v.add_child(Kit.label(group[0], 9, Kit.GOLD))
			for key in group[1]:
				_total(v, defs[key])


func _total(parent: Control, d: Array) -> void:
	var cell := HBoxContainer.new()
	cell.add_theme_constant_override("separation", 2)
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	var ic := Kit.icon(d[1], 12)
	cell.add_child(ic)
	var caption := Kit.label(SHORT[d[0]], 9, Kit.DIM)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_child(caption)
	var v := Kit.label("", 9, Kit.TEXT)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	cell.add_child(v)
	parent.add_child(cell)
	cells[d[0]] = [v, cell, ic, caption]


## [ключ, иконка, название, пояснение]
func _derived_defs() -> Array:
	return [
		["hp", Vector2i(6, 0), "Здоровье", "максимум здоровья"],
		["res", Vector2i(1, 18), "Ресурс", "максимум ресурса класса"],
		["res_regen", Vector2i(10, 0), "Восстановление ресурса", "в секунду"],
		["dmg", Vector2i(1, 5), "Удар / урон в секунду", "Одна цель · без критов, защиты цели и временных эффектов"],
		["skill", Vector2i(8, 0), "Сила умений", "прибавка к урону умений (Интеллект и дары)"],
		["crit", Vector2i(11, 3), "Крит", "шанс критического удара (потолок %d%%)" % int(Gifts.CAPS.crit * 100)],
		["crit_dmg", Vector2i(9, 0), "Сила крита", "множитель урона крита"],
		["aspd", Vector2i(9, 5), "Скорость атаки", "прибавка к скорости атаки"],
		["armor", Vector2i(1, 6), "Броня", "снижает урон на броня / (броня + 60), с учётом минимального урона врага"],
		["dodge", Vector2i(12, 3), "Уклонение", "шанс полностью избежать удара (потолок %d%%)" % int(Gifts.CAPS.dodge * 100)],
		["cd", Vector2i(15, 10), "Перезарядка", "умения перезаряжаются быстрее на столько"],
		["heal", Vector2i(5, 3), "Лечение", "прибавка к силе лечения"],
		["leech", Vector2i(0, 3), "Вампиризм", "доля урона, возвращаемая здоровьем"],
		["speed", Vector2i(13, 3), "Скорость бега", "прибавка к скорости бега"],
		["stam", Vector2i(3, 9), "Выносливость", "скорость восстановления выносливости"],
		["thorns", Vector2i(9, 8), "Шипы", "доля урона, возвращаемая врагу"],
		["loot", Vector2i(11, 11), "Добыча", "шанс выпадения вещей"],
		["find", Vector2i(15, 12), "Редкие находки", "сдвиг выпадения к редким вещам (Удача и дары, потолок %d%%)" % int(Gifts.CAPS.rare_find * 100)],
		["coin", Vector2i(6, 12), "Монеты", "монет с врагов"],
		["xp", Vector2i(5, 0), "Опыт", "опыта за убийства"],
	]


func toggle() -> void:
	panel.visible = not panel.visible
	Sfx.play("open" if panel.visible else "close")
	refresh(game.me)


func _show_gifts(list: Array) -> void:
	if list == shown_gifts:
		return
	shown_gifts = list.duplicate()
	for ch in gifts_box.get_children():
		ch.queue_free()
	if list.is_empty():
		gifts_box.add_child(Kit.label("Даров нет", 9, Kit.DIM))
		return
	for id in list:
		if str(id).ends_with(":price"):                          # цена привычки уже в её подсказке
			continue
		var g := Gifts.get_gift(str(id))
		var l := Kit.label("◆ " + str(g.get("name", id)), 9, Gifts.color(str(id)))
		l.tooltip_text = Gifts.tooltip(str(id))
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		Kit.wrap(l, 9, 106.0)
		gifts_box.add_child(l)


## Ключевые итоговые числа героя: [название, значение, доля (true) или число (false)].
func _snapshot(p: Dictionary) -> Array:
	return [
		["здоровье", float(Rules.max_hp(p)), false],
		["урон", Rules.damage(p), false],
		["урон умений", Rules.skill_power(p), true],
		["крит", Rules.crit_chance(p), true],
		["сила крита", Rules.crit_mult(p) * Gifts.factor(p, "crit_dmg"), false],
		["скорость атаки", Rules.attack_speed(p), true],
		["броня", float(Rules.armor(p)), false],
		["уклонение", clampf(Gifts.mod(p, "dodge") + Rules.dodge_bonus(p), 0.0, Gifts.CAPS.dodge), true],
		[Rules.RES_NAMES[Rules.res_kind(p)].to_lower(), float(Rules.res_max(p)), false],
		["перезарядка", 1.0 - Rules.cd_mult(p), true],
		["лечение", Rules.heal_power(p), true],
		["бег, ед/с", 120.0 * Rules.speed_mult(p), false],
		["урон от удара 100", maxf(100.0 * Rules.ENEMY_MIN_DMG, 6000.0 / (Rules.armor(p) + 60.0)), false],
		["выносливость", Rules.stamina_regen(p), true],
		["редкие находки", minf(Gifts.CAPS.rare_find, Gifts.mod(p, "rare_find") + Rules.luck_find(p)), true],
	]


## Что изменится от ещё одного очка в характеристике s (те же формулы, что у хоста).
func _preview(me: Dictionary, s: String) -> String:
	var after := me.duplicate(true)
	var st: Dictionary = after.get("stats", {})
	st[s] = int(st.get(s, 0)) + 1
	after["stats"] = st
	var a := _snapshot(me)
	var b := _snapshot(after)
	var lines := PackedStringArray()
	for i in a.size():
		var d: float = float(b[i][1]) - float(a[i][1])
		if absf(d) < 0.0005:
			continue
		if a[i][2]:
			lines.append("%s %.1f%% → %.1f%%" % [a[i][0], float(a[i][1]) * 100.0, float(b[i][1]) * 100.0])
		else:
			lines.append("%s %.1f → %.1f" % [a[i][0], float(a[i][1]), float(b[i][1])])
	return "\n".join(lines) if not lines.is_empty() else "  упирается в потолок"


## «здоровье 100.0 → 110.0» → «+10». Полная строка остаётся в подсказке.
func _gain(line: String) -> String:
	var ends := line.split(" → ")
	if ends.size() < 2:
		return ""
	var before := ends[0].get_slice(" ", ends[0].get_slice_count(" ") - 1)
	var d := ends[1].to_float() - before.to_float()
	return ("+" if d >= 0.0 else "−") + String.num(absf(d), 1).trim_suffix(".0") + ("%" if ends[1].ends_with("%") else "")


func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


func _signed(x: float) -> String:
	return ("+" if x >= 0.0 else "") + _pct(x)


func refresh(me: Dictionary) -> void:
	if me.is_empty() or not panel.visible:
		return
	var r: Dictionary = Rules.race_of(me)
	var c: Dictionary = Rules.class_of(me)
	var lvl := int(me.get("level", 1))
	var known: String = Rules.Feats.Paths.title(me)
	head.text = "%s · %s\nуровень %d%s" % [c.name if known == "" else "%s, %s" % [c.name, known], r.name, lvl, " · Звонарь" if "title:ringer" in me.get("firsts", []) else ""]
	var wn := PackedStringArray()
	for b in c.weapons:
		wn.append(Items.BASES[b].name.to_lower())
	var an := PackedStringArray()
	for k in c.armor:
		an.append(Items.KIND_NAMES[k])
	head.tooltip_text = "%s\nОружие: %s\nБроня: %s\nРаса: %s\n%s" % [c.role, ", ".join(wn), ", ".join(an), r.passive,
		Rules.suits_text(str(me.get("look", {}).get("race", "human")))]
	warn.visible = Rules.heavy_caster(me)
	warn.tooltip_text = "Латы мешают колдовать: умения дороже на 30%, мана восстанавливается вдвое медленнее"
	_show_gifts(Gifts.ids(me))
	race_note.text = "%s: %s" % [r.name, r.passive]
	var need := Rules.xp_to_next(lvl)
	xp_fill.size.x = (XP_W - 4.0) * clampf(float(me.get("xp", 0)) / need, 0.0, 1.0)
	xp_label.text = "%d / %d" % [int(me.get("xp", 0)), need]
	xp_label.tooltip_text = "Опыт до следующего уровня"

	var pts := int(me.get("points", 0))
	var training = preload("res://scripts/character_training.gd")
	reset_button.icon = Items.icon_at(Vector2i(6, 2))
	reset_button.add_theme_constant_override("icon_max_width", 12)
	reset_button.text = "Сброс · " + Items.format_coins(training.price(me))
	reset_button.disabled = training.invested(me) == 0 or int(me.coins) < training.price(me) or not World.in_town(game.my_pos, 0.0)
	reset_button.tooltip_text = "Сбросить характеристики. В Пепельном Броде, вне боя. Вернёт вложенные очки, сохранив бонусы расы и класса."
	reset_dialog.dialog_text = "Вернуть %d очков за %s?\nБонусы расы и класса сохранятся." % [training.invested(me), Items.format_coins(training.price(me))]
	points_label.text = "Свободные очки: %d" % pts if pts > 0 else "Характеристики"
	for s in Rules.STATS:
		var bonus := int(r.stats.get(s, 0)) + int(c.stats.get(s, 0))
		var cell: Array = stat_cells[s]
		cell[0].text = str(Rules.stat(me, s)) + (" (+%d)" % bonus if bonus > 0 else "")
		cell[1].visible = pts > 0
		cell[1].disabled = s == "spd" and int(me.get("stats", {}).get("spd", 0)) >= Rules.speed_stat_limit(me)
		cell[1].tooltip_text = "Максимум скорости бега +45%" if cell[1].disabled else "Вложить очко"
		var preview_text := _preview(me, s).strip_edges()
		var primary := preview_text.get_slice("\n", 0)
		var preferred: String = {"spd":"бег, ед/с", "def":"броня"}.get(s, "")
		if preferred != "":
			for line in preview_text.split("\n"):
				if line.begins_with(preferred):
					primary = line
		cell[3].text = "макс." if cell[1].disabled else _gain(primary)
		cell[4].visible = not cell[1].disabled and "→" in primary
		cell[5].visible = cell[4].visible
		for d in _derived_defs():
			if primary.begins_with(GAIN_KEYS.get(d[0], "?")):
				cell[4].texture = Items.icon_at(d[1])
				cell[5].text = "Мана" if d[0] == "res" else SHORT[d[0]]
		var main: bool = s == c.main
		cell[0].add_theme_color_override("font_color", Kit.GOLD if main else Color(0.7, 1.0, 0.7) if bonus > 0 else Color.WHITE)
		cell[6].add_theme_color_override("font_color", Kit.GOLD if main else Kit.TEXT)
		cell[2].add_theme_stylebox_override("panel", Kit.box("card_on" if main else "card", 3))
		var tip := "%s%s\nДаёт: %s" % [Rules.STAT_NAMES[s], " — главная для класса %s" % c.name if main else "", _stat_help(c.main, s)]
		if bonus > 0:
			tip += "\nРаса и класс: +%d" % bonus
		tip += "\nСледующее очко:\n" + _preview(me, s)
		cell[2].tooltip_text = tip
		cell[0].tooltip_text = tip

	var rk := Rules.res_kind(me)
	var vals := {
		"hp": str(Rules.max_hp(me)),
		"res": str(int(me.get("res_max", Rules.res_max(me)))),
		"res_regen": ("%.1f" % Rules.res_regen(me)) if rk != "rage" else "бой",
		"dmg": _weapon_power(me),
		"skill": _signed(Rules.skill_power(me) + Gifts.mod(me, "skill_dmg")),
		"crit": _pct(Rules.crit_chance(me)),
		"crit_dmg": "×%.2f" % (Rules.crit_mult(me) * Gifts.factor(me, "crit_dmg")),
		"aspd": _signed(Rules.attack_speed(me) - 1.0),
		"armor": str(Rules.armor(me)),
		"dodge": _pct(clampf(Gifts.mod(me, "dodge") + Rules.dodge_bonus(me), 0.0, Gifts.CAPS.dodge)),
		"cd": "−" + _pct(1.0 - Rules.cd_mult(me)),
		"heal": _signed(Rules.heal_power(me) - 1.0),
		"leech": _pct(clampf(Gifts.mod(me, "lifesteal"), 0.0, Gifts.CAPS.lifesteal)),
		"speed": _signed(Rules.speed_mult(me) - 1.0),
		"stam": "×%.2f" % Rules.stamina_regen(me),
		"thorns": _pct(clampf(Gifts.mod(me, "thorns"), 0.0, Gifts.CAPS.thorns)),
		"loot": "×%.2f" % Gifts.factor(me, "loot"),
		"find": _signed(minf(Gifts.CAPS.rare_find, Gifts.mod(me, "rare_find") + Rules.luck_find(me))),
		"coin": "×%.2f" % (Gifts.factor(me, "coin") * float(r.get("coin_mult", 1.0))),
		"xp": "×%.2f" % (Gifts.factor(me, "xp") * (1.0 - preload("res://scripts/relic_memory.gd").toll(me))),
	}
	for d in _derived_defs():
		var cell: Array = cells[d[0]]
		var v: String = vals[d[0]]
		cell[0].text = v
		var name: String = d[2]
		if d[0] == "res" or d[0] == "res_regen":
			name = Rules.RES_NAMES[rk] + ("" if d[0] == "res" else " — восстановление")
		if d[0] == "res":
			cell[2].texture = Items.icon_at(RES_ICONS.get(rk, RES_ICONS.mana))
			cell[3].text = Rules.RES_NAMES[rk]
		# нулевые и единичные бонусы — приглушённо, чтобы глаз цеплялся за то, что есть
		var idle: bool = v in ["0%", "+0%", "−0%", "×1.00", "0"]
		cell[0].add_theme_color_override("font_color", Kit.DIM if idle else Kit.TEXT)
		var extra := ""
		if d[0] == "armor":
			extra = "\nСейчас получаешь на %d%% меньше урона" % roundi(100.0 * Rules.armor(me) / (Rules.armor(me) + 60.0))
		cell[1].tooltip_text = "%s: %s\n%s%s\nРастёт от: %s" % [name, v, d[3].left(1).to_upper() + d[3].substr(1), extra, GROWS[d[0]]]
		cell[0].tooltip_text = cell[1].tooltip_text


## Что даёт очко: главная характеристика класса ещё и прибавляет урон.
func _stat_help(main: String, s: String) -> String:
	if s != main:
		return Rules.STAT_HELP[s]
	var dmg := "урон +%s за очко" % str(Rules.MAIN_DMG[s]).trim_suffix(".0").replace(".", ",")
	return dmg if s == "str" else dmg + ", " + Rules.STAT_HELP[s]


func _weapon_power(me: Dictionary) -> String:
	var style := "stab" if not me.equip.has("weapon") and Gifts.has_flag(me, "fists") else Items.style_of(me.equip.get("weapon"))
	var st: Array = Items.attack_profile(style, me.equip.get("weapon"))
	var hit: float = Rules.damage(me) * float(st[1])
	return "%.0f / %.0f" % [hit, hit * 1000.0 * Rules.attack_speed(me) / float(st[0])]
