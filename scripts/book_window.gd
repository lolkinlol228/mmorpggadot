extends Node
## Книга врагов [B]: кого герой встретил, как с ним драться и какая редкая вещь у него спрятана.
## Невстреченный враг и ненайденная вещь видны тёмным силуэтом.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const Finds := preload("res://scripts/finds.gd")
const EnemyView := preload("res://scripts/enemy_view.gd")
const Guide := preload("res://scripts/item_guide.gd")
const DARK := Color(0.34, 0.31, 0.4)          # невстреченный: узнаётся очертание, но не вид
const PLACE := {"shade": "Событие «Разлом»", "shell": "Затопленная шахта", "ringer": "Затопленная шахта", "warden": "Затопленная шахта, нижний зал", "golem": "Круг Голема"}
const TIPS := {
	"drowned": "Тянет за ногу по прямой: шагни вбок. Его пузырь держит, но в нём можно отдышаться.",
	"jellyfish": "Ток идёт только по воде: встань на сухую ступень. Не стой между двумя медузами.",
	"founder": "Плещет расплавом под ноги и по бокам: отходи назад. Закаляет соседа, и того труднее ранить.",
	"furnace_machine": "Поршень бьёт длинно и прямо. Когда завертится, отбеги: после она стоит с открытой топкой, бей.",
	"boss_severin": "Сверху его не достать. Прессы ломают и его машины. Звон делят вдвоём, а один уходит к наковальне.",
	"griffin": "Взмах сдувает к краю: держись у мачты или уйди вбок. Пикирует по длинной прямой.",
	"stone_bird": "Пока сложена столбом, её не ранить: отойди, она ударит вокруг. Сторожит только свой остров.",
	"boss_stormbird": "Флаги показывают, куда подует. У мачты не сдует. Одинокую молнию мачта уводит в землю, двоих рядом бьёт сильнее.",
	"boss_choir": "Напротив молчащих певцов тихо. Над сбившимся дрожит красная нота: бей с его стороны.",
	"scorpion": "Под песком его выдаёт бегущий бугорок. Жало бьёт дальше клешней: шагни вбок, а не назад.",
	"glass_double": "Поднял ладони — вернёт стрелу. Рассыпался — соберётся рядом: жди и бей первым.",
	"boss_mirror": "Настоящий отбрасывает тень, отражения — нет. В зной прячься в его тени.",
	"shield_bandit": "Спереди его закрывает дверь от повозки. Зайди сбоку или со спины.",
	"bow_bandit": "Стреляет по прямой, вяжет ноги и ставит капканы. Подойди вбок, а не в лоб.",
	"boss_ataman": "Кнут выбивает оружие, дым прячет удар в спину. Вызвал на поединок: бьёт тот, кого он выбрал.",
	"leech": "Бросается и пьёт кровь. Раздулась — отойди: сейчас лопнет.",
	"bogman": "Кидает трясину под ноги, а сам уходит в ил и встаёт за спиной.",
	"boss_bog_mother": "Просит еду — брось не то, что просит: подавится. Яйца бей сразу. Пока удача её лечит, не трать на неё удар «Назло».",
	"slime": "Плюётся под ноги и делится после смерти. Не стой в лужах.",
	"wasp": "Жалит трижды подряд и зовёт подмогу. Отойди после первого укола.",
	"boar": "Разгоняется по прямой. Шагни вбок и бей в спину.",
	"wolf": "Заходит сбоку и хватает. Вырваться помогает рывок.",
	"spider": "Тянет паутиной и падает сверху. Сойди с тени.",
	"bear": "Бьёт медленно, но больно. Жди замаха и уходи.",
	"bat": "Пикирует и пьёт здоровье. Сбей её, пока пьёт.",
	"looter": "Бросает пепел в глаза и крадёт монеты. Догони вора: вернёшь с прибавкой.",
	"ember_dog": "Оставляет огненный след. Убил — отойди: угли вспыхнут.",
	"mushroomer": "Выйди из спор. Уведи грибника от лечебной грибницы.",
	"firefly": "Отвернись от вспышки и выйди из линии между светлячками.",
	"boss_pike": "Уходи поперёк прыжка. После броска на берег долго лежит без сил.",
	"boss_mushroom": "Во сне лечится. Ударь по золотому грибу у центра лощины. Следи за сменой опасных кругов.",
	"crab": "Шагает вбок и щиплет. Закрылся клешнёй — спереди не пробить, а в конце щёлкнет: зайди со спины.",
	"water_snake": "Бросается по прямой, бьёт струёй воды. Ушла под воду — беги: выйдет прямо под тобой.",
	"arsonist": "Огонь ползёт сам. Опрокинь бочку, когда он рядом с ней.",
	"shade": "Повторяет твои удары чуть позже. Ударил — уходи вбок, потом бей снова.",
	"undead": "Воин встаёт снова, лучник держит даль, некромант зовёт мёртвых. Начни с некроманта.",
	"shell": "Прячется в панцирь и катится. После переката открыт.",
	"ringer": "Звон оглушает и лишает умений. Прерви его ударом.",
	"golem": "Замани его таран в валун. Круг горит с краёв: держись середины.",
	"warden": "Спереди броня. В темноте замани его удар в колокол."}

