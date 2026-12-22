extends RefCounted

const MineArc := preload("res://scripts/mine_arc.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
const Quest := preload("res://scripts/mine_quest.gd")
const MAX_REINFORCEMENTS := 2
const WARDEN_INTERRUPT := 0.04     # доля здоровья Стража, которую надо снять одним ударом, чтобы сбить звон
const POSTS := [
	["shell", Vector2(2760, 785)], ["ringer", Vector2(2955, 678)],
	["shell", Vector2(3090, 496)], ["ringer", Vector2(3145, 472)],
	["shell", Vector2(3188, 516)], ["warden", Vector2(3400, 300)]]
var host
var opened := false
var next_spawn := {}
var occupants := {}
var reinforcements: Array[int] = []


func setup() -> void:
	opened = host.get_node("/root/Save").load_world().get("mine_open", false) == true


func open_mine() -> bool:
	if opened:
		return false
	if not host.get_node("/root/Save").store_world({"mine_open": true}):
		push_error("Не удалось сохранить открытие шахты")
		return false
	opened = true
	host._all("c_announce", ["Вода у Пристани уходит… Расспросите Рыбака о проходе.", Color.AQUAMARINE])
	for pid in host.players:
		host._send_self(pid)
	return true


func has_players() -> bool:
	for p in host.players.values():
		if Sites.MINE.has_point(p.pos):
			return true
	return false


func tick() -> void:
	if not opened or (reinforcements.is_empty() and occupants.size() == POSTS.size()):
		return
	if has_players():
		return
	for eid in reinforcements:
		host.host_enemies.despawn(eid)
	reinforcements.clear()
	var now := Time.get_ticks_msec()
	for i in POSTS.size():
		if not occupants.has(i) and now >= int(next_spawn.get(i, 0)):
			var eid: int = host.host_enemies.spawn_at(POSTS[i][0], POSTS[i][1])
			host.enemies[eid].post = i
			occupants[i] = eid


func action(pid: int, op: String, arg: String) -> void:
	var p: Dictionary = host.players[pid]
	for spot in host.get_node("/root/World").zones.interact:
		if p.pos.distance_to(Vector2(spot.x, spot.y)) > 64.0:
			continue
		if op == "mine" and spot.kind == "mine" and arg == spot.action:
			if opened:
				if arg == "enter":
					p.gift_dungeon_revived = false
				host.talents.travel(pid, Sites.MINE_EXIT + Vector2(22, 0) if arg == "enter" else Sites.MINE_GATE + Vector2(0, 25))
			else:
				host._to(pid, "c_announce", ["Вход затоплен. Рыбак знает почему.", Color.SKY_BLUE])
			return
		if op == "talk" and opened and spot.get("actor") == arg:
			if (arg != "smith" or Quest.has_shard(p)) and advance(pid, arg):
				host._send_self(pid)
			return


## Шаг задания шахты: засчитать и наградить опытом, когда он закрыт.
func advance(pid: int, event: String) -> bool:
	var q: Dictionary = host.players[pid].quests
	var step := int(q.step)
	if not Quest.progress(q, event):
		return false
	if int(q.step) > step:
		host._to(pid, "c_announce", ["Задание выполнено! +%d опыта" % Quest.XP[step], Color(1, 0.85, 0.4)])
		host.skills.give_xp(pid, Quest.XP[step])
	return true


func credit(event: String, pos: Vector2, actor: int) -> void:
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if (pid == actor or (Sites.MINE.has_point(p.pos) and p.pos.distance_to(pos) <= host.get_node("/root/Rules").SHARE_XP_RADIUS)) and advance(pid, event):
			host._send_self(pid)


func killed(e: Dictionary, pid: int) -> void:
	if e.kind == "golem":
		open_mine()
	if e.has("post"):
		occupants.erase(e.post)
		next_spawn[e.post] = Time.get_ticks_msec() + (180000 if e.kind == "warden" else 30000)
	if e.kind == "shell":
		reinforcements.erase(e.id)
		credit(e.kind, e.pos, pid)


func interrupt(e: Dictionary, pid: int, now: int) -> void:
	if e.get("phase") != "ring":
		return
	e.phase = ""
	e.ring_at = now + 12000
	if e.kind == "ringer":
		credit("interrupt", e.pos, pid)
		preload("res://scripts/story.gd").show(host, pid, "story:fourth")


static func armor(e: Dictionary, from: Vector2, damage: int, now: int) -> int:
	if e.kind not in ["shell", "warden"]:
		return damage
	if now < int(e.get("open_until", 0)):
		return damage * 2
	var facing: Vector2 = e.get("facing", Vector2.LEFT)
	if facing.dot(e.pos.direction_to(from)) >= MineArc.ARMOR_DOT:
		return maxi(1, roundi(damage * 0.2))
	return damage


func damage(pid: int, e: Dictionary, amount: int, silence := false, wound := false) -> int:
	var now := Time.get_ticks_msec()
	if (e.kind == "shade" or e.kind in preload("res://scripts/boss_kinds.gd").FULL) and host.players.has(pid):
		host.combat.join_boss(e, str(host.players[pid].hid))
	if host.players.has(pid) and not wound:
		amount = armor(e, host.players[pid].pos, amount, now)
		amount = maxi(1, roundi(amount * host.moves.guard(e, host.players[pid].pos)))
	if silence or amount >= float(e.max_hp) * (WARDEN_INTERRUPT if e.kind == "warden" else 0.15):
		interrupt(e, pid, now)
	if int(e.get("hp_floor", 0)) > 0:                    # Тень теряет здоровье не больше трети за одно правило
		amount = clampi(amount, 0, maxi(0, int(e.hp) - int(e.hp_floor)))
	return amount


func call_reinforcements(pos: Vector2) -> void:
	if not has_players():
		return
	var bounds := Sites.MINE.grow(-18)
	for side in [-1, 1]:
		if reinforcements.size() >= MAX_REINFORCEMENTS:
			break
		var pt := (pos + Vector2(22 * side, 15)).clamp(bounds.position, bounds.end)
		var eid: int = host.host_enemies.spawn_at("shell", Sites.open_point(host.get_node("/root/World"), pt))
		reinforcements.append(eid)


func brain(e: Dictionary, target: int, stats: Dictionary, delta: float, now: int) -> void:
	var phase: String = e.get("phase", "")
	if e.kind == "warden":
		host.host_enemies.rock_tick(e, stats)
	if now < int(e.get("stun_until", 0)):
		interrupt(e, -1, now)
		host.combat.cancel(e)
		e.phase = ""
		return
	if target < 0:
		host.combat.cancel(e)
	if e.has("move"):
		host.moves.tick(e)
		return
	if phase != "":
		if now < int(e.until):
			return
		if phase == "ring":
			# Последний взмах колокола можно парировать вблизи.
			for pid in host.players:
				var p: Dictionary = host.players[pid]
				if p.hp > 0 and p.pos.distance_to(e.pos) <= stats.radius + 24 and p.get("parry_until", 0) > now:
					host._hurt_player(pid, stats.dmg, e.id)
					if e.phase != "ring":
						return
		e.phase = ""
		if phase == "ring":
			e.ring_at = now + 12000
			call_reinforcements(e.pos)
		else:
			e.open_until = now + 1500
			e.cd = stats.cooldown
			for pid in host.players:
				var pos: Vector2 = host.players[pid].pos
				if MineArc.hits(e.pos, e.facing, stats.radius, pos):
					host._hurt_player(pid, stats.dmg, e.id)
		return
	if target < 0:
		if e.kind == "warden":
			host.combat.regen(e, delta)            # все ушли или погибли — Страж залечивает раны
		return
	if now < int(e.get("open_until", 0)):
		return
	var player: Dictionary = host.players[target]
	var dir: Vector2 = e.pos.direction_to(player.pos)
	var dist: float = e.pos.distance_to(player.pos)
	var can_ring: bool = e.kind == "ringer" or (e.kind == "warden" and e.hp * 2 < e.max_hp)
	if can_ring and now >= int(e.get_or_add("ring_at", now + 12000)):
		e.phase = "ring"
		e.until = now + 3000
		return
	var speed := float(stats.speed) * (float(e.get("slow_factor", 1.0)) if now < int(e.get("slow_until", 0)) else 1.0)
	e.facing = dir
	if e.cd <= 0.0 and host.moves.try_start(e, target, stats, dist, host.fights.anger(e)):
		return
	if e.kind == "ringer":
		if dist < 65 or dist > 105:
			host._step(e, dir * speed * delta * (-1 if dist < 65 else 1), stats)
		if dist < 125 and e.cd <= 0:
			e.cd = stats.cooldown
			host.shots.enemy_shot(e.id, e.pos, host.combat.predict(player, dist / host.shots.ENEMY_SPEED), int(stats.dmg))
	elif dist > stats.radius + 16:
		if e.kind == "warden":
			host.host_enemies.throw_rock(e, player.pos, now)
		host._step(e, host.nav.dir(e, player.pos, float(stats.radius) * 0.5) * speed * delta, stats)
	elif e.cd <= 0:
		e.phase = "windup"
		e.until = now + 800
