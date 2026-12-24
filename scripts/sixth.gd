extends RefCounted
## Чужой приём (40 уровень): шестое умение, которое руки запомнили от босса. Каждому классу два босса на выбор, взять можно
## один и навсегда. У приёма есть выгода и цена, цену платишь при каждом применении. Выбор лежит в gift_state.sixth,
## ключ «feat:sixth:golem». Исполняет приёмы sixth_host.gd, рисует sixth_fx.gd.

const TEACHER := "Стражник"

## класс -> чьи приёмы он может перенять
const FOR := {"warrior": ["golem", "ataman"], "paladin": ["golem", "choir"], "mage": ["mirror", "severin"], "priest": ["choir", "storm"],
	"ranger": ["storm", "severin"], "rogue": ["ataman", "mirror"]}

## id -> чей приём, какая запись нужна в памяти героя, выгода и цена для окна выбора
const LIST := {
	"golem": {"from": "Голем", "need": "story:golem", "gain": "Камни встают кольцом: 280% урона, враги заперты на 2,5 с. Боссов только замедляет.",
		"price": "После удара не сойдёшь с места 0,8 с."},
	"ataman": {"from": "Атаман", "need": "story:ataman", "gain": "Кнут бьёт на 260% и притягивает до трёх врагов. К боссу подтянет тебя.",
		"price": "3 с враги бьют тебя на 20% больнее."},
	"mirror": {"from": "Зеркальный", "need": "story:mirror", "gain": "Двойник повторяет твой последний удар, выстрел или лечение с силой 90%.",
		"price": "Повторённое умение готовится на 20% дольше."},
	"choir": {"from": "Хор утопленных", "need": "story:choir", "gain": "Круг на 5 с: своих лечит каждую секунду, врагов ранит и замедляет.",
		"price": "Пока круг поёт, ходишь на 30% медленнее."},
	"storm": {"from": "Буревестник", "need": "story:storm", "gain": "Ветер бьёт на 180% и сдувает врагов. Кто налетит на стену, получит ещё 100% и оглохнет на 1 с.",
		"price": "Тебя отбрасывает назад."},
	"severin": {"from": "Северин", "need": "story:severin_end", "gain": "Полоса металла 5 с жжёт всех, кто на ней стоит: до 450% урона.",
		"price": "Каждый раз отдаёшь 8% здоровья."},
}

## Умения в том же виде, что в Rules.SKILLS; kind «sixth» исполняет sixth_host.gd.
const SKILLS := {
	"own_golem": {"name": "Каменный замок", "icon": Vector2i(7, 3), "cd": 14.0, "cost": 20, "kind": "sixth", "own": "golem",
		"ground": 150.0, "r": 46.0, "mult": 2.8, "crit": 0.0, "delay": 0.35, "hold": 2.5, "self_hold": 0.8,
		"desc": "Камни вокруг цели: 280% урона, враги заперты на 2,5 с.\nБоссов только замедляет. Цена: стоишь на месте 0,8 с"},
	"own_ataman": {"name": "Длинная рука", "icon": Vector2i(4, 3), "cd": 10.0, "cost": 20, "kind": "sixth", "own": "ataman",
		"range": 190.0, "wide": 14.0, "mult": 2.6, "crit": 0.05, "count": 3, "hurt": 0.2, "hurt_for": 3.0,
		"desc": "Кнут: 260% урона, до трёх врагов летят к тебе, к боссу летишь ты.\nЦена: 3 с враги бьют на 20% больнее"},
	"own_mirror": {"name": "Отражение", "icon": Vector2i(14, 3), "cd": 6.0, "cost": 5, "kind": "sixth", "own": "mirror",
		"part": 0.9, "delay": 0.6, "longer": 0.2,
		"desc": "Двойник повторяет твой последний удар, выстрел или лечение с силой 90%.\nЦена: то умение готовится на 20% дольше"},
	"own_choir": {"name": "Чужой голос", "icon": Vector2i(12, 3), "cd": 24.0, "cost": 20, "kind": "sixth", "own": "choir",
		"r": 70.0, "dur": 5.0, "mult": 0.7, "base": 4, "spi": 0.6, "slow": 1.2, "self_slow": 0.3,
		"desc": "Круг на 5 с. Каждую секунду лечит своих на 4 + Дух×0,6, врагам 70% урона и замедление.\nЦена: ходишь на 30% медленнее"},
	"own_storm": {"name": "Порыв", "icon": Vector2i(13, 3), "cd": 14.0, "cost": 20, "kind": "sixth", "own": "storm",
		"range": 120.0, "half": 0.7, "mult": 1.8, "crit": 0.0, "push": 70.0, "wall": 1.0, "stun": 1.0, "back": 50.0,
		"desc": "Ветер перед тобой: 180% урона и отбрасывание. Об стену ещё 100% и глухота на 1 с.\nЦена: тебя отбрасывает назад"},
	"own_severin": {"name": "Разлив", "icon": Vector2i(9, 3), "cd": 18.0, "cost": 12, "kind": "sixth", "own": "severin",
		"range": 170.0, "wide": 22.0, "dur": 5.0, "step": 0.5, "mult": 0.45, "blood": 0.08,
		"desc": "Полоса металла на 5 с: 45% урона каждые полсекунды всем, кто на ней.\nЦена: 8% твоего здоровья"},
}

