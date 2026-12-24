extends RefCounted
## Хост: чужие приёмы (данные — sixth.gd, картина — sixth_fx.gd). Урон идёт через strike и hit_enemy, как у всех умений.
## Цена, которая длится (ноги в камне, открытая спина, медленный шаг), лежит в p.buffs под именем приёма: клиент получает её
## вместе с усилениями и считает движение так же, а на панели видно, сколько осталось.

const Sixth := preload("res://scripts/sixth.gd")
const Worn := preload("res://scripts/relic_worn.gd")
const Combat := preload("res://scripts/enemy_combat.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
const Cross := preload("res://scripts/crossroads.gd")
const COPY := ["strike", "bolt", "multi", "heal"]   # что умеет повторить двойник
const HEAVY := ["shell", "ringer", "warden", "shade"]   # стражи шахты и Тень двигаются по своим правилам
const STUCK := ["egg", "image"]
const STEP := 4.0
const FRONT := 26.0                  # куда кнут притягивает врага
const GREY := Color(0.8, 0.8, 0.85)

var skills                           # host_skills.gd
var later: Array = []                # [когда, герой, локация, что сделать]
var circles := {}                    # герой -> поющий круг
var strips := {}                     # герой -> полоса металла


func _p(pid: int) -> Dictionary:
	return skills.host.players.get(pid, {})


## Герой применил умение: Зеркальный и двойник запоминают последнее своё, а не перенятое.
func used(p: Dictionary, id: String) -> void:
	if Rules.common_skill(id):
		p.last_skill = id
		if Rules.SKILLS[id].kind in COPY:
			p._copy = id


## Что сейчас повторит двойник; умение должно быть в руках, а не в запасном наборе.
func copied(p: Dictionary) -> String:
	var id := str(p.get("_copy", ""))
	return id if id in Rules.class_skills(p) else ""


## Отказ до оплаты: ни ресурс, ни перезарядка, ни счёт применений не тратятся.
func refuse(pid: int, p: Dictionary, id: String) -> bool:
	var sk: Dictionary = Rules.SKILLS[id]
	var why := ""
	if sk.kind == "blink" and held(p):
		why = "Ноги ещё в камне."
	elif id == "own_mirror" and copied(p) == "":
		why = "Повторять пока нечего: сначала ударь другим умением."
	elif id == "own_severin" and int(p.hp) <= blood(p) + (Rules.skill_cost(p, id) if Rules.pays_hp(p) else 0):
		why = "Не хватает здоровья."
	if why == "":
		return false
	skills.host._to(pid, "c_announce", [why, GREY])
	skills.host._send_self(pid)                              # клиент уже показал перезарядку: возвращаем настоящую
	return true


func blood(p: Dictionary) -> int:
	return ceili(float(p.max_hp) * float(Sixth.SKILLS.own_severin.blood))


## Ноги в камне: ни шагу, ни рывка.
func held(p: Dictionary) -> bool:
	return skills.has_buff(p, "own_golem")


## Удар врага по герою, который только что взмахнул кнутом.
func hurt(p: Dictionary, eid: int) -> float:
	return 1.0 + float(Sixth.SKILLS.own_ataman.hurt) if eid >= 0 and skills.has_buff(p, "own_ataman") else 1.0


func _mark(p: Dictionary, id: String, seconds: float) -> void:
	p.buffs[id] = skills.now_ms() + int(seconds * 1000.0)


func _show(pid: int, id: String, at: Vector2, to: Vector2, ids: Array = []) -> void:
	skills.host._all("c_sixth", [pid, id, at, to, ids])


## Повтор от дара бесплатный: крови не берёт, а двойник второй раз не выходит.
func cast(pid: int, id: String, dir: Vector2, aim: Vector2, repeat: bool) -> void:
	var p := _p(pid)
	var sk: Dictionary = Rules.SKILLS[id]
	var power := Rules.rank_power(p, id)
	match str(sk.own):
		"golem": _golem(pid, p, sk, dir, aim, power)
		"ataman": _ataman(pid, p, sk, dir, power)
		"mirror":
			if not repeat:
				_mirror(pid, p, sk, dir, aim, power)
		"choir": _choir(pid, p, sk, power)
		"storm": _storm(pid, p, sk, dir, power)
		"severin": _severin(pid, p, sk, dir, power, repeat)


# ---------- время ----------

func tick(now: int) -> void:
	for row in later.duplicate():
		if now >= int(row[0]):
			later.erase(row)
			if _there(row[1], row[2]):
				row[3].call()
	for pid in circles.keys():
		_sing(pid, circles[pid], now)
	for pid in strips.keys():
		_burn(pid, strips[pid], now)


## Герой жив и всё ещё в той же локации.
func _there(pid: int, region: String) -> bool:
	var p := _p(pid)
	return int(p.get("hp", 0)) > 0 and World.region_at(p.pos) == region


# ---------- кого задело ----------

## Живые враги рядом с героем, ближние первыми. Чужих наёмников в круге не видно.
func _near(pid: int, at: Vector2, radius: float) -> Array:
	return Worn.near(skills.host, at, radius).filter(func(eid): return int(skills.host.enemies[eid].get("bout", pid)) == pid)


## Враги на отрезке from–to шириной wide.
func _on_line(pid: int, from: Vector2, to: Vector2, wide: float) -> Array:
	return _near(pid, from, from.distance_to(to) + wide + 40.0).filter(func(eid):
		var e: Dictionary = skills.host.enemies[eid]
		return e.pos.distance_to(Geometry2D.get_closest_point_to_segment(e.pos, from, to)) <= wide + float(Items.ENEMIES[e.kind].radius))


## Удар приёма по списку врагов и по сопернику в поединке. Возвращает тех, кого действительно достал.
func _hit(pid: int, ids: Array, mult: float, crit: float, foe := -1) -> Array:
	var n := ids.size() + int(foe != -1)
	var out := []
	for eid in ids:
		if not skills.host.enemies.has(eid):
			continue
		var opts := {"skill": true, "cast_weapon": skills.RelicSkills.weapon(_p(pid)), "splash": Combat.splash_mult(n, true)}
		skills.hit_enemy(pid, eid, mult, crit, opts)
		if opts.has("impact"):
			out.append(eid)
	if foe != -1:
		skills.host.land.riddles.cross.arena.hit(pid, foe, mult, crit)
	if n > 0 and Rules.res_kind(_p(pid)) == "rage":
		skills.add_res(_p(pid), skills.RAGE_PER_HIT)
	return out


## Соперник в поединке, если он стоит в нужном месте (по условию inside), или -1.
func _foe(pid: int, inside: Callable) -> int:
	var id: int = skills.host.land.riddles.cross.arena.foe(pid)
	return id if id != -1 and inside.call(skills.host.players[id].pos) else -1


func _heavy(e: Dictionary) -> bool:
	return Worn.tough(e) or e.kind in HEAVY


# ---------- движение ----------

func _void(at: Vector2) -> bool:
	return skills.host.land.riddles.sky.void_at(at)


## Точка, до которой доходит прямая: стена, перемычка шахты или край локации её обрывают.
func ray(from: Vector2, to: Vector2) -> Vector2:
	var at := from
	var steps := ceili(from.distance_to(to) / STEP)
	for i in steps:
		var next := from.lerp(to, (i + 1.0) / steps)
		if World.region_at(next) != World.region_at(from) or World.blocked(next, 2.0):
			break
		at = next
	return at


## Двигает врага к точке по шагам. Говорит, что остановило: "wall" — стена или край, "" — дошёл, "stop" — дальше нельзя
## (вода, город, поводок): со своей стоянки врага не уносят, иначе он бросил бы бой и вылечился.
func _slide(e: Dictionary, to: Vector2) -> String:
	if skills.now_ms() < int(e.get("held_until", 0)) or e.get("role", "") in STUCK:
		return "stop"
	var fly: bool = e.get("fly", false)
	var r := float(Items.ENEMIES[e.kind].radius) * 0.5
	var home: Vector2 = e.get("home", e.pos)
	var leash := float(e.get("leash", minf(Combat.LEASH, float(e.get("roam", Combat.LEASH)) + 95.0))) - 8.0
	var from: Vector2 = e.pos
	var steps := ceili(from.distance_to(to) / STEP)
	for i in steps:
		var next := from.lerp(to, (i + 1.0) / steps)
		if next.distance_to(home) > leash and next.distance_to(home) > e.pos.distance_to(home):
			return "stop"
		if World.region_at(next) != World.region_at(from) or (not fly and (World.blocked(next, r) or _void(next))) or (fly and not World.region_rect(from).grow(-14.0).has_point(next)):
			return "wall"
		if Sites.is_safe(World, next, 24.0) or (Sites.water(next) and not Sites.water(from) and not fly) or not skills.host.land.riddles.sunken.can_live(e.kind, next):
			return "stop"
		e.pos = next
	return ""


## Переносит героя по прямой. Стена, вода, пустота и верёвки круга останавливают.
func _carry(pid: int, to: Vector2) -> void:
	var p := _p(pid)
	var from: Vector2 = p.pos
	var at := from
	var fight: Dictionary = skills.host.land.riddles.cross.arena.fight
	var ring: bool = not fight.is_empty() and pid in fight.who
	var steps := ceili(from.distance_to(to) / STEP)
	for i in steps:
		var next := from.lerp(to, (i + 1.0) / steps)
		if World.region_at(next) != World.region_at(from) or World.blocked(next, 5.0) or _void(next) or (Sites.water(next) and not Sites.water(from)) or (ring and not Cross.in_ring(next, 8.0)):
			break
		at = next
	if at.distance_to(from) < 1.0:
		return
	p.pos = at
	p.moved_at = skills.now_ms()
	p.forced_from_until = p.moved_at + 250                       # пока клиент летит, его старые места не принимаем
	skills.host._to(pid, "c_hero_effect", ["shove", 0.2, at - from])


# ---------- приёмы ----------

func _golem(pid: int, p: Dictionary, sk: Dictionary, dir: Vector2, aim: Vector2, power: float) -> void:
	var at := Rules.skill_point(sk, p.pos, dir, aim)
	var r: float = float(sk.r) * skills.host.gifts.factor(pid, "aoe")
	_mark(p, "own_golem", float(sk.self_hold))
	_show(pid, "golem", at, Vector2(r, 0), _ringed(pid, at, r).filter(func(eid): return not _heavy(skills.host.enemies[eid])))
	later.append([skills.now_ms() + int(float(sk.delay) * 1000.0), pid, World.region_at(p.pos), func(): _lock(pid, sk, at, r, power)])


func _ringed(pid: int, at: Vector2, r: float) -> Array:
	return _near(pid, at, r + 40.0).filter(func(eid): return skills.host.enemies[eid].pos.distance_to(at) <= r + float(Items.ENEMIES[skills.host.enemies[eid].kind].radius))


## Камни встали: запертый враг не сходит с места, но достаёт тех, кто подошёл.
func _lock(pid: int, sk: Dictionary, at: Vector2, r: float, power: float) -> void:
	var inside := _ringed(pid, at, r)
	skills.strike(pid, at, float(sk.r), float(sk.mult) * power, float(sk.crit), {"skill": true, "cast_weapon": skills.RelicSkills.weapon(_p(pid))})
	for eid in inside:
		var e: Dictionary = skills.host.enemies.get(eid, {})
		if e.is_empty():
			continue
		if _heavy(e):
			Worn.slow(e, float(sk.hold), skills.now_ms())
			continue
		if e.has("charge") or e.get("windup", {}).get("mode", "") == "burst" or e.get("move", {}).has("dash"):
			skills.host.combat.cancel(e)                         # бросок обрывается о камни
		e.held_until = skills.now_ms() + int(float(sk.hold) * 1000.0)


func _ataman(pid: int, p: Dictionary, sk: Dictionary, dir: Vector2, power: float) -> void:
	var from: Vector2 = p.pos
	var end := ray(from, from + dir * float(sk.range))
	var ids := _on_line(pid, from, end, float(sk.wide)).slice(0, int(sk.count))
	var foe := _foe(pid, func(at): return at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, end)) <= float(sk.wide) + 9.0)
	var first: Dictionary = skills.host.enemies[ids[0]] if not ids.is_empty() else {}
	var landed := _hit(pid, ids, float(sk.mult) * power, float(sk.crit), foe)
	_mark(p, "own_ataman", float(sk.hurt_for))
	if not first.is_empty() and _heavy(first):                   # такого не сдвинешь: кнут несёт самого героя
		if ids[0] in landed and skills.host.enemies.has(ids[0]):
			_show(pid, "ataman", from, first.pos)
			_carry(pid, first.pos.move_toward(from, float(Items.ENEMIES[first.kind].radius) + 14.0))
			return
		_show(pid, "ataman", from, end)
		return
	var pulled := []
	for eid in landed:
		var e: Dictionary = skills.host.enemies.get(eid, {})
		if e.is_empty() or _heavy(e):
			continue
		var was: Vector2 = e.pos
		_slide(e, from + dir.rotated([0.0, 0.6, -0.6][pulled.size()]) * FRONT)
		if e.pos != was:
			skills.host.combat.cancel(e)
			pulled.append(eid)
	_show(pid, "ataman", from, end, pulled)


