extends Control
## HUD: портрет и полоски героя, карта с названием зоны, сообщения, панель действий,
## баннер входа в зону, экран смерти.

const Kit := preload("res://scripts/ui_kit.gd")
const Minimap := preload("res://scripts/minimap.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")
const CharBaker := preload("res://scripts/char_baker.gd")
const SkillBar := preload("res://scripts/skill_bar.gd")

var game
var ui
var identity: Button
var resource_label: Label
var hp_fill: ColorRect
var shield_fill: ColorRect
var st_fill: ColorRect
var face: TextureRect
var face_tex := AtlasTexture.new()
var hp_text: Label
var coin_icons: Array = []
var coin_labels: Array = []
var zone_label: Label
var quest_label: Label       # текущая цель «Пути героя» (или шахты) под мини-картой
var chat                     # chat_box.gd: сообщения и история
var map: Control             # карта в углу
var big_map: Control         # большая карта (M)
var res_row: Control
var xp_row: Control
var zone_banner: Label
var zone_sub: Label
var death: ColorRect
var current_zone := ""
var zone_acc := 0.0
var skills                   # панель умений
var lvl_label: Label
var xp_fill: ColorRect
var res_fill: ColorRect
var res_text: Label
var res_icon: TextureRect
var st_text: Label
var xp_text: Label
const Combo := preload("res://scripts/sword_combo.gd")
var cue
var boss_bar: Control
var fade := preload("res://scripts/hud_fade.gd").new()
var chain := ""
var chain_until := 0
var chain_uid := ""


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_portrait()
	_build_minimap()
	_build_chat()
	_build_actions()
	skills = SkillBar.new()
	skills.game = game
	add_child(skills)
	skills.build()
	fade.panels.append(skills)
	cue = preload("res://scripts/combo_cue.gd").new()
	add_child(cue)
	boss_bar = preload("res://scripts/boss_bar.gd").new()
	boss_bar.game = game
	add_child(boss_bar)
	_build_banner()
	_build_death()
	fade.game = game
	add_child(fade)


## Портрет с уровнем и четыре тонкие полоски: подпись и число внутри самой полоски.
func _build_portrait() -> void:
	var root := HBoxContainer.new()
	root.position = Vector2(6, 6)
	fade.panels.append(root)
	root.add_theme_constant_override("separation", 3)
	add_child(root)
	identity = Button.new()
	identity.custom_minimum_size = Vector2(28, 28)
	identity.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	identity.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		identity.add_theme_stylebox_override(state, _plate(Kit.GOLD if state == "hover" else Color("#65574c")))
	identity.pressed.connect(func():
		Sfx.play("click")
		ui.charwin.toggle())
	root.add_child(identity)
	face = TextureRect.new()
	face_tex.atlas = CharBaker.bake({})
	face_tex.region = preload("res://scripts/native_pose.gd").portrait_region(face_tex.atlas)
	face.texture = face_tex
	face.position = Vector2(2, 2)
	face.size = Vector2(24, 24)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.add_child(face)
	lvl_label = _outlined("1", Color.WHITE)            # уровень в углу портрета
	lvl_label.position = Vector2(2, 17)
	identity.add_child(lvl_label)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	root.add_child(v)
	var health := _stat_row(v, "Здоровье", Vector2i(0, 9), Color("#b83b40"))
	hp_fill = health[0]
	hp_text = health[1]
	health[3].tooltip_text = "Здоровье восстанавливается вне боя. Голубая линия показывает щит."
	shield_fill = ColorRect.new()
	shield_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_fill.color = Color.SKY_BLUE
	shield_fill.position = Vector2(1, 1)
	shield_fill.size = Vector2(0, 2)
	health[3].add_child(shield_fill)
	var rr := _stat_row(v, "", Vector2i(11, 3))
	res_fill = rr[0]
	res_text = rr[1]
	res_icon = rr[2]
	res_row = rr[3]
	resource_label = rr[4]
	var sr := _stat_row(v, "Выносливость", Vector2i(2, 8), Color("#8f7a24"))
	st_fill = sr[0]
	st_text = sr[1]
	sr[3].tooltip_text = "Тратится на бег (Shift), рывок (Пробел) и парирование (ПКМ / F). Восстанавливается в покое."
	var xr := _stat_row(v, "Опыт", Vector2i(0, 21), Color("#6a579c"))
	xp_fill = xr[0]
	xp_text = xr[1]
	xp_row = xr[3]
	var gh := HBoxContainer.new()                     # кошелёк: платина, золото, серебро, медь
	gh.add_theme_constant_override("separation", 1)
	for d in 4:
		var ic := TextureRect.new()
		ic.texture = Items.coin_icon(d)
		ic.custom_minimum_size = Vector2(10, 10)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gh.add_child(ic)
		var l := _outlined("0", [Color(0.75, 0.92, 1.0), Kit.GOLD, Color(0.85, 0.87, 0.92), Color(0.9, 0.6, 0.4)][d])
		gh.add_child(l)
		coin_icons.append(ic)
		coin_labels.append(l)
	v.add_child(gh)


