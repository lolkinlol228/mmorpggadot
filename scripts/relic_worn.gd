extends RefCounted
## Реликвии, которые срабатывают не от умения, а от движения и защиты: плащ, амулет, латы, щит.
## Сюда же приходят рывок и смерть врага: от них зависят топор и пробуждённые клинки.
const Gifts := preload("res://scripts/gifts.gd")
const Awake := preload("res://scripts/relic_awake.gd")
const Memory := preload("res://scripts/relic_memory.gd")
const WEB_R := 52.0


## Надетая вещь с этой основой или пустой словарь.
static func worn(p: Dictionary, base: String) -> Dictionary:
	var it = p.get("equip", {}).get(Items.BASES[base].slot)
	return it if it is Dictionary and it.get("base", "") == base else {}


static func tough(e: Dictionary) -> bool:
	return e.kind in preload("res://scripts/boss_kinds.gd").FULL or e.get("elite", false)


## Готова ли сила: у каждой свой откат на герое.
static func ready(p: Dictionary, key: String, now: int, wait: int) -> bool:
	if now < int(p.get(key, 0)):
		return false
	p[key] = now + wait
	return true


## Замедление с общим правилом: элита и боссы отходят вчетверо быстрее.
static func slow(e: Dictionary, seconds: float, now: int) -> void:
	e.slow_factor = 0.5
	e.slow_until = maxi(int(e.get("slow_until", 0)), now + int(seconds * 1000.0 * (Gifts.BOSS_RULES.cc_mult if tough(e) else 1.0)))


## Враги рядом, от ближнего к дальнему, только в той же местности.
static func near(host, pos: Vector2, radius: float) -> Array:
	var world = host.get_node("/root/World")
	var out: Array = host.gifts.nearby(pos, radius).filter(func(id): return world.region_at(host.enemies[id].pos) == world.region_at(pos))
	out.sort_custom(func(a, b): return pos.distance_squared_to(host.enemies[a].pos) < pos.distance_squared_to(host.enemies[b].pos))
	return out


static func dash(host, pid: int, from: Vector2, now: int) -> void:
	var p: Dictionary = host.players[pid]
	if not worn(p, "tusk_axe").is_empty():
		p._tusk_until = now + 3000
	if not worn(p, "storm_feather").is_empty():
		p._storm_until = now + 3000
	var charm := worn(p, "backwater_charm")
	if not charm.is_empty() and now >= int(p.get("_backwater_at", 0)):
		_backwater(host, pid, from, now, charm)
	var boots := worn(p, "bog_boots")
	if not boots.is_empty() and ready(p, "_boots_at", now, 6000):
		_boots(host, pid, from, now, boots)
	var coat := worn(p, "ataman_cloak")
	if not coat.is_empty() and now >= int(p.get("_smoke_at", 0)):
		_smoke(host, pid, from, now, coat)
	var cloak := worn(p, "weaver_cloak")
	if cloak.is_empty() or not ready(p, "_web_at", now, 4000):
		return
	var stay := Memory.part(cloak)
	host.moves._next += 1
	host._all("c_zone", [{"id": host.moves._next, "eid": -1, "shape": "circle", "pos": from, "warn": 0.0, "r": WEB_R, "dir": Vector2.RIGHT, "stay": stay, "look": "web"}])
	var caught := {}
	web(host, pid, from, cloak, caught)
	for i in roundi(stay * 2.0) - 1:                                          # нить держит и тех, кто вошёл позже
		host.get_tree().create_timer(0.5 * (i + 1)).timeout.connect(func():
			if is_instance_valid(host) and host.players.has(pid):
				web(host, pid, from, cloak, caught))


## Перо Буревестника: рывок заряжает, первое попадание умением отпускает молнию.
static func storm(host, pid: int, eid: int, now: int) -> void:
	var p: Dictionary = host.players[pid]
	var plume := worn(p, "storm_feather")
	if plume.is_empty() or now >= int(p.get("_storm_until", 0)) or not ready(p, "_storm_at", now, 4000):
		return
	p._storm_until = 0
	var from: Vector2 = host.enemies[eid].pos
	var more: int = 4 if plume.get("awake", false) else 2
	var hits: Array = [eid] + near(host, from, 100.0).filter(func(id): return id != eid).slice(0, more)
	host._all("c_world_pulse", [from, 50.0, Items.BASES.storm_feather.glow])
	if plume.get("awake", false):
		host.gifts.buff(p, "speed", Memory.part(plume, 1), 3.0)
	Awake.practice(host, pid, plume, host.enemies[eid], now)
	for id in hits:
		if host.enemies.has(id):
			host._all("c_shot", [from, host.enemies[id].pos, "arrow", 0.0])
			host.gifts.deal(pid, id, maxi(1, roundi(Rules.damage(p) * Memory.part(plume))))


