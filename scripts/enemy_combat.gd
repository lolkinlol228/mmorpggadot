extends RefCounted
## Хост: как враги дерутся, чтобы бой был вызовом, а не «две тычки».
## - Уровни: у каждого вида свой уровень (±1), вожак +2. Здоровье и урон растут с уровнем.
##   Опыт за врага растёт с его уровнем и падает, если он намного слабее героя.
## - Замах: перед ударом враг замирает и подсвечивается (WINDUP), потом бьёт. Ушёл рывком,
##   отошёл или парировал — промах. Кабан после замаха таранит по прямой.
## - Уклонение и блок: звери иногда уворачиваются или принимают удар на шкуру (EVADE).
## - Стая: ударил одного — поднимаются все из его лагеря рядом. Раненые волки и кабаны отступают.
## - Поводок: далеко от своего лагеря враг бросает погоню, уходит домой и лечится.

# уровни по зонам: Тихие луга (у города) 1–4 — для новичков, Волчий лес 5–8, Пещера эха 9–10, голем 12
const LEVELS := {"slime": 1, "wasp": 2, "boar": 4, "wolf": 6, "spider": 6, "bear": 8, "bat": 9, "undead": 10, "golem": 12}
const HP_PER_LEVEL := 0.30          # здоровье врага +30% за уровень сверх первого
const DMG_PER_LEVEL := 0.20         # урон +20% за уровень
const DMG_BASE := 1.5               # звери бьют ощутимо: слизень 1 ур. ~8, волк 6 ур. ~30 (было: урон почти съедала броня)
const HP_BASE := 2.2                # все обычные враги крепче, чем были (кроме боссов шахты — у них своя механика)
const XP_PER_LEVEL := 0.25
const GREY_GAP := 4                 # враг на 4+ уровня слабее героя — почти без опыта
# секунд замаха перед ударом
const WINDUP := {"slime": 0.5, "wasp": 0.35, "boar": 0.6, "wolf": 0.35, "spider": 0.45, "bear": 0.75, "bat": 0.3,
	"undead": 0.5, "golem": 0.8}
# [шанс уклониться, шанс блока, доля урона в блоке]
const EVADE := {"wolf": [0.15, 0.0, 1.0], "boar": [0.0, 0.25, 0.35], "spider": [0.12, 0.0, 1.0], "bat": [0.22, 0.0, 1.0],
	"wasp": [0.18, 0.0, 1.0], "bear": [0.0, 0.2, 0.4], "undead": [0.08, 0.1, 0.5], "golem": [0.0, 0.15, 0.5]}
# выпад на ударе: на сколько шагов зверь прыгает к точке удара (к упреждённому месту героя)
const LUNGE := {"wolf": 72.0, "bear": 46.0, "slime": 58.0, "spider": 52.0, "undead": 36.0, "wasp": 60.0, "bat": 60.0, "golem": 30.0}
const HIT_RADIUS := 30.0            # насколько близко к зверю после выпада надо быть, чтобы получить удар
const LEAD := 1.0                  # насколько зверь упреждает бег героя (1 — идеально)
const AGGRO_MAX := 180.0            # дальше этого обычный зверь героя не замечает
const FLEE := ["wolf", "boar", "spider"]   # уходят при малом здоровье, потом возвращаются
const PACK_RADIUS := 200.0
const LEASH := 520.0                # дальше этого от дома погоня бросается
const CHARGE_SPEED := 3.2
const CHARGE_TIME := 0.35

var host
var counts := {"windup": 0, "miss": 0, "strike": 0}   # для автотеста баланса


func now() -> int:
	return Time.get_ticks_msec()


func level_of(kind: String) -> int:
	return int(LEVELS.get(kind, 1))


## При появлении: уровень и здоровье по уровню. Вожак лагеря получит +2 уровня позже (leader()).
func setup(e: Dictionary, level := 0) -> void:
	if not LEVELS.has(e.kind):
		e.level = int({"shell": 11, "ringer": 11, "warden": 13}.get(e.kind, 1))
		return
	e.level = level if level > 0 else maxi(1, level_of(e.kind) + randi_range(-1, 1))
	_scale_hp(e)


func leader(e: Dictionary) -> void:
	if LEVELS.has(e.kind):
		e.level = int(e.get("level", 1)) + 2
		_scale_hp(e)


func _scale_hp(e: Dictionary) -> void:
	var base := float(Items.ENEMIES[e.kind].hp) * (1.0 if e.kind == "golem" else HP_BASE)
	e.max_hp = int(base * (1.0 + HP_PER_LEVEL * (int(e.level) - 1)) * (3.0 if e.has("leader") else 1.0))
	e.hp = e.max_hp


