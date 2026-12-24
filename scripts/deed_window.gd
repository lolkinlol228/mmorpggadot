extends CenterContainer
## Окно решения: слова жителя и два пути рядом, у каждого выгода и цена. Выбор подтверждают, передумать потом нельзя.

const Kit := preload("res://scripts/ui_kit.gd")
const Card := preload("res://scripts/choice_card.gd")
const Deeds := preload("res://scripts/deeds.gd")
const Memory := preload("res://scripts/relic_memory.gd")
const SkillIcons := preload("res://scripts/skill_icons.gd")

var shop                         # ui_shop.gd
var deed := -1
var order := ""
var pick := -1
var codes: Array = []              # что отправить вместо номера карточки, если ряд бывает разным
var send: Array = []               # готовые команды хосту, если решают про одну вещь: [операция, аргумент]
var lack: Array = []               # на какие пути не хватает материалов
var cards: Array = []
var row: HBoxContainer
var title: Label
var text: Label
var ok: Button


func build(owner) -> void:
	shop = owner
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	var w := Kit.window("", hide)
	add_child(w[0])
	title = w[2]
	var sheet := Kit.paper(8)
	w[1].add_child(sheet)
	text = Kit.ink("", 11)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 380
	sheet.add_child(text)
	row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	w[1].add_child(row)
	var note := Kit.label("Потом передумать нельзя. Чем это обернётся дальше, узнаешь не сразу.", 9, Kit.DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w[1].add_child(note)
	ok = Kit.primary(Kit.button("Подтвердить", _send))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	w[1].add_child(ok)
	shop.add_child(self)


func open(i: int) -> void:
	show_row(Deeds.LIST[i], "riddle:deed:", i * 10)


## act — что сказать хосту, к нему добавится base + номер пути.
func show_row(d: Dictionary, act: String, base: int) -> void:
	order = act
	deed = base
	pick = -1
	codes = d.get("codes", [])
	send = d.get("send", [])
	lack = d.get("lack", [])
	title.text = d.title
	text.text = "%s: «%s»" % [d.who, d.text]
	for c in cards:
		c.queue_free()
	cards.clear()
	var wide := 194.0 if d.ways.size() < 3 else 150.0
	for k in d.ways.size():
		var way: Array = d.ways[k]
		var card: Array = Card.make(way[1], "", "", way[2], way[3], _choose.bind(k), wide, 0.0)
		row.add_child(card[0])
		if d.has("icons"):
			_icon(card[1], d.icons[k])
		card[0].custom_minimum_size.y = _tall(card[1], wide - 18.0)
		cards.append(card[0])
	_refresh()
	show()
	Sfx.play("open")


## Рисунок под названием: вещь увидишь в сумке такой же, умение — на панели.
func _icon(v: VBoxContainer, thing: String) -> void:
	var t := TextureRect.new()
	var sign := Memory.mark(thing)
	if Memory.WAYS.has(thing) and sign == null:
		return
	t.texture = sign if sign != null else SkillIcons.of(thing) if Rules.SKILLS.has(thing) else Items.icon({"base": thing, "rarity": 3})
	t.custom_minimum_size = Vector2(0, 32 if sign == null else 22)        # знак 11 точек: ровно вдвое
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	v.move_child(t, 1)


## Высота карточки по её словам: колонка внутри кнопки сама кнопку не растягивает.
func _tall(v: VBoxContainer, wide: float) -> float:
	var out := 14.0 + v.get_theme_constant("separation") * (v.get_child_count() - 1)
	for l in v.get_children():
		l.size.x = wide                                          # перенос считается по ширине, а раскладка ещё не прошла
		out += l.get_combined_minimum_size().y
	return ceilf(out)


func _choose(k: int) -> void:
	pick = k
	Sfx.play("click")
	_refresh()


func _refresh() -> void:
	for k in cards.size():
		cards[k].modulate = Color.WHITE if pick < 0 or pick == k else Color(0.62, 0.6, 0.62)
	var poor: bool = pick >= 0 and pick < lack.size() and lack[pick]
	ok.disabled = pick < 0 or poor
	ok.text = "Сначала выбери" if pick < 0 else "Не хватает материалов" if poor else "Подтвердить решение"


func _send() -> void:
	if pick >= 0 and not send.is_empty():
		shop.game.adventure(send[pick][0], send[pick][1])
		shop.close_all()
	elif pick >= 0:
		shop.game.adventure("land", order + str(deed + (pick if codes.is_empty() else int(codes[pick]))))
		shop.close_all()
