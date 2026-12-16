extends Node
## Мастерская и действия даров доступны из игры.

const GatherTools := preload("res://scripts/gather_tools.gd")
const Kit := preload("res://scripts/ui_kit.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
const Gifts := preload("res://scripts/gifts.gd")
const Professions := preload("res://scripts/host_professions.gd")
const Relics := preload("res://scripts/relics.gd")

var game
var panel: PanelContainer
var title_label: Label
var rows: VBoxContainer
var head: VBoxContainer       # над прокруткой: вкладки мастерской — всегда на виду
var workshop := false
var shop := preload("res://scripts/workshop_page.gd").new()   # вкладки и карточки мастерской


## Создаёт окно без изменения основного HUD.
func build(root: Control) -> void:
	var window := Kit.window("Мастерская Горна", close)
	panel = window[0]
	title_label = window[2]
	panel.position = Vector2(8, 30)                # окно целиком в экране 640×360
	root.add_child(panel)
	var body: VBoxContainer = window[1]
	head = VBoxContainer.new()
	head.add_theme_constant_override("separation", 2)
	body.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330, 196)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	panel.hide()


func close() -> void:
	panel.hide()


## Показывает активные действия или рецепты у мастерской.
func show_page(at_workshop: bool) -> void:
	if panel.visible and workshop == at_workshop:
		close()
		return
	workshop = at_workshop
	panel.show()
	refresh()


## Перестраивает список после подтверждённой хостом операции.
func refresh() -> void:
	if not panel.visible or game.me.is_empty():
		return
	for box in [rows, head]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	var p: Dictionary = game.me
	title_label.text = "Мастерская Горна" if workshop else "Действия"
	if workshop:
		_workshop_page(p)
		return
	rows.add_child(Kit.label("E — взаимодействие · R — помощь союзнику", 9, Kit.DIM))
	add_action("Поднять ближайшего павшего союзника", "rescue", "", true, Items.icon_at(Vector2i(5, 3)))
	add_action("Разделать ближайшую тушу", "field", "", true, Items.icon_at(Vector2i(1, 15)))
	if Gifts.has_flag(p, "tame"):
		add_action("Приручить ослабленного волка", "tame", "", true, Items.icon_at(Vector2i(8, 8)))
	if Gifts.has_flag(p, "time_stop"):
		add_action("Замедлить время", "time_stop", "", true, Items.icon_at(Vector2i(15, 10)))
	if Gifts.has_flag(p, "copy_gift"):
		add_action("Скопировать дар ближайшего союзника", "copy", "", true, Items.icon_at(Vector2i(1, 11)))
	if Gifts.has_flag(p, "recall300"):
		for camp in p.get("visited", {}):
			add_action("Переместиться: " + str(Sites.CAMP_NAMES[camp]), "recall", camp, true, Items.icon_at(Vector2i(14, 3)))
	if Gifts.has_flag(p, "cross_skill"):
		for id in Rules.SKILLS:
			if id not in Rules.class_of(p).skills:
				var active := " ✓" if p.get("cross_skill", "") == id else ""
				add_action("Вспомнить: " + str(Rules.SKILLS[id].name) + active, "cross", id, true, Items.icon_at(Rules.SKILLS[id].icon))


const MAT_ICONS := {"ore": Vector2i(1, 17), "coal": Vector2i(11, 15), "ingot": Vector2i(3, 17), "silver": Vector2i(4, 17), "wood": Vector2i(0, 17), "cloth": Vector2i(5, 17), "hide": Vector2i(8, 17),
	"fish": Vector2i(3, 16), "herb": Vector2i(13, 11), "gem": Vector2i(15, 12), "star_iron": Vector2i(2, 17),
	"ancient_wood": Vector2i(0, 17), "moon_silk": Vector2i(6, 17), "prime_hide": Vector2i(8, 17)}
const FINE := {"ingot": "star_iron", "ore": "star_iron", "wood": "ancient_wood", "cloth": "moon_silk", "hide": "prime_hide"}


