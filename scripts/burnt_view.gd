extends Node2D
## Экран: знаки над дверьми квартала, портрет по кускам, путевые камни, очаги пожара и пепел в глазах.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const Art := preload("res://scripts/burnt_art.gd")
const Quarter := preload("res://scripts/burnt_quarter.gd")
const Stones := preload("res://scripts/way_stones.gd")
const Wake := preload("res://scripts/stone_wake.gd")
const PORTRAIT := preload("res://assets/custom/ui/family_portrait.png")      # 96×72: семья у своего дома
const STONE := preload("res://assets/custom/props/way_stone.png")
const STONE_LIT := preload("res://assets/custom/props/way_stone_lit.png")
const PIN := preload("res://assets/custom/ui/pin.png")              # 2 кадра 12×12: закреплён, нет
const DOOR := {"ruin_a": -15, "ruin_forge": 10, "ruin_b": -3, "ruin_c": -10}   # где дверь на рисунке дома
const PARTS := [Vector2(0, 36), Vector2(48, 36), Vector2(0, 0), Vector2(48, 0)]  # дощечка со знаком в последнем куске
const ICONS := {"house": Vector2i(8, 10), "frame": Vector2i(1, 11), "stone": Vector2i(6, 2), "well": Vector2i(10, 0), "barrel": Vector2i(10, 0), "fire": Vector2i(2, 4), "flower": Vector2i(13, 11), "ember": Vector2i(2, 4)}

var game
var t := 0.0
var stones := {}
var portrait_win: PanelContainer
var canvas: Control
var count: Label
var hint: Label
var stone_win: PanelContainer
var stone_list: VBoxContainer
var shown_at := ""
var pieces := -1
var peek := 0.0                 # секунд до закрытия портрета, открытого самого по себе
var ash: ColorRect
var blind_left := 0.0
var ember_seen := -1.0
var ember_left := 0.0           # сколько ещё горит огонь, несомый к камню перевала


func _ready() -> void:
	for i in Quarter.HOUSES.size():
		var s := Sprite2D.new()
		s.texture = Art.sign_texture(i)
		s.position = Quarter.HOUSES[i] + Vector2(0, 1)
		s.offset = Vector2(DOOR[Quarter.ART[i]], -46)
		game.entities.add_child(s)
	for id in Stones.STONES:
		var s := Sprite2D.new()
		s.centered = false
		s.texture = STONE
		s.offset = Vector2(-14, -41)
		s.position = Stones.STONES[id].pos
		game.entities.add_child(s)
		stones[id] = s
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	ash = ColorRect.new()
	ash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/boss_dark.gdshader")
	ash.material = m
	ash.hide()
	layer.add_child(ash)


