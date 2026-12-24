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
const Crypt=preload("res://scripts/crypt_roles.gd")
const LEVELS := {"founder": 24, "furnace_machine": 24, "boss_severin": 26, "griffin": 22, "stone_bird": 22, "boss_stormbird": 24, "drowned": 19, "jellyfish": 20, "boss_choir": 22, "scorpion": 17, "glass_double": 18, "boss_mirror": 20, "shield_bandit": 15, "bow_bandit": 15, "boss_ataman": 17, "leech": 14, "bogman": 15, "boss_bog_mother": 16, "mushroomer": 6, "firefly": 7, "boss_pike": 7, "boss_mushroom": 8, "crab": 5, "water_snake": 6, "looter": 3, "ember_dog": 4, "arsonist": 3, "slime": 1, "wasp": 2, "boar": 4, "wolf": 6, "spider": 6, "bear": 8, "bat": 9, "undead": 10, "golem": 12, "shade": 6}
const HP_PER_LEVEL := 0.30          # здоровье врага +30% за уровень сверх первого
const DMG_PER_LEVEL := 0.20         # урон +20% за уровень
const DMG_BASE := 1.5               # звери бьют ощутимо: слизень 1 ур. ~8, волк 6 ур. ~30 (было: урон почти съедала броня)
const HP_BASE := 2.2                # все обычные враги крепче, чем были (кроме боссов шахты — у них своя механика)
const XP_PER_LEVEL := 0.25
const LEADER_HP := 4.5              # вожак лагеря крепче обычного зверя во столько раз
const BOSS_PER_HERO := 0.6          # каждый следующий участник боя добавляет боссу 60% здоровья
const GREY_GAP := 4                 # враг на 4+ уровня слабее героя — почти без опыта
# секунд замаха перед ударом
const WINDUP := {"founder": 0.55, "furnace_machine": 0.6, "boss_severin": 0.6, "griffin": 0.5, "stone_bird": 0.55, "boss_stormbird": 0.6, "drowned": 0.6, "jellyfish": 0.5, "boss_choir": 0.6, "scorpion": 0.5, "glass_double": 0.5, "boss_mirror": 0.55, "shield_bandit": 0.6, "bow_bandit": 0.55, "boss_ataman": 0.5, "leech": 0.5, "bogman": 0.7, "boss_bog_mother": 0.6, "slime": 0.68, "wasp": 0.42, "boar": 0.6, "wolf": 0.35, "spider": 0.65, "bear": 0.75, "bat": 0.5,
	"undead": 0.5, "golem": 0.8, "looter": 0.45, "ember_dog": 0.38, "arsonist": 0.6, "mushroomer": 0.55, "firefly": 0.55, "boss_pike": 0.55, "boss_mushroom": 0.55, "crab": 0.55, "water_snake": 0.4}
# [шанс уклониться, шанс блока, доля урона в блоке]
const EVADE := {"founder": [0.05, 0.15, 0.5], "furnace_machine": [0.0, 0.2, 0.3], "boss_severin": [0.05, 0.15, 0.5], "griffin": [0.14, 0.0, 1.0], "stone_bird": [0.0, 0.3, 0.35], "boss_stormbird": [0.1, 0.08, 0.5], "drowned": [0.0, 0.2, 0.4], "jellyfish": [0.14, 0.0, 1.0], "boss_choir": [0.0, 0.12, 0.5], "scorpion": [0.0, 0.25, 0.4], "glass_double": [0.16, 0.0, 1.0], "boss_mirror": [0.12, 0.1, 0.5], "shield_bandit": [0.0, 0.3, 0.4], "bow_bandit": [0.14, 0.0, 1.0], "boss_ataman": [0.1, 0.15, 0.5], "leech": [0.1, 0.0, 1.0], "bogman": [0.0, 0.2, 0.4], "boss_bog_mother": [0.0, 0.15, 0.5], "wolf": [0.15, 0.0, 1.0], "boar": [0.0, 0.25, 0.35], "spider": [0.12, 0.0, 1.0], "bat": [0.22, 0.0, 1.0],
	"wasp": [0.18, 0.0, 1.0], "bear": [0.0, 0.2, 0.4], "undead": [0.08, 0.1, 0.5], "golem": [0.0, 0.15, 0.5],
	"looter": [0.08, 0.1, 0.5], "ember_dog": [0.14, 0.0, 1.0], "arsonist": [0.0, 0.1, 0.5], "mushroomer": [0.0, 0.2, 0.4], "firefly": [0.0, 0.2, 0.4], "boss_pike": [0.0, 0.2, 0.4], "boss_mushroom": [0.0, 0.2, 0.4], "crab": [0.0, 0.2, 0.4], "water_snake": [0.16, 0.0, 1.0]}
