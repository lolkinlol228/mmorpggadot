extends RefCounted
## Общее для загадок с дневником: слова герою, награда один раз каждому, кто рядом, и листы по порядку.

const Progress := preload("res://scripts/progress.gd")
const Story := preload("res://scripts/story.gd")
const GOLD := Color(1, 0.85, 0.4)
const REACH := 60.0
const SHARE := 220.0                 # кто рядом, тот тоже получает свою долю
const OPEN := 90000                  # мс: столько решённая загадка ждёт остальных, потом всё сначала

var host


func world_seed() -> int:
	return int(host.burnt.plan().seed)


func tell(pid: int, text: String, color := Color.WHEAT) -> void:
	host._to(pid, "c_announce", [text, color])


## Житель отвечает в окне разговора; под словами — вопросы к нему. name — если зовут иначе, чем в списке вопросов.
func talk(pid: int, who: String, words: String, name := "") -> void:
	host._to(pid, "c_secret", ["talk", [who, name if name != "" else who, words]])


## Кто уже получал, слышит об этом, только если открывал сам.
func _share(pid: int, at: Vector2, key: String, title: String, coins: int, mats: Dictionary, text: String) -> void:
	for other in host.players:
		var p: Dictionary = host.players[other]
		if p.pos.distance_to(at) > SHARE or int(p.hp) <= 0:
			continue
		if not Progress.first(host, other, key, title, roundi(Rules.typical_xp(int(p.level)) * 8.0)):
			if other == pid:
				tell(pid, "Здесь пусто: свою долю ты уже забрал.")
			continue
		_give(other, p, coins, mats)
		tell(other, text, GOLD)
		_page(other, p)
	host._all("c_world_pulse", [at, 40.0, GOLD])


## Лист дневника за решённую загадку; у каждого места свой.
func _page(_pid: int, _p: Dictionary) -> void:
	pass


## Последняя награда: опыт, монеты, самоцвет и вещь по уровню героя.
func _finish(pid: int, p: Dictionary, key: String, title: String, text: String) -> void:
	if not Progress.first(host, pid, key, title, roundi(Rules.typical_xp(int(p.level)) * 12.0)):
		return
	_give(pid, p, 120, {"gem": 1})
	var gear: Dictionary = Items.apply_level(Items.roll_drop(false, {"rare_find": 2.0}, 1, str(p.cls)), int(p.level))
	host.rewards.reserve(gear, p.pos + Vector2(0, 16), pid, 120, false)
	tell(pid, text, GOLD)


func _give(pid: int, p: Dictionary, coins: int, mats: Dictionary) -> void:
	p.coins += coins
	for m in mats:
		p.materials[m] = mini(999, int(p.materials.get(m, 0)) + int(mats[m]))
	host._send_self(pid)
