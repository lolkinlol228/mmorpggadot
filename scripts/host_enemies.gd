extends RefCounted
## Создание врагов, ИИ, смерть и выдача добычи на хосте.

var host
const Crypt=preload("res://scripts/crypt_roles.gd")
const Burnt := preload("res://scripts/burnt_moves.gd")
const ROCK := {"cd": 3200, "min": 70.0, "max": 240.0, "delay": 600, "r": 34.0, "mult": 0.8}


const AWAKE := 1100.0           # ближе этого к герою враг живёт в полную силу
const NAP := 0.25

func _count(kind: String) -> int:
	var n := 0
	for e in host.enemies.values():
		if e.kind == kind:
			n += 1
	return n


func _boss_alive() -> bool:
	for e in host.enemies.values():
		if e.kind == "golem":
			return true
	return false


const CAMP_RESPAWN := 25.0      # секунд на возвращение одного врага в лагерь (вожак — вчетверо дольше)
const UNSEEN := 340.0           # новые враги появляются только там, где их не видно игрокам
var camp_wait := {}             # индекс лагеря -> секунд до следующего появления


func spawn_enemy(kind: String) -> void:
	if kind == "golem":
		spawn_at(kind, World.random_spawn(kind))
		return
	var best := -1
	var camps: Array = World.zones.get("camps", [])
	for i in camps.size():                                  # лагерь этого вида, где сейчас меньше всего врагов
		if camps[i].kind == kind and (best == -1 or _camp_alive(i) * int(camps[best].n) < _camp_alive(best) * int(camps[i].n)):
			best = i
	if best != -1:
		spawn_in_camp(best, true)


## Лагеря (World.zones.camps, tools/art/regions.py): стаи живут у своих мест и не разбредаются
## по всей карте. В начале лагерь заполнен; погибшие возвращаются по одному, вне поля зрения.
func camps_start() -> void:
	var camps: Array = World.zones.get("camps", [])
	for i in camps.size():
		for n in int(camps[i].n):
			spawn_in_camp(i, true)


func camps_tick(delta: float) -> void:
	var camps: Array = World.zones.get("camps", [])
	var alive := {}                                            # один проход по врагам на все лагеря
	for e in host.enemies.values():
		var at := int(e.get("camp", -1))
		alive[at] = int(alive.get(at, 0)) + 1
	for i in camps.size():
		var c: Dictionary = camps[i]
		if int(alive.get(i, 0)) >= int(c.n):
			camp_wait.erase(i)
			continue
		var full: float = 180.0 if c.kind in ["boss_pike", "boss_mushroom", "boss_bog_mother", "boss_ataman", "boss_mirror", "boss_choir", "boss_stormbird", "boss_severin"] else CAMP_RESPAWN * (4.0 if c.leader != "" and int(c.n) == 1 else 1.0)
		camp_wait[i] = float(camp_wait.get(i, full)) - delta
		if float(camp_wait[i]) <= 0.0:
			camp_wait[i] = full if spawn_in_camp(i, false) else 2.0


func _camp_alive(i: int) -> int:
	var n := 0
	for e in host.enemies.values():
		if int(e.get("camp", -1)) == i:
			n += 1
	return n


## Враг в лагере i. Первым в лагере с вожаком появляется вожак: втрое крепче, крупнее, с именем.
func spawn_in_camp(i: int, initial: bool) -> bool:
	var c: Dictionary = World.zones.camps[i]
	var center := Vector2(c.x, c.y)
	for attempt in 24:
		var p: Vector2 = center + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * float(c.r)
		if World.blocked(p, 12.0) or host.Sites.is_safe(World, p, 24.0) or World.region_at(p) != World.region_at(center):
			continue
		if not host.land.riddles.sunken.can_live(str(c.kind), p):
			continue
		if not initial and host.players.values().any(func(pl): return pl.pos.distance_to(p) < UNSEEN):
			continue
		if host.Sites.on_road(p) or World.exits.any(func(g): return g.rect.grow(70).has_point(p)):
			continue
		var role:=Crypt.missing(host.enemies,i,c.leader!="") if c.kind=="undead" else ""
		var eid := spawn_at(str(c.kind), p, int(c.get("level", 0)),role)
		var e: Dictionary = host.enemies[eid]
		e.camp = i
		e.roam = float(c.r)
		e.home = center
		var has_leader: bool = host.enemies.values().any(func(o): return int(o.get("camp", -1)) == i and o.has("leader"))
		if str(c.leader) != "" and not has_leader:
			e.leader = str(c.leader)
			e.elite = true
			host.combat.leader(e)                       # вожак: +2 уровня, намного крепче
			host._all("c_enemy_elite", [eid, e.hp, e.max_hp])
			host._all("c_enemy_level", [eid, int(e.level)])
		return true
	return false


