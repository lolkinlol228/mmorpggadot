extends Control
## Экран игры: снизу панель героя (hud_dock.gd), слева цель и сообщения, справа карта, кнопки окон и кошелёк.
## Здесь же баннер входа в зону и экран смерти.

const Kit := preload("res://scripts/ui_kit.gd")
const Minimap := preload("res://scripts/minimap.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const Dock := preload("res://scripts/hud_dock.gd")
const CharBaker := preload("res://scripts/char_baker.gd")

var game
var ui
var dock                     # нижняя панель героя
var hp_fill: Control
var hp_text: Label
var menu_box: Control        # кнопки окон
var quest_box: Control
var quest_step: Label
var side: Array = []         # что прячется, пока открыто большое окно
var coin_icons: Array = []
var coin_labels: Array = []
var zone_label: Label
var quest_label: Label       # текущая цель «Пути героя» (или шахты) под мини-картой
var chat                     # chat_box.gd: сообщения и история
var map: Control             # карта в углу
var big_map: Control         # большая карта (M)
var zone_banner: Label
var zone_sub: Label
var death: ColorRect
var current_zone := ""
var zone_acc := 0.0
var skills                   # панель умений
var lvl_label: Label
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
	dock = Dock.new()
	dock.game = game
	dock.ui = ui
	add_child(dock)
	dock.build()
	fade.panels.append(dock)
	skills = dock.skills
	hp_fill = dock.bars.hp.fill
	hp_text = dock.bars.hp.text
	lvl_label = dock.level
	_build_minimap()
	_build_quest()
	_build_chat()
	_build_menu_buttons()
	_build_purse()
	cue = preload("res://scripts/combo_cue.gd").new()
	add_child(cue)
	boss_bar = preload("res://scripts/boss_bar.gd").new()
	boss_bar.game = game
	add_child(boss_bar)
	_build_banner()
	_build_death()
	fade.game = game
	fade.calm = [menu_box, quest_box]
	add_child(fade)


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
	box.offset_left = -112
	box.offset_right = -4
	box.offset_top = 4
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
	big_map.position = Kit.PAGE.position + Vector2(12, 12)
	big_map.size = Kit.PAGE.size - Vector2(24, 24)
	add_child(big_map)
	zone_label = _outlined("", Kit.GOLD)
	zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(zone_label)
	side.append(box)


## Цель пути — записка на пергаменте: шаг и что сделать.
func _build_quest() -> void:
	quest_box = PanelContainer.new()
	quest_box.add_theme_stylebox_override("panel", Kit.box("paper", 6))
	quest_box.position = Vector2(4, 4)
	quest_box.mouse_filter = Control.MOUSE_FILTER_PASS
	quest_box.tooltip_text = "Цель\nСтрелка у героя и кольцо на карте показывают, куда идти. Вся история — в книге [B]."
	add_child(quest_box)
	fade.panels.append(quest_box)
	side.append(quest_box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_box.add_child(h)
	h.add_child(Icons.picture(Kit.glyph("acts"), 16))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	quest_step = _ink("", Kit.INK_DIM)
	v.add_child(quest_step)
	quest_label = _ink("", Kit.INK)
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	quest_label.custom_minimum_size = Vector2(136, 0)
	v.add_child(quest_label)


func _ink(text: String, color: Color) -> Label:
	var l := Kit.label(text, 9, color)
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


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
	var line := Button.new()                         # строка внизу слева: щелчок или Enter открывает чат
	line.focus_mode = Control.FOCUS_NONE
	line.tooltip_text = "Чат [Enter]\nВся история и сообщение друзьям"
	for state in ["normal", "hover", "pressed"]:
		var sb := Kit.box("chat", 3)
		sb.modulate_color = Color(1, 1, 1, 0.85) if state == "normal" else Color(1.3, 1.25, 1.2)
		line.add_theme_stylebox_override(state, sb)
	line.anchor_top = 1.0
	line.anchor_bottom = 1.0
	line.offset_left = 4
	line.offset_right = 54
	line.offset_top = -20
	line.offset_bottom = -4
	line.pressed.connect(func(): chat.toggle())
	add_child(line)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 4
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(h)
	h.add_child(Kit.key("Enter"))
	h.add_child(Kit.label("Чат", 9, Kit.DIM))
	fade.panels.append(line)
	side.append_array([chat, line])


## Кнопки окон: свой значок, подпись и клавиша.
func _build_menu_buttons() -> void:
	menu_box = GridContainer.new()
	menu_box.columns = 8
	menu_box.add_theme_constant_override("h_separation", 1)
	menu_box.add_theme_constant_override("v_separation", 2)
	menu_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	menu_box.offset_left = -195
	menu_box.offset_right = -4
	menu_box.offset_top = -33
	menu_box.offset_bottom = -4
	add_child(menu_box)
	fade.panels.append(menu_box)
	side.append(menu_box)
	for row in [["bag", "Сумка", "I", "Вещи и снаряжение", func(): ui.toggle_inventory()],
			["hero", "Герой", "C", "Уровень и характеристики", func(): ui.charwin.toggle()],
			["skills", "Умения", "K", "Умения и комбо оружия", func(): ui.skillwin.toggle()],
			["book", "Книга", "B", "Враги, советы, находки и журнал истории", func(): ui.bookwin.toggle()],
			["map", "Карта", "M", "Большая карта\nN меняет вид маленькой карты", func(): toggle_map()],
			["trade", "Обмен", "T", "Обмен с ближайшим игроком", func(): game.request_trade_nearest()],
			["acts", "Дела", "J", "Помочь союзнику, разделать тушу, особые дары", func(): ui.adventure_panel.show_page(false)],
			["menu", "Меню", "Esc", "Настройки, управление и выход", func(): ui.toggle_menu()]]:
		menu_box.add_child(_menu_button(row))


func _menu_button(row: Array) -> Button:
	var b := Kit.card(Button.new())
	b.custom_minimum_size = Vector2(23, 29)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "%s [%s]\n%s" % [row[1], row[2], row[3]]
	b.mouse_entered.connect(func(): Sfx.play("hover"))
	b.pressed.connect(func():
		Sfx.play("click")
		row[4].call())
	var pic := Icons.picture(Kit.glyph(row[0]), 16)
	pic.position = Vector2(4, 3)
	pic.size = Vector2(16, 16)
	b.add_child(pic)
	var name := Kit.label(row[1], 9, Kit.TEXT)
	name.position = Vector2(-4, 18)
	name.size = Vector2(31, 10)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(name)
	var k := Kit.key(row[2])
	k.position = Vector2(-1, -5)
	b.add_child(k)
	return b


## Кошелёк: платина, золото, серебро, медь.
func _build_purse() -> void:
	var purse := PanelContainer.new()
	purse.add_theme_stylebox_override("panel", Kit.box("chat", 3))
	purse.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	purse.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	purse.grow_vertical = Control.GROW_DIRECTION_BEGIN
	purse.offset_left = -4
	purse.offset_right = -4
	purse.offset_top = -41
	purse.offset_bottom = -41
	purse.tooltip_text = "Кошелёк\n20 медных — серебряная монета, 10 серебряных — золотая, 10 золотых — платиновая."
	add_child(purse)
	fade.panels.append(purse)
	side.append(purse)
	var gh := HBoxContainer.new()
	gh.add_theme_constant_override("separation", 2)
	gh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	purse.add_child(gh)
	for d in 4:
		var ic := Icons.picture(Items.coin_icon(d), 11)
		gh.add_child(ic)
		var l := Kit.label("0", 9, [Color(0.75, 0.92, 1.0), Kit.GOLD, Color(0.88, 0.9, 0.95), Color(0.95, 0.68, 0.48)][d])
		gh.add_child(l)
		coin_icons.append(ic)
		coin_labels.append(l)


## Пока открыто большое окно, карта, цель и кнопки уступают ему место. Нижняя панель остаётся.
func set_page(open: bool) -> void:
	for c: Control in side:
		c.visible = not open and (c != quest_box or quest_label.text != "")
	zone_banner.visible = not open
	zone_sub.visible = not open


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
	var l := Kit.label("ТЫ ПАЛ", 36, Kit.RED)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.offset_top = -120
	l.offset_left = -100
	l.offset_right = 100
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death.add_child(l)
	var s := Kit.label("Сейчас очнёшься в городе", 11, Kit.TEXT)
	s.set_anchors_preset(Control.PRESET_CENTER)
	s.offset_left = -100
	s.offset_right = 100
	s.offset_top = -78
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death.add_child(s)


# ---------- обновление ----------

func set_stamina(ratio: float) -> void:
	dock.ratio("stam", ratio)
	dock.bars.stam.text.text = "%d%%" % roundi(ratio * 100.0)
	dock.bars.stam.fill.modulate = Color("#b9973a") if ratio > 0.3 else Color("#d0603a")


func set_res(me: Dictionary) -> void:
	var kind := Rules.res_kind(me)
	var bar: Dictionary = dock.bars.res
	bar.title.text = Rules.RES_NAMES[kind]
	bar.fill.modulate = Rules.RES_COLORS[kind].darkened(0.12)
	dock.ratio("res", float(me.get("res", 0)) / maxf(1.0, float(me.get("res_max", 100))))
	bar.icon.texture = Items.icon_at({"rage": Vector2i(11, 3), "mana": Vector2i(1, 9), "energy": Vector2i(3, 9)}.get(kind, Vector2i(11, 3)))
	bar.frame.tooltip_text = "Цена крови · умения расходуют здоровье вместо маны" if Rules.pays_hp(me) else "%s %d / %d\nТратится на умения класса (1–4)%s" % [Rules.RES_NAMES[kind],
		int(me.get("res", 0)), int(me.get("res_max", 100)),
		{"rage": ". Копится от ударов и полученного урона", "mana": ". Восстанавливается сама", "energy": ". Быстро восстанавливается"}.get(kind, "")]
	skills.set_res(float(me.get("res", 0)))
	bar.text.text = str(int(me.get("res", 0)))


func refresh(me: Dictionary) -> void:
	dock.identity.tooltip_text = "%s · %s\nХарактеристики героя [C]" % [Rules.class_of(me).name, Net.player_name]
	dock.ratio("hp", float(me.hp) / float(me.max_hp))
	dock.shield.size.x = dock.bars.hp.full * clampf(float(me.get("shield", 0)) / float(me.max_hp), 0.0, 1.0)
	hp_text.text = "%d / %d" % [me.hp, me.max_hp]
	var split := Items.split_coins(int(me.coins))
	for d in 4:
		var show: bool = int(split[d]) > 0 or d == 3
		coin_icons[d].visible = show
		coin_labels[d].visible = show
		coin_labels[d].text = str(split[d])
	dock.face_tex.atlas = CharBaker.bake(me.equip, me.get("look", {}))
	dock.face_tex.region = preload("res://scripts/native_pose.gd").portrait_region(dock.face_tex.atlas)
	death.visible = int(me.hp) <= 0
	var q: Dictionary = me.get("quests", {})
	var goal := preload("res://scripts/journey.gd").objective(q)
	var kind := "Путь героя"
	if goal == "" and me.get("mine_open", false) and int(q.get("step", 0)) < 5:
		goal = preload("res://scripts/mine_quest.gd").objective(q)
		kind = "Затопленная шахта"
	quest_step.text = "%s · %s" % [kind, goal.get_slice(" · ", 0).replace("/", " из ")]
	quest_label.text = goal.substr(goal.find(" · ") + 3) if " · " in goal else goal
	quest_box.reset_size()
	set_page(ui.pages != null and (ui.pages.current != "" or ui.pages.town))
	var lvl := int(me.get("level", 1))
	lvl_label.text = str(lvl) + ("+" if int(me.get("points", 0)) > 0 else "")
	lvl_label.add_theme_color_override("font_color", Kit.OK if int(me.get("points", 0)) > 0 else Color.WHITE)
	var part := float(me.get("xp", 0)) / Rules.xp_to_next(lvl)
	dock.ratio("xp", part)
	dock.bars.xp.text.text = "%d%%" % floori(100.0 * part)
	dock.bars.xp.frame.tooltip_text = "Опыт %d / %d до %d уровня\nНовый уровень даёт очки характеристик (C) и новые умения (K)." % [
		int(me.get("xp", 0)), Rules.xp_to_next(lvl), lvl + 1]
	dock.refresh(me)
	chat.lift(33.0 if dock.more > 0.0 else 0.0)                  # широкая панель заходит под сообщения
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
