extends RefCounted
## Мастерская Горна: вкладки сверху, внутри — карточки рецептов.
## Карточка: иконка и название, под ним — что нужно (иконка материала, «есть/нужно» зелёным или красным),
## справа — кнопка. Так видно сразу, что можно сделать и чего не хватает.

const Kit := preload("res://scripts/ui_kit.gd")
const Skill := preload("res://scripts/gather_skill.gd")
const GatherTools := preload("res://scripts/gather_tools.gd")
const Professions := preload("res://scripts/host_professions.gd")
const Relics := preload("res://scripts/relics.gd")
const Guard := preload("res://scripts/item_guard.gd")
const Gifts := preload("res://scripts/gifts.gd")
const ItemTip := preload("res://scripts/item_tip.gd")
const HELP := {"Создать": "Создать\nМатериалы спишутся, вещь появится в сумке.",
	"В пыль": "В пыль удачи\nОдна находка исчезнет, появится одна порция пыли.",
	"Пробудить": "Пробудить\nПечать Северина исчезнет, реликвия станет сильнее на 10% и получит новую силу.",
	"Обменять": "Обменять\nПыль удачи превратится в эту находку.",
	"Разобрать": "Разобрать\nВещь исчезнет навсегда, материалы уйдут в мешок.",
	"Самоцвет": "Вставить самоцвет\n+5% урона оружия, не меньше +1. Вставить можно один раз.",
	"Вковать": "Вковать\nНовое свойство заменит прежнюю ковку этого оружия.",
	"Починить": "Починить\nСнимает износ со всех инструментов.",
	"Выковать": "Выковать\nИнструмент заменится на следующий."}
const Icons := preload("res://scripts/ui_icons.gd")
const Awake := preload("res://scripts/relic_awake.gd")
const Memory := preload("res://scripts/relic_memory.gd")
const Finds := preload("res://scripts/finds.gd")
const Guide := preload("res://scripts/item_guide.gd")
const GearWork := preload("res://scripts/gear_work.gd")
const Path := preload("res://scripts/relic_path.gd")

const TABS := [["gear", "Снаряжение"], ["smith", "Улучшение"], ["supplies", "Расходники"], ["smelt", "Плавильня"], ["tools", "Инструменты"],
	["relics", "Реликвии"], ["misc", "Перековка, разбор"]]
const TAB_ICONS := {"gear": Vector2i(5, 7), "smith": Vector2i(4, 4), "supplies": Vector2i(0, 9), "smelt": Vector2i(8, 19),
	"tools": Vector2i(2, 10), "relics": Vector2i(5, 8), "misc": Vector2i(6, 2)}
const HINTS := {
	"gear": "Из материалов получше и вещь выйдет выше уровнем. Мантии и капюшоны шьют рядом, на ткацком станке.",
	"smith": "Сделай надетую вещь сильнее или поменяй её бонусы. Неудач не бывает.",
	"supplies": "Еда, свитки и книги. Карты местности рисует картограф Лина у колодца.",
	"smelt": "Две руды и уголь дают слиток. Печь плавит по одному, пока хватает угля. Отойдёшь, и она встанет.",
	"weave": "Сначала из льна или шёлка соткать ткань, потом из ткани сшить мантию или капюшон.",
	"tools": "Набей руку на том, что есть, и Горн скуёт инструмент лучше. С ним пойдёт новая руда и новое дерево.",
	"relics": "Трофеи с врагов → часть → реликвия. «Путь» покажет, что собрать и где это взять.",
	"misc": "Разобрать ненужные вещи на материалы, вставить самоцвет, перековать оружие.",
}
const Tiers := preload("res://scripts/craft_tiers.gd")
const RED := Color(1.0, 0.5, 0.45)

var owner          # adventure_panel.gd: game, rows
var tab := "gear"
var path := ""       # реликвия, чей путь открыт; пусто — общий список
var asked_at := 0
var ask := []        # [вещь, материал]: ждём «да», прежде чем потратить ценное
var smith := preload("res://scripts/smith_page.gd").new()


func build(p: Dictionary) -> void:
	_tabs()
	match tab:
		"gear": _gear(p, false)
		"smith":
			smith.shop = self
			smith.build(p)
		"supplies": _gear(p, true)
		"smelt": _smelt(p, "smelter")
		"weave":
			_smelt(p, "loom")
			_gear(p, false)
		"tools": _tools(p)
		"relics": _relics(p)
		"misc": _misc(p)