func spawn_at(kind: String, pos: Vector2, level := 0, role := "warrior", mini := false) -> int:
	var k: Dictionary = Items.ENEMIES[kind]
	var eid = host._nid()
	host.enemies[eid] = {"id": eid, "kind": kind, "pos": pos, "hp": k.hp, "max_hp": k.hp, "cd": 0.0,
		"wander": Vector2.ZERO, "wander_t": 0.0, "home": pos, "fly": k.get("fly", false)}
	var e: Dictionary = host.enemies[eid]
	if kind=="undead" or role in ["fry", "egg", "image"]:e.role=role
	if k.has("leash"):e.leash=k.leash
	host.combat.setup(e, level)                                    # уровень и здоровье по уровню
	if mini:                                                       # малыш, призванный или поднятый: слабее и без добычи
		e.mini = true
		e.max_hp = maxi(1, roundi(int(e.max_hp) * host.moves.MINI_HP))
		e.hp = e.max_hp
	host._all("c_enemy_spawn", [Crypt.pack(e)])
	return eid


func _far(at: Vector2) -> bool:
	for p in host.players.values():
		if p.pos.distance_squared_to(at) < AWAKE * AWAKE:
			return false
	return true


func _enemy_ai(delta: float) -> void:
	for eid in host.enemies.keys():
		if not host.enemies.has(eid):
			continue
		var e: Dictionary = host.enemies[eid]
		if float(e.get("nap", NAP)) + delta < NAP:             # спит: ничего больше для него не считаем
			e.nap += delta
			continue
		var k: Dictionary = Items.ENEMIES[e.kind]
		e.cd = maxf(0.0, e.cd - delta)
		if e.get("gold", false):
			host.events.run(e, k, delta)
			continue
		if e.kind == "shade":
			host.events.rift.brain(e, delta)
			continue
		var step := delta
		if _far(e.pos):                                        # рядом никого: думает четыре раза в секунду, а не каждый кадр
			e.nap = float(e.get("nap", randf() * NAP)) + delta
			if e.nap < NAP:
				continue
			e.cd = maxf(0.0, e.cd - e.nap + delta)
			step = e.nap
			e.nap = 0.0
		else:
			e.erase("nap")
		if e.kind in ["shell", "ringer", "warden"]:
			host.mine.brain(e, host.enemy_gift_ai.target(e, k), k, step, Time.get_ticks_msec())
			continue
		if int(e.get("stun_until", 0)) > Time.get_ticks_msec():
			host.combat.cancel(e)
			e.erase("duel_hit")
			continue                                        # оглушён (парирование): стоит и не бьёт
		if e.kind == "golem":
			rock_tick(e, k)
		if e.has("duel_hit"):
			host.events.Road.strike(host.events,e)
			continue
		var target: int = host.enemy_gift_ai.target(e, k)
		if e.has("pack") and (target == -1 or (host.players[target].pos.distance_to(e.pos)>58 and int(e.get("alert_until",0))<Time.get_ticks_msec())):
			if host.events.Road.duel(host.events,e,k,delta):
				continue
		if target == -1:host.combat.cancel(e)
		if e.kind == "golem" and target == -1 and e.pos.distance_to(e.get("home", e.pos)) > 24.0:
			_go_home(e, k, step)                           # все ушли с арены — назад к центру круга
		elif target != -1:
			if e.kind == "golem":
				throw_rock(e, host.players[target].pos, Time.get_ticks_msec())
			host.enemy_gift_ai.engage(eid, target, k, step)
		else:
			_wander(e, k, step)