# выпад на ударе: на сколько шагов зверь прыгает к точке удара (к упреждённому месту героя)
const LUNGE := {"wolf":72.0}
const Patterns=preload("res://scripts/field_patterns.gd")
const Sites=preload("res://scripts/adventure_sites.gd")
const HIT_RADIUS := 30.0            # насколько близко к зверю после выпада надо быть, чтобы получить удар
const LEAD_MAX := 110.0            # дальше этого бег героя не упреждают: по прямой убежать можно
const SAMPLE_MS := 90              # как часто замеряется бег
const RUN_MAX := 330.0             # быстрее — это рывок или перенос, а не бег
const TURN_MAX := 9.0              # рад/с: резче — это разворот, а не круг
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
	e.max_hp = int(base * (1.0 + HP_PER_LEVEL * (int(e.level) - 1)) * (LEADER_HP * (1.25 if World.bell == "smash" else 1.0) if e.has("leader") else 1.0))
	e.hp = e.max_hp


## Герой вступил в бой с боссом. Со второго участника босс становится крепче, доля здоровья сохраняется.
func join_boss(e: Dictionary, hid: String) -> void:
	var party: Dictionary = e.get_or_add("contributors", {})
	if party.has(hid):
		return
	party[hid] = true
	if party.size() > 1 and e.has("hp"):
		_boss_hp(e, party.size())


func _boss_hp(e: Dictionary, heroes: int) -> void:
	var base: int = e.get_or_add("solo_hp", int(e.max_hp))
	var part := float(e.hp) / maxf(1.0, float(e.max_hp))
	e.max_hp = roundi(base * (1.0 + BOSS_PER_HERO * (heroes - 1)))
	e.hp = maxi(1, roundi(part * e.max_hp))
	host._all("c_enemy_elite", [e.id, e.hp, e.max_hp, false])


func dmg_mult(e: Dictionary) -> float:
	if not LEVELS.has(e.kind):
		return 1.0
	return DMG_BASE * (1.0 + DMG_PER_LEVEL * (int(e.get("level", 1)) - 1))


## Опыт за врага с учётом его уровня и разницы с героем.
func xp_for(e: Dictionary, base: int, hero_level: int) -> int:
	var lvl := int(e.get("level", 1))
	var amount := float(base) * (1.0 + XP_PER_LEVEL * (lvl - 1)) * (4.0 if e.get("leader", "") != "" else 1.0)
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


## Вызов танка: враги в радиусе бьют только его, пока держится защита.
func taunt(pid: int, radius: float, seconds: float) -> void:
	var p: Dictionary = host.players[pid]
	var world = Engine.get_main_loop().root.get_node("World")
	for e in host.enemies.values():
		if e.pos.distance_to(p.pos) <= radius and world.region_at(e.pos) == world.region_at(p.pos):
			e.taunt = [pid, host.gifts.now() + int(seconds * 1000.0)]
			provoked(e, pid)
	host._all("c_world_pulse", [p.pos, radius, Color(1.0, 0.55, 0.3)])


func aggro_range(e: Dictionary, base: float) -> float:
	var r := base if e.kind in preload("res://scripts/boss_kinds.gd").FULL else minf(base, AGGRO_MAX)
	return r * (2.2 if int(e.get("alert_until", 0)) > now() else 1.0)   # ударенный зверь гонится далеко


## Без цели и без тревоги зверь залечивает раны (15% в секунду): «ткнул и убежал» не работает.
func regen(e: Dictionary, delta: float) -> void:
	if int(e.hp) >= int(e.max_hp) or int(e.get("alert_until", 0)) > now() or e.kind in ["shell", "ringer"]:
		return
	e._regen = float(e.get("_regen", 0.0)) + float(e.max_hp) * 0.15 * delta
	if e._regen >= 1.0:
		e.hp = mini(int(e.max_hp), int(e.hp) + int(e._regen))
		e._regen = fmod(e._regen, 1.0)
		if int(e.hp) >= int(e.max_hp) and e.has("contributors"):   # босс отдохнул: следующий бой считается заново
			e.erase("contributors")
			if e.has("solo_hp"):
				_boss_hp(e, 1)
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

## Прогноз использует те же столкновения, что и фактический выпад.
func landing(e: Dictionary, stats: Dictionary, aim: Vector2) -> Vector2:
	var probe := {"pos": e.pos, "home": e.get("home",e.pos), "held_until": e.get("held_until", 0)}
	var jump := minf(float(LUNGE.get(e.kind,24.0)),maxf(0.0,e.pos.distance_to(aim)-float(stats.radius)*0.6))
	var steps := ceili(jump / 6.0)
	var dir: Vector2 = e.pos.direction_to(aim)
	for i in steps:
		host._step(probe,dir*(jump/steps),stats)
	return probe.pos


