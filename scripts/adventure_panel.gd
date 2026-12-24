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
var head: VBoxContainer       # слева: разделы мастерской — всегда на виду
var scroll: ScrollContainer
var hint: Label
var workshop := false
var station := ""      # печь или станок: своя страница без вкладок
var shop := preload("res://scripts/workshop_page.gd").new()   # вкладки и карточки мастерской


## Создаёт окно без изменения основного HUD.
func build(root: Control) -> void:
	var window := Kit.window("Мастерская Горна", close)
	panel = window[0]
	title_label = window[2]
	root.add_child(panel)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	window[1].add_child(body)
	head = VBoxContainer.new()
	head.custom_minimum_size.x = 122
	head.add_theme_constant_override("separation", 2)
	body.add_child(head)
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(main)
	hint = Kit.label("", 9, Kit.DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.add_child(hint)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	panel.hide()


func close() -> void:
	shop.ask = []
	panel.hide()


## Показывает активные действия или рецепты у мастерской.
func show_page(at_workshop: bool, at := "") -> void:
	if panel.visible and workshop == at_workshop and station == at:
		close()
		return
	workshop = at_workshop
	station = at
	shop.ask = []
	game.ui.shop.close_all()
	game.ui.pages.clear()
	head.visible = workshop and station == ""
	Kit.place(panel, Kit.PAGE if workshop else Rect2(170, 70, 300, 170))
	panel.show()
	refresh()


## Печь или ткацкий станок: только своё дело, без вкладок мастерской.
func show_station(at: String) -> void:
	shop.tab = "smelt" if at == "smelter" else "weave"
	show_page(true, at)


## Перестраивает список после подтверждённой хостом операции.
func refresh() -> void:
	if not panel.visible or game.me.is_empty():
		return
	for box in [rows, head]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	var p: Dictionary = game.me
	title_label.text = {"smelter": "Плавильня", "loom": "Ткацкий станок"}.get(station, "Мастерская Горна") if workshop else "Действия"
	if workshop:
		_workshop_page(p)
		return
	hint.text = "Помощь союзнику есть и на клавише R."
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
			if Rules.common_skill(id) and id not in Rules.class_of(p).skills:
				var active := " ✓" if p.get("cross_skill", "") == id else ""
				add_action("Вспомнить: " + str(Rules.SKILLS[id].name) + active, "cross", id, true, preload("res://scripts/skill_icons.gd").of(id))


## Мастерская Горна: вкладки и карточки рецептов (workshop_page.gd).
func _workshop_page(p: Dictionary) -> void:
	shop.owner = self
	shop.build(p)


## Выдаёт кнопку, отправляющую только идентификатор действия. Неактивна, если не хватает ресурсов.
func add_action(label: String, operation: String, arg: String = "", enabled: bool = true, ic: Texture2D = null) -> void:
	var b := Kit.card(Kit.button(label, func(): game.adventure(operation, arg)))
	b.custom_minimum_size.y = 24
	b.disabled = not enabled
	if ic != null:
		b.icon = ic
		b.add_theme_constant_override("icon_max_width", 16)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	rows.add_child(b)