func _tabs() -> void:
	for t in TABS:
		var b := Kit.card(Icons.button(Items.icon_at(TAB_ICONS[t[0]]), t[1], t[1] + "\n" + HINTS[t[0]], func(): _open(t[0]), true, 18))
		b.toggle_mode = true
		b.button_pressed = t[0] == tab
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		owner.head.add_child(b)
	owner.hint.text = HINTS[tab]


func _open(t: String) -> void:
	tab = t
	path = ""
	ask = []
	owner.scroll.scroll_vertical = 0
	owner.refresh()


# ---------- карточка ----------

## pairs: [[имя, иконка (Texture2D|null), есть, нужно]]; buttons: [[надпись, операция, аргумент, можно, подсказка?]]; операция бывает и готовым Callable;
## facts: [[пояснение, иконка, число]]. Подробности sub — во всплывающей подсказке карточки.
func card(icon: Texture2D, title: String, sub: String, pairs: Array, buttons: Array, title_color: Color = Kit.TEXT, facts: Array = [], made := {}) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Kit.box("card", 4))
	if made.is_empty():
		box.tooltip_text = title + ("\n" + sub if sub != "" else "")
	else:
		box.set_script(ItemTip)
		box.setup(made, sub)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(h)
	h.add_child(Icons.picture(icon, 28))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(v)
	var heading := Kit.label(title, 11, title_color.lightened(0.25))
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(heading)
	if not pairs.is_empty() or not facts.is_empty():
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 10)
		flow.mouse_filter = Control.MOUSE_FILTER_PASS
		for f in facts:
			flow.add_child(Icons.chip(f[1], str(f[2]), str(f[0]), Kit.GOLD, f[3] if f.size() > 3 else 14, 9))
		for pr in pairs:
			flow.add_child(need(pr))
		v.add_child(flow)
	for b in buttons:
		var known: bool = Icons.ACTION.has(b[0])
		var help: String = b[4] if b.size() > 4 else HELP.get(b[0], "")
		var btn := Icons.button(Items.icon_at(Icons.ACTION[b[0]]) if known else null, b[0], help if b[3] else b[0] + "\nСейчас недоступно: проверь материалы на карточке.",
			b[1] if b[1] is Callable else func(): owner.game.adventure(b[1], b[2]), b[3], 16)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if b[3] and b == buttons[0] and b[0] not in ["Разобрать", "В пыль"]:      # необратимое не выделяем
			Kit.primary(btn)
		h.add_child(btn)
	owner.rows.add_child(box)


## Материал: картинка, название и «есть/нужно». При наведении — где взять и на что ещё идёт.
func need(pr: Array, size := 14) -> Control:
	var enough: bool = int(pr[2]) >= int(pr[3])
	var note := "Есть %d, нужно %d" % [int(pr[2]), int(pr[3])]
	var h := Icons.chip(pr[1], "%s %d/%d" % [pr[0], int(pr[2]), int(pr[3])], "%s\n%s" % [pr[0], note], Kit.OK if enough else RED, size, 9)
	if pr.size() > 4:
		h.set_script(ItemTip)
		h.setup(sample(pr[4]), note)
	return h


## Образец вещи для подсказки: обычная, у реликвии — её собственная редкость.
func sample(base: String) -> Dictionary:
	var b: Dictionary = Items.BASES[base]
	var rarity: int = Relics.RELIC_RARITY if b.get("relic", false) else 0
	var mult: float = Items.RARITY_MULT[rarity]
	return {"base": base, "uid": "sample:" + base, "rarity": rarity, "shiny": false, "dmg": roundi(b.dmg * mult),
		"armor": roundi(b.armor * mult), "finder": "", "found": "", "serial": 0, "count": 1}


func mat(p: Dictionary, key: String, need: int) -> Array:
	return [Professions.NAMES.get(key, key), icon_of(key),
		int(p.get("materials", {}).get(key, 0)), need, key]


func item_need(p: Dictionary, base: String, need: int) -> Array:
	return [Items.BASES[base].name, Items.icon({"base": base, "rarity": 0}), Relics.count(p.inv, base), need, base]


func icon_of(base: String) -> Texture2D:
	return Items.icon({"base": base, "rarity": 0}) if Items.BASES.has(base) else null


# ---------- вкладки ----------

