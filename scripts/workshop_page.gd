extends RefCounted
## Мастерская Горна: вкладки сверху, внутри — карточки рецептов.
## Карточка: иконка и название, под ним — что нужно (иконка материала, «есть/нужно» зелёным или красным),
## справа — кнопка. Так видно сразу, что можно сделать и чего не хватает.

const Kit := preload("res://scripts/ui_kit.gd")
const GatherTools := preload("res://scripts/gather_tools.gd")
const Professions := preload("res://scripts/host_professions.gd")
const Relics := preload("res://scripts/relics.gd")
const Gifts := preload("res://scripts/gifts.gd")

const TABS := [["gear", "Снаряжение"], ["supplies", "Расходники"], ["smelt", "Плавильня"], ["tools", "Инструменты"],
	["relics", "Реликвии"], ["misc", "Перековка и разбор"]]
const HINTS := {
	"gear": "Оружие и броня из материалов. Из лучших материалов вещь выходит выше уровнем и чаще редкой.",
	"supplies": "Еда, свитки и книги. Карты местности рисует картограф Лина у колодца.",
	"smelt": "Руда и уголь превращаются в слитки — из них куются оружие и инструменты.",
	"tools": "Простой → железный → серебряный → кобальтовый. Каждый тир открывает свои источники. Кобальт и железное дерево добываются серебряными инструментами; древнее дерево требует кобальтового.",
	"relics": "Трофеи с врагов → компонент → реликвия. Для реликвии нужен изученный рецепт.",
	"misc": "Разобрать ненужные вещи на материалы, вставить самоцвет, перековать оружие.",
}
const MAT_ICONS := {"ore": Vector2i(1, 17), "coal": Vector2i(11, 15), "ingot": Vector2i(3, 17), "silver": Vector2i(4, 17),
	"wood": Vector2i(0, 17), "cloth": Vector2i(5, 17), "hide": Vector2i(8, 17), "fish": Vector2i(3, 16), "herb": Vector2i(13, 11),
	"gem": Vector2i(15, 12), "star_iron": Vector2i(2, 17), "ancient_wood": Vector2i(0, 17), "moon_silk": Vector2i(6, 17),
	"prime_hide": Vector2i(8, 17), "rich_ore": Vector2i(1, 17), "oak": Vector2i(0, 17), "rich_wood": Vector2i(0, 17), "rich_cloth": Vector2i(6, 17),
	"rich_hide": Vector2i(8, 17), "rich_fish": Vector2i(3, 16), "rich_herb": Vector2i(13, 11)}
const FINE := {"ingot": "star_iron", "wood": "ancient_wood", "cloth": "moon_silk", "hide": "prime_hide"}
const RED := Color(1.0, 0.5, 0.45)

var owner          # adventure_panel.gd: game, rows
var tab := "gear"


func build(p: Dictionary) -> void:
	_tabs()
	var hint := Kit.label(HINTS[tab], 11, Kit.DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(320, 0)
	owner.head.add_child(hint)
	match tab:
		"gear": _gear(p, false)
		"supplies": _gear(p, true)
		"smelt": _smelt(p)
		"tools": _tools(p)
		"relics": _relics(p)
		"misc": _misc(p)


func _tabs() -> void:
	var flow := HFlowContainer.new()
	flow.custom_minimum_size = Vector2(330, 0)
	flow.add_theme_constant_override("h_separation", 2)
	flow.add_theme_constant_override("v_separation", 2)
	for t in TABS:
		var b := Kit.button(t[1], func(): _open(t[0]))
		b.toggle_mode = true
		b.button_pressed = t[0] == tab
		if t[0] == tab:
			b.add_theme_color_override("font_pressed_color", Kit.GOLD)
		flow.add_child(b)
	owner.head.add_child(flow)


func _open(t: String) -> void:
	tab = t
	owner.refresh()


# ---------- карточка ----------

## pairs: [[имя, иконка (Texture2D|null), есть, нужно]]; buttons: [[надпись, операция, аргумент, можно]]
func card(icon: Texture2D, title: String, sub: String, pairs: Array, buttons: Array, title_color: Color = Kit.TEXT) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Kit.box("slot", 3))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	box.add_child(h)
	var ic := TextureRect.new()
	ic.texture = icon
	ic.custom_minimum_size = Vector2(24, 24)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var heading := Kit.label(title, 11, title_color.lightened(0.25))
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(heading)
	if sub != "":
		var s := Kit.label(sub, 11, Kit.DIM)
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.custom_minimum_size = Vector2(170, 0)
		v.add_child(s)
	if not pairs.is_empty():
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		for pr in pairs:
			var chip := HBoxContainer.new()
			chip.add_theme_constant_override("separation", 2)
			chip.tooltip_text = str(pr[0])
			chip.mouse_filter = Control.MOUSE_FILTER_PASS
			if pr[1] != null:
				var t := TextureRect.new()
				t.texture = pr[1]
				t.custom_minimum_size = Vector2(12, 12)
				t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				t.mouse_filter = Control.MOUSE_FILTER_IGNORE
				chip.add_child(t)
			chip.add_child(Kit.label(str(pr[0]), 11, Kit.TEXT))
			chip.add_child(Kit.label("%d/%d" % [int(pr[2]), int(pr[3])], 11, Kit.OK if int(pr[2]) >= int(pr[3]) else RED))
			flow.add_child(chip)
		v.add_child(flow)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 2)
	bv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for b in buttons:
		var btn := Kit.button(b[0], func(): owner.game.adventure(b[1], b[2]))
		btn.add_theme_font_size_override("font_size", 11)
		btn.disabled = not b[3]
		btn.custom_minimum_size = Vector2(62, 0)
		bv.add_child(btn)
	h.add_child(bv)
	owner.rows.add_child(box)