func _plate(border: Color) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.09, 0.12, 0.85)
	bg.border_color = border
	bg.set_border_width_all(1)
	return bg


## Мелкая надпись с тёмным краем: читается прямо на земле.
func _outlined(text: String, color: Color) -> Label:
	var l := Kit.label(text, 9, color)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_minimap() -> void:
	var box := VBoxContainer.new()
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.offset_left = -138
	box.offset_right = -6
	box.offset_top = 6
	fade.panels.append(box)
	box.add_theme_constant_override("separation", 0)
	add_child(box)
	map = Minimap.new()
	map.game = game
	box.add_child(map)
	big_map = Minimap.new()
	big_map.game = game
	big_map.big = true
	big_map.visible = false
	big_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	big_map.offset_left = 158
	big_map.offset_right = -146
	big_map.offset_top = 34
	big_map.offset_bottom = -72
	add_child(big_map)
	zone_label = _outlined("", Kit.GOLD)
	zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(zone_label)
	quest_label = _outlined("", Color(1, 0.92, 0.6))
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	quest_label.custom_minimum_size = Vector2(132, 0)
	quest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(quest_label)


## N: следующий вид карты в углу. Название вида коротко видно в сообщениях.
func next_map() -> void:
	Settings.set_value("map", (int(Settings.data.map) + 1) % Settings.MAPS.size())
	Sfx.play("click")
	add_line("Карта: %s · N — дальше" % Settings.MAPS[int(Settings.data.map)], Kit.GOLD)


func toggle_map() -> void:
	big_map.visible = not big_map.visible
	Sfx.play("open" if big_map.visible else "close")


func _build_chat() -> void:
	chat = preload("res://scripts/chat_box.gd").new()
	chat.game = game
	chat.ui = ui
	chat.build()
	add_child(chat)
	fade.panels.append(chat)
	var key := _action(Vector2i(1, 4), "Enter", "Чат: вся история и сообщение друзьям", func(): chat.toggle())
	key.anchor_top = 1.0
	key.anchor_bottom = 1.0
	key.offset_left = 6
	key.offset_right = 36
	key.offset_top = -38
	key.offset_bottom = -8
	add_child(key)
	fade.panels.append(key)


func _build_actions() -> void:
	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -186
	bar.offset_right = 50
	bar.offset_top = -38
	bar.offset_bottom = -6
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	fade.panels.append(bar)
	bar.add_theme_constant_override("separation", 4)
	add_child(bar)
	bar.add_child(_action(Vector2i(0, 11), "C", "Герой: уровень, характеристики, умения", func(): ui.charwin.toggle()))
	bar.add_child(_action(Items.UI_ICONS.bag, "I", "Сумка", func(): ui.toggle_inventory()))
	bar.add_child(_action(Items.UI_ICONS.trade, "T", "Обмен с ближайшим игроком", func(): game.request_trade_nearest()))
	bar.add_child(_action(Vector2i(7, 4), "K", "Умения и комбо оружия", func(): ui.skillwin.toggle()))
	bar.add_child(_action(Vector2i(3, 10), "B", "Книга врагов: советы, места и редкие находки", func(): ui.bookwin.toggle()))
	bar.add_child(_action(Vector2i(12, 13), "M", "Большая карта\nN меняет вид маленькой карты", func(): toggle_map()))
	bar.add_child(_action(Vector2i(7, 10), "Esc", "Меню", func(): ui.toggle_menu()))


func _action(cell: Vector2i, key: String, tip: String, cb: Callable) -> Control:
	var s = ItemSlot.new()
	s.custom_minimum_size = Vector2(30, 30)
	s.tooltip_text = tip
	s.clicked.connect(func():
		Sfx.play("click")
		cb.call())
	var ic := Kit.icon(cell, 22)
	ic.position = Vector2(4, 3)
	ic.size = Vector2(22, 22)
	s.add_child(ic)
	var k := Kit.label(key, 9, Kit.GOLD)
	k.position = Vector2(2, 18)
	s.add_child(k)
	return s