## Без цели враг бродит у своего лагеря; ушёл дальше радиуса лагеря — возвращается по пути.
## Упёрся — сразу выбирает новое направление, а не трётся о дерево.
func _wander(e: Dictionary, k: Dictionary, delta: float) -> void:
	host.combat.regen(e, delta)                             # без цели — залечивает раны
	var home: Vector2 = e.get("home", e.pos)
	if e.pos.distance_to(home) > float(e.get("roam", 150.0)):
		if e.get("nap", -1.0) == 0.0 and _far(e.pos) and not host.nav.grids.has(World.region_at(e.pos)):
			return                                              # вдали от героев дорога домой подождёт, пока готова сетка
		host._step(e, host.nav.dir(e, home, float(k.radius) * 0.5) * float(k.speed) * 0.6 * delta, k)
		return
	e.wander_t -= delta
	if e.wander_t <= 0.0:
		e.wander_t = randf_range(1.5, 4.0)
		e.wander = Vector2.from_angle(randf() * TAU) if randf() < 0.6 else Vector2.ZERO
	var before: Vector2 = e.pos
	host._step(e, e.wander * k.speed * 0.35 * delta, k)
	if e.wander != Vector2.ZERO and e.pos.distance_to(before) < 0.01:
		e.wander_t = 0.0


## Босс живёт на своей арене и уйти с неё не может. Если на арене никого не осталось — идёт
## к центру круга и там восстанавливает здоровье (сбежать, отлечиться и добить по кусочку нельзя).
func _go_home(e: Dictionary, k: Dictionary, delta: float) -> void:
	var home: Vector2 = e.get("home", e.pos)
	host._step(e, host.nav.dir(e, home, float(k.radius) * 0.5) * float(k.speed) * 1.5 * delta, k)
	if e.pos.distance_to(home) <= 24.0 and int(e.hp) < int(e.max_hp):
		e.erase("rock")
		e.hp = e.max_hp
		host._all("c_enemy_hit", [e.id, e.hp, 0, false])


## Бросок камня в точку, где герой стоит сейчас: прилетает через 0,6 с — от него уходят движением.
## Бьёт тех, кто держится на расстоянии, — босса больше нельзя безнаказанно расстреливать на бегу.
func throw_rock(e: Dictionary, point: Vector2, now: int) -> void:
	var d: float = e.pos.distance_to(point)
	if e.has("rock") or d < ROCK.min or d > ROCK.max or now < int(e.get("rock_at", 0)):
		return
	e.rock_at = now + ROCK.cd
	e.rock = {"pos": point, "at": now + ROCK.delay}
	host._all("c_shot", [e.pos, point, "rock", 0.0])


## Камень долетел: урон всем в круге падения.
func rock_tick(e: Dictionary, k: Dictionary) -> void:
	if not e.has("rock") or Time.get_ticks_msec() < int(e.rock.at):
		return
	var point: Vector2 = e.rock.pos
	e.erase("rock")
	if e.kind == "golem" and not World.blocked(point, 6.0):
		host.moves.boulder(e, point)
	host._all("c_world_pulse", [point, ROCK.r, Color(0.62, 0.5, 0.38)])
	for pid in host.players.keys():
		var p: Dictionary = host.players[pid]
		if p.hp > 0 and p.pos.distance_to(point) <= ROCK.r:
			host._hurt_player(pid, maxi(1, roundi(float(k.dmg) * ROCK.mult)), e.id, "ranged")


func _step(e: Dictionary, d: Vector2, k: Dictionary) -> void:
	if int(e.get("held_until", 0)) > Time.get_ticks_msec():
		return                                              # заперт в каменном кольце
	var r: float = k.radius * 0.5
	if k.get("fly", false):                                 # летун: только край локации, деревья не мешают
		var fly_to: Vector2 = e.pos + d
		if World.region_rect(e.pos).grow(-14.0).has_point(fly_to) and not host.Sites.is_safe(World, fly_to, 24.0):
			e.pos = fly_to
		return
	var np := World.move(e.pos, d, r)
	if np.distance_squared_to(e.pos) < 0.0001 and d.length_squared() > 0.0001:   # упёрся — шаг вбок
		for side in [d.orthogonal(), -d.orthogonal()]:
			np = World.move(e.pos, side, r)
			if np.distance_squared_to(e.pos) > 0.0001:
				break
	if not host.Sites.is_safe(World, np, 24.0) and World.region_at(np) == World.region_at(e.home):
		e.pos = np


func despawn(eid: int) -> void:
	for p in host.players.values():
		p.get("gift_first", {}).erase(eid)
	if host.enemies.has(eid):
		Burnt.robbed(host, host.enemies[eid], false)
		host.fights.over(host.enemies[eid])
	host.enemies.erase(eid)
	host._all("c_enemy_died", [eid])


