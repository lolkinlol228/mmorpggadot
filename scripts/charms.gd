extends RefCounted
## Подарок соседа (35 уровень): трое, кому герой помог больше всех, оставляют у Горна по оберегу, взять можно один.
## Надетый оберег даёт выгоду и берёт цену. Позже сосед просит о помощи: помог — выгода в полтора раза больше,
## отказал — цена пропадает, а выгода вдвое меньше. Выбор лежит в gift_state.charm, вещь — в сумке героя.

const NEEDED := 2                    # раньше чем двоим помочь, свёртков не будет
const OFFERS := 3
const MORE := 1.5
const LESS := 0.5

## id -> кто дарит, что помнит (дела из firsts), вещь, название, выгода и цена словами и числами, просьба
const LIST := {
	"watch": {"who": "Стражница", "for": ["secret:brother", "secret:tower", "deed:thief:free", "deed:thief:lock"], "name": "Свисток дозора",
		"gain": "Когда врагов рядом трое и больше, урон +%d%%.", "price": "Здоровье −6%.", "mods": {"dmg": 0.12}, "when": "outnumbered", "cost": {"hp": -0.06},
		"ask": {"ingot": 10, "thick_hide": 4}, "title": "Новый дозор",
		"text": "Набрала шестерых, все соседские. Ворот держат, а копий на них два и куртка одна на всех. Помоги одеть, а? Не сможешь, так и скажи. Свисток всё равно твой."},
	"savva": {"who": "Савва", "for": ["secret:wagon", "kill:boss_ataman", "deed:ataman:hand"], "name": "Дорожная бляха",
		"gain": "Бегаешь на %d%% быстрее.", "price": "Броня −8%.", "mods": {"speed": 0.06}, "when": "", "cost": {"armor": -0.08},
		"ask": {"bog_oak": 4}, "title": "Лопнула ось",
		"text": "Ось лопнула под самой горой. Берёза держит неделю, сосна две. Мне бы морёного дуба, он воду видел и меня переживёт. Нету, так поеду как есть, не в первый раз."},
	"zahra": {"who": "Захра", "for": ["secret:waterskin", "secret:buried", "secret:first_master", "kill:boss_mirror"], "name": "Последний глоток",
		"gain": "Когда здоровья меньше трети, броня +%d%%.", "price": "Бегаешь на 4% медленнее.", "mods": {"armor": 0.30}, "when": "low_hp", "cost": {"speed": -0.04},
		"ask": {"griffin_hide": 3}, "title": "Бурдюки текут",
		"text": "Вчера караван дошёл, а вода нет. Бурдюки старые, текут по шву. Шкура грифона не сохнет, мне трёх хватит. Если своя вода далеко, оставь шкуры себе, я пойму."},
	"fekla": {"who": "Фёкла", "for": ["secret:sunk_crank", "secret:sunk_pin", "secret:sunk_cargo", "kill:boss_choir"], "name": "Стеклянный пузырь",
		"gain": "Уклонение +%d%%.", "price": "Урон −5%.", "mods": {"dodge": 0.06}, "when": "", "cost": {"dmg": -0.05},
		"ask": {"guild_bronze": 5}, "title": "Течёт колокол",
		"text": "Колокол водолазный дал течь. Тим залепил дырку тестом и доволен. Тестом! Нужна бронза, гильдейская, другая отвалится. Не дашь, буду нырять с тестом, что поделать."},
	"yana": {"who": "Яна", "for": ["secret:sky_mill", "secret:sky_cloth", "secret:sky_winds", "kill:boss_stormbird"], "name": "Кольцо от каната",
		"gain": "Пока стоишь на месте, урон +%d%%.", "price": "Бегаешь на 4% медленнее.", "mods": {"dmg": 0.12}, "when": "still", "cost": {"speed": -0.04},
		"ask": {"sailcloth": 5}, "title": "Парус для школы",
		"text": "Дети в деревне второй год не ходят к учителю, он на соседнем острове. Сошью им парус на пятерых, если будет из чего. Не будет, так я их по одному на себе перевезу."},
	"til": {"who": "Тиль", "for": ["ask:til_mira", "secret:foundry_shift", "secret:foundry_weight", "kill:boss_severin"], "name": "Восковая пробка",
		"gain": "По вожакам и боссам урон +%d%%.", "price": "Шанс крита −4%.", "mods": {"dmg": 0.12}, "when": "vs_elite", "cost": {"crit": -0.04},
		"ask": {"silver": 5}, "title": "Колокольчик для Миры",
		"text": "Хочу отлить Мире колокольчик на дверь лавки. Маленький, без всяких слов внутри. Своего серебра у меня нет, а чужое брать отучили. Не выйдет, вырежу из дерева, тоже дело."},
}


static func base(id: String) -> String:
	return "charm_" + id


static func share(id: String, firsts: Array) -> float:
	var done: Array = LIST[id]["for"].filter(func(k): return k in firsts)
	return done.size() / float(LIST[id]["for"].size())


## Кто оставил свёртки: сначала те, кому герой помог больше. При равенстве порядок у каждого героя свой, но всегда один и тот же.
static func offers(p: Dictionary) -> Array:
	var firsts: Array = p.get("firsts", [])
	var hid := str(p.get("hid", ""))
	var out := LIST.keys().filter(func(id): return share(id, firsts) > 0.0)
	out.sort_custom(func(a, b):
		var x := share(a, firsts)
		var y := share(b, firsts)
		return x > y if not is_equal_approx(x, y) else hash(hid + a) < hash(hid + b))
	return out.slice(0, OFFERS)