func _mirror(pid: int, p: Dictionary, sk: Dictionary, dir: Vector2, aim: Vector2, power: float) -> void:
	var id := copied(p)
	if id == "":
		return
	var at: Vector2 = p.pos
	var full: float = Rules.skill_cooldown(p, id, skills.host.gifts.mod(pid, "cd")) * 1000.0
	p.cds[id] = maxi(int(p.cds.get(id, 0)), skills.now_ms()) + int(full * float(sk.longer))
	_show(pid, "mirror", at, aim if aim.length() > 1.0 else dir)
	later.append([skills.now_ms() + int(float(sk.delay) * 1000.0), pid, World.region_at(at), func(): _double(pid, id, at, dir, aim, float(sk.part) * power)])


## Двойник бьёт со своего места. Это не применение умения: ни дары «за умение», ни эхо на него не отвечают.
func _double(pid: int, id: String, at: Vector2, dir: Vector2, aim: Vector2, part: float) -> void:
	var p := _p(pid)
	var form := Rules.skill_form(p, id)
	var sk: Dictionary = Rules.skill_data(p, id)
	var power := Rules.rank_power(p, id) * part
	var opts: Dictionary = skills._skill_opts(sk, p)
	match str(sk.kind):
		"strike":
			var point := Rules.skill_point(sk, at, dir, aim)
			var blow := func(): skills.strike(pid, point, float(sk.r), float(sk.mult) * power, float(sk.crit), opts)
			if sk.has("delay"):
				later.append([skills.now_ms() + int(float(sk.delay) * 1000.0), pid, World.region_at(at), blow])
			else:
				blow.call()
		"bolt", "multi":
			opts.from = at
			skills.volley(pid, sk, dir, power, opts)
		"heal":
			skills.cast_heal(pid, id, sk, at, aim, form, part)
	skills.host._all("c_skill_fx", [pid, id, aim if aim.length() > 1.0 else dir, form, at])


