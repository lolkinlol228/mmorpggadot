extends RefCounted
## Парящие скалы: атаки грифона, каменной птицы и Буревестника. Как устроены атаки — enemy_moves.gd.
## Правило босса: дерутся с ветром. У мачты не сдует и молния уйдёт в землю, но мачту саму можно зарядить.
const S := preload("res://scripts/sky.gd")
const BOSS := "boss_stormbird"
const EYE := 50.0                                               # тихий круг под птицей
const NEAR := 95.0                                              # с такого расстояния молния прыгает на соседа
const TORN := 9000                                              # мс: столько оторванный кусок висит в стороне
const FOLD := 3.0                                               # секунд каменная птица стоит столбом
const MOVES := {
	"griffin_claws": {"who": "griffin", "range": [0, 84], "cast": 0.5, "rec": 0.35, "cd": 4.0, "mult": 1.3, "row": 0},
	"griffin_gust": {"who": "griffin", "range": [0, 130], "cast": 0.85, "rec": 0.4, "cd": 8.0, "mult": 0.7, "row": 1},
	"griffin_dive": {"who": "griffin", "range": [70, 240], "cast": 0.8, "rec": 0.6, "cd": 7.0, "mult": 1.6, "row": 2},
	"stone_peck": {"who": "stone_bird", "range": [0, 72], "cast": 0.5, "rec": 0.35, "cd": 4.0, "mult": 1.3, "row": 0},
	"stone_drop": {"who": "stone_bird", "range": [40, 230], "cast": 0.95, "rec": 0.3, "cd": 7.0, "mult": 1.3, "row": 1},
	"stone_fold": {"who": "stone_bird", "hp": 0.6, "range": [0, 160], "cast": FOLD, "rec": 0.8, "cd": 14.0, "mult": 1.2, "row": 2},
	"storm_claws": {"who": BOSS, "range": [0, 120], "cast": 0.65, "rec": 0.4, "cd": 4.5, "mult": 1.3, "row": 0},
	"storm_dive": {"who": BOSS, "range": [60, 420], "cast": 0.9, "rec": 0.5, "cd": 7.0, "mult": 1.5, "row": 1},
	"storm_gust": {"who": BOSS, "range": [0, 420], "cast": 1.7, "rec": 0.4, "cd": 12.0, "mult": 0.0, "row": 2},
	"storm_bolt": {"who": BOSS, "range": [0, 420], "cast": 0.8, "rec": 0.3, "cd": 6.0, "mult": 1.2, "row": 3},
	"storm_chain": {"who": BOSS, "range": [0, 420], "cast": 1.6, "rec": 0.4, "cd": 13.0, "mult": 1.1, "row": 3},
	"storm_feathers": {"who": BOSS, "range": [0, 420], "pose": 0.8, "cast": 2.0, "rec": 0.2, "cd": 10.0, "mult": 1.2, "row": 2},
	"storm_whirl": {"who": BOSS, "hp": 0.7, "range": [0, 420], "pose": 1.0, "cast": 1.0, "rec": 0.3, "cd": 14.0, "mult": 1.1, "row": 2},
	"storm_tear": {"who": BOSS, "hp": 0.7, "range": [0, 420], "cast": 2.2, "rec": 0.5, "cd": 20.0, "mult": 0.0, "row": 0},
	"storm_nest": {"who": BOSS, "hp": 0.7, "range": [0, 420], "pose": 1.0, "cast": 5.0, "rec": 0.3, "cd": 22.0, "mult": 1.8, "row": 3},
	"storm_eye": {"who": BOSS, "hp": 0.35, "range": [0, 420], "cast": 2.6, "rec": 1.2, "cd": 19.0, "mult": 2.2, "row": 3},
}


static func sky(m):
	return m.host.land.riddles.sky


static func can(m, id: String, e: Dictionary) -> bool:
	match id:
		"storm_tear":
			return sky(m).torn < 0
		"storm_nest":
			return sky(m).charged < 0
	return true


