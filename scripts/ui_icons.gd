extends RefCounted
## Язык значков: одна и та же вещь во всех окнах обозначена одной иконкой, рядом — короткая подпись и число.
## Подробности живут во всплывающей подсказке.

const Kit := preload("res://scripts/ui_kit.gd")
const Affixes := preload("res://scripts/gear_affixes.gd")

const STAT := {"dmg": Vector2i(1, 5), "armor": Vector2i(1, 6)}
const AFFIX := {"frost": Vector2i(11, 21), "venom": Vector2i(1, 0), "blood": Vector2i(0, 3), "break": Vector2i(5, 0),
	"finish": Vector2i(0, 0), "opening": Vector2i(6, 0), "focus": Vector2i(11, 3), "harvest": Vector2i(10, 0),
	"resolve": Vector2i(0, 1), "hunter": Vector2i(4, 0), "cast": Vector2i(8, 0), "edge": Vector2i(9, 5),
	"echo": Vector2i(2, 3), "patience": Vector2i(11, 10), "tailwind": Vector2i(12, 3), "spark": Vector2i(9, 3)}
const SIGNATURE := {"weapon": Vector2i(0, 3), "head": Vector2i(5, 3), "body": Vector2i(15, 10), "feet": Vector2i(6, 0),
	"offhand": Vector2i(2, 6)}
## Надписи кнопок действий → значок.
const ACTION := {"Создать": Vector2i(4, 10), "Собрать": Vector2i(4, 10), "Выковать": Vector2i(4, 4), "Вковать": Vector2i(4, 4),
	"Сделать лучше": Vector2i(0, 2), "Да, сделать": Vector2i(4, 10), "Починить": Vector2i(4, 4), "Разобрать": Vector2i(6, 2), "Преобразовать": Vector2i(6, 2),
	"Самоцвет": Vector2i(15, 12), "В пыль": Vector2i(6, 2), "Пробудить": Vector2i(5, 8), "Обменять": Vector2i(13, 12), "Путь": Vector2i(8, 10), "Решить": Vector2i(12, 13)}
const UP := Vector2i(0, 2)
const SWAP := Vector2i(6, 2)
const ANVIL := Vector2i(4, 4)
const GIVE := Vector2i(13, 12)
const TAKE := Vector2i(12, 12)
const CHEST := Vector2i(11, 11)
const BAG := Vector2i(0, 10)
const FIND := Vector2i(8, 10)
const BACK := Vector2i(5, 2)
const PORTAL := Vector2i(14, 3)
const TIME := Vector2i(15, 10)
const BOOK := Vector2i(7, 4)


## «+6%» из описания бонуса.
static func value(key: String) -> String:
	var found := RegEx.create_from_string("\\+[0-9]+%?").search(Affixes.DETAILS[key])
	return found.get_string() if found else ""


## Описание без внутреннего названия: «+6% урона по отравленным».
static func about(key: String) -> String:
	var text: String = Affixes.DETAILS[key]
	return text.substr(text.find(" · ") + 3)


## «Яд» — короткое имя бонуса.
static func title(key: String) -> String:
	return str(Affixes.DETAILS[key]).get_slice(" · ", 0)


## Иконка и число; пояснение — при наведении.
static func chip(texture: Texture2D, text: String, tip := "", color := Kit.TEXT, size := 14, font := 11) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	h.tooltip_text = tip
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	if texture != null:
		h.add_child(picture(texture, size))
	if text != "":
		h.add_child(Kit.label(text, font, color))
	return h


## Сумма монетами по номиналам: значок и число. Прежнее содержимое ряда заменяется.
static func money(amount: int, box: HBoxContainer = null, size := 12) -> HBoxContainer:
	if box == null:
		box = HBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	box.add_theme_constant_override("separation", 4)
	box.tooltip_text = Items.format_coins(amount)
	var parts := Items.split_coins(amount)
	for i in 4:
		if parts[i] > 0 or (i == 3 and amount <= 0):
			box.add_child(chip(Items.coin_icon(i), str(parts[i]), "", Kit.GOLD, size, 9))
	return box


## Правило окна: значок и приглушённый текст.
static func hint(text: String) -> HBoxContainer:
	return chip(Items.icon_at(Vector2i(3, 0)), text, "", Kit.DIM, 12, 9)


## «✓» и «✕» — согласие и отказ.
static func mark(yes: bool, tip: String, cb: Callable) -> Button:
	var b := button(null, ("✓ " if yes else "✕ ") + tip, "", cb)
	b.add_theme_color_override("font_color", Kit.OK if yes else Kit.RED)
	return b


static func picture(texture: Texture2D, size := 14) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func button(texture: Texture2D, text: String, tip: String, cb: Callable, enabled := true, size := 16) -> Button:
	var b := Kit.button(text, cb)
	b.icon = texture
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", size)
	b.add_theme_constant_override("h_separation", 3)
	b.add_theme_font_size_override("font_size", 10)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if text != "" else HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = tip
	b.disabled = not enabled
	if not enabled:
		b.modulate = Color(1, 1, 1, 0.75)
	return b
