extends RefCounted
## Стеклянные пески: атаки скорпиона, стеклянного двойника и Зеркального. Как устроены атаки — enemy_moves.gd.
## Правило босса: настоящий отбрасывает тень, отражения — нет. В зной его тень — единственное укрытие.
const Sites := preload("res://scripts/adventure_sites.gd")
const Sands := preload("res://scripts/sands.gd")
const BOSS := "boss_mirror"
const COPIES := 3
const FADE := 14000              # мс: отражения гаснут сами
const PALM := 2600               # мс: столько двойник держит ладони, снаряд в них возвращается
const SHADOW := Vector2(36, -7)  # середина тени босса от его ног
const SHADOW_R := 32.0
const MOVES := {
	"claw_snap": {"who": "scorpion", "range": [0, 66], "cast": 0.5, "rec": 0.3, "cd": 4.5, "mult": 1.2, "row": 0},
	"tail_stab": {"who": "scorpion", "range": [36, 150], "cast": 0.62, "rec": 0.35, "cd": 5.0, "mult": 1.5, "row": 1},
	"sand_dive": {"who": "scorpion", "range": [60, 240], "cast": 1.35, "rec": 0.5, "cd": 9.0, "mult": 1.5, "row": 2},
	"double_cut": {"who": "glass_double", "range": [0, 66], "cast": 0.5, "rec": 0.3, "cd": 4.0, "mult": 1.3, "row": 0},
	"double_shot": {"who": "glass_double", "range": [60, 230], "cast": 0.65, "rec": 0.3, "cd": 4.5, "mult": 1.2, "row": 0},
	"double_palm": {"who": "glass_double", "range": [50, 260], "cast": 0.35, "rec": 0.1, "cd": 8.0, "mult": 1.2, "row": 1},
	"double_burst": {"who": "glass_double", "hp": 0.6, "range": [0, 90], "cast": 0.75, "rec": 0.35, "cd": 10.0, "mult": 1.1, "row": 2},
	"image_cut": {"who": "glass_double", "range": [0, 92], "cast": 0.7, "rec": 0.5, "cd": 3.0, "mult": 1.0, "row": 0},
	"mirror_cut": {"who": BOSS, "range": [0, 88], "cast": 0.6, "rec": 0.45, "cd": 4.5, "mult": 1.2, "row": 0},
	"mirror_fan": {"who": BOSS, "range": [30, 240], "cast": 0.75, "rec": 0.35, "cd": 6.5, "mult": 1.1, "row": 1},
	"mirror_beam": {"who": BOSS, "range": [0, 280], "cast": 0.95, "rec": 0.5, "cd": 9.0, "mult": 1.4, "row": 2},
	"mirror_floor": {"who": BOSS, "range": [0, 280], "pose": 0.6, "cast": 1.0, "rec": 0.3, "cd": 12.0, "mult": 1.1, "row": 1},
	"mirror_door": {"who": BOSS, "range": [70, 300], "cast": 1.15, "rec": 0.5, "cd": 11.0, "mult": 1.3, "row": 3},
	"mirror_copies": {"who": BOSS, "hp": 0.7, "range": [0, 280], "cast": 0.9, "rec": 0.2, "cd": 22.0, "mult": 0.9, "row": 3},
	"mirror_swap": {"who": BOSS, "hp": 0.7, "range": [60, 260], "cast": 1.0, "rec": 0.35, "cd": 14.0, "mult": 1.5, "row": 2},
	"mirror_echo": {"who": BOSS, "hp": 0.7, "range": [0, 260], "cast": 0.85, "rec": 0.35, "cd": 10.0, "mult": 1.5, "row": 1},
	"mirror_heat": {"who": BOSS, "hp": 0.35, "range": [0, 280], "cast": 2.0, "rec": 0.6, "cd": 18.0, "mult": 2.4, "row": 2},
	"mirror_break": {"who": BOSS, "hp": 0.35, "range": [0, 280], "cast": 1.3, "rec": 0.8, "cd": 13.0, "mult": 1.6, "row": 3},
}


static func ranged(p: Dictionary) -> bool:
	var w = p.get("equip", {}).get("weapon")
	return w is Dictionary and str(Items.BASES.get(w.get("base", ""), {}).get("art", "")) in ["bow", "staff", "wand"]