func mat(p: Dictionary, key: String, need: int) -> Array:
	return [Professions.NAMES.get(key, key), Items.icon_at(MAT_ICONS.get(key, Vector2i(1, 17))),
		int(p.get("materials", {}).get(key, 0)), need]


func item_need(p: Dictionary, base: String, need: int) -> Array:
	return [Items.BASES[base].name, Items.icon({"base": base, "rarity": 0}), Relics.count(p.inv, base), need]


func icon_of(base: String) -> Texture2D:
	return Items.icon({"base": base, "rarity": 0}) if Items.BASES.has(base) else null


# ---------- вкладки ----------

func _gear(p: Dictionary, supplies: bool) -> void:
	var stock: Dictionary = p.get("materials", {})
	for base in Professions.RECIPES:
		var b: Dictionary = Items.BASES[base]
		var is_gear: bool = b.slot in Items.SLOTS
		if is_gear == supplies:
			continue
		var r: Array = Professions.RECIPES[base]
		var need := int(r[2])
		var buttons: Array = [["Создать", "make", base, int(stock.get(r[1], 0)) >= need]]
		var pairs: Array = [mat(p, str(r[1]), need)]
		if FINE.has(r[1]):                               # из лучшего материала — выше уровень и редкость
			var top: String = FINE[r[1]]
			var rich := "rich_" + str(r[1]) if r[1] != "ingot" else "rich_ore"
			var best := top if int(stock.get(top, 0)) >= need else rich
			var middle: String = {"ingot":"cobalt_ore", "wood":"ironwood", "hide":"thick_hide"}.get(r[1], "")
			if int(stock.get(top,0)) < need and middle != "" and int(stock.get(middle,0)) >= need:
				best = middle
			if int(stock.get(best, 0)) >= need:
				buttons.append(["Из лучшего", "make", base + ":fine", true])
				pairs.append(mat(p, best, need))
		var who: String = Rules.classes_for(base)
		card(icon_of(base), str(b.name), ("Классы · " + who) if who != "" else "", pairs, buttons)


func _smelt(p: Dictionary) -> void:
	var stock: Dictionary = p.get("materials", {})
	var iron := mini(int(stock.get("ore", 0)) / 2, int(stock.get("coal", 0)))
	card(Items.icon_at(MAT_ICONS.ingot), "Железный слиток", "2 железной руды + 1 уголь",
		[mat(p, "ore", 2), mat(p, "coal", 1)],
		[["×1", "make", "smelt:1", iron >= 1], ["Всё (%d)" % iron, "make", "smelt:%d" % maxi(1, iron), iron > 1]])
	var silver := 99
	for m in Professions.SMELT_SILVER:
		silver = mini(silver, int(stock.get(m, 0)) / int(Professions.SMELT_SILVER[m]))
	card(Items.icon_at(MAT_ICONS.silver), "Серебряный слиток", "2 серебряной руды + 1 уголь. Серебро — в глубоких жилах (железная кирка)",
		[mat(p, "rich_ore", 2), mat(p, "coal", 1)],
		[["×1", "make", "smelt_silver:1", silver >= 1], ["Всё (%d)" % silver, "make", "smelt_silver:%d" % maxi(1, silver), silver > 1]])


func _tools(p: Dictionary) -> void:
	var coins := int(p.get("coins", 0))
	card(GatherTools.icon("hammer", 2), "Починить все инструменты", "12 медяков",
		[["медяки", Items.coin_icon(3), coins, 12]], [["Починить", "repair", "", coins >= 12 and GatherTools.worn_any(p)]])
	for tool in GatherTools.TOOLS:
		var w := GatherTools.wear(p, tool)
		var cost := GatherTools.forge_cost(p, tool)
		var state := "износ %.0f / %d%s" % [w, int(Professions.MAX_WEAR), " — сломан, почини" if w >= Professions.MAX_WEAR else ""]
		if cost.is_empty():
			card(GatherTools.icon(tool, 2), GatherTools.title(p, tool), state + " · лучший тир", [], [], Kit.GOLD)
			continue
		var pairs: Array = [["медяки", Items.coin_icon(3), coins, int(cost.coins)]]
		for m in cost.mats:
			pairs.append(mat(p, m, int(cost.mats[m])))
		var extra := " · " + str({1:GatherTools.TOOLS[tool].unlocks,2:"дуб или сосна для рукояти; откроет кобальт, железное дерево, морозник и толстые шкуры",3:"откроет звёздную жилу, древнее дерево, луноцвет и шкуры вожака"}.get(GatherTools.tier(p,tool),""))
		card(GatherTools.icon(tool, GatherTools.tier(p, tool)), "%s → %s" % [GatherTools.title(p, tool), cost.name],
			state + extra, pairs, [["Выковать", "make", "tool:" + tool, GatherTools.can_forge(p, tool)]])