func _gear(p: Dictionary, supplies: bool) -> void:
	var stock: Dictionary = p.get("materials", {})
	var own: Array = Professions.RECIPES.keys().filter(func(k): return Rules.fits(p, {"base": k}))
	var other: Array = Professions.RECIPES.keys().filter(func(k): return k not in own)
	for base in own + ([] if supplies or tab == "weave" else [""]) + other:
		if base == "":
			owner.rows.add_child(Kit.label("Для других классов", 9, Kit.GOLD))
			continue
		var b: Dictionary = Items.BASES[base]
		var is_gear: bool = b.slot in Items.SLOTS
		if is_gear == supplies or (Professions.station(base) == "loom") != (tab == "weave"):
			continue
		var r: Array = Professions.RECIPES[base]
		var need := int(r[2])
		var luck := "" if Gifts.has_flag(p, "no_fail") else "\nПримерно одна попытка из десяти срывается, и материал пропадает."
		var buttons: Array = [["Создать", "make", base, int(stock.get(r[1], 0)) >= need, HELP["Создать"] + luck]]
		var pairs: Array = [mat(p, str(r[1]), need)]
		var level := Professions.craft_level(p, base, str(r[1]))
		var facts: Array = [["Уровень готовой вещи: зависит от материала и мастерства", Items.icon_at(Vector2i(5, 0)), "Уровень %d" % level]] if is_gear else []
		if is_gear and Tiers.BETTER.has(r[1]):                   # из лучшего материала — выше уровень и редкость
			var best := Tiers.best(stock, str(r[1]), need)
			if ask.size() == 2 and ask[0] == base and int(stock.get(ask[1], 0)) >= need:
				best = ask[1]                            # уже спросили про этот материал — он и останется
			if best != "":
				var high := Professions.craft_level(p, base, best)
				var spend := "%s ×%d" % [Professions.NAMES[best], need]
				pairs.append(mat(p, best, need))
				facts.append(["Если нажать «Сделать лучше»: уровень выше и редкость не ниже необычной", Items.icon_at(Icons.UP), "Лучше: уровень %d" % high])
				if ask == [base, best]:
					facts = [["Ценный материал спишется вместо обычного." + luck, Items.icon_at(Icons.UP), "%s: потратить? Выйдет уровень %d%s" % [spend, high, "" if luck == "" else ", но 1 из 10 срывается"]]]
					pairs = [mat(p, best, need)]
					buttons = [["Да, сделать", _spend.bind(base, best), "", true, "Да, сделать\nСпишется %s, вещь появится в сумке.%s" % [spend, luck]],
						["Нет", _ask.bind([]), "", true, "Нет\nНичего не потратится."]]
				else:
					buttons.append(["Сделать лучше", _ask.bind([base, best]), "", true,
						"Сделать лучше\nТа же вещь, но из ценного материала.\nЗачем: уровень %d вместо %d, и вещь будет не ниже «Необычной».\nСпишется: %s, у тебя %d.%s\nСначала спросим подтверждение." % [high, level, spend, int(stock.get(best, 0)), luck]])
		var made := sample(base)
		if is_gear:
			Items.apply_level(made, level)
		card(icon_of(base), str(b.name), "", pairs, buttons, Kit.TEXT, facts, made)


## Вопрос прямо на карточке: какую вещь и из чего. Пустой — вопроса нет.
func _ask(what: Array) -> void:
	ask = what
	asked_at = Time.get_ticks_msec()
	owner.refresh()


func _spend(base: String, material: String) -> void:
	if Time.get_ticks_msec() - asked_at < 300:       # двойной щелчок по «Сделать лучше» — не согласие
		return
	owner.game.adventure("make", base + ":fine:" + material)
	_ask([])


func _smelt(p: Dictionary, at: String) -> void:
	var from := {"smelt": "Руда из рыжих жил на лугах и в лесу", "smelt_silver": "Руда из глубоких жил. Нужна кирка рудокопа", "smelt_cobalt": "Руда с Северного перевала. Нужна серебряная кирка",
		"weave": "Лён растёт на лугах. Срезать серпом", "weave_silk": "Шёлк с паучьих гнёзд в лесу. Нужен серп травника", "weave_moon": "Лунный кокон на востоке леса. Нужен кобальтовый серп"}
	for key in Professions.SMELTS.keys().filter(func(k): return Professions.station(k) == at):
		var row: Array = Professions.SMELTS[key]
		var most: int = Professions.smelt_max(p, key)
		card(icon_of(row[0]), Professions.NAMES[row[0]], from[key], row[1].keys().map(func(m): return mat(p, m, int(row[1][m]))),
			[["×1", "make", key + ":1", most >= 1], ["Всё (%d)" % most, "make", "%s:%d" % [key, maxi(1, most)], most > 1]])


