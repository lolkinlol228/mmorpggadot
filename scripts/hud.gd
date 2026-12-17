extends Control
## HUD: портрет и здоровье, мини-карта с названием зоны, чат, панель действий,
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
var chat_log: RichTextLabel
var chat_input: LineEdit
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


func _build_portrait() -> void:
	var root := HBoxContainer.new()
	root.position = Vector2(6, 6)
	fade.panels.append(root)
	root.add_theme_constant_override("separation", 4)
	add_child(root)
	var frame := TextureRect.new()
	frame.texture = Kit.tex("portrait")
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.custom_minimum_size = Vector2(40, 40)
	var profile := VBoxContainer.new()
	root.add_child(profile)
	profile.add_child(frame)
	var Icons := preload("res://scripts/ui_icons.gd")
	var books := VBoxContainer.new()
	books.add_theme_constant_override("separation", 2)
	profile.add_child(books)
	books.add_child(Icons.button(Items.icon_at(Icons.BOOK), "Умения", "Умения [K]\nВыбрать умения и проверить ранги",
		func(): ui.skillwin.toggle(), true, 12))
	books.add_child(Icons.button(Items.icon_at(Vector2i(9, 5)), "Комбо", "Комбо надетого оружия\nK → Комбо", func():
		if not ui.skillwin.panel.visible:ui.skillwin.toggle()
		ui.skillwin._show_combos(), true, 12))
	books.add_child(Icons.button(Items.icon_at(Vector2i(3, 10)), "Враги", "Книга врагов [B]\nСоветы, места и редкие находки",
		func(): ui.bookwin.toggle(), true, 12))
	face = TextureRect.new()
	face_tex.atlas = CharBaker.bake({})
	face_tex.region = preload("res://scripts/native_pose.gd").portrait_region(face_tex.atlas)
	face.texture = face_tex
	face.position = Vector2(4, 4)
	face.size = Vector2(32, 32)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.add_child(face)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	root.add_child(v)
	identity = Kit.button("", func(): ui.charwin.toggle())
	identity.tooltip_text = "Характеристики героя (C) · Выбор умений (K)"
	identity.add_theme_font_size_override("font_size", 11)
	identity.add_theme_color_override("font_color", Kit.GOLD)
	v.add_child(identity)
	var health := _stat_row(v, "Здоровье", Vector2i(0, 9), Color("#ed6462"))
	hp_fill = health[0]
	hp_text = health[1]
	health[3].tooltip_text = "Здоровье восстанавливается вне боя. Голубая линия показывает щит."
	shield_fill = ColorRect.new()
	shield_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_fill.color = Color.SKY_BLUE
	shield_fill.size = Vector2(0, 1)
	hp_fill.get_parent().add_child(shield_fill)
	var rr := _stat_row(v, "", Vector2i(11, 3))
	res_fill = rr[0]
	res_text = rr[1]
	res_icon = rr[2]
	resource_label = rr[4]
	var sr := _stat_row(v, "Выносливость", Vector2i(13, 3), Color("#e2c753"))
	st_fill = sr[0]
	st_text = sr[1]
	sr[3].tooltip_text = "Тратится на бег (Shift), рывок (Пробел) и парирование (ПКМ / F). Восстанавливается в покое."
	var xr := _stat_row(v, "Опыт", Vector2i(0, 21), Color("#ab96ef"))
	xp_fill = xr[0]
	xp_text = xr[1]
	var lvl_bg := ColorRect.new()                     # значок уровня в углу портрета, на тёмной подложке
	lvl_bg.color = Color(0.06, 0.05, 0.08, 0.92)
	lvl_bg.position = Vector2(2, 29)
	lvl_bg.size = Vector2(15, 9)
	lvl_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(lvl_bg)
	lvl_label = Kit.label("1", 9, Color.WHITE)
	lvl_label.position = Vector2(2, 27)
	lvl_label.size = Vector2(15, 10)
	lvl_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(lvl_label)
	var gh := HBoxContainer.new()                     # кошелёк: платина, золото, серебро, медь
	gh.add_theme_constant_override("separation", 1)
	for d in 4:
		var ic := TextureRect.new()
		ic.texture = Items.coin_icon(d)
		ic.custom_minimum_size = Vector2(10, 10)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gh.add_child(ic)
		var l := Kit.label("0", 9, [Color(0.75, 0.92, 1.0), Kit.GOLD, Color(0.85, 0.87, 0.92), Color(0.9, 0.6, 0.4)][d])
		gh.add_child(l)
		coin_icons.append(ic)
		coin_labels.append(l)
	v.add_child(gh)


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
	var mm := Minimap.new()
	mm.game = game
	box.add_child(mm)
	zone_label = Kit.label("", 9, Kit.GOLD)
	zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(zone_label)
	quest_label = Kit.label("", 9, Color(1, 0.92, 0.6))
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	quest_label.custom_minimum_size = Vector2(132, 0)
	quest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(quest_label)