func dmg_mult(e: Dictionary) -> float:
	if not LEVELS.has(e.kind):
		return 1.0
	return DMG_BASE * (1.0 + DMG_PER_LEVEL * (int(e.get("level", 1)) - 1))


## Опыт за врага с учётом его уровня и разницы с героем.
func xp_for(e: Dictionary, base: int, hero_level: int) -> int:
	var lvl := int(e.get("level", 1))
	var amount := float(base) * (1.0 + XP_PER_LEVEL * (lvl - 1)) * (3.0 if e.get("leader", "") != "" else 1.0)
	var gap := hero_level - lvl
	if gap >= GREY_GAP:
		amount *= 0.1
	elif gap > 1:
		amount *= 1.0 - 0.2 * (gap - 1)
	return maxi(1, int(amount))


# ---------- защита врага ----------

## Уклонение / блок. Возвращает множитель урона: 0 — увернулся, <1 — блок, 1 — попал.
## Удар со спины (враг смотрит на другого) блокировать нельзя.
func defend(e: Dictionary, pid: int, skill: bool) -> float:
	var ev: Array = EVADE.get(e.kind, [])
	if ev.is_empty() or int(e.get("stun_until", 0)) > now() or e.has("windup"):
		return 1.0                                    # оглушённый и замахнувшийся не защищаются — окно для удара
	var dodge := float(ev[0]) * (0.5 if skill else 1.0)
	if randf() < dodge:
		host._all("c_enemy_evade", [e.id, "dodge"])
		var side := Vector2.from_angle(randf() * TAU) * 14.0  # отскок вбок
		host._step(e, side, Items.ENEMIES[e.kind])
		return 0.0
	if randf() < float(ev[1]) and int(e.get("target", -1)) == pid:
		host._all("c_enemy_evade", [e.id, "block"])
		return float(ev[2])
	return 1.0


## Удар по врагу будит его стаю и запоминает обидчика.
func provoked(e: Dictionary, pid: int) -> void:
	e.target = pid
	e.alert_until = now() + 8000
	var camp := int(e.get("camp", -1))
	for o in host.enemies.values():                     # поднимается только свой лагерь, а не весь лес
		if o != e and camp != -1 and int(o.get("camp", -1)) == camp and o.pos.distance_to(e.pos) <= PACK_RADIUS:
			o.alert_until = now() + 8000
			o.target = pid


func aggro_range(e: Dictionary, base: float) -> float:
	var r := base if e.kind in ["golem", "warden"] else minf(base, AGGRO_MAX)
	return r * (2.2 if int(e.get("alert_until", 0)) > now() else 1.0)   # ударенный зверь гонится далеко


## Без цели и без тревоги зверь залечивает раны (15% в секунду): «ткнул и убежал» не работает.
func regen(e: Dictionary, delta: float) -> void:
	if int(e.hp) >= int(e.max_hp) or int(e.get("alert_until", 0)) > now() or e.kind in ["shell", "ringer", "warden"]:
		return
	e._regen = float(e.get("_regen", 0.0)) + float(e.max_hp) * 0.15 * delta
	if e._regen >= 1.0:
		e.hp = mini(int(e.max_hp), int(e.hp) + int(e._regen))
		e._regen = fmod(e._regen, 1.0)
		if now() - int(e.get("_regen_sent", 0)) > 400:
			e._regen_sent = now()
			host._all("c_enemy_hit", [e.id, e.hp, 0, false])


## Враг бросил погоню (поводок) — не берёт цели, пока не вернётся домой.
func leashed(e: Dictionary) -> bool:
	if not e.has("leash_until"):
		return false
	if int(e.leash_until) > now() or e.pos.distance_to(e.home) > float(e.get("roam", 150.0)):
		return true
	e.erase("leash_until")
	return false


# ---------- атака ----------