static func images(host, e: Dictionary) -> Array:
	return host.enemies.values().filter(func(a): return a.get("parent_boss", -1) == e.id)


static func can(m, id: String, e: Dictionary) -> bool:
	if e.kind == "glass_double" and (e.get("role", "") == "image") != (id == "image_cut"):
		return false
	var hero: Dictionary = m.host.players.get(int(e.get("target", -1)), {})
	match id:
		"double_shot", "double_palm":                            # двойник держит то же оружие, что и герой
			return ranged(hero)
		"mirror_copies":
			return images(m.host, e).is_empty()
		"mirror_echo":
			return hero.has("last_skill")
		"mirror_swap", "mirror_door", "mirror_beam", "mirror_heat":
			return Sands.in_ring(e.pos, 20.0)
	return true


## Где луч из точки from выйдет на край площадки.
static func edge(from: Vector2, dir: Vector2) -> Vector2:
	var r := Sands.RING - Vector2(12, 12)
	var a := (from - Sands.BOSS) / r
	var d := dir / r
	var k := a.dot(d)
	var root := k * k - d.dot(d) * (a.dot(a) - 1.0)
	return from + dir * maxf(24.0, (-k + sqrt(maxf(0.0, root))) / d.dot(d))


static func by_distance(points: Array, at: Vector2) -> Array:
	var out := points.duplicate()
	out.sort_custom(func(a, b): return a.distance_to(at) < b.distance_to(at))
	return out