# Stop at the last clear point. A slide along a wall would cut a corner in flight.
func hop_target(e:Dictionary, stats:Dictionary, aim:Vector2)->Vector2:
	var start:Vector2=e.pos
	var travel:Vector2=(aim-start).limit_length(Patterns.HOP_RANGE)
	var steps:=ceili(travel.length()/3.0)
	var probe:={"pos":start,"home":e.get("home",start),"held_until":e.get("held_until",0)}
	for i in steps:
		var last:Vector2=probe.pos
		host._step(probe,travel/steps,stats)
		if probe.pos.distance_to(start+travel*(float(i+1)/steps))>0.01:return last
	return probe.pos


func cancel(e: Dictionary) -> void:
	if e.has("move"):
		host.moves.cancel(e)
	if e.has("windup"):
		e.erase("windup")
		host._all("c_enemy_windup",[e.id,0.0,e.pos,"cancel"])
	e.erase("charge")


func resolve_area(e:Dictionary,stats:Dictionary,w:Dictionary,power:float):
	var world=Engine.get_main_loop().root.get_node("World")
	var melee:bool=w.mode in ["claw","slam","cut","sting"]
	var amount:=maxi(1,roundi(float(stats.dmg)*power))
	var struck:=false
	for id in host.players.keys():
		var hero:Dictionary=host.players.get(id,{})
		if hero.get("hp",0)<=0 or not Patterns.hits(w.mode,e.pos,w.point,hero.pos):continue
		if Sites.is_safe(world,hero.pos) or world.region_at(hero.pos)!=world.region_at(e.pos):continue
		struck=true
		host._hurt_player(id,amount,e.id,"melee" if melee else "ranged")
		if not host.enemies.has(e.id):break
	if struck:counts.strike+=1
	else:counts.miss+=1


## Шаг боя рядом с целью. true — бой обработан здесь (замах, таран, отступление), движение не нужно.
func tick(eid: int, pid: int, stats: Dictionary, delta: float, distance: float, reach: float, power: float) -> bool:
	var e: Dictionary = host.enemies[eid]
	var p: Dictionary = host.players[pid]
	var home: Vector2 = e.get("home", e.pos)
	if e.kind != "golem" and e.pos.distance_to(home) > float(e.get("leash", minf(LEASH, float(e.get("roam", LEASH)) + 95.0))):     # поводок: назад и лечиться
		e.leash_until = now() + 3500
		cancel(e)
		e.hp = e.max_hp
		host._all("c_enemy_hit", [eid, e.hp, 0, false])
		return true
	if e.has("charge"):                                  # таран кабана
		var c: Dictionary = e.charge
		var was: Vector2 = e.pos
		host._step(e, c.dir * float(stats.speed) * CHARGE_SPEED * delta, stats)
		if host.get("moves") and delta > 0.0 and (e.pos - was).dot(c.dir) < float(stats.speed) * CHARGE_SPEED * delta * 0.3:
			e.erase("charge")                            # врезался в дерево: оглушён, потом злится
			e.stun_until = now() + 1300
			e.haste_until = now() + 6000
			host._all("c_world_pulse", [e.pos, 30.0, Color(0.8, 0.72, 0.5)])
			return true
		if e.pos.distance_to(p.pos) <= float(stats.radius) + 10.0 and not c.get("hit", false):
			c.hit = true
			host._hurt_player(pid, maxi(1, roundi(float(stats.dmg) * power * 1.3)), eid, "melee")
		if now() >= int(c.until):
			e.erase("charge")
		return true
	if e.kind in FLEE and not e.get("fled", false) and float(e.hp) < float(e.max_hp) * 0.25:
		cancel(e)
		e.fled = true                                    # раненый зверь уходит
		e.flee_until = now() + 2200
	if int(e.get("flee_until", 0)) > now():
		host._step(e, (e.pos - p.pos).normalized() * float(stats.speed) * 1.1 * delta, stats)
		return true
	if e.has("move"):
		return host.moves.tick(e)
	if e.has("windup"):
		var w: Dictionary = e.windup
		if w.get("mode","")=="burst":
			var progress:=1.0-maxi(0,int(w.at)-now())/float(w.duration)
			e.pos=Vector2(w.origin).lerp(w.point,Patterns.flight(progress))
		if now() < int(w.at):
			return true                                  # стоит, замахнувшись
		e.erase("windup")
		if e.kind == "boar":
			e.cd = float(stats.cooldown)
			e.charge = {"dir": (w.point - e.pos).normalized(), "until": now() + int(CHARGE_TIME * 1000.0)}
			return true
		if w.get("mode","") in Patterns.REACH:
			if w.mode=="burst":e.pos=w.point
			var slow:=float(e.get("slow_factor",0.5)) if int(e.get("slow_until",0))>now() else 1.0
			e.cd=float(stats.cooldown)/maxf(0.1,slow)
			if e.kind=="golem":e.outer=w.mode=="slam"
			e.recover_until=now()+int({"bear":380,"golem":480,"slime":300}.get(e.kind,160))
			if e.kind=="wasp":e.retreat=e.recover_until+290
			resolve_area(e,stats,w,power)
			return true
		if not w.ranged:                                 # выпад в упреждённую точку: кружить бесполезно
			e.pos = landing(e,stats,w.point)
			var close: bool = e.pos.distance_to(p.pos) <= float(stats.radius) + HIT_RADIUS
			if not close:
				e.cd = float(stats.cooldown)
				host._all("c_enemy_miss", [eid])       # ушёл рывком или сменил направление — промах
				counts.miss += 1
				return true
		e.strike_now = w
		counts.strike += 1
		return false                                     # удар: выполнит engage()
	if now()<int(e.get("recover_until",0)):return true
	if e.kind=="wasp" and now()<int(e.get("retreat",0)):
		host._step(e,p.pos.direction_to(e.pos)*float(stats.speed)*delta,stats)
		return true
	velocity(p)
	if e.cd <= 0.0 and host.get("moves") and host.moves.try_start(e, pid, stats, distance, power):
		return true
	var mode:=Patterns.mode(e,distance)
	var threshold:=Patterns.trigger(mode) if mode in Patterns.REACH else reach+float(LUNGE.get(e.kind,0.0))*0.6
	if distance<=threshold and e.cd<=0.0:
		var dur := float(Crypt.WINDUP.get(e.get("role",""),WINDUP.get(e.kind,0.4))) * (0.8 if e.get("elite", false) else 1.0)
		var ranged:=mode=="projectile"
		var fly:float=distance/host.shots.ENEMY_SPEED if ranged and host.get("shots") else 0.0   # сгусток ещё летит
		var aim:Vector2=predict(p,dur+fly)
		if aim.is_equal_approx(e.pos) and mode!="web":aim=e.pos+Vector2.RIGHT
		e.windup={"at":now()+int(dur*1000.0),"point":aim,"ranged":ranged,"mode":mode}
		if mode=="burst":
			e.windup.origin=e.pos
			e.windup.duration=int(dur*1000.0)
			aim=hop_target(e,stats,aim)
			e.windup.point=aim
		var mark := aim
		if mode=="melee":
			mark=landing(e,stats,aim)
		elif mode=="charge":
			mark=e.pos+e.pos.direction_to(aim)*float(stats.speed)*CHARGE_SPEED*CHARGE_TIME
		host._all("c_enemy_windup", [eid,dur,mark,mode])
		counts.windup += 1
		return true
	return false