static func percent(id: String, times := 1.0) -> int:
	return roundi(absf(float(LIST[id].mods.values()[0])) * times * 100.0)


static func gain(id: String, times := 1.0) -> String:
	return str(LIST[id].gain) % percent(id, times)


## Окно у Горна: три свёртка.
static func row(p: Dictionary) -> Dictionary:
	return {"who": "Горн, кузнец", "title": "Подарок соседа", "text": "Соседи передали тебе обереги, за твою помощь. Носить можно только один: цепочка у меня одна. Выбирай, чей возьмёшь. Остальные я верну и сам перед всеми объяснюсь.",
		"codes": offers(p).map(func(id): return LIST.keys().find(id)),   # хосту уходит сам оберег, а не место в ряду: ряд мог смениться
		"icons": offers(p).map(func(id): return base(id)),
		"ways": offers(p).map(func(id): return ["feat:charm:" + id, "%s: %s" % [LIST[id].who, str(LIST[id].name).to_lower()], gain(id), LIST[id].price])}


## Окно просьбы у того, кто подарил. what — чего и сколько он просит, словами.
static func favour(id: String, what: String) -> Dictionary:
	var c: Dictionary = LIST[id]
	return {"who": c.who, "title": c.title, "text": c.text, "ways": [
		["feat:charm:%s:help" % id, "Помочь", gain(id, MORE), "Отдашь: %s. Цена оберега остаётся." % what],
		["feat:charm:%s:free" % id, "Сказать, что не выйдет", "Цена оберега пропадёт.", "Станет вдвое слабее: " + gain(id, LESS).to_lower()]]}


## Подарок этого героя: id или пусто. Ключ бывает «feat:charm:yana», «…:help» и «…:free».
static func of(p: Dictionary) -> String:
	var key := str(p.get("gift_state", {}).get("charm", ""))
	return key.get_slice(":", 2) if valid(key) else ""


static func valid(key: String) -> bool:
	var parts := key.split(":")
	return key.begins_with("feat:charm:") and LIST.has(parts[2]) and (parts.size() == 3 or parts.size() == 4 and parts[3] in ["help", "free"])


## Какой оберег герой взял у Горна: ключ из firsts или пусто. Ответ на просьбу — ключ на часть длиннее, его ищет answer.
static func picked(firsts: Array) -> String:
	for id in LIST:
		if "feat:charm:" + id in firsts:
			return "feat:charm:" + id
	return ""


static func answer(firsts: Array) -> String:
	var key := picked(firsts)
	for way in ["help", "free"]:
		if key != "" and "%s:%s" % [key, way] in firsts:
			return "%s:%s" % [key, way]
	return ""


## Кто из подаривших уже просит о помощи и ждёт ответа: id или пусто.
static func asks(firsts: Array) -> String:
	var key := picked(firsts)
	return key.get_slice(":", 2) if key != "" and key + ":later" in firsts and answer(firsts) == "" else ""


## Строки для карточки вещи: кто подарил, что она сейчас даёт этому герою и чего стоит.
static func lines(thing: String, me: Dictionary) -> Array:
	var id := thing.trim_prefix("charm_")
	var out := ["От кого: " + str(LIST[id].who)]
	if of(me) != id:
		return out + ["Подарено не тебе: силы не даст"]
	var words: PackedStringArray = str(gift(me.gift_state.charm).desc).split("\n")
	out.append("★ " + words[0])
	if words.size() > 1:
		out.append("Цена: " + words[1].to_lower())
	return out


## Оберег действует, только пока висит на шее, и только у того, кому подарен.
static func worn(p: Dictionary) -> bool:
	var it = p.get("equip", {}).get("neck")
	if not it is Dictionary or not str(it.get("base", "")).begins_with("charm_"):
		return false                                             # обычный амулет: дальше не считаем, сюда ходят на каждый удар
	var id := of(p)
	return id != "" and it.base == base(id)


static func ids(p: Dictionary) -> Array:
	if not worn(p):
		return []
	var key: String = p.gift_state.charm
	return [key] if key.ends_with(":free") else [key, key + ":price"]


static var _made := {}               # ключ -> готовое описание: их не больше тридцати шести


## Описание как у дара (gifts.gd): выгода или, с «:price» на конце, цена.
static func gift(key: String) -> Dictionary:
	if not _made.has(key):
		var made := _make(key)
		if made.is_empty():
			return made
		_made[key] = made
	return _made[key]


static func _make(key: String) -> Dictionary:
	var own := key.trim_suffix(":price")
	if not valid(own):
		return {}
	var id := own.get_slice(":", 2)
	var c: Dictionary = LIST[id]
	var times := MORE if own.ends_with(":help") else LESS if own.ends_with(":free") else 1.0
	var out := {"id": key, "name": c.name, "rarity": "c", "desc": gain(id, times) + ("" if times == LESS else "\n" + str(c.price))}
	if key != own:
		out.mods = c.cost.duplicate()
		return out
	out.mods = {}
	for k in c.mods:
		out.mods[k] = float(c.mods[k]) * times
	if c.when != "":
		out.when = c.when
	return out