func _build_banner() -> void:
	zone_banner = Kit.label("", 18, Kit.GOLD)
	zone_sub = Kit.label("", 9, Kit.DIM)
	for l in [zone_banner, zone_sub]:
		l.anchor_right = 1.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.modulate.a = 0.0
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
	zone_banner.offset_top = 40
	zone_sub.offset_top = 58


func _build_death() -> void:
	death = ColorRect.new()
	death.color = Color(0.25, 0.02, 0.04, 0.55)
	death.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death.visible = false
	add_child(death)
	var l := Kit.label("ТЫ ПАЛ", 18, Kit.RED)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.offset_left = -100
	l.offset_right = 100
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death.add_child(l)
	var s := Kit.label("возрождение в городе…", 9, Kit.TEXT)
	s.set_anchors_preset(Control.PRESET_CENTER)
	s.offset_left = -100
	s.offset_right = 100
	s.offset_top = 18
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death.add_child(s)


# ---------- обновление ----------

const ROW_BAR := 112.0


## Тонкая полоска: значок, подпись и число лежат на самой шкале. Возвращает [шкала, число, значок, рамка, подпись].
func _stat_row(parent: Control, caption: String, icon_cell: Vector2i, color: Color = Color.WHITE) -> Array:
	var row := Panel.new()
	row.custom_minimum_size = Vector2(ROW_BAR + 2.0, 11)
	row.add_theme_stylebox_override("panel", _plate(Color("#65574c")))
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(row)
	var fill := ColorRect.new()
	fill.color = color
	fill.position = Vector2(1, 1)
	fill.size = Vector2(ROW_BAR, 9)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	var ic := Kit.icon(icon_cell, 9)
	ic.position = Vector2(2, 1)
	ic.size = Vector2(9, 9)
	row.add_child(ic)
	var title := _outlined(caption, Kit.TEXT)
	title.position = Vector2(13, -3)
	title.size = Vector2(60, 11)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	var num := _outlined("", Color.WHITE)
	num.position = Vector2(50, -3)
	num.size = Vector2(ROW_BAR - 51.0, 11)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(num)
	return [fill, num, ic, row, title]


func set_stamina(ratio: float) -> void:
	st_fill.size.x = ROW_BAR * clampf(ratio, 0.0, 1.0)
	st_text.text = "%d%%" % roundi(ratio * 100.0)
	st_fill.color = Color("#8f7a24") if ratio > 0.3 else Color("#b5522c")


func set_res(me: Dictionary) -> void:
	var kind := Rules.res_kind(me)
	resource_label.text = Rules.RES_NAMES[kind]
	res_fill.color = Rules.RES_COLORS[kind].darkened(0.3)
	res_fill.size.x = ROW_BAR * clampf(float(me.get("res", 0)) / maxf(1.0, float(me.get("res_max", 100))), 0.0, 1.0)
	res_icon.texture = Items.icon_at({"rage": Vector2i(11, 3), "mana": Vector2i(1, 9), "energy": Vector2i(3, 9)}.get(kind, Vector2i(11, 3)))
	res_row.tooltip_text = "Цена крови · умения расходуют здоровье вместо маны" if Rules.pays_hp(me) else "%s %d / %d — тратится на умения класса (1–4)%s" % [Rules.RES_NAMES[kind],
		int(me.get("res", 0)), int(me.get("res_max", 100)),
		{"rage": ". Копится от ударов и полученного урона", "mana": ". Восстанавливается сама", "energy": ". Быстро восстанавливается"}.get(kind, "")]
	skills.set_res(float(me.get("res", 0)))
	res_text.text = "%d/%d" % [int(me.get("res", 0)), int(me.get("res_max", 100))]


