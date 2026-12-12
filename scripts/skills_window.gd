extends Node
## Четыре варианта одной клавиши. Выбор подтверждает хост через c_self.
const Kit := preload("res://scripts/ui_kit.gd")
const Book := preload("res://scripts/skill_book.gd")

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
var browsing := false
var viewed := ""
var current_weapon := ""


func build(parent: Control) -> void:
	var w := Kit.window("Умения  [K]", toggle)
	panel = w[0]
	panel.offset_left = 6
	panel.offset_right = 350
	panel.offset_top = 8
	panel.offset_bottom = 352
	panel.visible = false
	parent.add_child(panel)
	w[1].size_flags_vertical = Control.SIZE_EXPAND_FILL
	var keys := HBoxContainer.new()
	w[1].add_child(keys)
	for i in 4:
		var b := Kit.button("", select_slot.bind(i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 11)
		keys.add_child(b)
		tabs.append(b)
	combo_tab = Kit.button("Комбо", _show_combos)
	combo_tab.custom_minimum_size.x = 51
	combo_tab.add_theme_font_size_override("font_size", 12)
	combo_tab.add_theme_color_override("font_disabled_color", Kit.GOLD)
	combo_tab.add_theme_stylebox_override("disabled", Kit.box("button_pressed", 2))
	keys.add_child(combo_tab)
	hint = Kit.label("", 10, Kit.DIM)
	w[1].add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	w[1].add_child(scroll)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	note = Kit.label(NOTE, 10, Kit.DIM)
	w[1].add_child(note)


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
	var options: Array = Book.OPTIONS[Rules.class_id(me)][slot]
	var current: String = Rules.class_skills(me)[slot]
	var level := int(me.get("level", 1))
	var view := [slot, current, level, Rules.cost_name(me), Rules.cd_mult(me)]
	for id in options:
		view.append([id, Rules.skill_cost(me, id), me.get("skill_uses", {}).get(id, 0)])
	if view == last_view:
		return
	last_view = view
	for i in 4:
		var b := tabs[i]
		b.text = "Слот %d" % (i + 1) if level >= Rules.SKILL_LEVELS[i] else "%d · ур. %d" % [i + 1, Rules.SKILL_LEVELS[i]]
		b.disabled = i == slot
		b.add_theme_color_override("font_disabled_color", Kit.GOLD)
		b.add_theme_stylebox_override("disabled", Kit.box("button_pressed", 2))
	var lvl: int = Rules.SKILL_LEVELS[slot]
	hint.text = "Выбери умение заранее · откроется на %d уровне" % lvl if level < lvl else "Клавиши 1–4 переключают слоты. Ранг растёт за применения."
	for ch in rows.get_children():
		rows.remove_child(ch)
		ch.queue_free()
	for id in options:
		_option(me, id, id == current)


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
	note.text = "Попади 3 раза подряд. Пауза до 1,1 с. Промах сбивает серию."
	var header := HBoxContainer.new()
	rows.add_child(header)
	header.add_child(Kit.button("<", _page.bind(-1)))
	var title := Kit.label(Combos.NAMES[viewed]+("   ·   в руках" if equipped==viewed else "   ·   просмотр"),14,Kit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(Kit.button(">", _page.bind(1)))
	var grid:=GridContainer.new()
	grid.columns=3
	grid.add_theme_constant_override("v_separation",2)
	grid.add_theme_constant_override("h_separation",12)
	rows.add_child(grid)
	for code in Combos.SETS[viewed]:
		var f:Dictionary=Combos.SETS[viewed][code]
		var color:=Kit.GOLD if code.ends_with("З") else Color("#a4d5eb")
		grid.add_child(Kit.label(" ".join(code.split("")),13,color))
		grid.add_child(Kit.label(f.name,13,Kit.TEXT))
		var info:=Kit.label(Combos.effects(f),12,Kit.DIM)
		info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(info)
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
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#302d27" if active else "#24232d")
	bg.border_color = Kit.GOLD if active else Color("#494654")
	bg.set_border_width_all(1)
	bg.border_width_left = 3 if active else 1
	bg.set_content_margin_all(4)
	bg.content_margin_top = 2
	bg.content_margin_bottom = 2
	bg.content_margin_left = 6
	card.add_theme_stylebox_override("panel", bg)
	rows.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	card.add_child(stack)
	var line := HBoxContainer.new()
	stack.add_child(line)
	line.add_child(Kit.icon(sk.icon, 17))
	var name_label := Kit.label(sk.name, 12, Kit.GOLD if active else Color.WHITE)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	var select := Kit.button("Выбрано" if active else "Выбрать", _choose.bind(slot, id))
	select.disabled = active
	select.add_theme_font_size_override("font_size", 10)
	select.add_theme_color_override("font_disabled_color", Kit.OK)
	line.add_child(select)
	var desc := Kit.label(sk.desc, 11, Kit.TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(desc)
	if rank > 1 and sk.kind != "blink":
		var effect := "Лечение" if sk.kind == "heal" else ("Длительность" if sk.kind == "buff" else "Урон")
		stack.add_child(Kit.label("Бонус ранга · %s +%d%%" % [effect, roundi((Rules.rank_power(me, id) - 1.0) * 100)], 10, Kit.OK))
	var stats := HBoxContainer.new()
	stack.add_child(stats)
	var cost := Kit.label("%s %d   ·   Перезарядка %.1f с" % [Rules.cost_name(me), Rules.skill_cost(me, id), Rules.skill_cooldown(me, id)], 10, Color("#a4d5eb"))
	cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(cost)
	var progress := "Ранг %d  ·  %d/%d" % [rank, uses, need] if need else "Ранг %d  ·  максимум" % rank
	var rank_label := Kit.label(progress, 10, Kit.GOLD if rank > 1 else Kit.DIM)
	rank_label.mouse_filter = Control.MOUSE_FILTER_PASS
	rank_label.tooltip_text = "За ранг −5% перезарядки и +10% урона, лечения или длительности усиления."
	stats.add_child(rank_label)


func _choose(index: int, id: String) -> void:
	Sfx.play("toggle")
	game._to_host("h_loadout", [index, id])
