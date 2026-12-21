extends Control
## Главное меню: создать мир или подключиться к другу.
## Для тестов можно запускать с аргументами:  -- --host --name=Аня   или   -- --join=127.0.0.1 --name=Боря

const GAME_SCENE := "res://scenes/game.tscn"

var name_edit: LineEdit
var ip_edit: LineEdit
var port_edit: LineEdit
var status: Label


const Kit := preload("res://scripts/ui_kit.gd")
const BACKDROP := preload("res://assets/custom/world/menu_bg.png")
const CharBaker := preload("res://scripts/char_baker.gd")
const DollView := preload("res://scripts/doll_view.gd")
const NAMES := {"human": "человек", "elf": "эльф", "dwarf": "дварф", "orc": "орк", "undead": "нежить", "felin": "кошколюд",
	"goblin": "гоблин", "m": "мужской", "f": "женский",
	"pale": "бледная", "green": "зелёная", "olive": "оливковая", "moss": "болотная", "ash": "пепельная", "bluish": "синеватая",
	"lime": "салатовая", "khaki": "хаки", "greygreen": "серо-зелёная",
	"light": "светлая", "mid": "смуглая", "dark": "тёмная", "short": "короткая", "long": "длинная",
	"tail": "хвост", "spiky": "торчком", "braid": "коса", "bob": "каре", "bun": "пучок",
	"bald": "лысый", "mohawk": "ирокез", "tufts": "клочки", "topknot": "узел", "wisps": "пряди",
	"goatee": "бородка", "braided": "косички", "leafmark": "листья", "soot": "копоть", "runes": "руны",
	"tribal": "татуировки", "stitches": "швы", "bones": "оскал", "whiskers": "вибриссы",
	"stripes": "полоски", "earrings": "серьги", "crop": "стрижка", "slick": "зализанные", "straight": "прямые",
	"brown": "каштан", "black": "чёрный", "blond": "блонд", "red": "рыжий", "white": "седой",
	"none": "нет", "full": "густая", "moustache": "усы", "stubble": "щетина",
	"scar": "шрам", "freckles": "веснушки", "warpaint": "раскраска"}
const EYE_NAMES := {"brown": "карие", "blue": "голубые", "green": "зелёные", "grey": "серые", "amber": "янтарные",
	"violet": "фиолетовые", "red": "красные", "yellow": "жёлтые", "cyan": "призрачные"}
const LOOK_KIND := {"skin": "tones", "hair": "hair", "beard": "beards", "marks": "marks", "eyes": "eyes"}

const Gifts := preload("res://scripts/gifts.gd")

var look := {}
var doll
var look_labels := {}
var look_rows := {}
var race_info: Label
# класс и судьба
var cls := "warrior"
var fate := {}                 # {gifts: [...], cls: ...} — пока герой не создан
var cls_info: Label
var cls_buttons := {}
var gifts_box: VBoxContainer
var reroll_btn: Button
var lock_label: Label
var new_hero_btn: Button
var locked := false            # герой с таким именем уже есть: класс и дары закреплены


func _ready() -> void:
	theme = Kit.make_theme()
	# фон: кусок карты с городом, затемнённый
	var bg := TextureRect.new()
	bg.texture = BACKDROP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.06, 0.4)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var logo := Kit.label("ОСКОЛКИ УДАЧИ", 36, Kit.GOLD)
	logo.add_theme_constant_override("shadow_offset_x", 2)
	logo.add_theme_constant_override("shadow_offset_y", 2)
	var tag := Kit.label("Игра на компанию до 8 героев", 9, Kit.TEXT)
	for l in [logo, tag]:
		l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
	logo.offset_top = 0
	tag.offset_top = 41
	var row_main := HBoxContainer.new()
	row_main.add_theme_constant_override("separation", 5)
	row_main.position = Vector2(8, 62)
	row_main.custom_minimum_size = Vector2(624, 290)
	add_child(row_main)
	_build_look(row_main)
	_build_fate(row_main)
	_build_play(row_main)
	Net.last_error = ""
	_refresh_fate()
	_apply_cmdline_args()