## Замер бега каждого героя: каждый кадр, а не только на замахе (зовёт enemy_moves.update).
func track() -> void:
	for p in host.players.values():
		if p.has("pos"):
			velocity(p)


## Скорость героя по его последним позициям (работает и для хоста, и для гостей).
## Рывок и перенос — не бег: такой замер пропускаем, иначе рывок обманывал бы врагов сам собой.
func velocity(p: Dictionary) -> Vector2:
	var t := now()
	var dt := t - int(p.get("_vt", 0))
	if dt >= SAMPLE_MS:
		var was: Vector2 = p.get("_vel", Vector2.ZERO)
		var v: Vector2 = (p.pos - Vector2(p.get("_vp", p.pos))) / (dt / 1000.0)
		if v.length() <= RUN_MAX:
			var turn := 0.0
			var raw: Vector2 = p.get("_vraw", Vector2.ZERO)       # поворот — между соседними замерами, а не от сглаженного
			if raw.length() > 30.0 and v.length() > 30.0:
				turn = raw.angle_to(v) / (dt / 1000.0)
			p._vraw = v
			if absf(turn) > TURN_MAX:                         # развернулся: прежний круг больше не считается
				turn = 0.0
				p._turn = 0.0
				was = v
			p._turn = lerpf(float(p.get("_turn", 0.0)), turn, 0.5)
			p._vel = was.lerp(v, 0.6)
		p._vp = p.pos
		p._vt = t
	return p.get("_vel", Vector2.ZERO)


## Упреждение: где герой будет через замах, если продолжит бежать так же — прямо или по кругу.
## Сменил направление после начала замаха — удар уйдёт мимо.
func predict(p: Dictionary, dur: float) -> Vector2:
	var v := velocity(p)
	var turn := float(p.get("_turn", 0.0))
	var t := dur + 0.04
	var go := v * t
	if absf(turn) > 0.3:
		v = v.rotated(turn * 0.11)                            # сглаженный замер отстаёт от круга
		var a := turn * t
		go = (v * sin(a) + v.rotated(PI / 2.0) * (1.0 - cos(a))) / turn
	return p.pos + go.limit_length(LEAD_MAX)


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
