extends Control
## Ячейка предмета: вдавленная рамка (ui_kit), подсветка при наведении, иконка,
## уголок и свечение по редкости, искры у сияющих, своя всплывающая подсказка.

signal clicked
signal alt_clicked             # правый клик: замок
signal tossed                  # Q над вещью: выбросить
signal activated               # двойной щелчок: надеть, выпить
signal pointed(on: bool)       # мышь пришла и ушла

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const Guard := preload("res://scripts/item_guard.gd")
const Memory := preload("res://scripts/relic_memory.gd")
const SIZE := 26.0
const PRICE := Color("#f0a060")       # чем платишь: тот же цвет, что в карточке выбора
## Начало строки подсказки → значок и то, что остаётся от текста.
const LINE_ICONS := [["К базовому урону ", Vector2i(1, 5), "Урон "], ["Броня +", Vector2i(1, 6), "Броня +"], ["Уровень предмета ", Vector2i(5, 0), "Уровень "],
	["Один удар ", Vector2i(9, 5), "Удар "], ["По группе · ", Vector2i(12, 3), "По группе: "], ["3 попадания ЛКМ", Vector2i(11, 3), "3 попадания ЛКМ"],
	["Для класса: ", Vector2i(7, 3), "Класс: "], ["Ковка Горна · ", Vector2i(4, 4), "Ковка: "], ["Цена у торговки: ", Vector2i(10, 12), "Цена: "],
	["Найден: ", Vector2i(7, 10), "Найден: "],
	["Отнеси на место: ", Vector2i(7, 10), "Отнеси на место: "], ["Где взять: ", Vector2i(7, 10), "Где взять: "], ["Нужно для: ", Vector2i(4, 10), "Нужно для: "]]

static var _sb_normal: StyleBox
static var _sb_hover: StyleBox

var item = null              # Dictionary или null
var placeholder: Texture2D   # бледная иконка пустого слота снаряжения
var upgrade := false         # лучше того, что надето: зелёная стрелка
var marked := false          # предмет выложен в обмен
var hovered := false
var picked := false          # выбрана: о ней рассказывает карточка
var quiet := false           # без всплывающей подсказки: всё уже в карточке
var check_t := 0.0
var t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _sb_normal == null:
		_sb_normal = Kit.box("slot", 0)
		_sb_hover = Kit.box("slot_hover", 0)
	mouse_entered.connect(func():
		hovered = true
		if item != null:
			Sfx.play("hover")
		pointed.emit(true)
		queue_redraw())
	mouse_exited.connect(func():
		hovered = false
		pointed.emit(false)
		queue_redraw())


func set_item(it, mark := false) -> void:
	item = it if (it is Dictionary and not it.is_empty()) else null
	marked = mark
	upgrade = is_upgrade(item)
	# текст зависит от самой вещи: Tips перестраивает подсказку, когда в ячейке оказался другой предмет
	tooltip_text = "item:%d" % hash(item) if item != null and not quiet else ""
	queue_redraw()


func _process(delta: float) -> void:
	check_t -= delta
	if check_t <= 0.0 and item != null and is_visible_in_tree():   # надел другое — стрелки обновились
		check_t = 0.5
		var better := is_upgrade(item)
		if better != upgrade:
			upgrade = better
			queue_redraw()
	if item != null and (Items.is_jackpot(item) or int(item.rarity) >= 3):
		t += delta
		queue_redraw()


