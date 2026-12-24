extends RefCounted
## Вехи героя после шестого уровня: привычка (10), второй набор умений (15), пятое умение (20), пробуждение (25), прозвище (30, paths.gd), подарок соседа (35, charms.gd), чужой приём (40, sixth.gd), чья это вещь (45, relic_memory.gd).
## Опыт в долине и есть память, и смерть её отнимает. Веха — то, что вошло в руки и уже не забудется.
## Привычка и пробуждение — решения: у каждого пути выгода, цена и сцена позже. Привычка описана так же, как дар
## (gifts.gd), поэтому её числа считает общий код даров. Сцены — story.gd, хозяин правил — feats_host.gd.

const HABIT := 10
const SETS := 15
const FIFTH := 20
const WAKE := 25
const PATH := 30
const CHARM := 35
const SIXTH := 40
const RELIC := 45
const Memory := preload("res://scripts/relic_memory.gd")
const Sixth := preload("res://scripts/sixth.gd")
const Charms := preload("res://scripts/charms.gd")
const Paths := preload("res://scripts/paths.gd")
const MARKS := {HABIT: "feat:10", SETS: "feat:15", FIFTH: "feat:20", WAKE: "feat:25", PATH: "feat:30", CHARM: "feat:35", SIXTH: "feat:40", RELIC: "feat:45"}
const WHO := {"habit": "Стражница", "wake": "Старый Ив", "path": "Лина", "charm": "Горн, кузнец", "sixth": Sixth.TEACHER}
const AT := {"habit": HABIT, "wake": WAKE, "path": PATH, "charm": CHARM, "sixth": SIXTH}
const NEWS := {HABIT: "Рука запомнила удар. Стражница в Броде хочет с тобой поговорить.", SETS: "Второй набор умений: окно «Умения» [K], смена на X вне боя.",
	FIFTH: "Пятое умение: выбери его в окне «Умения» [K].", WAKE: "Осколок отозвался. Старый Ив в Броде ждёт тебя.", PATH: "В Броде о тебе спорят. Лина у колодца хочет записать твоё прозвище.",
	CHARM: "Соседи оставили у Горна свёртки с твоим именем.", SIXTH: "Руки помнят чужие удары. Стражник у ворот в Броде это заметил.",
	RELIC: "Пробуждённая вещь помнит прежнего хозяина. Надень её и иди, куда показывает стрелка."}

## класс -> два пути: [id, название, что получишь, чем заплатишь, добавка, цена]
const HABITS := {
	"warrior": [["front", "Стоять первым", "Броня +20%.", "Бегаешь на 6% медленнее.", {"mods": {"armor": 0.20}}, {"mods": {"speed": -0.06}}],
		["wound", "Бить, пока больно", "Когда здоровья меньше трети, урон +30%.", "Броня −12%.", {"mods": {"dmg": 0.30}, "when": "low_hp"}, {"mods": {"armor": -0.12}}]],
	"mage": [["still", "Врастать в землю", "Пока стоишь на месте, урон умений +18%.", "Бегаешь на 5% медленнее.", {"mods": {"skill_dmg": 0.18}, "when": "still"}, {"mods": {"speed": -0.05}}],
		["thrift", "Не лить лишнего", "Умения стоят на 20% меньше маны.", "Урон умений −6%.", {"mods": {"mana_cost": -0.20}}, {"mods": {"skill_dmg": -0.06}}]],
	"priest": [["heal", "Сначала лечить", "Лечение +20%.", "Урон −10%.", {"mods": {"heal": 0.20}}, {"mods": {"dmg": -0.10}}],
		["light", "Сначала бить", "Урон умений +15%.", "Лечение −12%.", {"mods": {"skill_dmg": 0.15}}, {"mods": {"heal": -0.12}}]],
	"ranger": [["far", "Держаться подальше", "По дальним врагам урон +15%.", "Здоровье −8%.", {"mods": {"dmg": 0.15}, "when": "far_target"}, {"mods": {"hp": -0.08}}],
		["move", "Не стоять на месте", "Бегаешь на 8% быстрее.", "Шанс крита −5%.", {"mods": {"speed": 0.08}}, {"mods": {"crit": -0.05}}]],
	"rogue": [["hurt", "Добивать", "По врагам ниже половины здоровья урон +20%.", "Здоровье −8%.", {"mods": {"dmg": 0.20}, "when": "target_low"}, {"mods": {"hp": -0.08}}],
		["away", "Уходить вовремя", "Уклонение +8%.", "Шанс крита −5%.", {"mods": {"dodge": 0.08}}, {"mods": {"crit": -0.05}}]],
	"paladin": [["shield", "Закрывать собой", "Рядом с другом броня +25%.", "Бьёшь на 6% медленнее.", {"mods": {"armor": 0.25}, "when": "near_ally"}, {"mods": {"aspd": -0.06}}],
		["judge", "Бить старшего", "По вожакам и боссам урон +15%.", "Лечение −15%.", {"mods": {"dmg": 0.15}, "when": "vs_elite"}, {"mods": {"heal": -0.15}}]],
}
## Чем платят за пробуждение: множители те же, что у решений в deeds.gd.
const EFFECT := {"feat:wake:road": {"memory": 1.33}, "feat:wake:price": {"buy": 1.10}, "feat:wake:keep": {"memory": 0.5}}
const LATER := 6