const SIDE := 214.0
const Questions := preload("res://scripts/town_questions.gd")

var game
var panel: PanelContainer
var grid: GridContainer
var detail: VBoxContainer
var chosen := "slime"
var shown := []
var journal := false
var pages: ScrollContainer
var notes: VBoxContainer
var switches: Array[Button] = []
var side: PanelContainer


func build(parent: Control) -> void:
	var w := Kit.page()
	panel = w[0]
	parent.add_child(panel)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 3)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w[1].add_child(left)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 2)
	left.add_child(tabs)
	for row in [[false, "Враги", Vector2i(0, 0)], [true, "Журнал истории", Icons.BOOK]]:
		var b := Icons.button(Items.icon_at(row[2]), row[1], "", _switch.bind(row[0]), true, 14)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
		switches.append(b)
	pages = ScrollContainer.new()
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pages.follow_focus = true
	left.add_child(pages)
	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	pages.add_child(grid)
	notes = VBoxContainer.new()
	notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes.hide()
	pages.add_child(notes)
	side = Kit.well(8)
	w[1].add_child(side)
	detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 5)
	detail.custom_minimum_size.x = SIDE
	side.add_child(detail)
	_switch(false)


func toggle() -> void:
	panel.visible = not panel.visible
	Sfx.play("open" if panel.visible else "close")
	refresh(game.me)


func refresh(me: Dictionary) -> void:
	if panel == null or not panel.visible or me.is_empty():
		return
	var view := [chosen, me.get("book", {}).duplicate(true), journal]
	if journal:
		view.append(me.get("firsts", []).duplicate())
		view.append(me.get("quests", {}).duplicate(true))
		view.append(me.get("mine_open",false))
	if view == shown:
		return
	shown = view
	if journal:
		_clear(notes)
		var scenes: Dictionary = preload("res://scripts/story.gd").SCENES
		var q := preload("res://scripts/mine_quest.gd").sanitize(me.get("quests", {}))
		var next := preload("res://scripts/journey.gd").objective(q)
		if not next.is_empty():
			_note("Путь героя", next)
		if q.step > 0 or me.get("mine_open",false):
			_note("Затопленная шахта", preload("res://scripts/mine_quest.gd").objective(q))
		elif next.is_empty():
			_note("Затопленная шахта", "В этом мире вход под водой. Победи Голема у Круга.")
		if q.golem:
			_note("Ядро", "Когда Голем пал, вода у Пристани отступила. Рыбак заметил вход в старую шахту.")
		if q.step >= 2:
			_note("Клеймо", "Горн узнал на ядре клеймо отца. Голем запирал шахту. Кто спрятал здесь колокол?")
		for key in me.get("firsts", []):
			if scenes.has(key):
				_note(scenes[key][0], scenes[key][1])
		for row in Questions.LIST:
			if Questions.asked(row, me.get("firsts", [])):
				_note("%s: %s" % [row.who, row.q], "«%s»" % row.a)
		if notes.get_child_count() == 3:
			_note("Записи", "Здесь останутся услышанные в пути истории.")
		return
	_clear(grid)
	for kind in Finds.OF:
		grid.add_child(_tile(me, kind))
	_clear(detail)
	_page(me)


func _switch(to_journal := not journal) -> void:
	journal = to_journal
	grid.visible = not journal
	side.visible = not journal
	notes.visible = journal
	for i in 2:
		switches[i].set_pressed_no_signal((i == 1) == journal)
	pages.scroll_vertical = 0
	refresh(game.me)


func _note(title: String, body: String) -> void:
	notes.add_child(Kit.label(title, 11, Kit.GOLD))
	var line := Kit.label(body, 10, Kit.TEXT)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes.add_child(line)
	notes.add_child(Kit.divider())


func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _row(me: Dictionary, kind: String) -> Dictionary:
	return me.get("book", {}).get(kind, {"kills": 0, "luck": 0, "found": 0})


## Первый кадр врага из его же листа, без уменьшения.
func portrait(kind: String, known: bool, size := 46) -> TextureRect:
	var s: Dictionary = EnemyView.SPRITES[kind]
	var tex := AtlasTexture.new()
	tex.atlas = s.tex
	tex.region = Rect2(0, 0, s.w, s.h)
	var t := Icons.picture(tex, size)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	t.clip_contents = true
	if not known:
		t.modulate = DARK
	return t