func _input(event: InputEvent) -> void:
	if hovered and item != null and is_visible_in_tree() and not tossed.get_connections().is_empty() \
			and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_Q \
			and not get_viewport().gui_get_focus_owner() is LineEdit:
		tossed.emit()
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if event.double_click and not activated.get_connections().is_empty():
			activated.emit()
		else:
			clicked.emit()
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and item != null:
		alt_clicked.emit()
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(_sb_hover if hovered or picked else _sb_normal, r)
	if item == null:
		if placeholder:
			draw_texture_rect(placeholder, r.grow(-5), false, Color(1, 1, 1, 0.3))
		return
	var c := Items.color(item)
	var rar := int(item.rarity)
	if rar >= 1 or item.shiny:
		var pulse := 0.5 + 0.5 * sin(t * 4.0)
		var a := 0.08 + rar * 0.035 + (pulse * 0.12 if Items.is_jackpot(item) else 0.0)
		draw_rect(r.grow(-2), Color(c, a))
		draw_rect(r.grow(-1), Color(c, 0.9), false, 1.0)
	if marked:
		draw_rect(r.grow(-2), Color(1, 0.85, 0.3, 0.28))
	draw_texture_rect(Items.icon(item), r.grow(-3), false)
	if rar >= 1:
		var n := 3.0 + rar
		draw_colored_polygon(PackedVector2Array([Vector2(1, 1), Vector2(1 + n, 1), Vector2(1, 1 + n)]), c)
	if upgrade:
		draw_arrow(self, Vector2(size.x - 6, 6))
	if picked:
		draw_rect(r.grow(-0.5), Color("#fff0c4"), false, 1.0)
	if item.shiny:
		for i in 3:
			var a := t * 2.0 + i * TAU / 3.0
			draw_rect(Rect2(size / 2 + Vector2(cos(a), sin(a)) * 10.0 - Vector2.ONE, Vector2(2, 2)), Items.SHINY_COLOR)
	if marked:
		draw_string(get_theme_default_font(), Vector2(size.x - 8, size.y - 2), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.85, 0.3))
	if Guard.locked(item):                       # замок: дужка и корпус
		var at := Vector2(size.x - 8, size.y - 9)
		draw_rect(Rect2(at + Vector2(-1, 2), Vector2(7, 6)), Color(0.08, 0.06, 0.1))
		for part in [Rect2(1, 0, 3, 1), Rect2(0, 1, 1, 2), Rect2(4, 1, 1, 2)]:
			draw_rect(Rect2(at + part.position, part.size), Color(0.85, 0.85, 0.9))
		draw_rect(Rect2(at + Vector2(0, 3), Vector2(5, 4)), Color(1.0, 0.82, 0.35))
		draw_rect(Rect2(at + Vector2(2, 4), Vector2(1, 2)), Color(0.3, 0.2, 0.08))
	var sign := Memory.mark(Memory.state(item))
	if sign != null:                             # память вещи: свободный левый нижний угол
		draw_texture(sign, Vector2(1, size.y - 12))
	var count := int(item.get("count", 1))
	if count > 1 or (Items.BASES.has(item.base) and Items.is_stack(item)):   # число в стопке видно сразу, без наведения
		var font := get_theme_default_font()
		var text := str(count) if count < 1000 else "%dk" % (count / 1000)
		draw_string(font, Vector2(1, size.y - 2), text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 3, 10, Color(0, 0, 0, 0.9))
		draw_string(font, Vector2(0, size.y - 3), text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 3, 10, Color(1, 0.95, 0.8))


func _make_custom_tooltip(_for_text: String) -> Object:
	if item == null or quiet:
		return null
	if not tooltip_text.begins_with("item:"):          # своя короткая подсказка, как у зелья внизу экрана
		return null
	return make_item_tooltip(item)


static func make_item_tooltip(it: Dictionary, note := "") -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	var lines := Items.tooltip(it).split("\n")
	var col := Items.color(it)
	var name := Kit.label(lines[0], 18, col)
	v.add_child(name)
	v.add_child(Kit.label(lines[1], 9, col.darkened(0.15)))
	v.add_child(Kit.divider())
	for i in range(2, lines.size()):
		var c := Kit.TEXT
		if lines[i].begins_with("К базовому урону") or lines[i].begins_with("Броня"):
			c = Color(0.6, 0.9, 0.55)
		elif lines[i].begins_with("★") or lines[i].begins_with("Уникальный"):
			c = Items.SHINY_COLOR
		elif lines[i].begins_with("Найден") or lines[i].begins_with("Серийный"):
			c = Kit.DIM
		elif lines[i].begins_with("Цена: "):
			c = PRICE
		elif lines[i].begins_with("Для класса"):
			c = Color(0.6, 0.9, 0.55) if _fits_me(it) else Kit.RED
		v.add_child(_line(lines[i], c, Items.slot_of(it)))
		if lines[i].begins_with("Для класса") and not _fits_me(it):
			v.add_child(Kit.label("Чужой класс: только %d%% характеристик" % int(Rules.OFF_CLASS * 100), 9, Kit.RED))
	_compare(v, it)
	if note != "":
		v.add_child(Kit.divider())
		v.add_child(Kit.label(note, 9, Kit.GOLD))
	for row in v.get_children():                 # длинные строки переносятся, а не растягивают окно
		var l = row if row is Label else (row.get_child(-1) if row.get_child_count() > 0 else null)
		if l is Label and l != name:
			Kit.wrap(l, 9, 260.0)
	return v