## Мастерская Горна: вкладки и карточки рецептов (workshop_page.gd).
func _workshop_page(p: Dictionary) -> void:
	shop.owner = self
	shop.build(p)


## Цепочка реликвий: по строке на рецепт — название, есть/нужно; кнопка активна, когда всего хватает.
## Компонент показывается, только если у героя есть хоть один нужный трофей, — чтобы не пугать списком.
func _relic_section(p: Dictionary, title: String, table: Dictionary) -> void:
	var shown := false
	for key in table:
		var started := table == Relics.RELICS
		for base in table[key].items:
			if Relics.count(p.inv, base) > 0:
				started = true
		if not started:
			continue
		if not shown:
			_header(title)
			shown = true
		var b: Dictionary = Items.BASES[key]
		var lock := "" if Relics.knows(p, key) else " [нет рецепта]"
		add_action("%s%s%s" % ["★ " if b.get("relic", false) else "", b.name, lock], "relic", key, Relics.can_make(p, key), _icon(key))
		var r: Dictionary = Relics.recipe(key)
		var pairs: Array = []
		for base in r.items:
			pairs.append([Items.BASES[base].name, Relics.count(p.inv, base), int(r.items[base])])
		for m in r.mats:
			pairs.append([Professions.NAMES.get(m, m), int(p.get("materials", {}).get(m, 0)), int(r.mats[m])])
		if not Relics.knows(p, key):
			_note("   нет рецепта: выбить с голема или элиты, собрать из обрывков")
		_need_line(pairs)


## Иконка материала с числом; название — во всплывающей подсказке. Редкие материалы подсвечены.
func _chip(cell: Vector2i, count: String, tip: String, rare: bool) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.tooltip_text = tip
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var ic := Kit.icon(cell, 14)
	if rare:
		ic.modulate = Color(1.25, 1.15, 1.6)
	box.add_child(ic)
	box.add_child(Kit.label(count, 9, Kit.GOLD if rare else Kit.TEXT))
	return box


func _header(text: String) -> void:
	if rows.get_child_count() > 0:
		rows.add_child(Kit.divider())
	rows.add_child(Kit.label(text, 9, Kit.GOLD))


func _smelt_silver_max(stock: Dictionary) -> int:
	var n := 99
	for m in Professions.SMELT_SILVER:
		n = mini(n, int(stock.get(m, 0)) / int(Professions.SMELT_SILVER[m]))
	return n


func _smelt_max(stock: Dictionary) -> int:
	return mini(int(stock.get("ore", 0)) / 2, int(stock.get("coal", 0)))


## Иконка предмета по его базе (оружие — из своего листа, остальное — из общего).
func _icon(base: String) -> Texture2D:
	return Items.icon({"base": base, "rarity": 0}) if Items.BASES.has(base) else null


## Пояснение мелким текстом с переносом по ширине окна.
## «Нужно»: каждый материал отдельной плашкой — зелёной, если хватает, красной, если нет.
func _need_line(pairs: Array) -> void:
	var flow := HFlowContainer.new()
	flow.custom_minimum_size = Vector2(300, 0)
	flow.add_theme_constant_override("h_separation", 10)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(10, 0)
	flow.add_child(pad)
	for pr in pairs:
		var enough: bool = int(pr[1]) >= int(pr[2])
		flow.add_child(Kit.label("%s %d/%d" % [pr[0], int(pr[1]), int(pr[2])], 9, Kit.OK if enough else Color(1.0, 0.5, 0.45)))
	rows.add_child(flow)


func _note(text: String) -> void:
	var l := Kit.label(text, 9, Kit.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(300, 0)
	rows.add_child(l)


## Выдаёт кнопку, отправляющую только идентификатор действия. Неактивна, если не хватает ресурсов.
func add_action(label: String, operation: String, arg: String = "", enabled: bool = true, ic: Texture2D = null) -> void:
	var b := Kit.button(label, func(): game.adventure(operation, arg))
	b.disabled = not enabled
	if ic != null:
		b.icon = ic
		b.add_theme_constant_override("icon_max_width", 16)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	rows.add_child(b)