func build(parent: Control) -> void:
	var w := Kit.window("Портрет семьи", close)
	portrait_win = w[0]
	parent.add_child(portrait_win)
	_center(portrait_win, 226)
	canvas = Control.new()
	canvas.custom_minimum_size = Vector2(192, 144)
	canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_portrait)
	w[1].add_child(canvas)
	var row := Icons.chip(Items.icon_at(ICONS.frame), "Кусков портрета", "Куски лежат в четырёх домах квартала", Kit.GOLD, 16, 11)
	count = row.get_child(row.get_child_count() - 1)
	w[1].add_child(row)
	hint = Kit.label("", 9, Kit.TEXT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(206, 24)
	w[1].add_child(hint)
	var v := Kit.window("Путевой камень", close)
	stone_win = v[0]
	parent.add_child(stone_win)
	_center(stone_win, 330)
	stone_list = v[1]


func _center(win: PanelContainer, width: float) -> void:
	win.anchor_left = 0.5
	win.anchor_right = 0.5
	win.offset_left = -width * 0.5
	win.offset_right = width * 0.5
	win.offset_top = 48
	win.visible = false


func notes() -> Dictionary:
	return game.me.get("quarter", {})


func event_fires() -> Array:
	var ev: Dictionary = game.event_view.state if game.event_view != null else {}
	return ev.get("fires", []) if ev.get("kind", "") == "fire" else []


## Видна ли точка сейчас: пустой погреб, колодец без пожара и потушенный очаг не манят.
func spot_visible(s: Dictionary) -> bool:
	match str(s.action):
		"house": return not notes().get("cellar", false)
		"well": return not event_fires().is_empty()
		"fire": return int(s.id) in event_fires()
		"barrel": return game.my_pos.distance_to(Quarter.YARD) < 260.0
		"flower": return not Stones.awake(game.me, "meadow") and str(Wake.FLOWERS[int(s.id)][0]) not in notes().get("flowers", [])
		"ember": return not Stones.awake(game.me, "highlands") and ember_left <= 0.0
	return true


func label(s: Dictionary) -> String:
	var q := notes()
	match str(s.action):
		"house":
			return ("Копать под домом" if int(s.id) in q.get("searched", []) else "Обыскать дом") + " · знак: " + Quarter.SIGNS[int(s.id)]
		"stone":
			if s.id == "burnt" and int(q.get("stone", 0)) == 0:
				return "Стереть пепел"
			return "Путевой камень" if Stones.awake(game.me, str(s.id)) else "Разбудить камень"
		"fire":
			return "Залить огонь" if int(q.get("bucket", 0)) > 0 else "Нужна вода из колодца"
	return str(s.label)


func use(s: Dictionary) -> void:
	match str(s.action):
		"frame":
			peek = 0.0
			open_portrait()
		"stone":
			if s.id == "burnt" and int(notes().get("stone", 0)) < 2:
				game.adventure("burnt", "stone")
			elif not Stones.awake(game.me, str(s.id)):
				game.adventure("burnt", "wake:" + str(s.id))
			open_stone(str(s.id))
		_:
			game.adventure("burnt", "%s:%s" % [s.action, s.id])


## Закрыть свои окна; true — было что закрывать.
func close() -> bool:
	var was: bool = portrait_win.visible or stone_win.visible
	portrait_win.hide()
	stone_win.hide()
	shown_at = ""
	return was


func blind(seconds: float) -> void:
	blind_left = maxf(blind_left, seconds)


func _process(delta: float) -> void:
	t += delta
	blind_left = maxf(0.0, blind_left - delta)
	var amount := 0.9 * minf(1.0, blind_left / 0.4)
	ash.visible = amount > 0.01
	if ash.visible:
		var m: ShaderMaterial = ash.material
		var view := get_viewport()
		var at: Vector2 = view.get_canvas_transform() * (game.my_pos + Vector2(0, -12))
		var lights := PackedVector3Array([Vector3(at.x, at.y, 88.0)])
		lights.resize(32)
		m.set_shader_parameter("count", 1)
		m.set_shader_parameter("lights", lights)
		m.set_shader_parameter("screen", view.get_visible_rect().size)
		m.set_shader_parameter("amount", amount)
	queue_redraw()
	if game.me.is_empty() or portrait_win == null:
		return
	var ember := float(notes().get("ember", 0.0))
	if ember != ember_seen:
		ember_seen = ember
		ember_left = ember
	ember_left = maxf(0.0, ember_left - delta)
	for id in stones:
		stones[id].texture = STONE_LIT if Stones.awake(game.me, id) else STONE
	var have: int = notes().get("shards", []).size()
	if pieces >= 0 and have > pieces:
		peek = 4.0
		open_portrait()
	pieces = have
	if peek > 0.0:
		peek -= delta
		if peek <= 0.0:
			portrait_win.hide()
	if shown_at != "" and game.my_pos.distance_to(Stones.STONES[shown_at].pos) > Stones.NEAR + 10.0:
		close()
	elif shown_at != "" and stone_list.get_meta("stone", -1) != _sig():
		open_stone(shown_at)


func _draw() -> void:
	for i in event_fires():
		draw_circle(Quarter.FIRES[i], 17.0, Color(0.1, 0.05, 0.05, 0.5))
		Art.flames(self, Quarter.FIRES[i], 19.0, t + i)
	if game.me.is_empty():
		return
	if not Stones.awake(game.me, "meadow"):
		for f in Wake.FLOWERS:
			if str(f[0]) not in notes().get("flowers", []) and game.my_pos.distance_to(f[2]) < 500.0:
				for o in [Vector2(-9, 2), Vector2(-3, -5), Vector2(4, 0), Vector2(10, -3), Vector2(1, 6)]:
					_flower(f[2] + o, f[3])
	if ember_left > 0.0:
		Art.flames(self, game.my_pos + Vector2(0, -36), 6.0, t)


## Цветок в пиксель: стебель, лист и четыре лепестка вокруг тёмной серединки.
func _flower(at: Vector2, petal: Color) -> void:
	var p := at.floor()
	draw_rect(Rect2(p + Vector2(0, -6), Vector2(1, 6)), Color("3f7a35"))
	draw_rect(Rect2(p + Vector2(1, -3), Vector2(2, 1)), Color("5b9a44"))
	draw_rect(Rect2(p + Vector2(-1, -10), Vector2(3, 3)), petal)
	draw_rect(Rect2(p + Vector2(-2, -9), Vector2(5, 1)), petal)
	draw_rect(Rect2(p + Vector2(0, -11), Vector2(1, 5)), petal)
	draw_rect(Rect2(p + Vector2(-1, -10), Vector2(1, 1)), petal.lightened(0.35))
	draw_rect(Rect2(p + Vector2(0, -9), Vector2(1, 1)), petal.darkened(0.6))


## Что меняет окно камня: шаг загадки квартала и какие камни проснулись.
func _sig() -> int:
	var sig := int(notes().get("stone", 0))
	for id in Stones.STONES:
		sig = sig * 2 + int(Stones.awake(game.me, id))
	return (sig * 4 + notes().get("flowers", []).size()) * 64 + ceili(ember_left)   # счётчики в окне тоже обновляются


# ---------- портрет ----------

func open_portrait() -> void:
	var have: int = notes().get("shards", []).size()
	var sign: int = int(notes().get("sign", -1))
	count.text = "Кусков портрета: %d / 4" % have
	if notes().get("cellar", false):
		hint.text = "Отец Горна с семьёй. Погреб под домом со знаком «%s» ты уже открыл." % Quarter.SIGNS[sign]
	elif sign >= 0:
		hint.text = "Над дверью знак: %s. Под этим домом погреб. Найди такой же знак в квартале и копай." % Quarter.SIGNS[sign]
	else:
		hint.text = "Обыщи дома квартала. На целом портрете будет видно, под каким домом погреб."
	stone_win.hide()
	portrait_win.show()
	canvas.queue_redraw()


func _draw_portrait() -> void:
	var have: int = notes().get("shards", []).size()
	canvas.draw_rect(Rect2(-3, -3, 198, 150), Color("8a6742"))
	canvas.draw_rect(Rect2(-1, -1, 194, 146), Color("1c161c"))
	for i in 4:
		var part := Rect2(PARTS[i], Vector2(48, 36))
		if i < have:
			canvas.draw_texture_rect_region(PORTRAIT, Rect2(part.position * 2.0, part.size * 2.0), part)
		else:
			canvas.draw_rect(Rect2(part.position * 2.0 + Vector2.ONE, part.size * 2.0 - Vector2(2, 2)), Color("2b242b"))
			canvas.draw_texture_rect(Items.icon_at(ICONS.house), Rect2(part.position * 2.0 + Vector2(36, 24), Vector2(24, 24)), false, Color(1, 1, 1, 0.35))
	var sign: int = int(notes().get("sign", -1))
	if sign >= 0:
		canvas.draw_texture_rect(Art.sign_texture(sign), Rect2(116, 6, 30, 30), false)


# ---------- путевые камни ----------

func open_stone(id: String) -> void:
	portrait_win.hide()
	shown_at = id
	stone_list.set_meta("stone", _sig())
	for c in stone_list.get_children():
		stone_list.remove_child(c)
		c.queue_free()
	var here := Stones.awake(game.me, id)
	stone_list.add_child(Icons.hint("Куда перейти? Три секунды стоя, бесплатно. Из боя не уйти." if here else "Камень спит."))
	if not here:
		_how(_secret() if id == "burnt" else str(Stones.STONES[id].how) + ".")
	if not here:
		stone_list.add_child(_need(id))
	var scroll := ScrollContainer.new()         # восемь камней не влезают в окно: список прокручивается
	scroll.custom_minimum_size = Vector2(310, 132)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stone_list.add_child(scroll)
	var grid := VBoxContainer.new()             # закреплённые сверху, дальше по нарастанию уровня врагов
	grid.add_theme_constant_override("separation", 2)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var pins: Array = Settings.data.get("pins", [])
	var order: Array = Stones.STONES.keys().filter(func(k): return k != id)
	order.sort_custom(func(a, b):
		if (a in pins) != (b in pins):
			return a in pins
		return int(Stones.STONES[a].lv) < int(Stones.STONES[b].lv))
	for to in order:
		var s: Dictionary = Stones.STONES[to]
		var ready := Stones.awake(game.me, to)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		var pinned: bool = to in pins
		var pin := TextureButton.new()
		var tex := AtlasTexture.new()
		tex.atlas = PIN
		tex.region = Rect2(0 if pinned else 12, 0, 12, 12)
		pin.texture_normal = tex
		pin.custom_minimum_size = Vector2(16, 18)
		pin.stretch_mode = TextureButton.STRETCH_KEEP_CENTERED
		pin.focus_mode = Control.FOCUS_NONE
		pin.modulate = Color.WHITE if pinned else Color(1, 1, 1, 0.55)
		pin.tooltip_text = "Открепить\nКамень уйдёт на своё место по уровню." if pinned else "Закрепить\nКамень встанет в начало списка."
		pin.pressed.connect(func(): _pin(to, id))
		row.add_child(pin)
		var b := Icons.button(STONE_LIT if ready else STONE, "%s · %s%s" % [s.name, s.levels, "" if ready else " · спит"],
			"%s\n%s" % [s.name, "Перейти к этому камню" if ready else "Спит. " + str(s.how) + "."], func():
				game.adventure("burnt", "travel:" + str(to))
				close(), ready and here, 9)
		b.custom_minimum_size = Vector2(0, 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(b)
		grid.add_child(row)
	var awake := Stones.STONES.keys().filter(func(k): return Stones.awake(game.me, k)).size()
	stone_list.add_child(Icons.chip(STONE_LIT, "Проснулось камней: %d из %d" % [awake, Stones.STONES.size()], "Светлые камни проснулись. Наведи на спящий, чтобы узнать, как его разбудить.", Kit.GOLD, 14, 9))
	stone_win.show()


## Закрепить камень наверху списка или открепить. Хранится в настройках игрока.
func _pin(to: String, at: String) -> void:
	var pins: Array = Settings.data.get("pins", []).duplicate()
	if to in pins:
		pins.erase(to)
	else:
		pins.append(to)
	Settings.set_value("pins", pins)
	open_stone(at)


## Что просит спящий камень: значок, коротко и сколько уже сделано.
func _need(id: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var how := str(Stones.STONES[id].how) + "."
	var parts: Array = []
	match id:
		"meadow":
			var have: int = notes().get("flowers", []).size()
			parts = [[ICONS.flower, "Цветы %d/3" % have, Kit.GOLD if have >= 3 else Kit.TEXT]]
		"highlands":
			parts = [[ICONS.fire, ("Огонь %d с" % ceili(ember_left)) if ember_left > 0.0 else "Огонь: возьми у костра", Kit.GOLD if ember_left > 0.0 else Kit.TEXT], [Icons.STAT.armor, "Без ран", Kit.TEXT]]
		"forest":
			parts = [[Icons.TIME, "Ночью", Kit.GOLD if World.night > 0.5 else Kit.TEXT], [Icons.STAT.dmg, "Не бить 12 с", Kit.TEXT]]
		"cave":
			parts = [[Icons.STAT.dmg, "1 удар", Kit.TEXT], [Icons.TIME, "Замри 6 с", Kit.TEXT]]
		"arena":
			parts = [[Icons.FIND, "Победи Голема", Kit.TEXT]]
		"mine":
			parts = [[Icons.FIND, "Победи панцирников", Kit.TEXT]]
	for p in parts:
		row.add_child(Icons.chip(Items.icon_at(p[0]), p[1], how, p[2], 16, 10))
	return row


func _how(text: String) -> void:
	var l := Kit.label(text, 9, Kit.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 250
	stone_list.add_child(l)


func _secret() -> String:
	var q := notes()
	if int(q.get("stone", 0)) == 1 and int(q.get("name", -1)) >= 0:
		return "На камне имя: «%s, %s». Назови его соседу в Пепельном Броде, и камень проснётся." % [Quarter.MASTERS[int(q.name)], Quarter.HINTS[int(q.neighbor)]]
	return "Сотри пепел: под ним имя мастера."
