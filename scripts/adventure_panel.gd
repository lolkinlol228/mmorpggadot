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
var rows: VBoxContainer
var workshop := false


## Создаёт окно без изменения основного HUD.
func build(root: Control) -> void:
	var window := Kit.window("Приключения и мастерская", close)
	panel = window[0]
	panel.position = Vector2(12, 94)
	root.add_child(panel)
	var body: VBoxContainer = window[1]
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 270)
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
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var p: Dictionary = game.me
	if workshop:
		_workshop_page(p)
		return
	rows.add_child(Kit.label("E — взаимодействие · R — помощь союзнику", 9, Kit.DIM))
	add_action("Поднять ближайшего павшего союзника", "rescue")
	add_action("Разделать ближайшую тушу", "field")
	if Gifts.has_flag(p, "tame"):
		add_action("Приручить ослабленного волка", "tame")
	if Gifts.has_flag(p, "time_stop"):
		add_action("Замедлить время", "time_stop")
	if Gifts.has_flag(p, "copy_gift"):
		add_action("Скопировать дар ближайшего союзника", "copy")
	if Gifts.has_flag(p, "recall300"):
		for camp in p.get("visited", {}):
			add_action("Переместиться: " + str(Sites.CAMP_NAMES[camp]), "recall", camp)
	if Gifts.has_flag(p, "cross_skill"):
		for id in Rules.SKILLS:
			if id not in Rules.class_of(p).skills:
				var active := " ✓" if p.get("cross_skill", "") == id else ""
				add_action("Вспомнить: " + str(Rules.SKILLS[id].name) + active, "cross", id)


const MAT_ICONS := {"ore": Vector2i(1, 17), "coal": Vector2i(11, 15), "ingot": Vector2i(3, 17), "silver": Vector2i(4, 17), "wood": Vector2i(0, 17), "cloth": Vector2i(5, 17), "hide": Vector2i(8, 17),
	"fish": Vector2i(3, 16), "herb": Vector2i(13, 11), "gem": Vector2i(15, 12), "star_iron": Vector2i(2, 17),
	"ancient_wood": Vector2i(0, 17), "moon_silk": Vector2i(6, 17), "prime_hide": Vector2i(8, 17)}
const FINE := {"ingot": "star_iron", "ore": "star_iron", "wood": "ancient_wood", "cloth": "moon_silk", "hide": "prime_hide"}