## Фартук мастера: копит жар от ран и отдаёт его первым же попаданием умения.
static func heat(host, pid: int, eid: int, now: int) -> void:
	var p: Dictionary = host.players[pid]
	var apron := worn(p, "master_apron")
	var glow := int(p.get("_glow", 0))
	if apron.is_empty() or glow <= 0 or not ready(p, "_pour_at", now, 4000):
		return
	p._glow = 0
	var from: Vector2 = host.enemies[eid].pos
	host._all("c_world_pulse", [from, 60.0, Items.BASES.master_apron.glow])
	if apron.get("awake", false):
		host.skills._heal(pid, maxi(1, floori(p.max_hp * Memory.part(apron, 1) * glow)))
	Awake.practice(host, pid, apron, host.enemies[eid], now)
	for id in near(host, from, 60.0):
		host.gifts.deal(pid, id, maxi(1, roundi(Rules.damage(p) * Memory.part(apron) * glow)))


static func _boots(host, pid: int, origin: Vector2, now: int, boots: Dictionary) -> void:
	for other in (host.skills._allies_near(origin, 100.0) if boots.get("awake", false) else [pid]):
		host.gifts.buff(host.players[other], "speed", Memory.part(boots), 2.0)
	for id in near(host, origin, 120.0):
		if Awake.strong(host.enemies[id]):
			Awake.practice(host, pid, boots, host.enemies[id], now)
			break


## Дым Атамана: поднимается только рядом с врагом, иначе откат не тратится.
static func _smoke(host, pid: int, origin: Vector2, now: int, coat: Dictionary) -> void:
	var foes := near(host, origin, 60.0)
	if foes.is_empty():
		return
	host.players[pid]._smoke_at = now + 8000
	host.moves._next += 1
	host._all("c_zone", [{"id": host.moves._next, "eid": -1, "shape": "circle", "pos": origin, "warn": 0.0, "r": 60.0, "dir": Vector2.RIGHT, "stay": 1.0, "look": "ash"}])
	for id in foes:
		slow(host.enemies[id], 1.0, now)
	for other in (host.skills._allies_near(origin, 80.0) if coat.get("awake", false) else [pid]):
		host.gifts.buff(host.players[other], "dmg", Memory.part(coat), 3.0)
	for id in foes:
		if Awake.strong(host.enemies[id]):
			Awake.practice(host, pid, coat, host.enemies[id], now)
			break


static func _backwater(host, pid: int, origin: Vector2, now: int, charm: Dictionary) -> void:
	var foes := near(host, origin, 70.0)
	if foes.is_empty():
		return
	var world = host.get_node("/root/World")
	var recipients := [pid]
	if charm.get("awake", false):
		for other in host.skills._allies_near(origin, 100.0):
			if other != pid and world.region_at(host.players[other].pos) == world.region_at(origin):
				recipients.append(other)
	var gained := false
	for other in recipients:
		var ally: Dictionary = host.players[other]
		var room := floori(ally.max_hp * 0.10 * Memory.force(charm)) - int(ally.get("shield", 0))
		var gain := mini(room, floori(ally.max_hp * Memory.part(charm)))
		if gain > 0:
			host.gifts.shield(other, gain)
			gained = true
	if not gained:
		return
	host.players[pid]._backwater_at = now + 8000
	host._all("c_world_pulse", [origin, 100.0 if charm.get("awake", false) else 70.0, Items.BASES.backwater_charm.glow])
	for id in foes:
		if Awake.strong(host.enemies[id]):
			Awake.practice(host, pid, charm, host.enemies[id], now)
			break