func _choir(pid: int, p: Dictionary, sk: Dictionary, power: float) -> void:
	var now: int = skills.now_ms()
	circles[pid] = {"at": p.pos, "region": World.region_at(p.pos), "sk": sk, "power": power, "next": now, "end": now + int(float(sk.dur) * 1000.0)}
	_mark(p, "own_choir", float(sk.dur))
	_show(pid, "choir", p.pos, Vector2(float(sk.r) * skills.host.gifts.factor(pid, "aoe"), float(sk.dur)))


func _sing(pid: int, c: Dictionary, now: int) -> void:
	if not _there(pid, c.region) or now >= int(c.end):
		circles.erase(pid)
		if now < int(c.end):
			_show(pid, "choir", c.at, Vector2(float(c.sk.r), 0))
			if skills.host.players.has(pid):
				_p(pid).buffs.erase("own_choir")
				skills.host._send_self(pid)
		return
	if now < int(c.next):
		return
	c.next = int(c.next) + 1000
	var p := _p(pid)
	var sk: Dictionary = c.sk
	var amount := int((float(sk.base) + Rules.stat(p, "spi") * float(sk.spi)) * (1.0 + Rules.stat(p, "spi") * 0.04) * skills.host.gifts.factor(pid, "heal") * float(c.power))
	var foe: int = skills.host.land.riddles.cross.arena.foe(pid)
	for other in skills._allies_near(c.at, float(sk.r) * skills.host.gifts.factor(pid, "aoe")):
		if other != foe:
			skills._heal(other, amount, true, pid)
	skills.strike(pid, c.at, float(sk.r), float(sk.mult) * float(c.power), 0.0, {"skill": true, "cast_weapon": skills.RelicSkills.weapon(p), "slow": float(sk.slow)})