func _tools(p: Dictionary) -> void:
	var coins := int(p.get("coins", 0))
	card(GatherTools.icon("hammer", 2), "Починить все инструменты", "12 медяков",
		[["медяки", Items.coin_icon(3), coins, 12]], [["Починить", "repair", "", coins >= 12 and GatherTools.worn_any(p)]])
	for tool in GatherTools.TOOLS:
		var w := GatherTools.wear(p, tool)
		var cost := GatherTools.forge_cost(p, tool)
		var state := "износ %.0f / %d%s" % [w, int(Professions.MAX_WEAR), " — сломан, почини" if w >= Professions.MAX_WEAR else ""]
		var worn: Array = [[state, Items.icon_at(Vector2i(15, 10)), "Износ %.0f/%d" % [w, int(Professions.MAX_WEAR)]]]
		if cost.is_empty():
			card(GatherTools.icon(tool, GatherTools.tier(p, tool)), GatherTools.title(p, tool), state + " · лучший тир", [], [], Kit.GOLD, worn)
			continue
		var pairs: Array = [["медяки", Items.coin_icon(3), coins, int(cost.coins)]]
		for m in cost.mats:
			pairs.append(mat(p, m, int(cost.mats[m])))
		pairs.append([Skill.NAMES[Skill.OF[tool]].to_lower(), GatherTools.icon(tool, GatherTools.tier(p, tool)), Skill.level(p, tool), Skill.gate(p, tool)])
		var extra := " · " + str({1:GatherTools.TOOLS[tool].unlocks,2:"дуб или сосна для рукояти; откроет кобальт, железное дерево, морозник и толстые шкуры",3:"откроет звёздную жилу, древнее дерево, луноцвет, шкуры вожаков и грифонов, бронзу Литейной, морёный дуб и парусную ткань",4:"добыча быстрее, двойная выходит чаще: 35% вместо 20%"}.get(GatherTools.tier(p,tool),""))
		card(GatherTools.icon(tool, GatherTools.tier(p, tool)), "%s → %s" % [GatherTools.title(p, tool), cost.name],
			state + extra, pairs, [["Выковать", "make", "tool:" + tool, GatherTools.can_forge(p, tool) and Skill.ready(p, tool)]], Kit.TEXT, worn)


func _relics(p: Dictionary) -> void:
	if Relics.RELICS.has(path):
		Path.build(self, p, path)
		return
	var known: Array = p.get("recipes", [])
	_memory(p)
	_awakening(p)
	var mine: Array = Relics.RELICS.keys().filter(func(k): return Rules.fits(p, {"base": k}))
	var other: Array = Relics.RELICS.keys().filter(func(k): return k not in mine)
	for list in [mine, other]:                             # ближе к цели — выше
		list.sort_custom(func(a, b): return Path.progress(p, a) > Path.progress(p, b))
	owner.rows.add_child(Kit.label("Реликвии · изучено рецептов: %d из %d" % [known.size(), Relics.RELICS.size()], 9, Kit.GOLD))
	for key in mine:
		_relic_card(p, key)
	if not other.is_empty():
		owner.rows.add_child(Kit.label("Реликвии других классов", 9, Kit.GOLD))
	for key in other:
		_relic_card(p, key)
	owner.rows.add_child(Kit.label("Части реликвий", 9, Kit.GOLD))
	for key in Relics.COMPONENTS:
		if not key.begins_with("recipe_"):
			_relic_card(p, key)
	owner.rows.add_child(Kit.label("Свитки из редких находок", 9, Kit.GOLD))
	for key in Relics.COMPONENTS:
		if key.begins_with("recipe_"):
			_relic_card(p, key)
	_finds(p)
	owner.rows.add_child(Kit.label("Рецепт из обрывков", 9, Kit.GOLD))
	_relic_card(p, "scrap")


func open_path(key: String) -> void:
	path = key
	owner.scroll.scroll_vertical = 0
	owner.refresh()


