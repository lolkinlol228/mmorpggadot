extends RefCounted
## Чья это вещь (45 уровень). Пробуждённая реликвия помнит прежнего хозяина и тянет туда, где он жил или погиб. Герой
## приходит с ней на место, видит короткое воспоминание, а потом у Горна решает: пусть помнит или пусть забудет.
## Решение своё у каждой вещи и навсегда, лежит в ней самой: it.memory = "seen", "keep" или "clean".

const LEVEL := 45
const NEAR := 46.0                   # с какого расстояния вещь узнаёт место
const MORE := 1.5                    # помнит: своя сила вещи больше
const LESS := 0.7                    # забыла: своя сила вещи слабее
const TOLL := 0.08                   # помнит: доля опыта, которую забирает каждая надетая вещь
const TOLL_MAX := 0.4
const TAME := {"weapon": 1.08, "neck": 1.5, "armor": 1.2}    # забыла: урон или броня больше. У амулета брони мало, поэтому прибавка крупнее
const WHO := "Горн, кузнец"

## Чем платят за работу. Помнящую вещь только обматывают, забывшую переплавляют заново.
const COST := {"keep": {"sailcloth": 4, "gem": 2}, "clean": {"guild_bronze": 4, "star_iron": 4}}

const ASK := "Вещь помнит прежнего хозяина. Могу оставить ей память: силы прибавится, но она и из тебя потянет. Могу прокалить, тогда всё забудет и будет слушаться. Обратно я не умею, честно говорю."

## вещь -> куда тянет (для подсказки), точка, чья память (зверь или человек), что меняется: [слова, сколько сейчас, единица]
const LIST := {
	"acid_blade": {"where": "Тихие луга, лужа Короля слизней", "at": Vector2(1290, 4260), "whose": "beast",
		"force": [["Яд, что переходит на соседа", 100, "%"], ["Яд после смерти врага", 20, "%"]]},
	"moon_bow": {"where": "Волчий лес, лёжка вожака стаи", "at": Vector2(2860, 2290), "whose": "beast",
		"force": [["Рикошет", 35, "%"], ["Укус волка", 50, "%"]]},
	"tusk_axe": {"where": "Тихие луга, изрытая борозда кабанов", "at": Vector2(1166, 4522), "whose": "beast",
		"force": [["Удар после рывка", 60, "%"], ["Урон соседям", 50, "%"]]},
	"weaver_cloak": {"where": "Волчий лес, гнездо Паучихи", "at": Vector2(2760, 2610), "whose": "beast",
		"force": [["Паутина держится", 3, "с"], ["Сковывает", 1, "с"]]},
	"hive_amulet": {"where": "Тихие луга, старая яблоня с роем", "at": Vector2(300, 4446), "whose": "beast",
		"force": [["Жало", 40, "%"], ["Здоровье за жало", 2, "%"]]},
	"winter_plate": {"where": "Северный перевал, берлога Северного Шатуна", "at": Vector2(3850, 630), "whose": "beast",
		"force": [["Ледяной щит", 10, "%"], ["Стужа", 80, "%"]]},
	"silent_dagger": {"where": "Пещера эха, потолок с мышами", "at": Vector2(1412, 2996), "whose": "beast",
		"force": [["Удар по замаху", 50, "%"], ["Умения готовы раньше", 1.5, "с"]]},
	"storm_feather": {"where": "Парящие скалы, гнездо над козьим выпасом", "at": Vector2(7454, 522), "whose": "beast",
		"force": [["Молния", 80, "%"], ["Скорость", 15, "%"]]},
	"deep_shield": {"where": "Затопленная шахта, первый зал", "at": Vector2(2778, 777), "whose": "beast",
		"force": [["Звон щита", 80, "%"], ["Щит союзникам", 6, "%"]]},
	"dawn_scepter": {"where": "Сгоревший квартал, пустая будка", "at": Vector2(2520, 3180), "whose": "beast",
		"force": [["Щит от лечения", 25, "%"], ["Ожог врагам", 50, "%"]]},
	"soul_lantern": {"where": "Круг Голема, список литейщиков", "at": Vector2(330, 3490), "whose": "folk",
		"force": [["Мана за крит", 5, ""], ["Лечение душой", 4, "%"]]},
	"shadow_fang": {"where": "Сгоревший квартал, дома погорельцев", "at": Vector2(2340, 3330), "whose": "folk",
		"force": [["Вампиризм по кровоточащим", 12, "%"]]},
	"mountain_hammer": {"where": "Круг Голема, середина", "at": Vector2(400, 3240), "whose": "folk",
		"force": [["Обвал", 60, "%"], ["Оглушение", 0.6, "с"]]},
	"bell_hammer": {"where": "Затопленная шахта, пост звонаря", "at": Vector2(2955, 678), "whose": "folk",
		"force": [["Враги бьют слабее", 20, "%"]]},
	"backwater_charm": {"where": "Тихое озеро, омут у камня", "at": Vector2(4178, 3630), "whose": "folk",
		"force": [["Щит от рывка", 6, "%"]]},
	"master_apron": {"where": "Литейная, казарма", "at": Vector2(586, 1684), "whose": "folk",
		"force": [["Жар за каждый накал", 45, "%"], ["Здоровье за накал", 2, "%"]]},
	"choir_fork": {"where": "Утонувший город, Звонница", "at": Vector2(2854, 5592), "whose": "folk",
		"force": [["Звон", 80, "%"], ["Лечение", 3, "%"]]},
	"mirror_visor": {"where": "Стеклянные пески, двор стекловаров", "at": Vector2(5948, 5962), "whose": "folk",
		"force": [["Ответный удар", 100, "%"], ["Затянется раны", 50, "%"]]},
	"ataman_cloak": {"where": "Западный тракт, постоялый двор «Колесо»", "at": Vector2(7370, 3140), "whose": "folk",
		"force": [["Урон после дыма", 20, "%"]]},
	"bog_boots": {"where": "Гнилые топи, лагерь дозорных", "at": Vector2(4954, 2350), "whose": "folk",
		"force": [["Скорость после рывка", 20, "%"]]},
	"spare_minute": {"where": "Сгоревший квартал, дверь без дома", "at": Vector2(2738, 3520), "whose": "folk",
		"force": [["Сколько здоровья вернётся", 100, "%"], ["Взрыв времени", 120, "%"]]},
}