## Шаг боя рядом с целью. true — бой обработан здесь (замах, таран, отступление), движение не нужно.
func tick(eid: int, pid: int, stats: Dictionary, delta: float, distance: float, reach: float, power: float) -> bool:
	var e: Dictionary = host.enemies[eid]
	var p: Dictionary = host.players[pid]
	var home: Vector2 = e.get("home", e.pos)
	if e.kind != "golem" and e.pos.distance_to(home) > minf(LEASH, float(e.get("roam", LEASH)) + 95.0):     # поводок: назад и лечиться
		e.leash_until = now() + 3500
		e.erase("charge")
		e.erase("windup")
		e.hp = e.max_hp
		host._all("c_enemy_hit", [eid, e.hp, 0, false])
		return true
	if e.has("charge"):                                  # таран кабана
		var c: Dictionary = e.charge
		host._step(e, c.dir * float(stats.speed) * CHARGE_SPEED * delta, stats)
		if e.pos.distance_to(p.pos) <= float(stats.radius) + 10.0 and not c.get("hit", false):
			c.hit = true
			host._hurt_player(pid, maxi(1, roundi(float(stats.dmg) * power * 1.3)), eid, "melee")
		if now() >= int(c.until):
			e.erase("charge")
		return true
	if e.kind in FLEE and not e.get("fled", false) and float(e.hp) < float(e.max_hp) * 0.25:
		e.fled = true                                    # раненый зверь уходит
		e.flee_until = now() + 2200
	if int(e.get("flee_until", 0)) > now():
		host._step(e, (e.pos - p.pos).normalized() * float(stats.speed) * 1.1 * delta, stats)
		return true
	if e.has("windup"):
		var w: Dictionary = e.windup
		if now() < int(w.at):
			return true                                  # стоит, замахнувшись
		e.erase("windup")
		if e.kind == "boar":
			e.cd = float(stats.cooldown)
			e.charge = {"dir": (w.point - e.pos).normalized(), "until": now() + int(CHARGE_TIME * 1000.0)}
			return true
		if not w.ranged:                                 # выпад в упреждённую точку: кружить бесполезно
			var to: Vector2 = w.point
			var jump := minf(float(LUNGE.get(e.kind, 24.0)), maxf(0.0, e.pos.distance_to(to) - float(stats.radius) * 0.6))
			var dir: Vector2 = (to - e.pos).normalized()
			var steps := int(ceil(jump / 6.0))
			for i in steps:
				host._step(e, dir * (jump / float(maxi(1, steps))), stats)
			var close: bool = e.pos.distance_to(p.pos) <= float(stats.radius) + HIT_RADIUS
			if not close:
				e.cd = float(stats.cooldown)
				host._all("c_enemy_miss", [eid])       # ушёл рывком или сменил направление — промах
				counts.miss += 1
				return true
		e.strike_now = true
		counts.strike += 1
		return false                                     # удар: выполнит engage()
	velocity(p)
	if distance <= reach + float(LUNGE.get(e.kind, 0.0)) * 0.6 and e.cd <= 0.0:   # замахивается уже издали — выпад дотянется
		var dur := float(WINDUP.get(e.kind, 0.4)) * (0.8 if e.get("elite", false) else 1.0)
		var ranged: bool = distance > float(stats.radius) + 20.0 and e.kind in ["undead", "spider"]
		var aim: Vector2 = p.pos if ranged else predict(p, dur)   # куда герой прибежит к концу замаха
		e.windup = {"at": now() + int(dur * 1000.0), "point": aim, "ranged": ranged}
		host._all("c_enemy_windup", [eid, dur, aim])     # красная метка — там, куда придёт удар
		counts.windup += 1
		return true
	return false


## Скорость героя по его последним позициям (работает и для хоста, и для гостей).
func velocity(p: Dictionary) -> Vector2:
	var t := now()
	var dt := t - int(p.get("_vt", 0))
	if dt >= 60:
		var v: Vector2 = (p.pos - Vector2(p.get("_vp", p.pos))) / (dt / 1000.0)
		p._vel = Vector2(p.get("_vel", Vector2.ZERO)).lerp(v.limit_length(400.0), 0.6)
		p._vp = p.pos
		p._vt = t
	return p.get("_vel", Vector2.ZERO)


## Упреждение: где герой будет через замах, если продолжит бежать так же.
func predict(p: Dictionary, dur: float) -> Vector2:
	return p.pos + (velocity(p) * (dur + 0.1) * LEAD).limit_length(110.0)


## Волки заходят с боков: точка цели сдвинута вбок в зависимости от номера волка.
func approach_point(e: Dictionary, point: Vector2) -> Vector2:
	if e.kind != "wolf" or e.pos.distance_to(point) < 50.0:
		return point
	var side := 1.0 if int(e.id) % 2 == 0 else -1.0
	return point + (point - e.pos).normalized().orthogonal() * 34.0 * side


## Сплеш: чем больше врагов задето одним ударом, тем меньше урон каждому.
## Базовая атака режется сильнее, чем умения по площади (у мага это основа класса).
static func splash_mult(n: int, skill: bool) -> float:
	if n <= 1:
		return 1.0
	return 1.0 / (1.0 + (0.15 if skill else 0.6) * (n - 1))