## Пробуждённые реликвии с 45 уровня: куда просится, что пора решить и чем кончилось.
func _memory(p: Dictionary) -> void:
	var own: Array = (p.equip.values() + p.inv).filter(func(it): return Memory.open(it, int(p.get("level", 1))))
	if own.is_empty():
		return
	owner.rows.add_child(Kit.label("Чья это вещь · память пробуждённых", 9, Kit.GOLD))
	for want in ["seen", "", "keep", "clean"]:                # сначала то, что ждёт решения
		for it in own.filter(func(i): return Memory.state(i) == want):
			var way: Dictionary = Memory.WAYS.get(want, {})
			var words: String = way.title if not way.is_empty() else "Вспомнила место" if want == "seen" else str(Memory.LIST[it.base].where)
			var help: String = Memory.brief(it) if not way.is_empty() else "Побывала там, куда просилась. Теперь реши, помнить ей или забыть." if want == "seen" else "Надень её и приди туда. Место отмечено на карте."
			var sign := Memory.mark(want if want != "" else "seen")
			card(Items.icon(it), Items.display_name(it), "", [],
				[["Решить", _decide.bind(str(it.uid)), "", true, "Решить\nДва пути, у каждого есть выгода и цена. Решают один раз."]] if want == "seen" else [],
				Items.color(it), [[help, sign if sign != null else Items.icon_at(Vector2i(7, 10)), words, 11 if sign != null else 14]], it)


func _decide(uid: String) -> void:
	var game = owner.game
	var it := Awake.find(game.me, uid)
	if Memory.state(it) != "seen":
		return
	owner.close()
	game.ui.shop.mode = "deed"                              # Esc и шаг в сторону закрывают окно, как разговор
	game.open_spot = game.interact.focused
	game.ui.shop.deed.show_row(Memory.row(it, game.me), "", 0)


## Свои реликвии: сколько осталось до пробуждения и что оно даст.
func _awakening(p: Dictionary) -> void:
	var own: Array = (p.equip.values() + p.inv).filter(func(it): return it is Dictionary and Items.is_relic(it) and not it.get("awake", false))
	if own.is_empty():
		return
	own.sort_custom(func(a, b): return Awake.trial(a)[0] * Awake.need(b) > Awake.trial(b)[0] * Awake.need(a))   # ближе к цели — выше
	owner.rows.add_child(Kit.label("Пробуждение · испытание и Печать Северина", 9, Kit.GOLD))
	for it in own:
		var t := Awake.trial(it)
		var n := Awake.need(it)
		card(Items.icon(it), Items.display_name(it), str(Awake.TEXT[it.base]).replace("\n", " "),
			[["Сила на элите и боссах", Items.icon_at(Vector2i(4, 0)), mini(t[0], n), n], ["Победа над боссом", Items.icon_at(Vector2i(5, 0)), t[1], 1], item_need(p, Awake.SEAL, 1)],
			[["Пробудить", "relic", "awake:" + str(it.uid), Awake.why_not(p, it) == ""]], Items.color(it), [], it)


## Лишняя находка становится пылью, пять порций пыли — любой находкой на выбор.
func _finds(p: Dictionary) -> void:
	var dust := Relics.count(p.inv, Finds.DUST)
	var own: Array = Finds.OF.values().filter(func(b): return not Finds.wearable(b) and Relics.count(p.inv, b) > 0)
	if own.is_empty() and dust == 0:
		return
	owner.rows.add_child(Kit.label("Редкие находки", 9, Kit.GOLD))
	for base in own:
		var stack: Dictionary = p.inv.filter(func(it): return it.base == base)[0]
		var shut: bool = Guard.locked(stack)
		card(icon_of(base), "%s ×%d" % [Items.BASES[base].name, Relics.count(p.inv, base)], "под замком: правый клик по находке в сумке" if shut else "одна находка станет порцией пыли", [],
			[["В пыль", "relic", "dust:" + base, not shut]], Items.color(stack), [["Нужна для", Items.icon_at(Vector2i(5, 8)), Guide.find_use(base)]], stack)
	if dust == 0:
		return
	for base in Finds.OF.values().filter(func(b): return not Finds.wearable(b)):
		card(icon_of(base), str(Items.BASES[base].name), "", [item_need(p, Finds.DUST, Finds.PRICE)],
			[["Обменять", "relic", "find:" + base, dust >= Finds.PRICE]], Items.color({"base": base}), [["Нужна для", Items.icon_at(Vector2i(5, 8)), Guide.find_use(base)]], sample(base))