static func build(m, id: String, e: Dictionary, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"claw_snap":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 70.0, "half": 0.65, "look": "cut", "melee": true, "fx": {"root": 0.5}})
		"tail_stab":                                             # жало бьёт дальше клешней: отойти назад мало
			m._zone(e, "circle", o + dir * minf(o.distance_to(aim), 132.0), cast, {"r": 20.0, "look": "goo", "melee": true, "fx": {"slow": 1.2}})
		"sand_dive":
			var to: Vector2 = m.path(e, aim)
			e.guard = {"until": m.now() + int(cast * 1000.0), "front": 0.15, "back": 0.15, "dir": dir}
			m._dash(e, to, 0.7, 0.45)
			m._zone(e, "circle", to, cast, {"r": 36.0, "look": "rock", "fx": {"push": 36.0}})
		"double_cut":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 70.0, "half": 0.75, "look": "cut", "melee": true})
		"image_cut":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 92.0, "half": 0.7, "look": "cut", "melee": true})
		"double_shot":
			m._zone(e, "line", o, cast, {"dir": dir, "r": 240.0, "width": 7.0, "look": "arrow"})
		"double_burst":
			var to: Vector2 = m.path(e, hero + o.direction_to(hero) * 46.0)
			m._zone(e, "circle", o, cast, {"r": 50.0, "look": "frost"})
			m._dash(e, to, 0.3, cast - 0.3)
		"mirror_cut":
			m._zone(e, "cone", o, cast, {"dir": dir.rotated(-0.4), "r": 96.0, "half": 0.7, "look": "cut", "melee": true})
			m._zone(e, "cone", o, cast + 0.34, {"dir": dir.rotated(0.4), "r": 104.0, "half": 0.7, "look": "cut", "melee": true})
		"mirror_fan":
			for i in 5:
				m._zone(e, "line", o, cast + 0.07 * absi(i - 2), {"dir": dir.rotated(0.27 * (i - 2)), "r": 250.0, "width": 8.0, "look": "frost"})
		"mirror_beam":                                           # край площадки, ближнее к нему зеркало, оттуда снова в героя
			var a := edge(o, dir)
			var b: Vector2 = by_distance(Sands.MIRRORS, a)[1] + Vector2(0, 10)
			var c := edge(b, b.direction_to(hero))
			for k in 3:
				var way: Array = [[o, a], [a, b], [b, c]][k]
				m._zone(e, "line", way[0], cast + 0.32 * k, {"dir": way[0].direction_to(way[1]), "r": way[0].distance_to(way[1]), "width": 11.0, "stay": 0.5, "look": "fire", "beam": true})
		"mirror_floor":
			var who: Array = m.targets(e, 300.0)
			for i in maxi(7, who.size() + 5):
				var at: Vector2 = m.host.players[who[i]].pos if i < who.size() else Sands.BOSS + Vector2.from_angle(randf() * TAU) * (Sands.RING - Vector2(30, 30)) * sqrt(randf())
				m._zone(e, "circle", at, cast + 0.12 * i, {"r": 27.0, "stay": 2.4, "look": "frost", "fx": {"slow": 0.8}})
		"mirror_door":                                           # вошёл в одно зеркало, вышел из дальнего
			var near: Vector2 = by_distance(Sands.MIRRORS, o)[0]
			var others := by_distance(Sands.MIRRORS.filter(func(v): return v != near), hero)
			var out: Vector2 = Vector2(others[0]) + Vector2(0, 26)
			m._dash(e, near + Vector2(0, 14), 0.45, 0.1)
			e.move.exit = out
			m._zone(e, "circle", out, cast, {"r": 34.0, "look": "frost"})
			for i in 3:
				m._zone(e, "line", out, cast + 0.12, {"dir": out.direction_to(aim).rotated(0.3 * (i - 1)), "r": 240.0, "width": 9.0, "look": "frost"})
		"mirror_swap":                                           # бьёт туда, куда попадёт поменянный местами герой
			m._zone(e, "circle", o, cast + 0.7, {"r": 48.0, "look": "frost"})
			m._zone(e, "circle", hero, cast, {"r": 16.0, "look": "shade", "dmg": 0})
		"mirror_echo":
			_echo(m, e, cast, aim, dir, hero)
		"mirror_heat":                                           # выжжет всё, кроме собственной тени
			m._zone(e, "ring", o + SHADOW, cast, {"r": 330.0, "inner": SHADOW_R, "look": "fire", "heat": true})
			m._zone(e, "circle", o + SHADOW, cast, {"r": SHADOW_R, "look": "shade", "dmg": 0})
			m.host._all("c_secret", ["sands_heat", [cast]])
		"mirror_break":                                          # осколки разлетелись к краю и летят обратно
			var spin := randf() * TAU
			for i in 8:
				var far := edge(o, Vector2.from_angle(spin + TAU * i / 8.0))
				m._zone(e, "line", far, cast + 0.1 * (i % 2), {"dir": far.direction_to(o), "r": far.distance_to(o), "width": 9.0, "look": "frost"})
			m._zone(e, "circle", o, cast + 0.35, {"r": 54.0, "look": "frost", "fx": {"push": 50.0}})