static func web(host, pid: int, at: Vector2, cloak: Dictionary, caught: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	for eid in near(host, at, WEB_R):
		var e: Dictionary = host.enemies[eid]
		slow(e, 1.0, now)
		if caught.has(eid):
			continue
		caught[eid] = true
		Awake.practice(host, pid, cloak, e, now)
		if cloak.get("awake", false) and not tough(e):
			e.stun_until = maxi(int(e.get("stun_until", 0)), now + roundi(1000.0 * Memory.part(cloak, 1)))


static func hurt(host, pid: int, eid: int, dealt: int, now: int) -> void:
	var p: Dictionary = host.players[pid]
	if int(p.hp) <= 0 or dealt <= 0:
		return
	var foe: Dictionary = host.enemies.get(eid, {})
	var plate := worn(p, "winter_plate")
	if not plate.is_empty() and dealt >= p.max_hp * 0.12 and ready(p, "_ice_at", now, 12000):
		host.gifts.shield(pid, floori(p.max_hp * Memory.part(plate)))
		host._all("c_world_pulse", [p.pos, 40.0, Items.BASES.winter_plate.glow])
		if not foe.is_empty():
			slow(foe, 2.0, now)
			Awake.practice(host, pid, plate, foe, now)
		if plate.get("awake", false):
			for id in near(host, p.pos, 80.0):
				slow(host.enemies[id], 2.0, now)
				host.gifts.deal(pid, id, maxi(1, roundi(Rules.damage(p) * Memory.part(plate, 1))))
	if not foe.is_empty() and not worn(p, "master_apron").is_empty() and ready(p, "_glow_at", now, 500):
		p._glow = mini(3, int(p.get("_glow", 0)) + 1)
	var visor := worn(p, "mirror_visor")
	if not visor.is_empty() and not foe.is_empty() and ready(p, "_mirror_at", now, 8000):
		_reflect(host, pid, eid, dealt, visor, now)
	var amulet := worn(p, "hive_amulet")
	if amulet.is_empty() or now < int(p.get("_hive_at", 0)):
		return
	var targets := near(host, p.pos, 90.0).slice(0, 3)
	if targets.is_empty():
		return
	p._hive_at = now + 6000
	for id in targets:
		var e: Dictionary = host.enemies[id]
		Awake.practice(host, pid, amulet, e, now)
		host._all("c_shot", [p.pos, e.pos, "arrow", 0.0])
		host.gifts.add_dot(pid, e, "poison", 0.2, {"eid": id, "enemy": e})
		host.gifts.deal(pid, id, maxi(1, roundi(Rules.damage(p) * Memory.part(amulet))))
	if amulet.get("awake", false):
		host.skills._heal(pid, maxi(1, floori(p.max_hp * Memory.part(amulet, 1) * targets.size())))


## Забрало возвращает рану тому, кто ударил. Сила ответа ограничена, чтобы удар босса не убивал его самого.
static func _reflect(host, pid: int, eid: int, dealt: int, visor: Dictionary, now: int) -> void:
	var p: Dictionary = host.players[pid]
	host.skills._heal(pid, maxi(1, floori(dealt * Memory.part(visor, 1))))
	host._all("c_world_pulse", [p.pos, 36.0, Items.BASES.mirror_visor.glow])
	var back := mini(roundi(dealt * Memory.part(visor)), roundi(Rules.damage(p) * 1.5 * Memory.force(visor)))
	var hits := [eid]
	if visor.get("awake", false):
		hits += near(host, host.enemies[eid].pos, 90.0).filter(func(id): return id != eid).slice(0, 2)
	for id in hits:
		if host.enemies.has(id):
			Awake.practice(host, pid, visor, host.enemies[id], now)
			host._all("c_shot", [p.pos, host.enemies[id].pos, "arrow", 0.0])
			host.gifts.deal(pid, id, maxi(1, back if id == eid else roundi(back * 0.6)))


static func parry(host, pid: int, now: int) -> void:
	var p: Dictionary = host.players[pid]
	var shield := worn(p, "deep_shield")
	if shield.is_empty() or not ready(p, "_toll_at", now, 4000):
		return
	host._all("c_world_pulse", [p.pos, 70.0, Items.BASES.deep_shield.glow])
	for id in near(host, p.pos, 70.0):
		var e: Dictionary = host.enemies[id]
		Awake.practice(host, pid, shield, e, now)
		host.mine.interrupt(e, pid, now)
		host.gifts.deal(pid, id, maxi(1, roundi(Rules.damage(p) * Memory.part(shield))))
	if shield.get("awake", false):
		for other in host.skills._allies_near(p.pos, 120.0):
			var ally: Dictionary = host.players[other]
			var gain := mini(floori(ally.max_hp * Memory.part(shield, 1)), floori(ally.max_hp * 0.12 * Memory.force(shield)) - int(ally.get("shield", 0)))
			if gain > 0:
				host.gifts.shield(other, gain)


## Врага добили: пробуждённые клинки отвечают на смерть отравленных и кровоточащих.
static func kill(host, pid: int, e: Dictionary, now: int) -> void:
	var p: Dictionary = host.players[pid]
	var dots: Array = e.get("gift_dots", []).filter(func(d): return d.expiry > now)
	var blade := worn(p, "acid_blade")
	if blade.get("awake", false) and dots.any(func(d): return d.key == "poison"):
		host._all("c_world_pulse", [e.pos, 80.0, Items.BASES.acid_blade.glow])
		for id in near(host, e.pos, 80.0):
			host.gifts.add_dot(pid, host.enemies[id], "poison", Memory.part(blade, 1), {"eid": id, "enemy": host.enemies[id]})
			for d in host.enemies[id].get("gift_dots", []):
				if d.pid == pid and d.key == "poison":
					d.raw = d.dps / Memory.force(blade)          # дальше яд переходит от обычной силы, иначе он рос бы с каждым врагом
	if worn(p, "shadow_fang").get("awake", false) and (not e.get("wounds", []).is_empty() or dots.any(func(d): return d.key in ["bleed", "bleed_stack"])):
		p.gift_dash.used.clear()
		host._to(pid, "c_dash_reset")