func _tile(me: Dictionary, kind: String) -> Control:
	var row := _row(me, kind)
	var known: bool = int(row.kills) > 0
	var b := Button.new()
	Kit.card(b)
	b.custom_minimum_size = Vector2(53, 60)
	b.toggle_mode = true
	b.button_pressed = kind == chosen
	b.tooltip_text = str(Items.ENEMIES[kind].name) if known else "Ещё не встречен\nПобеди его, и страница откроется."
	b.pressed.connect(func():
		Sfx.play("click")
		chosen = kind
		refresh(game.me))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(portrait(kind, known))
	var n := Kit.label(str(row.kills) if known else "?", 9, Kit.GOLD if int(row.found) > 0 else Kit.DIM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	if int(row.found) > 0:                                # находка уже была в руках
		var ic := Icons.picture(_icon(kind), 16)
		ic.position = Vector2(35, 2)
		b.add_child(ic)
	return b


func _icon(kind: String) -> Texture2D:
	return Items.icon({"base": Finds.OF[kind], "rarity": 0})


func _page(me: Dictionary) -> void:
	var row := _row(me, chosen)
	var known: bool = int(row.kills) > 0
	var found: bool = int(row.found) > 0
	var name := Kit.label(str(Items.ENEMIES[chosen].name) if known else "Неизвестный враг", 18, Kit.GOLD)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(name)
	var stage := PanelContainer.new()                  # портрет на листе книги
	stage.add_theme_stylebox_override("panel", Kit.box("paper", 6))
	var pic := portrait(chosen, true, clampi(int(EnemyView.SPRITES[chosen].h), 64, 92))
	if not known:
		pic.modulate = Color(0.12, 0.08, 0.07)
	stage.add_child(pic)
	detail.add_child(stage)
	var facts := HFlowContainer.new()
	facts.add_theme_constant_override("h_separation", 12)
	facts.add_child(Icons.chip(Items.icon_at(Vector2i(7, 10)), where(chosen), "Где искать", Kit.TEXT, 14, 9))
	facts.add_child(Icons.chip(Items.icon_at(Vector2i(0, 0)), "Побеждено %d" % int(row.kills), "Сколько таких врагов пало рядом с тобой", Kit.TEXT, 14, 9))
	detail.add_child(facts)
	if known:                                          # почему он нападает
		var why := Kit.label(preload("res://scripts/lore.gd").why(chosen), 9, Kit.TEXT)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size.x = SIDE
		detail.add_child(why)
	var tip := Icons.hint(TIPS[chosen] if known else "Победи его хотя бы раз, и здесь появится совет.")
	var words: Label = tip.get_child(1)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = SIDE - 16
	detail.add_child(tip)
	detail.add_child(Kit.divider())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	detail.add_child(h)
	var base: String = Finds.OF[chosen]
	var prize := Icons.picture(_icon(chosen), 32)
	if not found:
		prize.modulate = DARK
	h.add_child(prize)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Kit.label(str(Items.BASES[base].name) + (" · найдено %d" % int(row.found)) if found else "Неизвестная находка", 11,
		Items.color({"base": base}) if found else Kit.DIM))
	if found:
		var use := Kit.label("Нужно для: " + Guide.find_use(base), 9, Kit.DIM)
		use.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		use.custom_minimum_size.x = SIDE - 42
		v.add_child(use)
	v.add_child(_luck(int(row.luck)))


func _luck(luck: int) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.tooltip_text = "След удачи\nКаждая победа без находки приближает её.\nНа счёте %d она выпадет точно. Обычный враг даёт 1, вожак %d, босс %d." % [Finds.SURE, Finds.LEADER, Finds.BOSS]
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(Icons.chip(Items.icon_at(Vector2i(13, 13)), "След удачи %d / %d" % [luck, Finds.SURE], "", Kit.TEXT, 12, 9))
	var back := ColorRect.new()
	back.color = Color("#413a46")
	back.custom_minimum_size = Vector2(SIDE - 42, 5)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = Kit.GOLD
	fill.size = Vector2((SIDE - 42.0) * luck / Finds.SURE, 5)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	box.add_child(back)
	return box


## Места берутся из лагерей карты, поэтому не расходятся с игрой.
static func where(kind: String) -> String:
	if PLACE.has(kind):
		return PLACE[kind]
	var out := PackedStringArray()
	for c in World.zones.get("camps", []):
		if c.kind == kind:
			var name: String = World.regions.get(World.region_at(Vector2(c.x, c.y)), {}).get("name", "")
			if name != "" and name not in out:
				out.append(name)
	return ", ".join(out) if not out.is_empty() else "неизвестно"
