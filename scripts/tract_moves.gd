extends RefCounted
## Западный тракт: атаки разбойников со щитом и с луком и Атамана. Как устроены атаки — enemy_moves.gd.
const Sites := preload("res://scripts/adventure_sites.gd")
const Tract := preload("res://scripts/tract.gd")
const BOSS := "boss_ataman"
const GANG_MAX := 3
const CLIFF := 372.0             # с этой высоты стреляют лучники на гряде (местная координата y)
const DUEL := 7000               # мс: столько длится поединок, чужие удары по Атаману слабее
const DUEL_ALIEN := 0.35
const CARTS := [Vector2(150, 462), Vector2(428, 460), Vector2(310, 520)]   # места у повозок, куда он запрыгивает
const MOVES := {
	"club_swing": {"who": "shield_bandit", "range": [0, 72], "cast": 0.6, "rec": 0.35, "cd": 4.5, "mult": 1.4, "row": 0},
	"door_bash": {"who": "shield_bandit", "range": [24, 130], "cast": 0.65, "rec": 0.45, "cd": 7.0, "mult": 1.2, "row": 1},
	"door_cover": {"who": "shield_bandit", "range": [40, 220], "cast": 0.4, "rec": 0.1, "cd": 11.0, "mult": 0.0, "row": 2},
	"bow_shot": {"who": "bow_bandit", "range": [40, 230], "cast": 0.65, "rec": 0.2, "cd": 4.0, "mult": 1.3, "row": 0},
	"bow_rope": {"who": "bow_bandit", "range": [40, 220], "cast": 0.8, "rec": 0.25, "cd": 9.0, "mult": 0.7, "row": 1},
	"bow_trap": {"who": "bow_bandit", "range": [0, 95], "cast": 0.45, "rec": 0.2, "cd": 10.0, "mult": 1.0, "row": 2},
	"ataman_cuts": {"who": BOSS, "range": [0, 80], "cast": 0.6, "rec": 0.5, "cd": 4.5, "mult": 1.2, "row": 0},
	"ataman_whip": {"who": BOSS, "range": [50, 220], "cast": 0.7, "rec": 0.3, "cd": 6.0, "mult": 1.2, "row": 1},
	"ataman_disarm": {"who": BOSS, "range": [30, 190], "cast": 0.85, "rec": 0.4, "cd": 13.0, "mult": 0.8, "row": 1},
	"ataman_whistle": {"who": BOSS, "range": [0, 260], "cast": 0.8, "rec": 0.3, "cd": 14.0, "mult": 0.9, "row": 2},
	"ataman_barrels": {"who": BOSS, "range": [40, 280], "cast": 0.9, "rec": 0.3, "cd": 12.0, "mult": 1.2, "row": 2},
	"ataman_cart": {"who": BOSS, "range": [0, 230], "cast": 0.95, "rec": 0.5, "cd": 10.0, "mult": 1.1, "row": 3},
	"ataman_purse": {"who": BOSS, "hp": 0.7, "range": [30, 240], "cast": 0.8, "rec": 0.2, "cd": 15.0, "mult": 1.1, "row": 1},
	"ataman_duel": {"who": BOSS, "hp": 0.7, "range": [0, 220], "cast": 0.9, "rec": 0.4, "cd": 20.0, "mult": 1.3, "row": 3},
	"ataman_smoke": {"who": BOSS, "hp": 0.7, "range": [0, 260], "cast": 1.15, "rec": 0.7, "cd": 12.0, "mult": 1.7, "row": 0},
	"ataman_rush": {"who": BOSS, "hp": 0.35, "range": [0, 300], "cast": 1.3, "rec": 0.4, "cd": 12.0, "mult": 2.0, "row": 2},
}


static func _gang(host, e: Dictionary) -> int:
	return host.enemies.values().filter(func(a): return a.get("parent_boss", -1) == e.id).size()


static func can(m, id: String, e: Dictionary) -> bool:
	match id:
		"door_cover":                                            # щит нужен, когда есть кого прикрыть или самому худо
			return float(e.hp) < float(e.max_hp) * 0.6 or m.host.enemies.values().any(func(o): return o.kind == "bow_bandit" and o.pos.distance_to(e.pos) < 160.0)
		"ataman_duel":
			return not e.has("duel")
	return true


