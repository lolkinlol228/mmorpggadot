extends RefCounted
## Коронные атаки вожаков: у каждого своя, и каждая просит от героя своего.
## Поля те же, что у MOVES в enemy_moves.gd; leader — имя вожака из лагеря.

const MOVES := {
	# залил поле: ищи сухое место и уводи его на чистую землю
	"king_flood": {"who": "slime", "leader": "Король слизней", "range": [0, 170], "pose": 0.5, "cast": 0.9, "rec": 0.2, "cd": 8.0, "mult": 1.2},
	# стая бежит сквозь героя с трёх сторон по очереди: стоять нельзя, отходить надо между полосами
	"alpha_hunt": {"who": "wolf", "leader": "Вожак стаи", "range": [0, 170], "pose": 0.6, "cast": 0.8, "rec": 0.1, "cd": 9.0, "mult": 1.1},
	# паутина вокруг героя: выйти между нитями, нить держит на месте
	"weaver_net": {"who": "spider", "leader": "Паучиха-ткачиха", "range": [0, 160], "pose": 0.5, "cast": 1.0, "rec": 0.2, "cd": 10.0, "mult": 0.9},
	# идёт напролом и топает на каждом шаге, круги растут: только вбок
	"old_march": {"who": "bear", "leader": "Старый Шатун", "range": [0, 150], "cast": 2.0, "rec": 0.7, "cd": 10.0, "mult": 1.4},
	# кольцо костей сжимается к герою: пройти сквозь него в щель по времени
	"crypt_close": {"who": "undead", "leader": "Хозяин склепа", "range": [0, 170], "pose": 0.6, "cast": 0.8, "rec": 0.2, "cd": 9.0, "mult": 1.2},
	# ледяное дыхание широким веером и стылая земля перед ним: заходи за спину
	"north_breath": {"who": "bear", "leader": "Северный Шатун", "range": [0, 130], "cast": 1.1, "rec": 0.8, "cd": 9.0, "mult": 1.3},
	# исчезает в снегу и бьёт крестом из-за спины героя: развернись и уйди по диагонали
	"grey_cross": {"who": "wolf", "leader": "Седой клык", "range": [30, 170], "cast": 1.0, "rec": 0.35, "cd": 8.0, "mult": 1.3}}


static func build(m, id: String, e: Dictionary, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"king_flood":
			for i in 6:
				var at: Vector2 = aim if i == 0 else o + Vector2.from_angle(dir.angle() + TAU * i / 5.0) * (62.0 + 14.0 * (i % 2))
				if World.region_at(at) == World.region_at(o):
					m._zone(e, "circle", at, cast + 0.08 * i, {"r": 27.0, "stay": 6.5, "look": "goo", "fx": {"slow": 1.0}})
		"alpha_hunt":
			for i in 3:
				var d := dir.rotated([0.0, 2.1, -2.1][i])
				m._zone(e, "line", aim - d * 95.0, cast + 0.45 * i, {"dir": d, "r": 190.0, "width": 13.0, "look": "wolf", "melee": true})
		"weaver_net":
			for i in 3:                                          # шесть нитей через точку героя: между ними сухо
				var d := dir.rotated(0.35 + PI * i / 3.0)
				m._zone(e, "line", hero - d * 70.0, cast, {"dir": d, "r": 140.0, "width": 6.0, "stay": 4.0, "look": "web", "fx": {"slow": 1.0}})
			m._zone(e, "ring", hero, cast + 0.5, {"r": 74.0, "inner": 60.0, "look": "web", "fx": {"root": 0.9}})
		"old_march":
			var to: Vector2 = m.path(e, o + dir * 130.0)
			for i in 4:
				m._zone(e, "circle", o.lerp(to, (i + 1) / 4.0), 0.75 + 0.42 * i, {"r": 30.0 + 7.0 * i, "look": "rock", "melee": true, "fx": {"push": 24.0}})
			m._dash(e, to, 1.3, 0.7)
		"crypt_close":
			for i in 3:
				m._zone(e, "ring", aim, cast + 0.5 * i, {"r": 108.0 - 34.0 * i, "inner": 76.0 - 34.0 * i, "look": "bone"})
		"north_breath":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 120.0, "half": 0.95, "look": "frost", "fx": {"slow": 2.0}})
			for i in 3:
				m._zone(e, "circle", o + dir.rotated(0.55 * (i - 1)) * 84.0, cast, {"r": 24.0, "stay": 4.5, "look": "frost", "dmg": 0, "fx": {"slow": 1.0}})
		"grey_cross":
			var behind: Vector2 = m.path(e, hero + o.direction_to(hero) * 34.0)
			m._dash(e, behind, 0.18, 0.3)
			for i in 2:
				var d: Vector2 = behind.direction_to(hero).rotated(0.78 if i == 0 else -0.78)
				m._zone(e, "line", hero - d * 60.0, cast + 0.12 * i, {"dir": d, "r": 120.0, "width": 12.0, "look": "frost", "melee": true})
