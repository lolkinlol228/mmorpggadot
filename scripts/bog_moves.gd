extends RefCounted
## Гнилые топи: атаки пиявки, болотника и Болотной Матки. Как устроены атаки — enemy_moves.gd.
## Правила боя с Маткой (кормёжка, яйца, «удача лечит её») — в tick и в bog_host.gd.
const Sites := preload("res://scripts/adventure_sites.gd")
const Swamp := preload("res://scripts/swamp.gd")
const BOSS := "boss_bog_mother"
const HATCH := 5000              # мс: столько яйцо лежит, потом из него выходит пиявка
const LUCK := 6000               # мс: столько удачные удары лечат Матку
const BROOD_MAX := 4
const MOVES := {
	"leech_latch": {"who": "leech", "range": [0, 115], "cast": 0.55, "rec": 0.3, "cd": 6.0, "mult": 1.1, "row": 0},
	"leech_spit": {"who": "leech", "range": [30, 165], "cast": 0.5, "rec": 0.2, "cd": 7.0, "mult": 0.9, "row": 1},
	"leech_burst": {"who": "leech", "hp": 0.5, "range": [0, 60], "cast": 1.15, "rec": 0.5, "cd": 12.0, "mult": 1.8, "row": 2},
	"bog_fist": {"who": "bogman", "range": [0, 74], "cast": 0.75, "rec": 0.4, "cd": 5.0, "mult": 1.5, "row": 0},
	"bog_throw": {"who": "bogman", "range": [35, 190], "cast": 0.75, "rec": 0.25, "cd": 7.0, "mult": 1.0, "row": 1},
	"bog_sink": {"who": "bogman", "range": [40, 220], "cast": 1.2, "rec": 0.45, "cd": 11.0, "mult": 1.5, "row": 2},
	"mother_tongue": {"who": BOSS, "range": [50, 215], "cast": 0.7, "rec": 0.3, "cd": 6.0, "mult": 1.3, "row": 0},
	"mother_jump": {"who": BOSS, "range": [40, 230], "cast": 1.0, "rec": 0.6, "cd": 7.0, "mult": 1.7, "row": 1},
	"mother_brood": {"who": BOSS, "range": [0, 240], "cast": 0.9, "rec": 0.3, "cd": 18.0, "mult": 0.0, "row": 2},
	"mother_mire": {"who": BOSS, "range": [0, 230], "cast": 0.9, "rec": 0.25, "cd": 9.0, "mult": 0.8, "row": 2},
	"mother_spit": {"who": BOSS, "range": [30, 220], "cast": 0.65, "rec": 0.25, "cd": 6.0, "mult": 1.2, "row": 2},
	"mother_push": {"who": BOSS, "range": [0, 95], "cast": 0.85, "rec": 0.35, "cd": 8.0, "mult": 1.2, "row": 3},
	"mother_swallow": {"who": BOSS, "hp": 0.7, "range": [0, 66], "cast": 0.95, "rec": 1.8, "cd": 12.0, "mult": 1.9, "row": 0},
	"mother_eggs": {"who": BOSS, "hp": 0.7, "range": [0, 240], "cast": 1.0, "rec": 0.3, "cd": 20.0, "mult": 0.0, "row": 3},
	"mother_luck": {"who": BOSS, "hp": 0.7, "range": [0, 240], "cast": 1.0, "rec": 0.2, "cd": 22.0, "mult": 0.0, "row": 3},
	"mother_dive": {"who": BOSS, "hp": 0.35, "range": [0, 260], "cast": 1.35, "rec": 0.7, "cd": 11.0, "mult": 2.0, "row": 1},
}


static func _brood(host, e: Dictionary) -> int:
	return host.enemies.values().filter(func(a): return a.get("parent_boss", -1) == e.id).size()


static func can(m, id: String, e: Dictionary) -> bool:
	if e.get("role", "") == "egg":
		return false
	if id in ["mother_brood", "mother_eggs"]:
		return _brood(m.host, e) + (2 if id == "mother_brood" else 3) <= BROOD_MAX
	return true


## Герой, который стоит дальше всех: за ним Матка ныряет.
static func _farthest(m, e: Dictionary, near: Vector2) -> Vector2:
	var out := near
	for pid in m.targets(e, 280.0):
		if m.host.players[pid].pos.distance_to(e.pos) > out.distance_to(e.pos):
			out = m.host.players[pid].pos
	return out


