extends RefCounted
## Вторая развилка умения (с ранга 3): меняет не цифры, а само действие. У каждого типа умения — две формы.
## tune() правит данные умения и для хоста, и для прицела с картинкой клиента; остальное делает хост после применения.

const RANK := 3
const OPTIONS := {"strike": ["wide", "echo"], "bolt": ["split", "blast"], "multi": ["more", "tight"],
	"heal": ["shield", "regen"], "buff": ["burst", "mend"], "blink": ["arrive", "guard"]}
## icon, label — надпись на кнопке, text — подробности при наведении.
const INFO := {
	"wide": {"icon": Vector2i(4, 3), "label": "Радиус +40%, урон −20%", "text": "Размах\nУдар задевает больше врагов, но слабее.\nДля боя с толпой."},
	"echo": {"icon": Vector2i(14, 3), "label": "Второй удар 40%, первый −15%", "text": "Эхо\nЧерез 0,5 с в ту же точку бьёт второй удар: 40% урона.\nПервый слабее на 15%. Вместе 125%, если враг не ушёл."},
	"split": {"icon": Vector2i(2, 3), "label": "Три снаряда по 45%", "text": "Три снаряда\nВместо одного летят три, каждый наносит 45% урона.\nВблизи все три попадут в крупного врага."},
	"blast": {"icon": Vector2i(9, 3), "label": "Взрыв вокруг, урон −10%", "text": "Взрыв\nСнаряд взрывается и задевает врагов рядом с целью.\nУрон −10%."},
	"more": {"icon": Vector2i(2, 3), "label": "+2 снаряда, урон −35%", "text": "Ещё 2 снаряда\nКаждый снаряд слабее на 35%.\nДля боя с толпой."},
	"tight": {"icon": Vector2i(3, 3), "label": "Кучно, замедляет 1,5 с", "text": "Кучно\nСнаряды летят почти в одну точку и замедляют на 1,5 с.\nДля одной цели."},
	"shield": {"icon": Vector2i(8, 3), "label": "Ещё и щит 25%", "text": "Щит\nЦель получает ещё и щит: 25% от лечения.\nНе больше 15% её здоровья."},
	"regen": {"icon": Vector2i(5, 3), "label": "Сразу 75% и 50% за 5 с", "text": "Долгое лечение\nСразу 75% лечения и ещё 50% за 5 с.\nВ сумме больше, но не мгновенно."},
	"burst": {"icon": Vector2i(11, 3), "label": "Волна вокруг: 100% урона", "text": "Ударная волна\nПри включении наносит 100% урона врагам вокруг\nи замедляет их на 1,5 с."},
	"mend": {"icon": Vector2i(5, 3), "label": "Лечит 10% здоровья", "text": "Второе дыхание\nКаждый, кто получил усиление, сразу лечится\nна 10% своего здоровья."},
	"arrive": {"icon": Vector2i(11, 3), "label": "Удар на выходе: 130%", "text": "Удар на выходе\nТам, где ты появился, враги вокруг получают 130% урона."},
	"guard": {"icon": Vector2i(8, 3), "label": "Щит 12% здоровья", "text": "Щит после рывка\nПосле переноса получаешь щит на 12% здоровья.\nПовторные щиты не складываются."},
}
const ECHO_DELAY := 0.5
const BURST_R := 60.0
const ARRIVE_R := 50.0


static func valid(kind: String, form: String) -> bool:
	return form in OPTIONS.get(kind, [])


## Данные умения с учётом формы. Исходную таблицу не меняет.
static func tune(sk: Dictionary, form: String) -> Dictionary:
	if form == "" or not valid(str(sk.kind), form):
		return sk
	var out := sk.duplicate()
	match form:
		"wide":
			out.r = float(sk.r) * 1.4
			out.mult = float(sk.mult) * 0.8
		"echo":
			out.mult = float(sk.mult) * 0.85
		"split":
			out.kind = "multi"
			out.count = 3
			out.spread = 0.18
			out.mult = float(sk.mult) * 0.45
		"blast":
			out.aoe = float(sk.aoe) + 26.0
			out.mult = float(sk.mult) * 0.9
		"more":
			out.count = int(sk.count) + 2
			out.mult = float(sk.mult) * 0.65
		"tight":
			out.spread = float(sk.spread) * 0.3
			out.slow = maxf(1.5, float(sk.get("slow", 0.0)))
	return out


## Радиус волны, которую клиент рисует для эха, ударной волны и удара на выходе.
static func wave_radius(sk: Dictionary) -> float:
	return {"buff": BURST_R, "blink": ARRIVE_R}.get(str(sk.kind), float(sk.get("r", 40.0)))


## Хост: удар по кругу с волной на экране у всех.
static func wave(skills, pid: int, id: String, sk: Dictionary, at: Vector2, mult: float, opts: Dictionary) -> void:
	skills.strike(pid, at, wave_radius(sk), mult, 0.0, opts)
	skills.host._all("c_skill_fx", [pid, id, at, "wave"])


## Хост: второй удар «Эха» в ту же точку. Полный урон первого — 85%, второго — 40%.
static func echo(skills, pid: int, id: String, sk: Dictionary, at: Vector2, mult: float, opts: Dictionary) -> void:
	var again := opts.duplicate()
	skills.get_tree().create_timer(float(sk.get("delay", 0.0)) + ECHO_DELAY).timeout.connect(func():
		if skills.host.players.has(pid) and int(skills.host.players[pid].hp) > 0:
			wave(skills, pid, id, sk, at, mult * 0.4 / 0.85, again))


## Хост: лечение умением с учётом формы.
static func heal(skills, caster: int, pid: int, amount: int, form: String) -> void:
	if form != "regen":
		skills._heal(pid, amount, true, caster)
		if form == "shield":
			top_up(skills, pid, amount * 0.25, 0.15)
		return
	skills._heal(pid, roundi(amount * 0.75), true, caster)
	var tick := maxi(1, roundi(amount * 0.1))
	for i in 5:
		skills.get_tree().create_timer(i + 1.0).timeout.connect(func():
			if skills.host.players.has(pid) and skills.host.players.has(caster):
				skills._heal(pid, tick, true, caster))


## Щит до предела от здоровья: повторное применение обновляет, а не копит.
static func top_up(skills, pid: int, amount: float, limit: float) -> void:
	var p: Dictionary = skills.host.players[pid]
	var gain := mini(floori(amount), floori(float(p.max_hp) * limit) - int(p.get("shield", 0)))
	if int(p.hp) > 0 and gain > 0:
		skills.host.gifts.shield(pid, gain)