func _relics(p: Dictionary) -> void:
	var known: Array = p.get("recipes", [])
	owner.rows.add_child(Kit.label("Компоненты", 9, Kit.GOLD))
	for key in Relics.COMPONENTS:
		_relic_card(p, key)
	owner.rows.add_child(Kit.label("Реликвии · изучено рецептов: %d из %d" % [known.size(), Relics.RELICS.size()], 9, Kit.GOLD))
	for key in Relics.RELICS:
		_relic_card(p, key)
	owner.rows.add_child(Kit.label("Рецепт из обрывков", 9, Kit.GOLD))
	_relic_card(p, "scrap")


func _relic_card(p: Dictionary, key: String) -> void:
	var r: Dictionary = Relics.recipe(key)
	var pairs: Array = []
	for base in r.items:
		pairs.append(item_need(p, base, int(r.items[base])))
	for m in r.mats:
		pairs.append(mat(p, m, int(r.mats[m])))
	if key == "scrap":
		card(icon_of("recipe_scrap"), "Случайный рецепт реликвии", "из тех, что ты ещё не знаешь", pairs,
			[["Собрать", "relic", "scrap", Relics.can_make(p, "scrap")]])
		return
	var b: Dictionary = Items.BASES[key]
	var known := Relics.knows(p, key)
	var sub := ""
	if b.get("relic", false):
		sub = "рецепт изучен" if known else "нет рецепта: с голема, элиты или из обрывков"
	card(icon_of(key), ("★ " if b.get("relic", false) else "") + str(b.name), sub, pairs,
		[["Создать", "relic", key, Relics.can_make(p, key)]], Items.color({"base": key, "rarity": 4, "shiny": false}) if b.get("relic", false) else Kit.TEXT)


func _misc(p: Dictionary) -> void:
	var stock: Dictionary = p.get("materials", {})
	var weapon: Dictionary = p.equip.get("weapon", {})
	if p.get("quests", {}).get("step", 0) >= 2 and not weapon.is_empty():
		var forge := preload("res://scripts/weapon_forge.gd")
		var shards := Relics.count(p.inv, "golem_shard")
		owner.rows.add_child(Kit.label("Перековка: " + Items.display_name(weapon), 9, Kit.GOLD))
		for key in forge.OPTIONS[Items.style_of(weapon)]:
			var active: bool = key == weapon.get("forge")
			card(icon_of("golem_shard"), ("✓ " if active else "") + str(forge.NAMES[key]), str(forge.DESC[key]),
				[item_need(p, "golem_shard", 1)], [["Вковать", "forge", key, not active and shards > 0]])
	else:
		var next := "Поговори с Рыбаком у Пристани, затем покажи осколок Голема Горну."
		if p.get("quests", {}).get("step", 0) >= 2:
			next = "Надень оружие, которое хочешь перековать."
		var hint := Kit.label(next, 11, Kit.GOLD)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		owner.rows.add_child(hint)
	var gear: Array = p.inv.filter(func(it): return Items.slot_of(it) in Items.SLOTS)
	owner.rows.add_child(Kit.label("Разобрать на материалы — выход идёт в мешок ресурсов", 9, Kit.GOLD))
	if gear.is_empty():
		owner.rows.add_child(Kit.label("в сумке нет вещей для разбора", 9, Kit.DIM))
	else:
		card(GatherTools.icon("hammer", 2), "Разобрать всё", "все вещи из сумки, кроме реликвий", [], [["Разобрать всё", "salvage", "*", true]])
	for it in gear:
		var y: Array = Professions.salvage_yield(it)
		var buttons: Array = [["Разобрать", "salvage", it.uid, not Items.is_relic(it)]]
		if Items.slot_of(it) == "weapon" and not it.get("socketed", false) and int(stock.get("gem", 0)) > 0:
			buttons.append(["Самоцвет", "make", "gem:" + str(it.uid), true])
		card(Items.icon(it), Items.display_name(it), "%s · ур. %d · даст: %s ×%d" % [Items.RARITY_NAMES[int(it.rarity)],
			int(it.get("lvl", 1)), Professions.NAMES[y[0]], int(y[1])], [], buttons, Items.color(it))
	if Gifts.has_flag(p, "transmute"):
		owner.rows.add_child(Kit.label("Преобразование (дар)", 9, Kit.GOLD))
		for key in stock:
			if Professions.NAMES.has("rich_" + str(key)):
				card(Items.icon_at(MAT_ICONS.get(key, Vector2i(1, 17))), "5 × %s → %s" % [Professions.NAMES[key], Professions.NAMES["rich_" + str(key)]],
					"", [mat(p, key, 5)], [["Преобразовать", "transmute", key, int(stock[key]) >= 5]])