func _kill(eid: int, killer: int) -> void:
	var e: Dictionary = host.enemies[eid]
	Burnt.robbed(host, e, true)                                     # вор роняет украденное с прибавкой
	despawn(eid)
	host.moves.died(e)
	if e.get("mini", false):
		return
	host.mine.killed(e, killer)
	var boss: bool = e.kind in preload("res://scripts/boss_kinds.gd").FULL
	if e.has("leader"):
		host._all("c_announce", ["%s повержен!" % e.leader, Color(1, 0.85, 0.4)])
	var party: Array = host.rewards.participants(e, killer) if boss else []
	if boss:
		host.rewards.distribute(e, party)
		for member in party:
			host.RelicWorn.Awake.boss_down(host, member)
	var near: Array = party if boss else host.rewards.participants(e, killer)
	preload("res://scripts/finds.gd").on_kill(host, e, near)
	host.events.killed(e, near)
	var cr: Array = Items.COIN_DROPS[e.kind]
	var ctx := {"eid": eid, "enemy": e, "coins": randi_range(cr[0], cr[1]), "coin_mult": 1.0}
	var drop_mods := {}
	var loot_mult := 1.0
	if host.players.has(killer):
		var p: Dictionary = host.players[killer]
		host.eco.on_kill(killer, e.kind, e.pos)
		host.talents.killed(killer, e, ctx)
		preload("res://scripts/gear_affixes.gd").kill(host, killer)
		host.RelicWorn.kill(host, killer, e, Time.get_ticks_msec())
		if Rules.Gifts.has_flag(p, "kill_streak"):
			p.get_or_add("gift_kills", []).append(host.gifts.now())
		ctx.coin_mult = float(Rules.race_of(p).get("coin_mult", 1.0)) * host.gifts.factor(killer, "coin", ctx)
		host.gifts.fire(killer, "kill", ctx)
		loot_mult = host.gifts.factor(killer, "loot", ctx)
		for key in ["rare_find", "mega_rare", "mythic_find"]:
			drop_mods[key] = host.gifts.factor(killer, key, ctx) - 1.0
		drop_mods.rare_find = minf(Rules.Gifts.CAPS.rare_find, float(drop_mods.rare_find) + Rules.luck_find(p) + (0.05 if World.bell == "recast" else 0.0))   # перелитый колокол звонит для всех
	host.skills.on_kill(killer, e.kind, e.pos, ctx)
	host.drop(Items.make_coins(maxi(1, int(ctx.coins * minf(1.0 + Rules.Gifts.CAPS.coin, ctx.coin_mult)))), e.pos + Vector2(randf_range(-12, 12), randf_range(-8, 8)))
	var drops := Items.BOSS_DROPS if boss else (1 if randf() < Items.MOB_DROP_CHANCE * loot_mult else 0)
	drops += int(ctx.get("extra_drops", 0)) + int(e.get("elite", false) and not boss)
	if e.kind in ["wolf", "boar", "bear", "griffin"]:      # туша для разделки (шкура; с медведя и грифона — лучшая)
		host.professions.add_carcass(eid, e)
	var owner: Dictionary = host.players.get(killer, {})
	for i in drops:
		var shift := 0
		if host.gifts.has(owner, "rarity_gamble"):
			shift = int(owner.get("gift_rarity_shift", 1))
			owner.gift_rarity_shift = -shift
		if World.bell == "smash" and e.has("leader") and randf() < 0.25:
			shift += 1                                       # разбитый колокол: вожаки надышались удачи
		var taker: Dictionary = host.players[host.rewards.next(party)] if not party.is_empty() else owner
		var found := Items.roll_drop(boss, drop_mods, shift, str(taker.get("cls", "")), e.has("leader"))
		var item_ctx := {"enemy": e, "item": Items.apply_level(found, int(e.get("level", 1)))}
		host.gifts.fire(killer, "loot", item_ctx)
		var point: Vector2 = e.pos + Vector2(randf_range(-36, 36), randf_range(-36, 36))
		if boss:
			host.rewards.equipment(item_ctx.item, point, party)
		else:
			host.drop(item_ctx.item, point)
	for trophy in preload("res://scripts/relics.gd").roll_trophies(e, loot_mult):   # трофеи для реликвий
		host.drop(trophy, e.pos + Vector2(randf_range(-20, 20), randf_range(-14, 14)))
	if boss:
		host._all("c_announce", ["%s повержен! Редкие вещи распределены по очереди: 30 с подбирает герой над вещью, затем любой." % Items.ENEMIES[e.kind].name, Color(1, 0.8, 0.4)])
