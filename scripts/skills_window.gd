extends Node
## Четыре варианта одной клавиши, на пятой любое умение класса, на шестой приём босса. Выбор подтверждает хост через c_self.
const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const SkillIcons := preload("res://scripts/skill_icons.gd")
const Book := preload("res://scripts/skill_book.gd")
const Sixth := preload("res://scripts/sixth.gd")

var game
var panel: PanelContainer
var rows: VBoxContainer
var hint: Label
var tabs: Array[Button] = []
var slot := 0
var last_view := []
const Combos = preload("res://scripts/combo_book.gd")
const NOTE := "При замене начинается перезарядка. Ранг сохраняется."
var note: Label
var combo_tab: Button
var swap_btn: Button
var browsing := false
var viewed := ""
var current_weapon := ""


func build(parent: Control) -> void:
	var w := Kit.page()
	panel = w[0]
	parent.add_child(panel)
	var keys := VBoxContainer.new()                       # слева клавиши с выбранными умениями, справа четыре варианта
	keys.custom_minimum_size.x = 132
	keys.add_theme_constant_override("separation", 1)
	w[1].add_child(keys)
	keys.add_child(Kit.label("Умения на клавишах", 9, Kit.GOLD))
	for i in 6:
		tabs.append(_side_button(keys, null, str(i + 1), select_slot.bind(i)))
	swap_btn = _side_button(keys, Items.icon_at(Vector2i(13, 3)), "Другой набор  X", func(): game.adventure("land", "riddle:skillset:0"))
	keys.add_child(Kit.divider())
	keys.add_child(Kit.label("Удары оружием", 9, Kit.GOLD))
	combo_tab = _side_button(keys, Items.icon_at(Vector2i(9, 5)), "Комбо", _show_combos)
	combo_tab.tooltip_text = "Комбо\nСерии ударов надетого оружия."
	note = Kit.label(NOTE, 9, Kit.DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	keys.add_child(note)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 3)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w[1].add_child(main)
	hint = Kit.label("", 9, Kit.DIM)
	main.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(scroll)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)