func _build_chat() -> void:
	var p := PanelContainer.new()
	var bg := StyleBoxFlat.new()                       # тёмная подложка: текст читается на любой земле
	bg.bg_color = Color(0.04, 0.04, 0.06, 0.78)
	bg.border_color = Color(0.45, 0.4, 0.3, 0.8)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)
	bg.set_content_margin_all(4)
	p.add_theme_stylebox_override("panel", bg)
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = 6
	p.offset_right = 228                               # до панели умений (она начинается около x=236)
	p.offset_top = -112
	p.offset_bottom = -6
	fade.panels.append(p)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	chat_log = RichTextLabel.new()
	chat_log.bbcode_enabled = true
	chat_log.scroll_following = true
	chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_log.add_theme_font_size_override("normal_font_size", 11)          # Silver: 11 читается и влезает
	chat_log.get_v_scroll_bar().modulate.a = 0.0                          # полоса прокрутки не занимает место
	chat_log.add_theme_constant_override("line_separation", 0)
	chat_log.add_theme_constant_override("outline_size", 3)
	chat_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	v.add_child(chat_log)
	chat_input = LineEdit.new()
	chat_input.placeholder_text = "Enter — написать в чат"
	chat_input.max_length = 120
	chat_input.add_theme_font_size_override("font_size", 11)
	chat_input.custom_minimum_size = Vector2(0, 15)
	chat_input.text_submitted.connect(_on_chat_submit)
	chat_input.focus_exited.connect(func(): chat_input.release_focus())
	v.add_child(chat_input)


func _build_actions() -> void:
	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -84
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

const ROW_BAR := 146.0


## Внутри рамки цифры и название занимают свою строку над шкалой.
func _stat_row(parent: Control, caption: String, icon_cell: Vector2i, color: Color = Color.WHITE) -> Array:
	var frame := PanelContainer.new()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#201e27")
	bg.border_color = Color("#65574c")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)
	bg.set_content_margin_all(2)
	bg.content_margin_left = 4
	bg.content_margin_right = 4
	frame.add_theme_stylebox_override("panel", bg)
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(frame)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(stack)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(row)
	var ic := Kit.icon(icon_cell, 11)
	row.add_child(ic)
	var title := Kit.label(caption, 11)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var num := Kit.label("", 11, Color.WHITE)
	row.add_child(num)
	var track := ColorRect.new()
	track.color = Color("#413a46")
	track.custom_minimum_size = Vector2(ROW_BAR, 3)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(track)
	var fill := ColorRect.new()
	fill.color = color
	fill.size = Vector2(ROW_BAR, 3)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)
	return [fill, num, ic, frame, title]


func set_stamina(ratio: float) -> void:
	st_fill.size.x = ROW_BAR * clampf(ratio, 0.0, 1.0)
	st_text.text = "%d%%" % roundi(ratio * 100.0)
	st_fill.color = Color(0.85, 0.8, 0.3) if ratio > 0.3 else Color(0.9, 0.45, 0.25)


func set_res(me: Dictionary) -> void:
	var kind := Rules.res_kind(me)
	resource_label.text = Rules.RES_NAMES[kind]
	res_fill.color = Rules.RES_COLORS[kind]
	res_fill.size.x = ROW_BAR * clampf(float(me.get("res", 0)) / maxf(1.0, float(me.get("res_max", 100))), 0.0, 1.0)
	res_icon.texture = Items.icon_at({"rage": Vector2i(11, 3), "mana": Vector2i(1, 9), "energy": Vector2i(3, 9)}.get(kind, Vector2i(11, 3)))
	res_fill.get_parent().get_parent().get_parent().tooltip_text = "Цена крови · умения расходуют здоровье вместо маны" if Rules.pays_hp(me) else "%s %d / %d — тратится на умения класса (1–4)%s" % [Rules.RES_NAMES[kind],
		int(me.get("res", 0)), int(me.get("res_max", 100)),
		{"rage": ". Копится от ударов и полученного урона", "mana": ". Восстанавливается сама", "energy": ". Быстро восстанавливается"}.get(kind, "")]
	skills.set_res(float(me.get("res", 0)))
	res_text.text = "%d/%d" % [int(me.get("res", 0)), int(me.get("res_max", 100))]


func refresh(me: Dictionary) -> void:
	identity.text = "%s · %s  [C]" % [Rules.class_of(me).name, Net.player_name]
	identity.clip_text = true
	var ratio := clampf(float(me.hp) / float(me.max_hp), 0.0, 1.0)
	hp_fill.size.x = ROW_BAR * ratio
	shield_fill.size.x = ROW_BAR * clampf(float(me.get("shield", 0)) / float(me.max_hp), 0.0, 1.0)
	hp_text.text = "%d / %d" % [me.hp, me.max_hp]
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
	xp_text.get_parent().get_parent().get_parent().tooltip_text = "Опыт %d / %d до %d уровня. Новый уровень — очки характеристик (C) и новые умения (K)" % [
		int(me.get("xp", 0)), Rules.xp_to_next(lvl), lvl + 1]
	skills.sync(me)
	set_res(me)


func add_line(text: String, color: Color) -> void:
	var bright := color.lerp(Color.WHITE, 0.25) if color.get_luminance() < 0.7 else color   # тусклые цвета светлее
	chat_log.append_text("[color=#%s]%s[/color]\n" % [bright.to_html(false), text.replace("[", "(")])


func add_chat(from: String, text: String) -> void:
	chat_log.append_text("[color=#f2c76b]%s:[/color] %s\n" % [from, text.replace("[", "(")])


func is_typing() -> bool:
	return chat_input.has_focus()


func open_chat() -> void:
	chat_input.grab_focus()


func _on_chat_submit(text: String) -> void:
	var t := text.strip_edges()
	chat_input.clear()
	chat_input.release_focus()
	if t != "":
		game.send_chat(t)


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