func _storm(pid: int, p: Dictionary, sk: Dictionary, dir: Vector2, power: float) -> void:
	var from: Vector2 = p.pos
	var reach: float = float(sk.range) * skills.host.gifts.factor(pid, "aoe")
	var inside := func(at: Vector2, grow: float) -> bool:
		var d := at.distance_to(from)
		return d <= reach + grow and (d <= grow + 6.0 or absf(dir.angle_to(at - from)) <= float(sk.half) + asin(clampf(grow / d, 0.0, 1.0)))
	var ids := _near(pid, from, reach + 40.0).filter(func(eid): return inside.call(skills.host.enemies[eid].pos, float(Items.ENEMIES[skills.host.enemies[eid].kind].radius)))
	var walls := []
	for eid in _hit(pid, ids, float(sk.mult) * power, float(sk.crit), _foe(pid, inside.bind(9.0))):
		var e: Dictionary = skills.host.enemies.get(eid, {})
		if e.is_empty() or _heavy(e):
			continue
		var away: Vector2 = from.direction_to(e.pos) if e.pos.distance_to(from) > 1.0 else dir
		skills.host.combat.cancel(e)
		if _slide(e, e.pos + away * float(sk.push)) == "wall":
			walls.append(eid)
			skills.host.gifts.effect(pid, "stun", float(sk.stun), {"eid": eid, "enemy": e})
	_show(pid, "storm", from, dir * reach, walls)
	_hit(pid, walls, float(sk.wall) * power, 0.0)
	_carry(pid, from - dir * float(sk.back))