const WAYS := {
	"keep": {"title": "Пусть помнит", "gain": "Своя сила вещи в полтора раза больше.", "price": "Тянет память и из тебя: опыта на 8% меньше, пока надета."},
	"clean": {"title": "Пусть забудет", "gain": "Вещь слушается: %s.", "price": "Своя сила вещи слабее на 30%."},
}

## Что замечают в городе после первого такого решения.
const SAYS := {
	"feat:memory:keep": {"Старый Ив": "У тебя вещь вздыхает. Повесь её подальше от печки, она мне кота пугает."},
	"feat:memory:clean": {"Горн, кузнец": "Ну как она, молчит? И ладно. Я после той плавки сам два дня молчал."},
}


## Помнит ли вещь что-то, с чем уже определились: "keep", "clean" или пусто.
static func way(it: Dictionary) -> String:
	var m := state(it)
	return m if WAYS.has(m) else ""


## Во сколько раз изменилась своя сила вещи.
static func force(it: Dictionary) -> float:
	return {"keep": MORE, "clean": LESS}.get(way(it), 1.0)


## Во сколько раз больше урон или броня вещи, которая забыла.
static func tame(it: Dictionary) -> float:
	return TAME.get(Items.slot_of(it), TAME.armor)


## «Рикошет 35 → 53%» — для окна выбора и подсказки.
static func change(id: String, times: float) -> PackedStringArray:
	var out := PackedStringArray()
	for f in LIST[id].force:
		var now := float(f[1])
		var then := now * times
		out.append("%s %s → %s%s" % [f[0], _num(now), _num(then), {"%": "%", "с": " с"}.get(f[2], "")])
	return out


static func _num(v: float) -> String:
	return str(roundi(v)) if v >= 10.0 or is_equal_approx(v, roundf(v)) else ("%.1f" % v).replace(".", ",")


static func says(who: String, firsts: Array) -> Array:
	return SAYS.keys().filter(func(k): return k in firsts and SAYS[k].has(who)).map(func(k): return SAYS[k][who])

# ---------- сила вещи: реликвии берут числа только отсюда, поэтому слова и дело не расходятся ----------

## Что лежит в самой вещи: "", "seen", "keep" или "clean". Помнит только пробуждённая.
static func state(it: Dictionary) -> String:
	var m := str(it.get("memory", ""))
	return m if it.get("awake", false) and (m == "seen" or WAYS.has(m)) else ""


## Число из LIST с поправкой на память: проценты долей, остальное как есть.
static func part(it: Dictionary, i := 0) -> float:
	var f: Array = LIST[it.base].force[i]
	return float(f[1]) * force(it) / (100.0 if f[2] == "%" else 1.0)


## Какую долю опыта забирают надетые вещи, которые помнят.
static func toll(p: Dictionary) -> float:
	var n: int = p.get("equip", {}).values().filter(func(it): return it is Dictionary and way(it) == "keep").size()
	return minf(TOLL_MAX, n * TOLL)


# ---------- место ----------

static func open(it, level: int) -> bool:
	return it is Dictionary and level >= LEVEL and Items.is_relic(it) and it.get("awake", false)


static func any(p: Dictionary) -> bool:
	return (p.get("equip", {}).values() + p.get("inv", []) + p.get("bank", [])).any(func(it): return open(it, LEVEL))


