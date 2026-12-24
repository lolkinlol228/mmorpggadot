extends RefCounted
## Пробуждение реликвии. Сначала испытание: её силой бьют сильных врагов и с ней побеждают босса.
## Потом Печать Северина у Горна. Счёт хранится в самой вещи, поэтому не теряется ни при смерти, ни при передаче.
const Memory := preload("res://scripts/relic_memory.gd")
const POWER := 1.1                # пробуждённая реликвия сильнее на десятую часть
const SEAL := "severin_seal"
const HITS := 40                  # попаданий умениями по элите, вожакам и боссам
const USES := 12                  # срабатываний для плаща, амулета, лат и щита
const FEWER := {"spare_minute": 3}        # срабатывает раз за бой: столько раз и нужно
const TEXT := {
	"master_apron": "Выплеск возвращает тебе 2% здоровья\nза каждый накал.",
	"storm_feather": "Молния бьёт ещё двоих, а ты получаешь\n15% скорости на 3 с.",
	"choir_fork": "Звон лечит тебя и союзников в радиусе 100\nна 3% здоровья.",
	"mirror_visor": "Отражённый осколок летит дальше и ранит\nещё двух врагов рядом.",
	"ataman_cloak": "Дым скрывает и союзников в радиусе 80:\nих следующий удар тоже сильнее.",
	"bog_boots": "Так же ускоряются союзники в радиусе 100.",
	"acid_blade": "Отравленный враг, умирая, травит всех\nв радиусе 80.",
	"moon_bow": "Каждое пятое попадание умением зовёт призрачного волка:\nон кусает до трёх врагов рядом, по 50% урона.",
	"mountain_hammer": "Каждое четвёртое попадание умением роняет обвал:\n60% урона всем в радиусе 60 от цели.",
	"bell_hammer": "Раз в 8 с умение оглушительно звонит: враги в радиусе 80\n5 с наносят на 20% меньше урона.",
	"soul_lantern": "Критический удар умением выпускает душу: она лечит\nсамого раненого союзника рядом на 4%. Раз в 2 с.",
	"shadow_fang": "Убийство кровоточащего врага сразу возвращает рывок.",
	"dawn_scepter": "Лечение умением обжигает врагов в радиусе 70 от цели\nна половину восстановленного здоровья.",
	"tusk_axe": "Удар после рывка задевает всех в радиусе 55\nна 50% урона.",
	"weaver_cloak": "Паутина сковывает пойманных на 1 с.\nКроме элиты и боссов.",
	"backwater_charm": "Такой же щит получают союзники в радиусе 100\nот начала рывка.",
	"hive_amulet": "Каждое жало возвращает тебе 2% здоровья.",
	"winter_plate": "Вместе со щитом бьёт стужа: 80% урона и замедление\nна 2 с всем в радиусе 80.",
	"silent_dagger": "Сорванный замах сокращает перезарядку умений на 1,5 с.",
	"deep_shield": "Звон даёт союзникам рядом щит 6% здоровья, до 12%.",
	"spare_minute": "Там, откуда тебя вернуло, время лопается:\n120% урона всем в радиусе 80.",
}


static func strong(e: Dictionary) -> bool:
	return e.get("elite", false) or e.has("leader") or e.get("kind", "") in preload("res://scripts/boss_kinds.gd").FULL


static func need(it: Dictionary) -> int:
	return FEWER[it.base] if FEWER.has(it.base) else HITS if Items.slot_of(it) == "weapon" else USES


static func trial(it: Dictionary) -> Array:
	var t = it.get("trial")
	return [int(t[0]), int(t[1])] if t is Array and t.size() == 2 else [0, 0]


static func passed(it: Dictionary) -> bool:
	var t := trial(it)
	return t[0] >= need(it) and t[1] > 0


## Сила реликвии сработала по врагу. Не чаще двух раз в секунду: веер стрел не проходит испытание за один залп.
static func practice(host, pid: int, it: Dictionary, e: Dictionary, now: int) -> void:
	if it.is_empty() or it.get("awake", false) or not strong(e):
		return
	var p: Dictionary = host.players[pid]
	var t := trial(it)
	var clock := "_trial_" + str(it.base)
	if t[0] >= need(it) or now < int(p.get(clock, 0)):
		return
	p[clock] = now + 500
	t[0] += 1
	_store(host, pid, it, t)