func refresh(me: Dictionary) -> void:
	identity.tooltip_text = "%s · %s\nХарактеристики героя [C]" % [Rules.class_of(me).name, Net.player_name]
	var ratio := clampf(float(me.hp) / float(me.max_hp), 0.0, 1.0)
	hp_fill.size.x = ROW_BAR * ratio
	shield_fill.size.x = ROW_BAR * clampf(float(me.get("shield", 0)) / float(me.max_hp), 0.0, 1.0)
	hp_text.text = "%d/%d" % [me.hp, me.max_hp]
	var split := Items.split_coins(int(me.coins))
	for d in 4:
		var show: bool = int(split[d]) > 0 or d == 3
		coin_icons[d].visible = show
		coin_labels[d].visible = show
		coin_labels[d].text = str(split[d]) + " "
	face_tex.atlas = CharBaker.bake(me.equip, me.get("look", {}))
	face_tex.region = preload("res://scripts/native_pose.gd").portrait_region(face_tex.atlas)
	death.visible = int(me.hp) <= 0
	var q: Dictionary = me.get("quests", {})
	var goal := preload("res://scripts/journey.gd").objective(q)
	if goal == "" and me.get("mine_open", false) and int(q.get("step", 0)) < 5:
		goal = preload("res://scripts/mine_quest.gd").objective(q)
	quest_label.text = ("◆ Цель: " + goal) if goal != "" else ""
	var lvl := int(me.get("level", 1))
	lvl_label.text = str(lvl) + ("+" if int(me.get("points", 0)) > 0 else "")
	lvl_label.add_theme_color_override("font_color", Kit.GOLD if int(me.get("points", 0)) > 0 else Color.WHITE)
	xp_fill.size.x = ROW_BAR * clampf(float(me.get("xp", 0)) / Rules.xp_to_next(lvl), 0.0, 1.0)
	xp_text.text = "%d%%" % floori(100.0 * float(me.get("xp", 0)) / Rules.xp_to_next(lvl))
	xp_row.tooltip_text = "Опыт %d / %d до %d уровня. Новый уровень — очки характеристик (C) и новые умения (K)" % [
		int(me.get("xp", 0)), Rules.xp_to_next(lvl), lvl + 1]
	skills.sync(me)
	set_res(me)


func add_line(text: String, color: Color) -> void:
	var bright := color.lerp(Color.WHITE, 0.25) if color.get_luminance() < 0.7 else color   # тусклые цвета светлее
	chat.add("[color=#%s]%s[/color]" % [bright.to_html(false), text.replace("[", "(")], text)


func add_chat(from: String, text: String) -> void:
	chat.add("[color=#f2c76b]%s:[/color] %s" % [from.replace("[", "("), text.replace("[", "(")], from + text)


func is_typing() -> bool:
	return chat.is_typing()


func open_chat() -> void:
	chat.open()


func show_combo(code: String) -> void:
	chain = code
	chain_uid = Combo.weapon(game.me)
	chain_until = Time.get_ticks_msec() + Combo.GAP
	cue.confirm(code)


func _update_combo(delta: float) -> void:
	var now := Time.get_ticks_msec()
	var start: int = game.client_input.sword_start
	if start<0 and chain=="" and not cue.visible:return
	var uid:=Combo.weapon(game.me)
	if game.me.get("hp",0)<=0 or uid=="" or (chain!="" and uid!=chain_uid):
		chain=""
		cue.clear()
		return
	if chain!="" and now>chain_until:
		if chain.length()<3:cue.confirm("")
		chain=""
	var actor=game.player_views.get(game.my_id)
	if not is_instance_valid(actor):return
	cue.update_cue(delta,now-start if start>=0 else -1,chain_until-now)
	cue.follow(actor)


func _process(delta: float) -> void:
	if cue != null: _update_combo(delta)
	zone_acc += delta
	if zone_acc < 0.4 or game == null:
		return
	zone_acc = 0.0
	var z := _zone_of(game.my_pos)
	zone_label.text = z[0]
	if z[0] != current_zone:
		current_zone = z[0]
		_show_banner(z[0], z[1])


## Название и подзаголовок локации — баннер при входе и подпись у мини-карты.
func _zone_of(p: Vector2) -> Array:
	var id := World.region_at(p)
	if id == "":
		return ["", ""]
	if id == "forest" and p.distance_to(preload("res://scripts/adventure_sites.gd").CAMPS.east) < 110.0:
		return ["Пристань", "лагерь у моста · " + ("на причал напали!" if game.event_view.state.get("kind", "") == "pier" else "здесь безопасно")]
	return [World.regions[id].name, World.regions[id].sub]


func _show_banner(title: String, sub: String) -> void:
	zone_banner.text = title
	zone_sub.text = sub
	for l: Label in [zone_banner, zone_sub]:
		var tw := l.create_tween()
		l.modulate.a = 0.0
		tw.tween_property(l, "modulate:a", 1.0, 0.4)
		tw.tween_interval(2.2)
		tw.tween_property(l, "modulate:a", 0.0, 0.8)