## Мастерская: инструмент, материалы, рецепты (есть/нужно), разборка и самоцветы.
func _workshop_page(p: Dictionary) -> void:
	var stock: Dictionary = p.get("materials", {})
	var coins := int(p.get("coins", 0))
	var weapon: Dictionary = p.equip.get("weapon", {})
	if p.quests.step >= 2 and not weapon.is_empty():
		var forge := preload("res://scripts/weapon_forge.gd")
		var shards := Relics.count(p.inv, "golem_shard")
		_header("Перековка оружия · " + Items.display_name(weapon))
		_note("Горн вкуёт в надетое оружие одно особое свойство на выбор. Цена — 1 осколок ядра голема "
			+ "(у тебя: %d, падают с Каменного Голема). Свойство остаётся на этом оружии; " % shards
			+ "другое можно выковать позже за новый осколок — старое заменится.")
		for key in forge.OPTIONS[Items.style_of(weapon)]:
			var active: bool = key == weapon.get("forge")
			add_action(("✓ " if active else "") + forge.NAMES[key], "forge", key, not active and shards > 0, _icon("golem_shard"))
			_note("   " + forge.DESC[key])
	_header("Плавильня")
	var can := _smelt_max(stock)
	_note("2 куска железной руды + 1 уголь → 1 железный слиток. Из слитков куются оружие и инструменты. "
		+ "Руда у тебя: %d, уголь: %d." % [int(stock.get("ore", 0)), int(stock.get("coal", 0))])
	add_action("Выплавить слиток", "make", "smelt:1", can >= 1, Items.icon_at(MAT_ICONS.ingot))
	if can > 1:
		add_action("Выплавить всё · слитков: %d" % can, "make", "smelt:%d" % can, true, Items.icon_at(MAT_ICONS.ingot))
	var cs := _smelt_silver_max(stock)
	_note("2 куска серебряной руды + 1 уголь → 1 серебряный слиток. Серебряная руда — в глубоких жилах (нужна железная кирка). "
		+ "У тебя: %d." % int(stock.get("rich_ore", 0)))
	add_action("Выплавить серебро", "make", "smelt_silver:1", cs >= 1, Items.icon_at(MAT_ICONS.silver))
	if cs > 1:
		add_action("Всё серебро · слитков: %d" % cs, "make", "smelt_silver:%d" % cs, true, Items.icon_at(MAT_ICONS.silver))
	_header("Инструменты")
	for tool in GatherTools.TOOLS:                      # износ у каждого инструмента свой
		var w := GatherTools.wear(p, tool)
		rows.add_child(Kit.label("%s · износ %.0f / %d%s" % [GatherTools.title(p, tool), w, int(Professions.MAX_WEAR),
			"  — сломан" if w >= Professions.MAX_WEAR else ""], 9,
			Color(1.0, 0.55, 0.45) if w >= Professions.MAX_WEAR * 0.7 else Kit.TEXT))
	add_action("Починить все · 12 мед.", "repair", "", coins >= 12 and GatherTools.worn_any(p), GatherTools.icon("hammer", 2))
	_note("Простой → железный (железо + берёза) → серебряный (серебро + сосна). Железный открывает редкие источники, "
		+ "серебряный добывает быстрее и чаще вдвойне.")
	for tool in GatherTools.TOOLS:
		var t: Dictionary = GatherTools.TOOLS[tool]
		var cost := GatherTools.forge_cost(p, tool)
		if cost.is_empty():
			add_action("✓ " + GatherTools.title(p, tool), "", "", false, GatherTools.icon(tool, 2))
			continue
		add_action("Выковать: %s" % cost.name, "make", "tool:" + tool, GatherTools.can_forge(p, tool), GatherTools.icon(tool, 2))
		var pairs: Array = [["медяки", coins, int(cost.coins)]]
		for m in cost.mats:
			pairs.append([Professions.NAMES[m], int(stock.get(m, 0)), int(cost.mats[m])])
		_need_line(pairs)
		_note("   сейчас: %s%s" % [GatherTools.title(p, tool), (" · откроет: " + str(t.unlocks)) if GatherTools.tier(p, tool) == 1 else ""])
	_header("Материалы")
	var flow := HFlowContainer.new()
	flow.custom_minimum_size = Vector2(300, 0)
	flow.add_theme_constant_override("h_separation", 8)
	rows.add_child(flow)
	for material in stock:
		if int(stock[material]) > 0:
			flow.add_child(_chip(MAT_ICONS.get(str(material).trim_prefix("rich_"), Vector2i(1, 17)), "%d" % int(stock[material]),
				Professions.NAMES.get(material, material), str(material).begins_with("rich_") or material in FINE.values()))
	if flow.get_child_count() == 0:
		flow.add_child(Kit.label("пусто — собирай у источников (E)", 9, Kit.DIM))
	var levels: Dictionary = p.get("professions", {})
	for job in levels:
		rows.add_child(Kit.label("%s · ур. %d" % [Professions.PROFESSIONS[job], 1 + Professions.proficiency(p, job)], 9, Kit.DIM))
	_header("Рецепты")
	for base in Professions.RECIPES:
		var recipe: Array = Professions.RECIPES[base]
		var need := int(recipe[2])
		var have := int(stock.get(recipe[1], 0))
		add_action(str(Items.BASES[base].name), "make", base, have >= need, _icon(base))
		_need_line([[Professions.NAMES[recipe[1]], have, need]])
		if FINE.has(recipe[1]):
			var top := int(stock.get(FINE[recipe[1]], 0))
			var rich := int(stock.get("rich_" + str(recipe[1]), 0))
			if top >= need or rich >= need:
				var mat: String = FINE[recipe[1]] if top >= need else "rich_" + str(recipe[1])
				add_action("   ↳ из: %s (%d)" % [Professions.NAMES[mat], maxi(top, rich)], "make", base + ":fine", true, _icon(base))
	_relic_section(p, "Компоненты (из трофеев)", Relics.COMPONENTS)
	_relic_section(p, "Реликвии", Relics.RELICS)
	if Relics.count(p.inv, "recipe_scrap") > 0:
		_header("Рецепты")
		add_action("Собрать рецепт реликвии (случайный)", "relic", "scrap", Relics.can_make(p, "scrap"), _icon("recipe_scrap"))
		var need := Kit.label("   " + Relics.need_text(p, "scrap", Professions.NAMES), 9, Kit.DIM)
		rows.add_child(need)
	var known: Array = p.get("recipes", [])
	if not known.is_empty():
		var names := PackedStringArray()
		for key in known:
			names.append(Items.BASES[key].name)
		var kl := Kit.label("Изучено: " + ", ".join(names), 9, Color(1.0, 0.8, 0.45))
		kl.autowrap_mode = TextServer.AUTOWRAP_WORD
		kl.custom_minimum_size = Vector2(300, 0)
		rows.add_child(kl)
	var gear: Array = []
	for item in p.inv:
		if Items.slot_of(item) in Items.SLOTS:
			gear.append(item)
	if not gear.is_empty():
		_header("Разобрать на материалы")
		for item in gear:
			add_action(Items.display_name(item), "salvage", item.uid, true, Items.icon(item))
	if int(stock.get("gem", 0)) > 0:
		for item in gear:
			if Items.slot_of(item) == "weapon" and not item.get("socketed", false):
				add_action("Вставить самоцвет: " + Items.display_name(item), "make", "gem:" + str(item.uid), true, Items.icon_at(MAT_ICONS.gem))
	if Gifts.has_flag(p, "transmute"):
		_header("Преобразование (дар)")
		for key in stock:
			if Professions.NAMES.has("rich_" + str(key)):
				add_action("5 × %s → %s" % [Professions.NAMES[key], Professions.NAMES["rich_" + str(key)]], "transmute", key,
					int(stock[key]) >= 5, Items.icon_at(MAT_ICONS.get(key, Vector2i(1, 17))))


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