func _side_button(parent: Control, icon: Texture2D, text: String, cb: Callable) -> Button:
	var b := Kit.card(Icons.button(icon, text, "", cb, true, 20))
	b.custom_minimum_size.y = 24
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:      # шесть клавиш и набор встают в высоту страницы
		var sb: StyleBox = b.get_theme_stylebox(state).duplicate()
		sb.content_margin_top = 1
		sb.content_margin_bottom = 1
		b.add_theme_stylebox_override(state, sb)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.add_theme_color_override("icon_disabled_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Kit.GOLD)
	parent.add_child(b)
	return b


func toggle() -> void:
	panel.visible = not panel.visible
	Sfx.play("open" if panel.visible else "close")
	refresh(game.me)


func select_slot(i: int) -> void:
	browsing = false
	slot = i
	rows.get_parent().scroll_vertical = 0
	refresh(game.me)


func refresh(me: Dictionary) -> void:
	if panel == null or not panel.visible or me.is_empty():
		return
	if browsing:
		_combo_rows(me)
		return
	combo_tab.disabled = false
	note.text = NOTE
	var level := int(me.get("level", 1))
	var mine: Array = Rules.class_skills(me)
	var own: String = Sixth.skill(Sixth.of(me)) if Sixth.of(me) != "" and level >= Rules.Feats.SIXTH else ""
	var options: Array = ([own] if own != "" else []) if slot == 5 else Rules.Feats.class_book(Rules.class_id(me)).filter(func(id): return id not in mine.slice(0, 4)) if slot == 4 else Book.OPTIONS[Rules.class_id(me)][slot]
	var current: String = own if slot == 5 else "" if slot == 4 and level < Rules.Feats.FIFTH else mine[slot]
	_spare(me, level)
	var view := [slot, me.get("loadout", []), Rules.class_skills(me).duplicate(), level, Rules.cost_name(me), Rules.cd_mult(me), Sixth.missing(me).size(), Rules.Feats.due(Sixth.TEACHER, me.get("firsts", []))]
	for id in options:
		view.append([id, Rules.skill_cost(me, id), me.get("skill_uses", {}).get(id, 0), Rules.skill_focus(me, id), Rules.skill_form(me, id)])
	if view == last_view:
		return
	last_view = view
	for i in 5:
		var b := tabs[i]
		var open: bool = level >= Rules.SKILL_LEVELS[i]
		b.disabled = i == slot
		if i == 4 and not open:                                   # пятого ещё нет: показываем только когда откроется
			b.icon = null
			b.text = "5  с %d уровня" % Rules.SKILL_LEVELS[i]
			b.tooltip_text = "Клавиша 5\nЛюбое умение твоего класса, которого нет на первых четырёх."
			continue
		var chosen: Dictionary = Rules.SKILLS[mine[i]]
		b.icon = SkillIcons.of(mine[i])
		b.add_theme_constant_override("icon_max_width", SkillIcons.SIZE)
		b.text = "%d  %s" % [i + 1, chosen.name if open else "с %d уровня" % Rules.SKILL_LEVELS[i]]
		b.tooltip_text = "Клавиша %d: %s" % [i + 1, chosen.name]
	_sixth_tab(tabs[5], me, own)
	var lvl: int = Rules.Feats.SIXTH if slot == 5 else Rules.SKILL_LEVELS[slot]
	hint.text = _why(me, own) if slot == 5 else "Откроется на %d уровне: любое умение класса, которого нет на первых четырёх" % lvl if slot == 4 and level < lvl else "Выбери умение заранее · откроется на %d уровне" % lvl if level < lvl else "Ранг 2: сила или откат. Ранг 3: новое действие. Смена после перезарядки."
	for ch in rows.get_children():
		rows.remove_child(ch)
		ch.queue_free()
	for id in options:
		_option(me, id, id == current)
	if slot == 5 and own == "":
		for id in Sixth.FOR[Rules.class_id(me)]:
			_rival(me, id)


## Шестая клавиша: приём босса или короткая причина, почему его ещё нет.
func _sixth_tab(b: Button, me: Dictionary, own: String) -> void:
	b.disabled = slot == 5
	b.icon = SkillIcons.of(own) if own != "" else null
	b.add_theme_constant_override("icon_max_width", SkillIcons.SIZE)
	if own != "":
		b.text = "6  " + str(Rules.SKILLS[own].name)
		b.tooltip_text = "Клавиша 6: %s\nПриём босса. Он с тобой в обоих наборах." % Rules.SKILLS[own].name
		return
	b.text = "6  с %d уровня" % Rules.Feats.SIXTH if int(me.get("level", 1)) < Rules.Feats.SIXTH else "6  ждёт босс" if not Sixth.missing(me).is_empty() else "6  ждёт Стражник"
	b.tooltip_text = "Клавиша 6: чужой приём\n" + _why(me, "")


func _why(me: Dictionary, own: String) -> String:
	if own != "":
		return "Ранг 2: сила или откат. Приём выбран навсегда."
	if not Sixth.missing(me).is_empty():
		return ("С %d уровня. " % Rules.Feats.SIXTH if int(me.get("level", 1)) < Rules.Feats.SIXTH else "") + "Сначала победи: %s." % Rules.Feats.rivals(me)
	return "Приём босса откроется на %d уровне." % Rules.Feats.SIXTH if int(me.get("level", 1)) < Rules.Feats.SIXTH else "Стражник ждёт: поговори с ним у ворот Брода."


## Босс, у которого можно перенять приём: значок, имя и побеждён ли он. Подробности по наведению.
func _rival(me: Dictionary, id: String) -> void:
	var done: bool = id not in Sixth.missing(me)
	var sk: Dictionary = Sixth.SKILLS[Sixth.skill(id)]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Kit.box("card", 5))
	card.tooltip_text = "%s\n%s" % [sk.name, sk.desc]
	rows.add_child(card)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(line)
	line.add_child(Icons.picture(SkillIcons.of(Sixth.skill(id)), SkillIcons.SIZE))
	var title := Kit.label("%s: %s" % [Sixth.LIST[id].from, str(sk.name).to_lower()], 12, Color.WHITE if done else Kit.DIM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	line.add_child(Kit.label("✓ Победа" if done else "Ещё не побеждён", 9, Kit.OK if done else Kit.DIM))


## Кнопка запасного набора: до 15 уровня видно, когда он откроется.
func _spare(me: Dictionary, level: int) -> void:
	var open: bool = level >= Rules.Feats.SETS
	swap_btn.disabled = not open
	swap_btn.text = "Другой набор  X" if open else "2-й набор с %d ур." % Rules.Feats.SETS
	swap_btn.tooltip_text = "Другой набор\n" + (", ".join(Rules.Feats.spare(me).filter(func(id): return Rules.common_skill(id)).map(func(id): return str(Rules.SKILLS[id].name))) + ".\nМеняется вне боя, новые умения начинают с перезарядки." if open else "Второй набор умений. Меняется вне боя.")
	swap_btn.add_theme_color_override("font_disabled_color", Kit.DIM)
	swap_btn.add_theme_stylebox_override("disabled", Kit.box("card", 3))


func _show_combos() -> void:
	browsing = true
	viewed = ""
	refresh(game.me)


func _page(step:int) -> void:
	var kinds := Combos.NAMES.keys()
	viewed = kinds[posmod(kinds.find(viewed)+step,kinds.size())]
	refresh(game.me)


func _combo_rows(me:Dictionary) -> void:
	var equipped := Combos.family(me.get("equip",{}).get("weapon"))
	if viewed=="" or current_weapon!=equipped:
		viewed = equipped if equipped!="" else "sword"
		current_weapon = equipped
	if last_view == ["combo",viewed,equipped]:return
	last_view = ["combo",viewed,equipped]
	combo_tab.disabled = true
	for b in tabs:b.disabled=false
	for ch in rows.get_children():
		rows.remove_child(ch)
		ch.queue_free()
	rows.get_parent().scroll_vertical = 0
	hint.text = "ЛКМ    К  коротко     Д  от 0,26 с     З  заряд от 0,62 с на третьем ударе"
	note.text = "3 попадания · пауза до 1,1 с · крест — срыв · две черты — рано"
	var header := HBoxContainer.new()
	rows.add_child(header)
	header.add_child(Kit.button("<", _page.bind(-1)))
	var title := Kit.label(Combos.NAMES[viewed]+("   ·   в руках" if equipped==viewed else "   ·   просмотр"),14,Kit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(Kit.button(">", _page.bind(1)))
	var show: Control = null
	var view = game.player_views.get(game.my_id) if game.get("player_views") else null
	if viewed == "sword" and equipped == viewed and is_instance_valid(view) and view.sheet and view.sheet.has_meta("kin") and view.sheet.get_meta("kin").has_method("plan"):
		show = preload("res://scripts/combo_preview.gd").new(view.sheet.get_meta("kin"))
		show.play(Combos.SETS.sword.keys()[0])
	var grid:=GridContainer.new()
	grid.columns=3
	grid.add_theme_constant_override("v_separation",2)
	grid.add_theme_constant_override("h_separation",12)
	if show:
		var pair := HBoxContainer.new()
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_child(grid)
		pair.add_child(show)
		rows.add_child(pair)
	else:
		rows.add_child(grid)
	for code in Combos.SETS[viewed]:
		var f:Dictionary=Combos.SETS[viewed][code]
		var color:=Kit.GOLD if code.ends_with("З") else Color("#a4d5eb")
		var keys:=HBoxContainer.new()
		var glyphs=preload("res://scripts/combo_cue.gd").new()
		glyphs.recipe(code)
		keys.add_child(glyphs)
		keys.add_child(Kit.label(code,12,color))
		grid.add_child(keys)
		grid.add_child(Kit.label(f.name,13,Kit.TEXT))
		var info:=Kit.label(Combos.effects(f),12,Kit.DIM)
		info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(info)
		if show:                                     # навёл на строку - герой показывает эту серию
			for cell in [keys, grid.get_child(-2), info]:
				cell.mouse_filter = Control.MOUSE_FILTER_PASS
				cell.mouse_entered.connect(show.play.bind(code))
	var extra := "Оглушение не действует на элиту и боссов."
	if viewed=="wand":extra="Лечение получает самый раненый союзник в радиусе 140 или сам герой."
	elif viewed=="bow":extra="Серия считается по попаданиям. Пробой и взрыв идут за один выстрел."
	elif viewed in ["sword","dagger"]:extra="Вампиризм возвращает часть нанесённого урона."
	var footer:=Kit.label(extra,10,Kit.DIM)
	footer.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(footer)


func _option(me: Dictionary, id: String, active: bool) -> void:
	var sk: Dictionary = Rules.SKILLS[id]
	var uses := int(me.get("skill_uses", {}).get(id, 0))
	var rank := Book.rank(uses)
	var need := Book.next_need(uses)
	var card := PanelContainer.new()
	var bg := Kit.box("card_on" if active else "card", 5)
	bg.content_margin_top = 2
	bg.content_margin_bottom = 3
	card.add_theme_stylebox_override("panel", bg)
	rows.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	card.add_child(stack)
	var line := HBoxContainer.new()
	stack.add_child(line)
	line.add_child(Icons.picture(SkillIcons.of(id), SkillIcons.SIZE))
	var name_label := Kit.label(sk.name, 12, Kit.GOLD if active else Color.WHITE)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	if active and rank >= 2 and Rules.skill_unlocked(me, id):
		for choice in ["power", "tempo"]:
			var label := Rules.focus_label(id) if choice == "power" else "КД −15%"
			var cell: Vector2i = Icons.TIME if choice == "tempo" else {"blink": Vector2i(10, 0), "buff": Vector2i(8, 21), "heal": Vector2i(5, 3)}.get(sk.kind, Icons.STAT.dmg)
			var button := Icons.button(Items.icon_at(cell), label, "", _focus.bind(id, choice), true, 12)
			button.disabled = Rules.skill_focus(me, id) == choice
			button.tooltip_text = "Сокращает перезарядку на 15%" if choice == "tempo" else label
			button.add_theme_font_size_override("font_size", 10)
			button.add_theme_color_override("font_disabled_color", Kit.OK)
			button.add_theme_stylebox_override("disabled", Kit.box("button_pressed", 2))
			line.add_child(button)
	else:
		var select := Kit.button("✓ Выбрано" if active else "Выбрать", _choose.bind(slot, id))
		select.disabled = active or slot == 4 and int(me.get("level", 1)) < Rules.Feats.FIFTH
		if not active:
			Kit.primary(select)
		select.add_theme_color_override("font_disabled_color", Kit.OK)
		line.add_child(select)
	var desc := Kit.label(sk.desc, 11, Kit.TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(desc)
	if active and Rules.skill_unlocked(me, id) and Rules.common_skill(id):
		stack.add_child(_forms(me, id, rank))
	var bonus: Control = null
	if rank > 1 and sk.kind != "blink":
		var effect := "Сила" if not Rules.common_skill(id) else "Лечение" if sk.kind == "heal" else ("Длительность" if sk.kind == "buff" else "Урон")
		bonus = Icons.chip(Items.icon_at(Icons.UP), "%s +%d%%" % [effect, roundi((Rules.rank_power(me, id) - 1.0) * 100)], effect + "\nПрибавка за ранг и выбранный бонус.", Kit.OK, 12, 10)
	var stats := HBoxContainer.new()
	stack.add_child(stats)
	stats.add_theme_constant_override("separation", 12)
	var res: Vector2i = preload("res://scripts/char_window.gd").RES_ICONS.get(Rules.res_kind(me), Vector2i(1, 18))
	stats.add_child(Icons.chip(Items.icon_at(res), "%s %d" % [Rules.cost_name(me), Rules.skill_cost(me, id)], "Цена умения\nСписывается при каждом применении.", Color("#a4d5eb"), 12, 10))
	stats.add_child(Icons.chip(Items.icon_at(Icons.TIME), "Откат %.1f с" % Rules.skill_cooldown(me, id), "Перезарядка\nВремя до следующего применения. Сокращают Дух, ранг и дары.", Color("#a4d5eb"), 12, 10))
	if bonus != null:
		stats.add_child(bonus)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(gap)
	var progress := "Ранг %d · %d/%d" % [rank, uses, need] if need else "Ранг %d · макс." % rank
	var rank_label := Icons.chip(Items.icon_at(Vector2i(5, 0)), progress, "", Kit.GOLD if rank > 1 else Kit.DIM, 12, 10)
	rank_label.tooltip_text = "Ранг умения\nПрименяй умение, чтобы повысить ранг. За ранг −5% перезарядки и +10% урона, лечения или длительности усиления."
	stats.add_child(rank_label)


## Две формы умения. До ранга 3 видны, но закрыты: понятно, ради чего качать.
func _forms(me: Dictionary, id: String, rank: int) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	var locked: bool = rank < Rules.SkillForms.RANK
	for form in Rules.SkillForms.OPTIONS[Rules.SKILLS[id].kind]:
		var info: Dictionary = Rules.SkillForms.INFO[form]
		var on: bool = Rules.skill_form(me, id) == form
		var button := Icons.button(SkillIcons.of(form), info.label, info.text + ("\nОткроется на ранге %d." % Rules.SkillForms.RANK if locked else ("\nВыбрано." if on else "\nНажми, чтобы выбрать.")),
			_form.bind(id, form), not locked, SkillIcons.SIZE)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if on:
			button.disabled = true
			button.add_theme_color_override("font_disabled_color", Kit.OK)
			button.add_theme_color_override("icon_disabled_color", Color.WHITE)
			button.add_theme_stylebox_override("disabled", Kit.box("button_pressed", 2))
		line.add_child(button)
	return line


func _form(id: String, form: String) -> void:
	Sfx.play("toggle")
	game._to_host("h_skill_form", [id, form])


func _focus(id: String, choice: String) -> void:
	game._to_host("h_skill_focus", [id, choice])


func _choose(index: int, id: String) -> void:
	Sfx.play("toggle")
	game._to_host("h_loadout", [index, id])