static func build(m, id: String, e: Dictionary, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"club_swing":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 74.0, "half": 0.75, "look": "hit", "melee": true, "fx": {"push": 26.0}})
		"door_bash":
			var to: Vector2 = m.path(e, o + dir * minf(120.0, o.distance_to(aim) + 24.0))
			m._zone(e, "line", o, cast, {"dir": dir, "r": o.distance_to(to) + 18.0, "width": 17.0, "look": "rock", "melee": true, "fx": {"push": 60.0}})
			m._dash(e, to, 0.22, cast - 0.2)
		"bow_shot":
			m._zone(e, "line", o, cast, {"dir": dir, "r": 240.0, "width": 7.0, "look": "arrow"})
		"bow_rope":
			m._zone(e, "circle", aim, cast, {"r": 25.0, "look": "web", "fx": {"root": 1.1}})
		"bow_trap":
			m._zone(e, "circle", aim, 0.9, {"r": 19.0, "stay": 6.0, "look": "bone", "fx": {"root": 0.8}})
			m._dash(e, m.path(e, o - dir * 85.0), 0.3, cast - 0.3)
		"ataman_cuts":
			m._zone(e, "cone", o, cast, {"dir": dir.rotated(-0.35), "r": 84.0, "half": 0.75, "look": "cut", "melee": true})
			m._zone(e, "cone", o, cast + 0.32, {"dir": dir.rotated(0.35), "r": 92.0, "half": 0.75, "look": "cut", "melee": true})
		"ataman_whip":
			m._zone(e, "line", o, cast, {"dir": dir, "r": 225.0, "width": 10.0, "look": "cut", "fx": {"pull": 70.0}})
		"ataman_disarm":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 190.0, "half": 0.16, "look": "cut", "fx": {"disarm": 2.0}})
		"ataman_whistle":
			var who: Array = m.targets(e, 320.0)
			for i in maxi(4, who.size() * 2):
				var at: Vector2 = m.host.players[who[i]].pos if i < who.size() else hero + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 95.0)
				var top := Vector2(at.x + randf_range(-60.0, 60.0), Tract.ORIGIN.y + CLIFF)
				m._zone(e, "circle", at, cast + 0.35 + 0.16 * i, {"r": 24.0, "look": "arrow"})
				m.host.get_tree().create_timer(cast + 0.05 + 0.16 * i).timeout.connect(func():
					if m.host.enemies.has(e.id): m.host._all("c_shot", [top, at, "arrow", 0.0]))
		"ataman_barrels":
			var side := 1.0 if dir.x >= 0.0 else -1.0             # катятся от него к герою, между ними остаётся проход
			var gap := randi_range(0, 3)
			for i in 4:
				if i != gap:
					m._zone(e, "line", Vector2(o.x - side * 30.0, Tract.ORIGIN.y + 412.0 + 44.0 * i), cast + 0.18 * i, {"dir": Vector2(side, 0), "r": 330.0, "width": 16.0, "look": "rock", "fx": {"push": 40.0}})
		"ataman_cart":
			var spots: Array = CARTS.map(func(c): return Tract.ORIGIN + c)
			spots.sort_custom(func(a, b): return a.distance_to(hero) > b.distance_to(hero))
			var to: Vector2 = m.path(e, spots[0])
			m._dash(e, to, 0.4, 0.25)
			for a in [-0.32, 0.0, 0.32]:
				m._zone(e, "line", to, cast + 0.15 * absf(a), {"dir": to.direction_to(aim).rotated(a), "r": 280.0, "width": 8.0, "look": "arrow"})
		"ataman_purse":
			m._zone(e, "circle", aim, cast, {"r": 30.0, "look": "spark", "dmg": 0})
		"ataman_duel":
			m._zone(e, "ring", hero, cast, {"r": 130.0, "inner": 62.0, "look": "sound", "fx": {"push": 60.0}})
		"ataman_smoke":
			var at := hero
			for pid in m.targets(e, 300.0):
				if m.host.players[pid].pos.distance_to(o) > at.distance_to(o):
					at = m.host.players[pid].pos
			m._zone(e, "circle", o, 0.35, {"r": 58.0, "stay": 1.4, "look": "ash", "dmg": 0, "fx": {"blind": 1.2}})
			var to: Vector2 = m.path(e, at + o.direction_to(at) * 34.0)
			m._dash(e, to, 0.3, cast - 0.45)
			m._zone(e, "cone", to, cast, {"dir": to.direction_to(at), "r": 88.0, "half": 1.0, "look": "cut", "melee": true})
		"ataman_rush":
			var way := 1.0 if hero.x < Tract.BOSS.x else -1.0
			var from := Vector2(Tract.PASS.position.x if way > 0.0 else Tract.PASS.end.x, clampf(hero.y, Tract.PASS.position.y + 34.0, Tract.PASS.end.y - 34.0))
			m._zone(e, "line", from, cast, {"dir": Vector2(way, 0), "r": Tract.PASS.size.x, "width": 27.0, "look": "rock", "fx": {"push": 80.0}})
			m.host._all("c_secret", ["road_rush", [from, way, cast]])