static func build(m, id: String, e: Dictionary, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"leech_latch":
			var to: Vector2 = m.path(e, aim)
			m._zone(e, "line", o, cast, {"dir": dir, "r": maxf(40.0, o.distance_to(to) + 12.0), "width": 11.0, "look": "blood", "melee": true, "fx": {"drain": 0.14, "slow": 0.8}})
			m._dash(e, to, 0.18, cast - 0.18)
		"leech_spit":
			m.host._all("c_shot", [o, aim, "goo", 0.0])
			m._zone(e, "circle", aim, 0.7, {"r": 23.0, "stay": 2.4, "look": "blood", "fx": {"slow": 0.8}})
		"leech_burst":
			m._zone(e, "circle", o, cast, {"r": 58.0, "look": "blood", "fx": {"push": 34.0}})
		"bog_fist":
			m._zone(e, "circle", o + dir * 38.0, cast, {"r": 40.0, "look": "goo", "melee": true, "fx": {"root": 0.7}})
		"bog_throw":
			m.host._all("c_shot", [o, aim, "goo", 0.0])
			m._zone(e, "circle", aim, 0.95, {"r": 40.0, "stay": 3.4, "look": "goo", "fx": {"slow": 1.2}})
		"bog_sink", "mother_dive":
			var boss := id == "mother_dive"
			var at := _farthest(m, e, hero) if boss else aim + dir * 26.0      # болотник выходит за спиной
			var to: Vector2 = m.path(e, at)
			m._zone(e, "circle", to, cast, {"r": 62.0 if boss else 38.0, "look": "goo", "melee": true, "fx": {"push": 40.0}})
			m._dash(e, to, 0.5, cast - 0.55)
			if boss:
				m._zone(e, "ring", to, cast + 0.45, {"r": 128.0, "inner": 74.0, "look": "water", "fx": {"push": 30.0}})
		"mother_tongue":
			m._zone(e, "line", o, cast, {"dir": dir, "r": 215.0, "width": 11.0, "look": "blood", "fx": {"pull": 120.0}})
		"mother_jump":
			var to: Vector2 = m.path(e, aim)
			m._dash(e, to, 0.35, cast - 0.35)
			m._zone(e, "circle", to, cast, {"r": 58.0, "look": "goo", "melee": true})
			m._zone(e, "ring", to, cast + 0.4, {"r": 112.0, "inner": 62.0, "look": "water", "fx": {"push": 30.0}})
		"mother_mire":
			var who: Array = m.targets(e, 260.0)
			for i in maxi(3, who.size()):
				var at: Vector2 = m.host.players[who[i]].pos if i < who.size() else hero + Vector2.from_angle(randf() * TAU) * randf_range(48.0, 90.0)
				m._zone(e, "circle", at, cast + 0.12 * i, {"r": 35.0, "stay": 3.6, "look": "goo", "fx": {"slow": 1.1}})
		"mother_spit":
			for i in 3:                                          # сначала по сторонам, потом в середину
				var at: Vector2 = o + dir.rotated([-0.45, 0.45, 0.0][i]) * maxf(60.0, o.distance_to(aim))
				m._zone(e, "circle", at, cast + 0.22 * i, {"r": 32.0, "look": "goo"})
		"mother_push":
			m._zone(e, "circle", o, cast, {"r": 95.0, "look": "sound", "fx": {"push": 66.0}})
		"mother_swallow":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 76.0, "half": 0.8, "look": "blood", "melee": true, "fx": {"root": 1.6, "drain": 0.03}})
		"mother_luck":
			m._zone(e, "circle", o, cast, {"r": 40.0, "look": "goo", "dmg": 0})


static func finish(m, id: String, e: Dictionary, mv: Dictionary) -> void:
	match id:
		"mother_swallow":                                        # раздутое брюхо открыто: бей сейчас
			e.guard = {"until": m.now() + 1800, "front": 1.4, "back": 1.4, "dir": mv.dir}
		"mother_luck":
			e.bad_luck = m.now() + LUCK
			m.host.land.riddles.bog.luck_turned(e, LUCK / 1000.0)
		"mother_brood":
			var who: Array = m.targets(e, 280.0)
			for i in 2:
				var target: int = who[i % who.size()] if not who.is_empty() else int(mv.pid)
				var mini: Dictionary = m.spawn_mini("leech", Sites.open_point(World, e.pos + Vector2(-34 + 68 * i, 14)), e, "warrior", target)
				mini.parent_boss = e.id
		"mother_eggs":
			for i in 3:
				var at: Vector2 = Sites.open_point(World, e.pos + Vector2.from_angle(TAU * i / 3.0 + 0.5) * 78.0)
				var egg: Dictionary = m.spawn_mini("leech", at, e, "egg")
				egg.parent_boss = e.id
				egg.hatch_at = m.now() + HATCH
				egg.stun_until = m.now() + HATCH + 500


static func died(m, e: Dictionary) -> void:
	if e.kind != BOSS:
		return
	for a in m.host.enemies.values():
		if a.get("parent_boss", -1) == e.id:
			m.host.host_enemies.despawn(a.id)


static func tick(host, e: Dictionary) -> void:
	if e.has("hatch_at") and Time.get_ticks_msec() >= int(e.hatch_at):
		var boss: Dictionary = host.enemies.get(int(e.parent_boss), {})
		host.host_enemies.despawn(e.id)
		if not boss.is_empty():
			var who: Array = host.moves.targets(boss, 280.0)
			var mini: Dictionary = host.moves.spawn_mini("leech", e.pos, boss, "warrior", who.pick_random() if not who.is_empty() else -1)
			mini.parent_boss = boss.id
	elif e.kind == BOSS and e.has("bad_luck") and Time.get_ticks_msec() >= int(e.bad_luck):
		e.erase("bad_luck")