## Последнее умение героя возвращается к нему той же фигурой.
static func _echo(m, e: Dictionary, cast: float, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var p: Dictionary = m.host.players.get(int(e.move.pid), {})
	var id := str(p.get("last_skill", ""))
	var sk: Dictionary = Rules.SKILLS.get(id, {"kind": "strike", "name": "", "r": 50.0})
	m.host._to(int(e.move.pid), "c_announce", ["Зеркальный повторяет: «%s»!" % sk.name, Color(0.65, 1.0, 0.92)])
	match str(sk.kind):
		"bolt", "multi":
			var n := clampi(int(sk.get("count", 1)), 1, 7)
			for i in n:
				m._zone(e, "line", e.pos, cast + 0.05 * i, {"dir": dir.rotated((i - (n - 1) / 2.0) * maxf(0.2, float(sk.get("spread", 0.0)))), "r": 250.0, "width": 9.0 if n > 1 else 13.0, "look": "spark"})
		"strike":
			m._zone(e, "circle", aim, cast, {"r": clampf(float(sk.get("r", 50.0)), 36.0, 78.0), "look": "spark"})
		"blink":
			var to: Vector2 = m.path(e, hero + e.pos.direction_to(hero) * 40.0)
			m._dash(e, to, 0.2, 0.2)
			m._zone(e, "circle", to, cast, {"r": 62.0, "look": "spark", "melee": true})
		_:                                                       # лечение и стойки он тоже крадёт
			e.move.steal = true
			m._zone(e, "ring", e.pos, cast, {"r": 96.0, "inner": 30.0, "look": "spark"})


static func finish(m, id: String, e: Dictionary, mv: Dictionary) -> void:
	var host = m.host
	match id:
		"double_shot":
			host._all("c_shot", [e.pos, e.pos + mv.dir * 240.0, "arrow", 0.0])
		"double_palm":
			e.mirror_until = m.now() + PALM
			e.mirror_dmg = int(mv.dmg)
			m._guard_view(e, PALM / 1000.0, 1.2)
		"mirror_door":
			if mv.has("exit"):
				host._all("c_world_pulse", [e.pos, 34.0, Color(0.65, 1.0, 0.92)])
				e.pos = mv.exit
				host._all("c_world_pulse", [e.pos, 34.0, Color(0.65, 1.0, 0.92)])
		"mirror_echo":
			if mv.get("steal", false):
				e.hp = mini(int(e.max_hp), int(e.hp) + roundi(float(e.max_hp) * 0.03))
				host._all("c_enemy_hit", [e.id, e.hp, 0, false])
		"mirror_swap":
			_swap(m, e, int(mv.pid))
		"mirror_copies":
			_copies(m, e, mv)


static func _swap(m, e: Dictionary, pid: int) -> void:
	var p: Dictionary = m.host.players.get(pid, {})
	if p.is_empty() or int(p.hp) <= 0 or p.pos.distance_to(e.pos) > 300.0 or World.region_at(p.pos) != World.region_at(e.pos):
		return
	var there: Vector2 = p.pos
	p.pos = e.pos
	p.moved_at = m.now()
	m.host._to(pid, "c_teleport", [p.pos, true])
	e.pos = Sites.open_point(World, there)
	for at in [p.pos, e.pos]:
		m.host._all("c_world_pulse", [at, 30.0, Color(0.65, 1.0, 0.92)])


## Он и три отражения встают вокруг героя. Все одинаковы, кроме тени.
static func _copies(m, e: Dictionary, mv: Dictionary) -> void:
	var p: Dictionary = m.host.players.get(int(mv.pid), {})
	if p.is_empty():
		return
	var spin := randf() * TAU
	var me := randi() % (COPIES + 1)
	for i in COPIES + 1:
		var at: Vector2 = p.pos + Vector2.from_angle(spin + TAU * i / (COPIES + 1)) * 92.0
		at = Sands.BOSS + (at - Sands.BOSS).limit_length(150.0) if Sands.in_ring(e.pos, 40.0) else at
		at = Sites.open_point(World, at)
		m.host._all("c_world_pulse", [at, 32.0, Color(0.65, 1.0, 0.92)])
		if i == me:
			e.pos = at
			continue
		var image: Dictionary = m.spawn_mini("glass_double", at, e, "image", int(mv.pid))
		image.parent_boss = e.id
		image.hp = 1
		image.max_hp = 1
		image.fade = m.now() + FADE
		image.burst = maxi(1, int(mv.dmg))


## Ударил отражение вместо босса — оно лопается осколками.
static func burst(m, e: Dictionary) -> void:
	m._zone(e, "circle", e.pos, 0.5, {"r": 46.0, "look": "frost", "dmg": int(e.get("burst", 1))})


## Снаряд попал в выставленные ладони: летит обратно в того, кто стрелял.
static func mirrored(host, s: Dictionary, e: Dictionary) -> bool:
	if Time.get_ticks_msec() >= int(e.get("mirror_until", 0)):
		return false
	e.mirror_until = 0
	host.shots.enemy_shot(e.id, e.pos, host.players[s.pid].pos, int(e.get("mirror_dmg", 1)), str(s.look))
	host._all("c_world_pulse", [e.pos, 26.0, Color(0.65, 1.0, 0.92)])
	return true


static func died(m, e: Dictionary) -> void:
	if e.kind == BOSS:
		for a in images(m.host, e):
			m.host.host_enemies.despawn(a.id)


static func tick(host, e: Dictionary) -> void:
	if e.get("role", "") == "image" and (Time.get_ticks_msec() >= int(e.get("fade", 0)) or not host.enemies.has(int(e.get("parent_boss", -1)))):
		host.host_enemies.despawn(e.id)