## Сравнение с тем, что надето сейчас: «Броня 40 → 48 (+8)».
static func _compare(v: VBoxContainer, it: Dictionary) -> void:
	var scene = Engine.get_main_loop().current_scene
	var slot := Items.slot_of(it)
	if scene == null or not ("me" in scene) or scene.me.is_empty() or slot not in Items.SLOTS:
		return
	var worn = scene.me.get("equip", {}).get(slot)
	var empty: bool = not worn is Dictionary or worn.is_empty()
	if is_upgrade(it):
		v.add_child(Kit.label("▲ Место свободно: можно надеть" if empty else "▲ Лучше надетой вещи", 9, Kit.OK))
	if empty or worn.get("uid") == it.get("uid"):
		return
	v.add_child(Kit.divider())
	v.add_child(Kit.label("Сейчас надето: " + Items.display_name(worn), 9, Items.color(worn)))
	for d in [["dmg", "Урон в секунду" if slot == "weapon" else "Урон"], ["armor", "Броня"]]:
		var a := int(worn.get(d[0], 0))
		var b := int(it.get(d[0], 0))
		if slot == "weapon" and d[0] == "dmg":      # быстрый меч может быть лучше тяжёлого топора
			a = roundi(Rules.gear_power(scene.me, worn))
			b = roundi(Rules.gear_power(scene.me, it))
		if a > 0 or b > 0:
			v.add_child(Icons.chip(Items.icon_at(Icons.STAT[d[0]]), "%s %d → %d (%+d)" % [d[1], a, b, b - a], "",
				Kit.DIM if a == b else (Kit.OK if b > a else Kit.RED), 12, 9))


## Строка подсказки со значком: глаз находит урон, броню и бонусы, не читая.
static func _line(text: String, color: Color, slot: String) -> Control:
	if text.begins_with("◆ "):
		for key in Icons.AFFIX:
			if text == "◆ " + Icons.Affixes.DETAILS[key]:
				var tier: int = Icons.Affixes.TIER[key]                # редкость видна цветом и словом
				return Icons.chip(Items.icon_at(Icons.AFFIX[key]), Icons.Affixes.DETAILS[key] + (" · " + Icons.Affixes.TIER_NAMES[tier] if tier > 0 else ""), "",
					Icons.Affixes.TIER_COLORS[tier] if tier > 0 else color, 12, 9)
	if Icons.SIGNATURE.has(slot) and text == "★ " + Icons.Affixes.SIGNATURE[slot]:
		return Icons.chip(Items.icon_at(Icons.SIGNATURE[slot]), text.trim_prefix("★ "), "", color, 12, 9)
	for row in LINE_ICONS:
		if text.begins_with(row[0]):
			return Icons.chip(Items.icon_at(row[1]), row[2] + text.trim_prefix(row[0]), "", color, 12, 9)
	return Kit.label(text, 9, color)


static func is_upgrade(it) -> bool:
	var scene = Engine.get_main_loop().current_scene
	return scene != null and "me" in scene and Rules.is_upgrade(scene.me, it)


## Стрелка «вещь лучше надетой» — одна и та же в сумке и на земле.
static func draw_arrow(canvas: CanvasItem, at: Vector2) -> void:
	for grow in [1.0, 0.0]:
		var c: Color = Color(0.05, 0.12, 0.05) if grow > 0.0 else Color(0.4, 1.0, 0.4)
		canvas.draw_rect(Rect2(at + Vector2(-1, -1), Vector2(2, 5)).grow(grow), c)
		for i in 3:
			canvas.draw_rect(Rect2(at + Vector2(-1 - i, -3 + i), Vector2(2 + i * 2, 1)).grow(grow), c)


## Свой ли предмет для героя этого игрока (в меню и вне игры — считаем своим).
static func _fits_me(it: Dictionary) -> bool:
	var scene = Engine.get_main_loop().current_scene
	if scene == null or not ("me" in scene) or scene.me.is_empty():
		return true
	return Rules.fits(scene.me, it)