func _relic_card(p: Dictionary, key: String) -> void:
	var r: Dictionary = Relics.recipe(key)
	var pairs: Array = []
	for base in r.items:
		pairs.append(item_need(p, base, int(r.items[base])))
	for m in r.mats:
		pairs.append(mat(p, m, int(r.mats[m])))
	if key == "scrap":
		card(icon_of("recipe_scrap"), "Случайный рецепт реликвии", "из тех, что ты ещё не знаешь", pairs,
			[["Собрать", "relic", "scrap", Relics.can_make(p, "scrap")]])
		return
	var b: Dictionary = Items.BASES[key]
	var known := Relics.knows(p, key)
	var sub := ""
	if b.get("relic", false):
		sub = "рецепт изучен" if known else "нет рецепта: с голема, элиты или из обрывков"
	var buttons: Array = [["Создать", "relic", key, Relics.can_make(p, key)]]
	if b.get("relic", false):
		buttons.append(["Путь", open_path.bind(key), "", true, "Путь к реликвии\nЧто собрать, где взять и какой шаг следующий."])
	card(icon_of(key), ("★ " if b.get("relic", false) else "") + str(b.name), sub, pairs,
		buttons, Items.color({"base": key, "rarity": 4, "shiny": false}) if b.get("relic", false) else Kit.TEXT,
		[[sub, Items.icon_at(Vector2i(11, 13)), "Рецепт изучен" if known else "Нет рецепта"], ["Собрано от всего пути", Items.icon_at(Icons.UP), "Собрано %d%%" % Path.percent(p, key)]] if sub != "" else [], sample(key))


func _misc(p: Dictionary) -> void:
	var stock: Dictionary = p.get("materials", {})
	var weapon: Dictionary = p.equip.get("weapon", {})
	if p.get("quests", {}).get("step", 0) >= 2 and not weapon.is_empty():
		var forge := preload("res://scripts/weapon_forge.gd")
		var shards := Relics.count(p.inv, "golem_shard")
		owner.rows.add_child(Kit.label("Перековка: " + Items.display_name(weapon), 9, Kit.GOLD))
		for key in forge.OPTIONS[Items.style_of(weapon)]:
			var active: bool = key == weapon.get("forge")
			card(icon_of("golem_shard"), ("✓ " if active else "") + str(forge.NAMES[key]), str(forge.DESC[key]),
				[item_need(p, "golem_shard", 1)], [["Вковать", "forge", key, not active and shards > 0]])
	else:
		var next := "Поговори с Рыбаком у Пристани, затем покажи осколок Голема Горну."
		if p.get("quests", {}).get("step", 0) >= 2:
			next = "Надень оружие, которое хочешь перековать."
		var hint := Kit.label(next, 11, Kit.GOLD)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		owner.rows.add_child(hint)
	var gear: Array = p.inv.filter(func(it): return Items.slot_of(it) in Items.SLOTS and not Guard.kept(it))
	if gear.is_empty():
		owner.rows.add_child(Kit.label("в сумке нет вещей для разбора", 9, Kit.DIM))
	else:
		var bulk := gear.filter(func(it): return GearWork.bulk_allowed(it, Items)).size()
		card(GatherTools.icon("hammer", 2), "Разобрать всё простое · %d" % bulk, "Обычные и необычные вещи. Редкие, сияющие и улучшенные останутся", [], [["Разобрать", "salvage", "*", bulk > 0]])
	for it in gear:
		var y: Array = Professions.salvage_yield(it)
		var facts: Array = [["После разбора: " + str(Professions.NAMES[y[0]]), icon_of(y[0]), "%s +%d" % [Professions.NAMES[y[0]], int(y[1])]]]
		var buttons: Array = [["Разобрать", "salvage", it.uid, not Items.is_relic(it) and not Guard.locked(it)]]
		if Items.slot_of(it) == "weapon" and not it.get("socketed", false) and int(stock.get("gem", 0)) > 0:
			buttons.append(["Самоцвет", "make", "gem:" + str(it.uid), true])
			facts.append(["Если вставить самоцвет", icon_of("gem"), "Урон %d → %d" % [int(it.dmg), int(it.dmg) + GearWork.gem_gain(it)]])
		card(Items.icon(it), Items.display_name(it), "%s · ур. %d · даст: %s ×%d" % [Items.RARITY_NAMES[int(it.rarity)],
			int(it.get("lvl", 1)), Professions.NAMES[y[0]], int(y[1])], [], buttons, Items.color(it),
			facts, it)
	if Gifts.has_flag(p, "transmute"):
		owner.rows.add_child(Kit.label("Преобразование (дар)", 9, Kit.GOLD))
		for key in stock:
			if Professions.NAMES.has("rich_" + str(key)):
				card(icon_of("rich_" + str(key)), "5 × %s → %s" % [Professions.NAMES[key], Professions.NAMES["rich_" + str(key)]],
					"", [mat(p, key, 5)], [["Преобразовать", "transmute", key, int(stock[key]) >= 5]])