static func finish(m, id: String, e: Dictionary, mv: Dictionary) -> void:
	match id:
		"bow_shot":
			m.host._all("c_shot", [e.pos, e.pos + mv.dir * 240.0, "arrow", 0.0])
		"bow_rope":
			m.host._all("c_shot", [e.pos, mv.aim, "snare", 0.0])
		"door_cover":
			e.guard = {"until": m.now() + 2600, "front": 0.25, "back": 1.25, "dir": mv.dir}
			m._guard_view(e, 2.6, 1.1)
		"ataman_whistle":                                        # ниже 70% на свист выходят и люди
			if float(e.hp) <= float(e.max_hp) * 0.7 and _gang(m.host, e) < GANG_MAX:
				for i in mini(2, GANG_MAX - _gang(m.host, e)):
					var mini: Dictionary = m.spawn_mini(["shield_bandit", "bow_bandit"][i], Sites.open_point(World, e.pos + Vector2(-70 + 140 * i, 10)), e, "warrior", int(mv.pid))
					mini.parent_boss = e.id
		"ataman_purse":
			var near := -1
			for pid in m.targets(e, 300.0):                      # кто ближе к кошелю, за тем и охота
				if near == -1 or m.host.players[pid].pos.distance_to(mv.aim) < m.host.players[near].pos.distance_to(mv.aim):
					near = pid
			if near != -1:
				e.hunt = {"pid": near, "left": 3, "next": m.now() + 500, "dmg": int(mv.dmg)}
				m.host.combat.provoked(e, near)
				m.host.land.riddles.road.marked(near)
		"ataman_duel":
			e.duel = {"pid": int(mv.pid), "until": m.now() + DUEL}
			m.host.combat.provoked(e, int(mv.pid))
			m.host.land.riddles.road.duel(e, int(mv.pid), DUEL / 1000.0)


static func died(m, e: Dictionary) -> void:
	if e.kind != BOSS:
		return
	for a in m.host.enemies.values():
		if a.get("parent_boss", -1) == e.id:
			m.host.host_enemies.despawn(a.id)


static func tick(host, e: Dictionary) -> void:
	if e.kind != BOSS:
		return
	var t := Time.get_ticks_msec()
	if e.has("duel"):
		var who: Dictionary = host.players.get(int(e.duel.pid), {})
		if t >= int(e.duel.until) or who.is_empty() or int(who.hp) <= 0:
			e.erase("duel")
	if e.has("hunt") and t >= int(e.hunt.next):
		var p: Dictionary = host.players.get(int(e.hunt.pid), {})
		if p.is_empty() or int(p.hp) <= 0 or int(e.hunt.left) <= 0 or p.pos.distance_to(e.pos) > 360.0:
			e.erase("hunt")
			return
		e.hunt.left -= 1
		e.hunt.next = t + 700
		host._all("c_shot", [e.pos, p.pos, "knife", 0.0])
		host.moves._zone(e, "circle", p.pos, 0.75, {"r": 30.0, "look": "cut", "dmg": int(e.hunt.dmg)})


## Во время поединка чужие удары по Атаману почти не ранят.
static func alien(e: Dictionary, pid: int) -> float:
	return DUEL_ALIEN if e.has("duel") and int(e.duel.pid) != pid and Time.get_ticks_msec() < int(e.duel.until) else 1.0
