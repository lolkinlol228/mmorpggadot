extends RefCounted
## Сюжет первой части (docs/WORLD.md, главы 3–5): короткие сцены, которые
## герой видит один раз. Хост решает, когда сцена случилась, и пишет её в firsts, чтобы не повторять.

const Progress := preload("res://scripts/progress.gd")
const VOICE := Color(0.78, 0.86, 1.0)
const SEVERIN := Vector2(3300, 250)              # надпись на стене зала Стража

## ключ -> [заголовок для «Впервые», текст сцены, доля опыта типичного врага]
const SCENES := {
	"story:grove": ["Живой осколок", "Под грибницей светится осколок колокола. С каждым ударом под землёй раскрывается ещё один цветок.", 0.0],
	"story:page1": ["Журнал, лист первый", "«Первый удар дал хлеб. Второй остановил мор. Каждому досталось понемногу. Мы всю ночь пели у костра на посту».", 0.0],
	"story:page2": ["Журнал, лист второй", "«Мастер велел перестроить колокол, чтобы звон достался одному. Мы спорили до утра. Звонарю не сказали: он совсем мальчишка».", 0.0],
	"story:page3": ["Журнал, лист третий", "«Третий удар. Снег сошёл со всех вершин разом. Над городом зарево. Колокол тре…» Дальше журнал пуст.", 0.0],
	"story:words": ["Шёпот мертвеца", "Мертвец рассыпается и шепчет чужим голосом: «Не дай ему позвонить…»", 3.0],
	"story:fourth": ["Четвёртый удар", "Звонарь сбивается и бормочет: «Четвёртый удар… мастер велел бить четвёртый…»", 3.0],
	"story:severin": ["Надпись Северина", "На стене выцарапано: «Я почти собрал его. Ещё немного — и он зазвонит для одного». Подпись: Северин.", 4.0],
	"story:frame": ["Пустая рама", "Страж падает. Рама, которую он охранял, пуста: колокола здесь давно нет. Кто-то другой собирает осколки.", 0.0],
}


## Показать сцену герою, если он её ещё не видел. Возвращает, была ли она новой.
static func show(host, pid: int, key: String) -> bool:
	var scene: Array = SCENES[key]
	var p: Dictionary = host.players[pid]
	if key in p.get("firsts", []):
		return false
	var xp := roundi(Rules.typical_xp(int(p.level)) * float(scene[2]))
	if xp > 0:
		Progress.first(host, pid, key, str(scene[0]), xp)
	else:
		p.get_or_add("firsts", []).append(key)
	host._to(pid, "c_announce", [str(scene[1]), VOICE])
	return true


## Убийство двигает сюжет: мертвец в пещере шепчет, после Стража видна пустая рама.
static func kill(host, pid: int, e: Dictionary) -> void:
	if e.kind == "undead" and World.region_at(e.pos) == "cave":
		show(host, pid, "story:words")
	elif e.kind == "warden":
		show(host, pid, "story:frame")


static func spots() -> Array:
	return [{"kind": "land", "action": "riddle", "id": "riddle:severin", "label": "Надпись на стене", "x": SEVERIN.x, "y": SEVERIN.y + 10, "h": 30}]
