extends RefCounted
## Путь к реликвии в мастерской: рецепт, трофеи → части → реликвия. Для каждой строки видно, сколько есть,
## сколько нужно и где взять, а сверху назван следующий шаг. Счёт идёт на всю цепочку сразу:
## звёздное железо, которое уйдёт на часть, второй раз не засчитывается.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const Relics := preload("res://scripts/relics.gd")
const Guide := preload("res://scripts/item_guide.gd")
const Professions := preload("res://scripts/host_professions.gd")
const PART := 0.9            # собранное на часть почти равно самой части: остаётся нажать «Создать»


# ---------- счёт ----------

static func stock(p: Dictionary, base: String) -> int:
	return Relics.count(p.inv, base) if Items.BASES[base].slot == "trophy" else int(p.get("materials", {}).get(base, 0))


## [{base, need, have, parts: [{base, need, have}]}]: сначала части, потом находка и материалы.
static func steps(p: Dictionary, key: String) -> Array:
	var r: Dictionary = Relics.RELICS[key]
	var left := {}
	var take := func(base: String, need: int) -> Dictionary:
		var have: int = mini(need, left.get(base, stock(p, base)))
		left[base] = int(left.get(base, stock(p, base))) - have
		return {"base": base, "need": need, "have": have, "parts": []}
	var made := []
	var plain := []
	for base in r.items:
		(made if Relics.COMPONENTS.has(base) else plain).append(take.call(base, int(r.items[base])))
	for s in made:
		var c: Dictionary = Relics.COMPONENTS[s.base]
		var more: int = s.need - s.have
		for table in [c.items, c.mats]:
			for base in table:
				if more > 0:
					s.parts.append(take.call(base, int(table[base]) * more))
	for base in r.mats:
		plain.append(take.call(base, int(r.mats[base])))
	return made + plain


## Доля пути от 0 до 1. Единица — только когда можно ковать.
static func progress(p: Dictionary, key: String) -> float:
	var all := steps(p, key)
	var sum := 1.0 if Relics.knows(p, key) else 0.0
	for s in all:
		var done: float = float(s.have) / s.need
		if not s.parts.is_empty():
			var got := 0.0
			for q in s.parts:
				got += float(q.have) / q.need
			done += (1.0 - done) * PART * got / s.parts.size()
		sum += done
	return sum / (all.size() + 1)


static func percent(p: Dictionary, key: String) -> int:
	return floori(progress(p, key) * 100.0 + 0.001)


static func scroll(p: Dictionary, key: String) -> Dictionary:
	for it in p.inv:
		if it.base == "recipe_" + key:
			return it
	return {}


## Что делать прямо сейчас.
static func next(p: Dictionary, key: String) -> String:
	if Relics.can_make(p, key):
		return "всё собрано, нажми «Создать»!"
	if not Relics.knows(p, key) and not scroll(p, key).is_empty():
		return "изучи рецепт, он уже у тебя"
	var all := steps(p, key)
	for s in all:
		if s.have < s.need and Relics.COMPONENTS.has(s.base) and Relics.can_make(p, s.base):
			return "создай «%s»" % Items.BASES[s.base].name
	for s in all:
		for q in (s.parts if not s.parts.is_empty() else [s]):
			if q.have < q.need:
				return "собери «%s», ещё %d" % [Items.BASES[q.base].name, q.need - q.have]
	return "осталось найти рецепт"


static func recipe_source(p: Dictionary, key: String) -> String:
	var text := "Каменный Голем и элитные враги. Или собери случайный из обрывков: у тебя %d из %d" % [Relics.count(p.inv, "recipe_scrap"), int(Relics.SCRAP_RECIPE.items.recipe_scrap)]
	if Relics.COMPONENTS.has("recipe_" + key):
		var find: String = Relics.COMPONENTS["recipe_" + key].items.keys()[0]
		text += ". Ещё его дают за находку «%s»" % Items.BASES[find].name
	return text


# ---------- окно ----------

## shop — workshop_page.gd: owner, card(), sample(), icon_of().
static func build(shop, p: Dictionary, key: String) -> void:
	var rows: VBoxContainer = shop.owner.rows
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	rows.add_child(bar)
	bar.add_child(Icons.button(Items.icon_at(Icons.BACK), "Назад", "Назад\nКо всем реликвиям.", shop.open_path.bind("")))
	bar.add_child(Icons.chip(Items.icon_at(Icons.FIND), "Дальше: " + next(p, key), "Следующий шаг к реликвии", Kit.GOLD, 14, 9))
	shop.card(shop.icon_of(key), "★ " + str(Items.BASES[key].name), "", [], [["Создать", "relic", key, Relics.can_make(p, key)]],
		Items.color({"base": key, "rarity": Relics.RELIC_RARITY, "shiny": false}),
		[["Собрано от всего пути", Items.icon_at(Icons.UP), "Собрано %d%%" % percent(p, key)]], shop.sample(key))
	_recipe(shop, p, key)
	for s in steps(p, key):
		var from := _column()
		var button: Button = null
		if s.parts.is_empty():
			_need(shop, from, s, s.have < s.need or not Relics.COMPONENTS.has(s.base))
			_row(rows, [from])
			continue
		for q in s.parts:
			_need(shop, from, q, true)
		button = Icons.button(Items.icon_at(Icons.ACTION["Создать"]), "Создать", "Создать\nСпишется на одну штуку, часть ляжет в мешок трофеев." if Relics.can_make(p, s.base) else "Создать\nСейчас недоступно: не всё собрано.",
			func(): shop.owner.game.adventure("relic", s.base), Relics.can_make(p, s.base), 16)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not button.disabled:
			Kit.primary(button)
		var arrow := Kit.label("→", 18, Kit.GOLD)
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var into := _column()
		into.custom_minimum_size.x = 104
		into.size_flags_horizontal = Control.SIZE_FILL
		_need(shop, into, s, false)
		_row(rows, [from, arrow, into, button])


static func _recipe(shop, p: Dictionary, key: String) -> void:
	var col := _column()
	var known := Relics.knows(p, key)
	col.add_child(Icons.chip(shop.icon_of("recipe_" + key), "Рецепт изучен" if known else "Рецепт ещё не изучен", "Рецепт\nБез него реликвию не выковать.", Kit.OK if known else Kit.RED, 18, 9))
	var line := [col]
	if not known:
		var have := scroll(p, key)
		if have.is_empty():
			col.add_child(_where(recipe_source(p, key)))
		else:
			var b := Kit.primary(Icons.button(null, "Изучить", "Изучить\nСвиток исчезнет, рецепт останется навсегда.", func(): shop.owner.game.eco("use", have.uid)))
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.append(b)
	_row(shop.owner.rows, line)


static func _column() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	return v


static func _need(shop, col: Control, q: Dictionary, where: bool) -> void:
	var b: Dictionary = Items.BASES[q.base]
	var chip: Control = shop.need([str(Professions.NAMES.get(q.base, b.name)), shop.icon_of(q.base), q.have, q.need, q.base], 18)
	col.add_child(chip)
	if where and q.have < q.need:
		col.add_child(_where(Guide.source(q.base)))


## Под названием, вровень с ним.
static func _where(text: String) -> Control:
	var l := Kit.label("Где взять: " + text, 9, Kit.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_theme_constant_override("margin_left", 21)
	m.add_theme_constant_override("margin_top", -3)
	m.add_theme_constant_override("margin_bottom", 2)
	m.add_child(l)
	return m


static func _row(rows: Control, parts: Array) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Kit.box("card", 4))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(h)
	for part in parts:
		h.add_child(part)
	rows.add_child(box)
