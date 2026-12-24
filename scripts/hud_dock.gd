extends Control
## Нижняя панель, низкая и без тяжёлой рамы, чтобы не закрывать бой: портрет с уровнем, здоровье, ресурс класса, силы, опыт, умения, зелье, рывок и парирование.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")
const CharBaker := preload("res://scripts/char_baker.gd")
const NativePose := preload("res://scripts/native_pose.gd")
const SkillBar := preload("res://scripts/skill_bar.gd")
const W := 246.0
const H := 53.0
const LEFT := 44.0                   # где кончается портрет и начинаются полоски
const INNER := 200.0
const ROW := 26.0                    # верх ряда ячеек

var back: Control
var more := 0.0                      # на сколько панель стала шире: пятое умение с 20 уровня, шестое с 40, седьмое от дара
var game
var ui
var bars := {}                       # hp, res, stam, xp -> {frame, fill, full, text, icon, title}
var shield: ColorRect
var identity: Button
var face_tex := AtlasTexture.new()
var level: Label
var skills
var potion
var potion_uid := ""
var acts := {}                       # dash, parry -> {slot, shade, icon}


func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -W * 0.5
	offset_right = W * 0.5
	offset_top = -H - 1.0
	offset_bottom = -1.0
	back = Kit.plate("chat")
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	back.position = Vector2(20, 0)
	back.size = Vector2(W - 20, H)
	back.self_modulate.a = 0.8
	add_child(back)
	_portrait()
	_bar("hp", "Здоровье", Vector2i(0, 9), Color("#cf4247"), Rect2(LEFT, 2, INNER, 12))
	var third := (INNER - 4.0) / 3.0
	_bar("res", "", Vector2i(11, 3), Color.WHITE, Rect2(LEFT, 15, third, 10))
	_bar("stam", "Силы", Vector2i(2, 8), Color("#b9973a"), Rect2(LEFT + third + 2, 15, third, 10))
	_bar("xp", "Опыт", Vector2i(0, 21), Color("#8570c4"), Rect2(LEFT + (third + 2) * 2, 15, third, 10))
	shield = ColorRect.new()
	shield.color = Color.SKY_BLUE
	shield.position = Vector2(2, 2)
	shield.size = Vector2(0, 2)
	shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.hp.frame.add_child(shield)
	bars.hp.frame.move_child(shield, 1)
	bars.hp.frame.tooltip_text = "Здоровье\nВосстанавливается вне боя. Голубая линия показывает щит."
	bars.stam.frame.tooltip_text = "Силы\nТратятся на бег (Shift), рывок (Пробел) и парирование (ПКМ или F). Восстанавливаются в покое."
	skills = SkillBar.new()
	skills.game = game
	add_child(skills)
	skills.build()
	skills.position = Vector2(LEFT, ROW)
	potion = ItemSlot.new()
	potion.position = Vector2(LEFT + INNER - 84, ROW)
	potion.clicked.connect(drink)
	add_child(potion)
	_cap(potion, "Q")
	acts.dash = _act("dash", "Пробел", LEFT + INNER - 55, func(): game.dash())
	acts.parry = _act("parry", "F", LEFT + INNER - 26, func(): game.parry())


func _portrait() -> void:
	identity = Button.new()
	identity.position = Vector2(0, 3)
	identity.size = Vector2(42, 42)
	identity.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#4a5148") if state == "hover" else Color("#373d3a")
		sb.set_expand_margin_all(-3)
		identity.add_theme_stylebox_override(state, sb)
	identity.pressed.connect(func():
		Sfx.play("click")
		ui.charwin.toggle())
	add_child(identity)
	face_tex.atlas = CharBaker.bake({})
	face_tex.region = NativePose.portrait_region(face_tex.atlas)
	var face := TextureRect.new()
	face.texture = face_tex
	face.position = Vector2(2, 2)
	face.size = Vector2(38, 38)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.add_child(face)
	var rim := Kit.plate("face")
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	identity.add_child(rim)
	var badge := Kit.plate("title")
	badge.position = Vector2(3, 34)
	badge.size = Vector2(36, 15)
	identity.add_child(badge)
	level = Kit.label("1", 9, Color.WHITE)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(Kit.label("ур.", 9, Kit.GOLD))
	row.add_child(level)
	badge.add_child(row)


func _bar(id: String, title: String, cell: Vector2i, color: Color, r: Rect2) -> void:
	var made := Kit.bar(r.size.x, r.size.y, color)
	var frame: Panel = made[0]
	frame.position = r.position
	add_child(frame)
	var pic := Kit.icon(cell, 9)
	pic.position = Vector2(3, (r.size.y - 9) * 0.5)
	pic.size = Vector2(9, 9)
	frame.add_child(pic)
	var name := _text(title, HORIZONTAL_ALIGNMENT_LEFT)
	Kit.middle(name, 9, Vector2(r.size.x - 16, r.size.y), 14)
	frame.add_child(name)
	var num := _text("", HORIZONTAL_ALIGNMENT_RIGHT)
	Kit.middle(num, 9, Vector2(r.size.x - 17, r.size.y), 14)
	frame.add_child(num)
	bars[id] = {"frame": frame, "fill": made[1], "full": made[2], "text": num, "icon": pic, "title": name}