static func build(m, id: String, e: Dictionary, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"griffin_claws":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 86.0, "half": 0.7, "look": "claw", "melee": true})
		"griffin_gust":                                          # сдувает к краю: держись мачты или стой к нему сбоку
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 135.0, "half": 0.5, "look": "wind", "fx": {"blow": 95.0}})
		"griffin_dive":
			var to: Vector2 = m.path(e, o + dir * 210.0)
			m._zone(e, "line", o, cast, {"dir": dir, "r": maxf(40.0, o.distance_to(to)), "width": 14.0, "look": "wind", "melee": true})
			m._dash(e, to, 0.22, cast - 0.22)
		"stone_peck":
			m._zone(e, "line", o, cast, {"dir": dir, "r": 76.0, "width": 11.0, "look": "rock", "melee": true})
		"stone_drop":                                            # камни летят сверху: под ноги и туда, куда хочется отбежать
			for i in 3:
				var at: Vector2 = aim if i == 0 else hero + dir.orthogonal() * 46.0 * (1 if i == 1 else -1)
				if S.solid(at):
					m._zone(e, "circle", at, cast + 0.22 * i, {"r": 26.0, "look": "rock"})
		"stone_fold":
			e.guard = {"until": m.now() + int(cast * 1000.0), "front": 0.0, "back": 0.0, "dir": dir}
			m._guard_view(e, cast, PI)
			m._zone(e, "circle", o, cast + 0.05, {"r": 62.0, "look": "rock", "fx": {"push": 40.0}})
		"storm_claws":
			for i in 2:                                          # левой, потом правой
				m._zone(e, "cone", o, cast + 0.4 * i, {"dir": dir.rotated(0.42 - 0.84 * i), "r": 124.0, "half": 0.62, "look": "claw", "melee": true})
		"storm_dive":
			var to := S.in_ring(o + dir * 400.0)
			m._zone(e, "line", o, cast, {"dir": o.direction_to(to), "r": maxf(60.0, o.distance_to(to)), "width": 24.0, "look": "spark", "melee": true, "fx": {"push": 34.0}})
			m._dash(e, to, 0.3, cast - 0.3)
		"storm_gust":
			e.move.gust = Vector2.from_angle(randi_range(0, 7) * TAU / 8.0)
			m.host._all("c_secret", ["sky_gust", [e.move.gust, cast]])
		"storm_bolt":                                            # первая в метку, вторая туда, куда герой побежит
			for pid in m.targets(e, 460.0):
				var p: Dictionary = m.host.players[pid]
				m._zone(e, "circle", p.pos, cast, {"r": 30.0, "look": "spark"})
				m._zone(e, "circle", m.host.combat.predict(p, cast + 0.55), cast + 0.55, {"r": 36.0, "look": "spark"})
		"storm_chain":
			e.move.marked = m.targets(e, 460.0)
			m.host._all("c_secret", ["sky_chain", [e.move.marked, cast]])
		"storm_feathers":
			for i in 8:
				var at := S.in_ring(hero + Vector2.from_angle(i * 2.4 + randf() * 0.4) * (16.0 + 19.0 * i))
				m._zone(e, "circle", at, cast + 0.06 * i, {"r": 30.0, "look": "spark", "feather": true})
		"storm_whirl":                                           # вихрь идёт по кругу через героя
			var v := hero - S.BOSS
			var turn := 1.0 if randf() < 0.5 else -1.0
			for i in 10:
				var at := S.in_ring(S.BOSS + v.rotated(turn * (i - 2) * 0.42) * (1.0 + 0.05 * i))
				m._zone(e, "circle", at, cast + 0.3 * i, {"r": 38.0, "stay": 0.35, "look": "wind", "fx": {"push": 46.0}})
		"storm_tear":
			var best := 0
			for i in S.PIECES.size():
				if S.PIECES[i].get_center().distance_to(hero) < S.PIECES[best].get_center().distance_to(hero):
					best = i
			sky(m).tear(best, int(cast * 1000.0), TORN)
		"storm_nest":                                            # заряжает мачту подальше от героя: успей добежать
			var far := 0
			for i in S.ARENA_MASTS:
				if S.MASTS[i].distance_to(hero) > S.MASTS[far].distance_to(hero):
					far = i
			sky(m).charge(far, int(cast * 1000.0), e, int(e.move.dmg))
		"storm_eye":                                             # безопасно только под ней
			e.move.eye = e.pos
			m._zone(e, "ring", e.pos, cast, {"r": 470.0, "inner": EYE, "look": "storm", "pulse": true})


static func finish(m, id: String, e: Dictionary, mv: Dictionary) -> void:
	match id:
		"storm_gust":
			for pid in m.targets(e, 460.0):
				sky(m).blow(pid, mv.gust, 170.0)
		"storm_chain":
			_chain(m, e, mv)


## Одному, если он у мачты, молния не страшна. Двое рядом делят её на обоих, и каждому больнее.
static func _chain(m, e: Dictionary, mv: Dictionary) -> void:
	var here: Array = mv.marked.filter(func(pid): return m.host.players.has(pid) and int(m.host.players[pid].hp) > 0)
	for pid in here:
		var p: Dictionary = m.host.players[pid]
		var close := here.filter(func(o): return o != pid and m.host.players[o].pos.distance_to(p.pos) <= NEAR).size()
		if close == 0 and sky(m).mast_at(p.pos) >= 0:
			continue
		m.host._hurt_player(pid, roundi(int(mv.dmg) * (0.6 + 0.6 * mini(2, close))), int(e.id), "ranged")


static func died(m, e: Dictionary) -> void:
	if e.kind == BOSS:
		sky(m).calm_down()


static func tick(_host, e: Dictionary) -> void:
	if e.kind == BOSS and not e.has("move"):
		e.pos = S.in_ring(e.pos)


## Кого враг видит через пустоту: каменная птица не покидает свой остров, Буревестник ждёт на вышке.
static func sees(e: Dictionary, at: Vector2) -> bool:
	if not S.inside(e.pos) or e.kind == "griffin":
		return true
	return S.isle(at) == ("nest" if e.kind == BOSS else S.isle(e.pos))