## Правая колонка: имя и вход в игру. Главная кнопка одна и заметна сразу.
func _build_play(parent: Control) -> void:
	var box := _column(parent, 158, "Игра")
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var saved_name := Save.load_last_name()
	name_edit = _field(box, "Имя героя", saved_name if saved_name != "" else "Герой%d" % (randi() % 900 + 100))
	name_edit.max_length = 16
	name_edit.text_changed.connect(func(_t): _refresh_fate())
	var play := Kit.primary(Kit.button("Создать мир", _on_host))
	play.tooltip_text = "Создать мир\nТы играешь у себя, друзья подключаются к тебе."
	play.custom_minimum_size.y = 28
	play.add_theme_font_size_override("font_size", 11)
	box.add_child(play)
	box.add_child(Kit.divider())
	box.add_child(Kit.label("К другу в мир", 11, Kit.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	var ipb := VBoxContainer.new()
	ipb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ipb)
	ip_edit = _field(ipb, "IP друга", "127.0.0.1")
	var pb := VBoxContainer.new()
	pb.custom_minimum_size = Vector2(42, 0)
	row.add_child(pb)
	port_edit = _field(pb, "Порт", str(Net.DEFAULT_PORT))
	var join := Kit.button("Подключиться", _on_join)
	join.tooltip_text = "По интернету: друг открывает порт 7777 (UDP) или все ставят Radmin VPN / ZeroTier.\nВ одной Wi-Fi сети подключайся по локальному IP."
	box.add_child(join)
	status = Kit.label(Net.last_error, 9, Kit.RED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(status)
	var settings: Control = preload("res://scripts/settings_panel.gd").build(self)
	var last := HBoxContainer.new()
	box.add_child(last)
	for r in [["Настройки", func(): settings.visible = not settings.visible], ["Выход", func(): get_tree().quit()]]:
		var b := Kit.tight(Kit.button(r[0], r[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		last.add_child(b)
	settings.z_index = 5


func _column(parent: Control, width: float, title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = width
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	v.add_child(Kit.label(title, 11, Kit.GOLD))
	return v


# ---------- класс и судьба ----------

func _build_fate(parent: Control) -> void:
	var v := _column(parent, 190, "Класс и судьба")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 2)
	v.add_child(g)
	for key in Rules.CLASSES:
		var c: Dictionary = Rules.CLASSES[key]
		var b := Kit.card(Kit.button(c.name, _pick_class.bind(key)))
		b.icon = Items.icon({"base": c.weapons[0], "rarity": 0})
		b.add_theme_constant_override("icon_max_width", 18)
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(83, 24)
		b.tooltip_text = "%s\n%s" % [c.name, c.role]
		g.add_child(b)
		cls_buttons[key] = b
	cls_info = Kit.label("", 9, Color(0.6, 0.9, 0.6))
	cls_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	cls_info.custom_minimum_size = Vector2(168, 0)
	v.add_child(cls_info)
	v.add_child(Kit.divider())
	v.add_child(Kit.label("Дары судьбы", 9, Kit.GOLD))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	gifts_box = VBoxContainer.new()
	gifts_box.add_theme_constant_override("separation", 1)
	scroll.add_child(gifts_box)
	reroll_btn = Kit.button("Перебросить дары", _reroll)
	lock_label = Kit.label("", 9, Kit.DIM)
	lock_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	lock_label.custom_minimum_size = Vector2(164, 0)
	v.add_child(lock_label)
	v.add_child(reroll_btn)
	new_hero_btn = Kit.button("Новый герой", _new_hero)
	new_hero_btn.tooltip_text = "Свободное имя — снова можно выбрать класс и перебросить дары"
	v.add_child(new_hero_btn)
	fate = Save.load_fate()
	fate.erase("rerolls")
	if not (fate.get("gifts") is Array) or Gifts.sanitize(fate.gifts).is_empty():
		fate = {"gifts": Gifts.roll_fate()}
		Save.store_fate(fate)
	cls = str(fate.get("cls", "warrior")) if Rules.CLASSES.has(str(fate.get("cls", ""))) else "warrior"


func _pick_class(key: String) -> void:
	if not locked:
		cls = key
		fate.cls = cls
		Save.store_fate(fate)
	_refresh_fate()


## Подставляет свободное имя: у нового героя класс и дары снова выбираются.
func _new_hero() -> void:
	var n := ""
	for i in 50:
		n = "Герой%d" % (randi() % 9000 + 100)
		if Save.peek_char(n).is_empty():
			break
	name_edit.text = n
	Save.store_last_name(n)
	Sfx.play("open")
	_refresh_fate()


func _reroll() -> void:
	if locked:
		return
	fate.gifts = Gifts.roll_fate()
	Save.store_fate(fate)
	Sfx.play("open")
	_refresh_fate()


## Показывает класс и дары. Если герой с этим именем уже есть — его класс и дары, без выбора.
func _refresh_fate() -> void:
	if cls_info == null or name_edit == null:
		return
	var saved := Save.peek_char(name_edit.text.strip_edges()) if name_edit else {}
	locked = saved.has("cls")
	var show_cls: String = str(saved.cls) if locked else cls
	var gifts: Array = Gifts.sanitize(saved.get("gifts", [])) if locked else Gifts.sanitize(fate.get("gifts", []))
	var c: Dictionary = Rules.CLASSES.get(show_cls, Rules.CLASSES.warrior)
	var wn := PackedStringArray()
	for b in c.weapons:
		wn.append(Items.BASES[b].name.to_lower())
	cls_info.text = "%s.\nОружие: %s\nГлавное: %s · %s на умения" % [c.role, ", ".join(wn), Rules.STAT_NAMES[c.main], Rules.RES_NAMES[c.res].to_lower()]
	for key in cls_buttons:                    # у готового героя остальные классы погашены
		cls_buttons[key].set_pressed_no_signal(key == show_cls)
		cls_buttons[key].modulate.a = 0.4 if locked and key != show_cls else 1.0
	for ch in gifts_box.get_children():
		ch.queue_free()
	if gifts.is_empty():
		gifts_box.add_child(Kit.label("нет", 9, Kit.DIM))
	for id in gifts:
		var g := Gifts.get_gift(id)
		var n := Kit.label("◆ %s · %s" % [g.name, Gifts.RARITY_NAMES[g.rarity].to_lower()], 9, Gifts.color(id))
		n.tooltip_text = Gifts.tooltip(id)
		n.mouse_filter = Control.MOUSE_FILTER_PASS
		gifts_box.add_child(n)
		var d := Kit.label(str(g.desc), 9, Kit.TEXT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD
		d.custom_minimum_size = Vector2(164, 0)
		gifts_box.add_child(d)
	reroll_btn.visible = not locked
	lock_label.text = "Герой «%s» уже создан, класс и дары не меняются." % name_edit.text.strip_edges() \
		if locked else "Перебрасывай сколько хочешь. При входе в игру выбор закрепится."
	new_hero_btn.visible = locked
	Net.player_class = show_cls
	Net.player_gifts = gifts
	if doll:
		var eq := {}
		for base in c.kit:
			eq[Items.slot_of({"base": base})] = {"base": base, "rarity": 0, "shiny": false}
		doll.equip = eq


func _build_look(parent: Control) -> void:
	look = CharBaker.sanitize_look(Save.load_look())
	var all := _column(parent, 262, "Твой герой")
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 6)
	h2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(h2)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	h2.add_child(v)
	var stage := Kit.well(4)
	stage.custom_minimum_size = Vector2(100, 112)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(stage)
	var holder := CenterContainer.new()
	stage.add_child(holder)
	var box := Control.new()
	box.custom_minimum_size = Vector2(64, 64)
	holder.add_child(box)
	doll = DollView.new()
	box.add_child(doll)
	var tools := HBoxContainer.new()
	v.add_child(tools)
	var turn := Kit.tight(Kit.button("Повернуть", _turn_doll))
	turn.tooltip_text = "Посмотреть героя спереди, сбоку и со спины"
	tools.add_child(turn)
	var rnd := Kit.tight(Kit.button("Случайно", _random_look))
	rnd.tooltip_text = "Случайная внешность в пределах выбранной расы"
	tools.add_child(rnd)
	var choices := VBoxContainer.new()
	choices.add_theme_constant_override("separation", 5)
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h2.add_child(choices)
	CharBaker._load_meta()
	var m: Dictionary = CharBaker.meta
	# у причёски, кожи, глаз, бороды и черт свой список у каждой расы (CharBaker.options)
	for key in [["race", "Раса", m.races.keys()], ["sex", "Пол", ["m", "f"]], ["skin", "Кожа", []],
			["hair", "Причёска", []], ["hair_color", "Волосы", m.hair_colors],
			["eyes", "Глаза", []], ["beard", "Борода", []], ["marks", "Черты", []]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 1)
		h.size_flags_vertical = Control.SIZE_EXPAND_FILL
		choices.add_child(h)
		look_rows[key[0]] = h
		var cap := Kit.label(key[1], 9, Kit.DIM)
		cap.custom_minimum_size = Vector2(40, 0)
		h.add_child(cap)
		h.add_child(Kit.tight(Kit.button("<", _cycle.bind(key[0], key[2], -1))))
		var l := Kit.label("", 9)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(l)
		look_labels[key[0]] = l
		h.add_child(Kit.tight(Kit.button(">", _cycle.bind(key[0], key[2], 1))))
		for b in [h.get_child(1), h.get_child(3)]:
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.custom_minimum_size = Vector2(16, 18)
	race_info = Kit.label("", 9, Color(0.6, 0.9, 0.6))
	race_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	race_info.custom_minimum_size = Vector2(100, 0)
	v.add_child(race_info)
	_apply_look()


func _cycle(key: String, options: Array, dir: int) -> void:
	if LOOK_KIND.has(key):                    # список зависит от расы
		options = CharBaker.options(look.race, LOOK_KIND[key])
	var i := options.find(look[key])
	look[key] = options[(i + dir + options.size()) % options.size()]
	look = CharBaker.sanitize_look(look)
	_apply_look()


func _turn_doll() -> void:
	doll.row = [2, 0, 1][doll.row]            # лицом → боком → спиной → лицом
	Sfx.play("open")


func _random_look() -> void:
	var m: Dictionary = CharBaker.meta
	look.hair_color = m.hair_colors.pick_random()
	for k in LOOK_KIND:
		look[k] = CharBaker.options(look.race, LOOK_KIND[k]).pick_random()
	look = CharBaker.sanitize_look(look)
	Sfx.play("open")
	_apply_look()


func _apply_look() -> void:
	for k in look_labels:
		look_labels[k].text = EYE_NAMES[look[k]] if k == "eyes" else NAMES.get(look[k], look[k])
	# строка бороды — только если расе и полу есть из чего выбирать
	look_rows.beard.visible = look.sex == "m" and CharBaker.options(look.race, "beards").size() > 1
	var r: Dictionary = Rules.RACES[look.race]
	var st := []
	for s in r.stats:
		st.append("%s +%d" % [Rules.STAT_NAMES[s], r.stats[s]])
	race_info.text = "%s\n%s\n%s" % [", ".join(st), r.passive, Rules.suits_text(look.race)]
	doll.look = look
	_refresh_fate()                           # кукла держит стартовое оружие класса
	Save.store_look(look)
	Net.player_look = look


func _field(parent: Control, caption: String, value: String) -> LineEdit:
	parent.add_child(Kit.label(caption, 9, Kit.DIM))
	var e := LineEdit.new()
	e.text = value
	e.custom_minimum_size = Vector2(0, 15)
	parent.add_child(e)
	return e

func _player_name() -> String:
	var n := name_edit.text.strip_edges().left(16)
	if n == "":
		n = "Герой"
	Save.store_last_name(n)
	return n


func _on_host() -> void:
	Net.player_name = _player_name()
	var err := Net.host(int(port_edit.text))
	if err != OK:
		status.text = "Не удалось создать мир (порт %s занят?). Код ошибки %d" % [port_edit.text, err]
		return
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_join() -> void:
	Net.player_name = _player_name()
	var err := Net.join(ip_edit.text.strip_edges(), int(port_edit.text))
	if err != OK:
		status.text = "Ошибка подключения, код %d" % err
		return
	status.text = "Подключаемся к %s…" % ip_edit.text
	multiplayer.connected_to_server.connect(_on_connected, CONNECT_ONE_SHOT)
	multiplayer.connection_failed.connect(_on_failed, CONNECT_ONE_SHOT)


func _on_connected() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_failed() -> void:
	Net.leave()
	status.text = "Не удалось подключиться. Проверь IP, порт и что хост запущен."


func _apply_cmdline_args() -> void:
	if Net.args_applied:
		if OS.get_cmdline_user_args().has("--autotest"):
			get_tree().quit()    # автотест не должен оставлять открытые окна
		return
	Net.args_applied = true
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("background"):                       # тестовый запуск: окно за краем экрана и не забирает фокус
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		DisplayServer.window_set_position(Vector2i(-20000, -20000))
	if args.has("winsize"):
		var s: PackedStringArray = args.winsize.split("x")
		DisplayServer.window_set_size(Vector2i(int(s[0]), int(s[1])))
	if args.has("winpos"):
		var p: PackedStringArray = args.winpos.split(",")
		DisplayServer.window_set_position(Vector2i(int(p[0]), int(p[1])))
	if args.has("look"):
		var lp: PackedStringArray = args.look.split(",")
		var keys := ["race", "skin", "hair", "hair_color", "sex", "eyes", "beard", "marks"]
		var d := {}
		for k in mini(lp.size(), keys.size()):
			d[keys[k]] = lp[k]
		look = CharBaker.sanitize_look(d)
		_apply_look()
	if args.has("name"):
		name_edit.text = args.name
		if args.has("fresh") and OS.is_debug_build():          # тест: герой создаётся заново
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Save._char_path(args.name)))
	if args.has("port") and str(args.port).is_valid_int():      # тесты — на своём порту, не в мир игрока
		port_edit.text = str(args.port)
	if args.has("cls") and Rules.CLASSES.has(args.cls):
		cls = args.cls
		fate.cls = cls
	if args.has("gifts") and OS.is_debug_build():
		fate.gifts = Gifts.sanitize(Array(args.gifts.split(",")))
	_refresh_fate()
	if args.has("menushot") and OS.is_debug_build():
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png(args.menushot)
		get_tree().quit()
		return
	if args.has("host"):
		_on_host.call_deferred()
	elif args.has("join"):
		if args.join != "true":
			ip_edit.text = args.join
		_on_join.call_deferred()