func _text(text: String, align: int) -> Label:
	var l := Kit.label(text, 9, Color("#fff6e6"))
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.05, 0.9))
	l.horizontal_alignment = align as HorizontalAlignment
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _cap(slot: Control, text: String) -> void:
	var k := Kit.key(text)
	k.position = Vector2(-1, -2)
	slot.add_child(k)


func _act(id: String, key: String, x: float, cb: Callable) -> Dictionary:
	var s = ItemSlot.new()
	s.position = Vector2(x, ROW)
	s.clicked.connect(cb)
	add_child(s)
	var pic := Icons.picture(Kit.glyph(id), 16)
	pic.position = Vector2(5, 6)
	pic.size = Vector2(16, 16)
	s.add_child(pic)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.62)
	shade.position = Vector2(3, 3)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(shade)
	_cap(s, key)
	return {"slot": s, "shade": shade, "icon": pic}


func ratio(id: String, value: float) -> void:
	bars[id].fill.size.x = bars[id].full * clampf(value, 0.0, 1.0)


## Умений больше четырёх — панель растёт влево: справа вплотную стоят кнопки окон.
func _widen(add: float) -> void:
	var d := add - more
	if is_zero_approx(d):
		return
	more = add
	offset_left -= d
	back.size.x += d
	for c in [potion, acts.dash.slot, acts.parry.slot]:
		c.position.x += d
	var k := 0
	for id in ["hp", "res", "stam", "xp"]:
		var grow := d if id == "hp" else d / 3.0
		var b: Dictionary = bars[id]
		b.frame.position.x += grow * k
		b.frame.size.x += grow
		b.fill.size.x *= (b.full + grow) / b.full              # иначе заливка ждала бы следующей перемены числа
		b.full += grow
		b.text.size.x += grow
		k += 0 if id == "hp" else 1


func refresh(me: Dictionary) -> void:
	skills.sync(me)
	_widen(28.0 * maxi(0, skills.ids.size() - 4))
	potion_uid = ""
	var total := 0
	for it in me.inv:
		if it.base == "potion":
			if potion_uid == "":
				potion_uid = it.uid
			total += int(it.get("count", 1))
	var sample: Dictionary = Items.make("potion", 0, "", false)
	sample.uid = "potion"                                # одна и та же подсказка, пока число не поменялось
	sample.count = total
	potion.set_item(sample)
	potion.tooltip_text = "Зелье лечения [Q]\n" + ("Осталось %d. Нажми, чтобы выпить." % total if total > 0 else "Закончились. Купить можно у Миры.")
	potion.modulate = Color.WHITE if total > 0 else Color(0.55, 0.52, 0.58)
	acts.dash.slot.tooltip_text = "Рывок [Пробел]\nБыстро уводит от удара. Тратит %d сил." % int(game.client_input.DASH_COST)
	acts.parry.slot.tooltip_text = "Парирование [ПКМ или F]\nНажми прямо перед ударом врага: удар отбит, враг оглушён. Перезарядка %d с." % int(Rules.PARRY.cd) \
		if Rules.can_parry(me) else "Парирование\nНужно оружие ближнего боя."


func drink() -> void:
	if potion_uid == "":
		game.ui.add_feed("Зелья закончились. Купить можно у Миры.", Kit.GOLD)
		Sfx.play("error")
	else:
		game.eco("use", potion_uid)
		Sfx.play("pickup")


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_Q and not ui.is_typing() and not ui.inv_panel.visible \
			and not game.me.is_empty() and int(game.me.hp) > 0:
		drink()


func _process(_delta: float) -> void:
	if game == null or game.me.is_empty():
		return
	_ready_state(acts.dash, 1.0 - game.stamina / game.client_input.DASH_COST if game.stamina < game.client_input.DASH_COST else 0.0)
	var left: float = (game.client_input.parry_ready_at - Time.get_ticks_msec()) / 1000.0
	var tired: bool = game.stamina < Rules.PARRY.cost * Rules.Gifts.factor(game.me, "parry_cost")
	_ready_state(acts.parry, 1.0 if tired or not Rules.can_parry(game.me) else left / Rules.PARRY.cd)


## Тень закрывает значок, пока действие не готово.
func _ready_state(act: Dictionary, wait: float) -> void:
	act.shade.size = Vector2(20, 20.0 * clampf(wait, 0.0, 1.0))
	act.icon.modulate = Color.WHITE if wait <= 0.0 else Color(0.7, 0.7, 0.78)