## Босс побеждён: засчитывается каждой надетой реликвии участников.
static func boss_down(host, pid: int) -> void:
	for it in host.players[pid].equip.values():
		if it is Dictionary and Items.is_relic(it) and not it.get("awake", false) and trial(it)[1] == 0:
			_store(host, pid, it, [trial(it)[0], 1])


static func _store(host, pid: int, it: Dictionary, t: Array) -> void:
	it.trial = t
	if passed(it):
		host._to(pid, "c_announce", ["Испытание пройдено: %s. Пробудить её можно у Горна." % Items.display_name(it), Items.color(it)])
		host._send_self(pid)


static func find(p: Dictionary, uid: String) -> Dictionary:
	for it in p.get("equip", {}).values() + p.get("inv", []):
		if it is Dictionary and it.get("uid", "") == uid:
			return it
	return {}


## Чего не хватает. Пустая строка — можно пробуждать.
static func why_not(p: Dictionary, it: Dictionary) -> String:
	if it.is_empty() or not Items.is_relic(it):
		return "Реликвия не найдена: надень её или положи в сумку."
	if it.get("awake", false):
		return "Эта реликвия уже пробуждена."
	if not passed(it):
		return "Сначала испытание: " + progress(it)
	if load("res://scripts/relics.gd").count(p.inv, SEAL) < 1:
		return "Нужна Печать Северина."
	return ""


static func progress(it: Dictionary) -> String:
	var t := trial(it)
	return "сила на элите и боссах %d/%d · победа над боссом %d/1" % [mini(t[0], need(it)), need(it), t[1]]


static func craft(host, pid: int, uid: String) -> String:
	var p: Dictionary = host.players[pid]
	if int(p.trade) != 0:
		return "Сначала закончи обмен."
	var it := find(p, uid)
	var no := why_not(p, it)
	if no != "":
		return no
	load("res://scripts/relics.gd")._take(p.inv, SEAL, 1)
	it.awake = true
	it.erase("trial")
	load("res://scripts/item_guard.gd").fit(it, int(p.level))
	host._all("c_equip", [pid, p.equip.duplicate(true)])
	host._all("c_world_pulse", [p.pos, 90.0, Items.color(it)])
	host._all("c_jackpot", [p.name, it])
	host._all("c_announce", ["%s пробудил реликвию: %s!" % [p.name, Items.display_name(it)], Items.color(it)])
	return ""


## Строки подсказки: что даёт пробуждение или что осталось сделать.
static func lines(it: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if it.get("awake", false):
		out.append("★ Пробуждена · " + str(TEXT[it.base]).replace("\n", " "))
		out.append_array(Memory.lines(it))
		return out
	out.append("Пробуждение · " + str(TEXT[it.base]).replace("\n", " "))
	out.append("Испытание · " + progress(it))
	return out


static func skill_hit(host, pid: int, eid: int, it: Dictionary, dealt: int, crit: bool, now: int) -> void:
	var p: Dictionary = host.players[pid]
	var e: Dictionary = host.enemies[eid]
	var worn := load("res://scripts/relic_worn.gd")
	practice(host, pid, it, e, now)
	if not it.get("awake", false):
		return
	match str(it.base):
		"moon_bow", "mountain_hammer":
			var wolf: bool = it.base == "moon_bow"
			p._awake_n = int(p.get("_awake_n", 0)) + 1
			if int(p._awake_n) < (5 if wolf else 4):
				return
			p._awake_n = 0
			host._all("c_world_pulse", [e.pos, 60.0, Items.color(it)])
			var hit: Array = worn.near(host, e.pos, 80.0 if wolf else 60.0)
			for id in (hit.slice(0, 3) if wolf else hit):
				if wolf:
					host._all("c_shot", [p.pos, host.enemies[id].pos, "arcane", 0.0])
				host.gifts.deal(pid, id, maxi(1, roundi(Rules.damage(p) * Memory.part(it, 1 if wolf else 0))))
		"bell_hammer":
			if worn.ready(p, "_dull_at", now, 8000):
				host._all("c_world_pulse", [e.pos, 80.0, Items.color(it)])
				for id in worn.near(host, e.pos, 80.0):
					host.enemies[id].weaken = [Memory.part(it), now + 5000]
		"soul_lantern":
			if crit and worn.ready(p, "_soul_at", now, 2000):
				var best := pid
				for other in host.skills._allies_near(p.pos, 160.0):
					if host.gifts.ratio(host.players[other]) < host.gifts.ratio(host.players[best]):
						best = other
				host.skills._heal(best, maxi(1, floori(host.players[best].max_hp * Memory.part(it, 1))))