## Надетая вещь, которая ещё не была на своём месте; иначе пусто.
static func restless(p: Dictionary, id: String) -> Dictionary:
	if int(p.get("level", 1)) < LEVEL:
		return {}
	var it = p.get("equip", {}).get(Items.BASES[id].slot)
	return it if it is Dictionary and it.get("base", "") == id and it.get("awake", false) and state(it) == "" else {}


static func wants(p: Dictionary) -> Array:
	return LIST.keys().filter(func(id): return not restless(p, id).is_empty()) if int(p.get("level", 1)) >= LEVEL else []


## Что делать с вещью сейчас: {text, at}. at = INF — в мастерскую к Горну. Пусто — дел нет.
static func errand(p: Dictionary) -> Dictionary:
	if int(p.get("level", 1)) < LEVEL:
		return {}
	for it in p.get("equip", {}).values() + p.get("inv", []):
		if it is Dictionary and LIST.has(it.get("base", "")) and state(it) == "seen":
			return {"text": "%s: реши у Горна в мастерской, помнить или забыть" % Items.BASES[it.base].name, "at": Vector2.INF}
	for id in wants(p):
		return {"text": "%s: отнеси на место. %s" % [Items.BASES[id].name, LIST[id].where], "at": LIST[id].at}
	return {}


static func spots() -> Array:
	return range(LIST.size()).map(func(i): return {"kind": "land", "action": "memory", "id": "riddle:recall:%d" % i, "relic": LIST.keys()[i],
		"label": "Показать место", "x": LIST.values()[i].at.x, "y": LIST.values()[i].at.y, "h": 26})


# ---------- слова ----------

static func brief(it: Dictionary) -> String:
	return ", ".join(change(it.base, force(it)))


## Одна строка подсказки: куда просится, что пора решать или чем кончилось.
static func lines(it: Dictionary) -> PackedStringArray:
	if not open(it, int(it.get("lvl", 1))) and way(it) == "":
		return []
	match state(it):
		"": return ["Отнеси на место: " + str(LIST[it.base].where)]
		"seen": return ["Память: побывала на месте, решать у Горна"]
	return ["%s · %s" % [WAYS[way(it)].title, brief(it)]]


## Окно у Горна. send — готовые команды хосту: решение касается одной вещи, поэтому в них её uid.
static func row(it: Dictionary, p: Dictionary) -> Dictionary:
	var names: Dictionary = load("res://scripts/host_professions.gd").NAMES
	var out := {"who": WHO, "title": Items.display_name(it).trim_prefix("✦ "), "text": ASK, "icons": WAYS.keys(), "ways": [], "send": [], "lack": []}
	for w in WAYS:
		var gain: String = WAYS[w].gain
		if w == "clean":
			gain = gain % ("%s +%d%%" % ["урон" if Items.slot_of(it) == "weapon" else "броня", roundi((tame(it) - 1.0) * 100.0)])
		var price: String = WAYS[w].price
		var changed := " %s." % ", ".join(change(it.base, MORE if w == "keep" else LESS))
		if w == "keep":
			gain += changed
		else:
			price += changed
		var need: Array = COST[w].keys().map(func(m): return "%s %d/%d" % [names[m], int(p.get("materials", {}).get(m, 0)), COST[w][m]])
		out.ways.append(["feat:memory:" + w, WAYS[w].title, gain, "%s Отдашь: %s." % [price, ", ".join(need)]])
		out.send.append(["relic", "memory:%s:%s" % [w, it.uid]])
		out.lack.append(COST[w].keys().any(func(m): return int(p.get("materials", {}).get(m, 0)) < COST[w][m]))
	return out


## Решения этого героя: по ним в городе потом видно, чем обернулось. Своё для зверя и для человека.
static func echoes(firsts: Array) -> Array:
	return ["feat:memory:keep:beast", "feat:memory:keep:folk", "feat:memory:clean:beast", "feat:memory:clean:folk"].filter(func(k): return k in firsts)


# ---------- картинки (memory_fx.gd) ----------

static var _fx = null


static func fx() -> Variant:
	if _fx == null:
		_fx = load("res://scripts/memory_fx.gd") if ResourceLoader.exists("res://scripts/memory_fx.gd") else false
	return _fx if _fx is Script and _fx.can_instantiate() else null


static func mark(sign: String) -> Texture2D:
	return fx().mark(sign) if sign != "" and fx() != null else null


## Огонёк решённой вещи вместо обычного. true — нарисован.
static func motes(view, it: Dictionary) -> bool:
	if way(it) == "" or fx() == null:
		return false
	fx().motes(view, it, view.get_process_delta_time())
	return true


static func recall(game, id: String, at: Vector2) -> void:
	if fx() != null:
		fx().recall(game, id, at)
	else:
		game.fx.burst(at, Items.color({"base": id}), 24, true)
