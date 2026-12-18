extends RefCounted
## Атаки Тихого озера. Поля те же, что у MOVES в enemy_moves.gd; row — ряд позы на листе.
## Краб: боковой рывок со щипком и защита клешнёй — спереди почти неуязвим, бей сзади.
## Водяная змея: бросок по линии, струя воды отталкивает, ныряет и выходит под героем.

const Sites := preload("res://scripts/adventure_sites.gd")
const MOVES := {
	"crab_side": {"who": "crab", "range": [0, 70], "cast": 0.5, "rec": 0.2, "cd": 5.0, "mult": 1.6, "row": 1},
	"crab_guard": {"who": "crab", "range": [0, 150], "cast": 2.0, "rec": 0.1, "cd": 10.0, "mult": 2.0, "row": 2},
	"snake_lunge": {"who": "water_snake", "range": [0, 150], "cast": 0.55, "rec": 0.25, "cd": 5.0, "mult": 1.8, "row": 1},
	"snake_spit": {"who": "water_snake", "range": [70, 180], "cast": 0.6, "rec": 0.2, "cd": 7.0, "mult": 1.3, "row": 2},
	"snake_dive": {"who": "water_snake", "range": [60, 200], "cast": 1.2, "rec": 0.25, "cd": 10.0, "mult": 2.0, "row": 0}}
const GUARD := 0.15              # столько урона проходит в клешню спереди; сзади — с прибавкой


static func can(_m, _id: String, _e: Dictionary) -> bool:
	return true


static func build(m, id: String, e: Dictionary, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"crab_side":                                         # шаг вбок и щипок туда, где окажется герой
			var to: Vector2 = m.path(e, o + dir.orthogonal() * (38.0 if randf() < 0.5 else -38.0))
			m._dash(e, to, 0.22, 0.05)
			m._zone(e, "cone", to, cast, {"dir": to.direction_to(aim), "r": 60.0, "half": 0.75, "look": "hit", "melee": true})
		"crab_guard":                                        # закрылся клешнёй: спереди почти не пробить, со спины — легче
			e.guard = {"until": m.now() + int(cast * 1000.0), "front": GUARD, "back": 1.25, "dir": dir}
			m._guard_view(e, cast, 2.2)
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 58.0, "half": 0.9, "look": "hit", "melee": true})   # и щёлкает в конце
		"snake_lunge":
			var to: Vector2 = m.path(e, o + dir * minf(140.0, o.distance_to(aim) + 18.0))   # останавливается на герое, а не за ним
			m._zone(e, "line", o, cast, {"dir": dir, "r": maxf(48.0, o.distance_to(to) + 14.0), "width": 12.0, "look": "hit", "melee": true})
			m._dash(e, to, 0.18, cast - 0.12)
		"snake_spit":
			m._zone(e, "line", o, cast, {"dir": dir, "r": 175.0, "width": 13.0, "look": "water", "fx": {"slow": 1.2}})   # мокрый — медленнее, тут же бросок
		"snake_dive":                                        # ушла под воду, тень скользит к герою, выходит под ним
			m._zone(e, "circle", o, 0.3, {"r": 24.0, "look": "water", "dmg": 0})
			var up: Vector2 = m.path(e, aim)                   # выходит там, где герой будет
			m._dash(e, up, 0.7, 0.35)
			m._zone(e, "circle", up, cast, {"r": 40.0, "look": "water", "melee": true})


static func finish(_m, _id: String, _e: Dictionary, _mv: Dictionary) -> void:
	pass


static func died(_m, _e: Dictionary) -> void:
	pass


static func tick(_host, _e: Dictionary) -> void:
	pass