## Как в городе узнают чужой приём.
const SAYS := {
	"feat:sixth:golem": {"Горн, кузнец": "Вчера во дворе топнули, и у меня молот со стены упал. Твоя нога? Отец так двери в шахте закрывал."},
	"feat:sixth:ataman": {"Савва": "Убери кнут, лошади нервничают. Да и я, если честно."},
	"feat:sixth:mirror": {"Стражница": "Вас двое или мне пора спать? Ладно, проходите оба."},
	"feat:sixth:choir": {"Рыбак": "Вечером кто-то пел у воды. Рыба всплыла и слушала. Не ты, случаем?"},
	"feat:sixth:storm": {"Лина": "Ещё раз чихнёшь так у моего стола, будешь ловить карты по всему Броду."},
	"feat:sixth:severin": {"Старый Ив": "Не лей это на пол. Я тот запах двенадцать лет выветриваю."},
}


static func skill(id: String) -> String:
	return "own_" + id


static func valid(key: String) -> bool:
	return key.begins_with("feat:sixth:") and key.count(":") == 2 and LIST.has(key.get_slice(":", 2))


## Чей приём перенял герой: id или пусто. Приём чужого класса не считается.
static func of(p: Dictionary) -> String:
	var key := str(p.get("gift_state", {}).get("sixth", ""))
	if not valid(key):
		return ""
	var id := key.get_slice(":", 2)
	return id if id in FOR.get(str(p.get("cls", "")), []) else ""


## Кого из двух боссов герой ещё не победил.
static func missing(p: Dictionary) -> Array:
	return FOR.get(str(p.get("cls", "")), []).filter(func(id): return LIST[id].need not in p.get("firsts", []))


static func row(cls: String) -> Dictionary:
	return {"who": TEACHER, "title": "Чужой приём", "text": "Ты дремлешь на лавке, а руки дерутся. И удары не твои! Я такое видел у тех, кому крепко досталось. Руки помнят, чем их били. Выбери что-то одно и доучи, а то зашибёшь кого.",
		"icons": FOR[cls].map(skill),
		"ways": FOR[cls].map(func(id): return ["feat:sixth:" + id, "%s: %s" % [LIST[id].from, str(SKILLS[skill(id)].name).to_lower()], LIST[id].gain, LIST[id].price])}


static func says(who: String, firsts: Array) -> Array:
	for key in SAYS:
		if key in firsts and SAYS[key].has(who):
			return [SAYS[key][who]]
	return []