static func level_of(p: Dictionary) -> int:
	return int(p.get("level", 1))


# ---------- решения ----------

static func chosen(what: String, firsts: Array) -> String:
	if what == "charm":
		return Charms.picked(firsts)                             # у подарка ключей несколько: сам выбор и ответ на просьбу
	for key in firsts:
		if str(key).begins_with("feat:%s:" % what) and not str(key).ends_with(":later"):
			return key
	return ""


## Пора ли сказать о вехе. Свёртки появляются, только когда их есть кому оставить, а чужой приём — когда побеждены оба босса.
static func ready(level: int, p: Dictionary) -> bool:
	return level_of(p) >= level and (level != CHARM or Charms.offers(p).size() >= Charms.NEEDED) and (level != SIXTH or Sixth.missing(p).is_empty()) and (level != RELIC or Memory.any(p))


## Строка при новом уровне. Если приём ещё не с кого перенимать, она говорит, кого победить.
static func news(level: int, p: Dictionary) -> String:
	if not NEWS.has(level):
		return ""
	if ready(level, p):
		return NEWS[level]
	if level == RELIC:
		return "Пробуди реликвию: с этого уровня она вспомнит прежнего хозяина."
	return "Руки пока не выучили чужой приём. Сначала победи: %s." % rivals(p) if level == SIXTH else ""


## Чьих приёмов герой ещё не видел: «Голем и Атаман».
static func rivals(p: Dictionary) -> String:
	return " и ".join(Sixth.missing(p).map(func(id): return Sixth.LIST[id].from))


## Какого решения ждёт этот житель: ключ из WHO, "favour" (просьба того, кто подарил оберег) или пусто.
static func due(who: String, firsts: Array) -> String:
	for what in WHO:
		if WHO[what] == who and MARKS[AT[what]] in firsts and chosen(what, firsts) == "":
			return what
	var id := Charms.asks(firsts)
	return "favour" if id != "" and Charms.LIST[id].who == who else ""


## Всё для окна решения: кто, слова и пути [ключ, название, выгода, цена].
static func row(what: String, me: Dictionary) -> Dictionary:
	if what == "path":
		return Paths.row(Rules.class_id(me))
	if what == "charm":
		return Charms.row(me)
	if what == "sixth":
		return Sixth.row(Rules.class_id(me))
	if what == "favour":
		var id := Charms.asks(me.get("firsts", []))
		return Charms.favour(id, stuff(Charms.LIST[id].ask))
	if what == "habit":
		var cls := Rules.class_id(me)
		return {"who": WHO.habit, "title": "Привычка", "text": "Видела, как ты бьёшь. У тебя две привычки, и обе уже не вытрясти, хоть сто раз помри. Одну оставим и сделаем из неё толк. Вторую я из тебя выбью. Какую оставить?",
			"ways": HABITS[cls].map(func(h): return ["feat:habit:%s:%s" % [cls, h[0]], h[1], h[2], h[3]])}
	var ways := []
	var offers := gifts(me)
	var prices := {"road": "Забудешь дорогу назад: смерть отнимает на треть больше опыта.", "price": "Забудешь, что почём: лавки продают тебе на 10% дороже."}
	for i in offers.size():
		var way: String = ["road", "price"][i]
		var g: Dictionary = Rules.Gifts.get_gift(offers[i])
		ways.append(["feat:wake:" + way, "Дар: " + str(g.name), str(g.desc) + ".", prices[way]])
	ways.append(["feat:wake:keep", "Ничего не забывать", "Память держится крепче: смерть отнимает вдвое меньше опыта.", "Дар уйдёт к другому, второй раз не предложат."])
	return {"who": WHO.wake, "title": "Ещё один дар", "text": "Осколок хочет дать тебе ещё один дар. Только голова не сундук: дар войдёт, а что-то из памяти выпадет. Выбери дар и что забыть. А можно отказаться, тогда всё останется при тебе.", "ways": ways}


## «Железный слиток ×10, Толстая медвежья шкура ×4».
static func stuff(mats: Dictionary) -> String:
	var names: Dictionary = load("res://scripts/host_professions.gd").NAMES
	return ", ".join(mats.keys().map(func(k): return "%s ×%d" % [names[k], int(mats[k])]))