func _severin(pid: int, p: Dictionary, sk: Dictionary, dir: Vector2, power: float, free: bool) -> void:
	if not free:                                                 # кровь идёт мимо щита: её отдают, а не теряют в бою
		p.hp = maxi(1, int(p.hp) - blood(p))
		skills.host.gifts.health_events(pid, {})
		skills.host._all("c_hp", [pid, p.hp, p.max_hp, 0])
	var now: int = skills.now_ms()
	var to := ray(p.pos, p.pos + dir * float(sk.range))
	strips[pid] = {"at": p.pos, "to": to, "region": World.region_at(p.pos), "sk": sk, "power": power, "next": now + int(float(sk.step) * 1000.0), "left": roundi(float(sk.dur) / float(sk.step))}
	_show(pid, "severin", p.pos, to)


func _burn(pid: int, s: Dictionary, now: int) -> void:
	if not _there(pid, s.region) or int(s.left) <= 0:
		strips.erase(pid)
		if int(s.left) > 0:
			_show(pid, "severin", s.at, Vector2.INF)              # гасим картину вместе с полосой
		return
	if now < int(s.next):
		return
	s.next = int(s.next) + int(float(s.sk.step) * 1000.0)
	s.left = int(s.left) - 1
	var half := float(s.sk.wide) * 0.5
	_hit(pid, _on_line(pid, s.at, s.to, half), float(s.sk.mult) * float(s.power), 0.0,
		_foe(pid, func(at): return at.distance_to(Geometry2D.get_closest_point_to_segment(at, s.at, s.to)) <= half + 9.0))
