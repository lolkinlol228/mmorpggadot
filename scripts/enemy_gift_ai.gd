extends RefCounted
## Реакции врагов на дары, элитные враги и дальние атаки.

const Crypt=preload("res://scripts/crypt_roles.gd")
const Grass := preload("res://scripts/terrain_host.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
var host


## Ищет цель с учётом угрозы, звериных даров и проклятий.
func target(enemy: Dictionary, stats: Dictionary) -> int:
	var result := -1
	var score := INF
	var curse := false
	var elite := false
	var taunt: Array = enemy.get("taunt", [-1, 0])
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if p.hp <= 0 or Sites.is_safe(World, p.pos):
			continue
		if World.region_at(p.pos) != World.region_at(enemy.pos):
			continue                                    # враг видит только тех, кто в его локации
		if Sites.MINE.has_point(enemy.pos) and Sites.mine_wall_between(enemy.pos, p.pos):
			continue
		if enemy.kind == "boss_choir" and not preload("res://scripts/sunken.gd").in_hall(p.pos):
			continue                                    # хор поёт только тем, кто вошёл в дом
		if not preload("res://scripts/sky_moves.gd").sees(enemy, p.pos) or not preload("res://scripts/foundry_moves.gd").sees(enemy, p.pos):
			continue
		var distance: float = enemy.pos.distance_to(p.pos)
		if Grass.unseen(p, distance):
			continue                                    # герой затаился в зарослях
		if distance <= 150.0:
			curse = curse or host.gifts.has(p, "enemies_stronger25")
			elite = elite or host.gifts.has(p, "all_elite")
		var hunted: bool = enemy.kind in preload("res://scripts/boss_kinds.gd").FULL and host.gifts.has(p, "boss_aggro_loot")
		if host.combat.leashed(enemy):
			continue                                    # бросил погоню и идёт домой
		if distance > host.combat.aggro_range(enemy, float(stats.aggro)) and not hunted:
			continue
		if enemy.kind == "wolf" and host.gifts.has(p, "beast_passive") and not enemy.get("attacked_by", {}).has(pid):
			continue
		var weighted := distance * (0.55 if host.gifts.has(p, "threat_up") else 1.0) * float(Rules.class_of(p).get("threat", 1.0)) - (10000.0 if hunted else 0.0)
		if int(taunt[0]) == pid and host.gifts.now() < int(taunt[1]):
			weighted -= 20000.0                         # вызов танка сильнее любой другой цели
		if weighted < score:
			score = weighted
			result = pid
	enemy.gift_cursed = curse
	if elite and enemy.kind not in preload("res://scripts/boss_kinds.gd").FULL and not enemy.get("elite", false):
		enemy.elite = true
		var extra := roundi(enemy.max_hp * 0.5)
		enemy.max_hp += extra
		enemy.hp += extra
		host._all("c_enemy_elite", [enemy.id, enemy.hp, enemy.max_hp])
	return result


## Двигает врага, применяет страх и отвлекает атакой по копии.
func engage(eid: int, pid: int, stats: Dictionary, delta: float) -> void:
	var e: Dictionary = host.enemies[eid]
	var p: Dictionary = host.players[pid]
	var now: int = host.gifts.now()
	var decoy := now < int(p.get("decoy_until", 0))
	var point: Vector2 = p.get("decoy_pos", p.pos) if decoy else p.pos
	var distance: float = e.pos.distance_to(point)
	var slowdown := float(e.get("slow_factor", 0.5)) if int(e.get("slow_until", 0)) > now else 1.0
	var go: Vector2 = host.combat.approach_point(e, point)               # волки заходят с боков
	var velocity: Vector2 = host.nav.dir(e, go, float(stats.radius) * 0.5) * float(stats.speed) * 1.2 * slowdown * (1.35 if int(e.get("haste_until", 0)) > now else 1.0) * delta   # в обход деревьев; в погоне быстрее, чем бродит
	if e.kind == "wolf" and not e.get("elite", false) and host.gifts.has(p, "fear_weak") and float(p.max_hp) > float(e.max_hp):
		host.combat.cancel(e)
		host._step(e, -velocity, stats)
		return
	var ranged: bool = Crypt.ranged(e) or (e.kind=="spider" and distance>35.0)
	var reach: float = 120.0 if ranged else float(stats.radius) + 16.0
	var weaken: Array = e.get("weaken", [0.0, 0])
	var power := maxf(0.0, 1.0 - float(weaken[0])) if now < int(weaken[1]) else 1.0
	power *= 1.25 if e.gift_cursed else 1.0
	power *= 1.35 if e.get("elite", false) else 1.0
	power *= host.combat.dmg_mult(e)                                    # уровень врага
	power *= host.fights.anger(e)                                        # чем ближе победа, тем босс злее
	e.target = pid
	if decoy:host.combat.cancel(e)
	if not decoy and host.combat.tick(eid, pid, stats, delta, distance, reach, power):
		return                                                          # замах, таран или отступление
	if distance > reach and not e.has("strike_now"):
		host._step(e, velocity, stats)
	elif e.cd <= 0.0 or decoy:
		if e.has("strike_now"):
			ranged=e.strike_now.ranged
			point=e.strike_now.point
		e.erase("strike_now")
		e.cd = float(stats.cooldown) / slowdown
		if decoy:
			host._all("c_world_pulse", [point, 12.0, Color.LIGHT_STEEL_BLUE])
			return
		if ranged:                                    # сгусток летит — от него можно уйти
			host.shots.enemy_shot(eid, e.pos, point, maxi(1, roundi(float(stats.dmg) * power)), Crypt.SHOTS.get(e.get("role",""),"web"))
			return
		host._hurt_player(pid, maxi(1, roundi(float(stats.dmg) * power)), eid, "melee")