## Два дара на выбор. Для одного героя они всегда одни и те же: перезаходом другие не выпросить.
static func gifts(me: Dictionary) -> Array:
	var have: Array = me.get("gifts", [])
	if have.size() >= Rules.Gifts.MAX_GIFTS:
		return []
	var useful := ["combat", "survival", "move"] + (["magic"] if Rules.res_kind(me) == "mana" else [])   # ремесленный дар на двадцать пятом никому не нужен
	var pool: Array = Rules.Gifts.all().filter(func(g): return str(g.rarity) in ["r", "e"] and str(g.id) not in have and str(g.cat) in useful).map(func(g): return str(g.id))
	var seed_was := RandomNumberGenerator.new()
	seed_was.seed = hash(str(me.get("hid", "")) + ":wake")
	var out := []
	while out.size() < 2 and not pool.is_empty():
		out.append(pool.pop_at(seed_was.randi_range(0, pool.size() - 1)))
	return out


static func factor(firsts: Array, what: String) -> float:
	var out := 1.0
	for key in EFFECT:
		if EFFECT[key].has(what) and key in firsts:
			out *= float(EFFECT[key][what])
	return out


## Сцена «чем обернулось», когда с решения прошло достаточно событий.
static func echo(firsts: Array) -> String:
	for key in WHO.keys().map(func(what): return chosen(what, firsts)) + [Charms.answer(firsts)] + Memory.echoes(firsts):
		if key != "" and firsts.size() - firsts.find(key) > LATER and key + ":later" not in firsts:
			return key + ":later"
	return ""


# ---------- привычка как дар ----------

## Привычка, прозвище и надетый оберег героя, у каждого рядом его цена. Выбор лежит в gift_state.
static func ids(p: Dictionary) -> Array:
	var out := []
	for what in ["habit", "path"]:
		var key := str(p.get("gift_state", {}).get(what, ""))
		if key.begins_with("feat:%s:%s:" % [what, p.get("cls", "")]):
			out.append_array([key, key + ":price"])
	if p.get("gift_state", {}).get("charm", "") != "":
		out.append_array(Charms.ids(p))
	return out


static func valid(key: String) -> bool:
	return not gift(key).is_empty()


static func gift(key: String) -> Dictionary:
	if key.begins_with("feat:charm:"):
		return Charms.gift(key)
	var parts := key.split(":")
	if parts.size() < 4:
		return {}
	for h in (Paths.PATHS if parts[1] == "path" else HABITS).get(parts[2], []):
		if h[0] == parts[3]:
			var out: Dictionary = h[5 if parts.size() > 4 else 4].duplicate()
			out.merge({"id": key, "name": h[1], "desc": "%s\n%s" % [h[2], h[3]], "rarity": "c"})
			return out
	return {}


# ---------- наборы умений ----------

## Пятое умение — любое из умений класса, которого ещё нет на клавишах 1–4.
static func fifth(cls: String, chosen_id: String, native: Array) -> String:
	var all := class_book(cls)
	if chosen_id in all and chosen_id not in native:
		return chosen_id
	for id in all:
		if id not in native:
			return id
	return ""


static func class_book(cls: String) -> Array:
	var out := []
	for slot in Rules.SkillBook.OPTIONS.get(cls, []):
		for id in slot:
			if id not in out:
				out.append(id)
	return out


## Выбор умения: loadout — десять мест, первые пять в руках, вторые пять в запасе. Возвращает, изменилось ли что-то.
static func put(p: Dictionary, slot: int, id: String) -> bool:
	var lo := padded(p)
	var native: Array = Rules.class_skills(p)
	if slot == 4:
		if level_of(p) < FIFTH or id not in class_book(Rules.class_id(p)) or id in native:
			return false
	elif slot < 0 or slot > 4 or id not in Rules.SkillBook.OPTIONS[Rules.class_id(p)][slot] or native[slot] == id or id in native.slice(0, 4):
		return false
	elif level_of(p) >= FIFTH and native.size() > 4 and native[4] == id:
		lo[4] = native[slot]                                      # пятое и обычное меняются местами
	lo[slot] = id
	p.loadout = lo
	return true


static func swap(p: Dictionary) -> void:
	var lo := padded(p)
	p.loadout = lo.slice(5, 10) + lo.slice(0, 5)


static func padded(p: Dictionary) -> Array:
	var lo: Array = p.get("loadout", []).duplicate()
	lo.resize(10)
	return lo.map(func(v): return "" if v == null else str(v))


## Умения запасного набора — для подсказки.
static func spare(p: Dictionary) -> Array:
	var other := p.duplicate()
	swap(other)
	return Rules.class_skills(other)
