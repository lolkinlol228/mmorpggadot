extends RefCounted
## Утонувший город: атаки утопца, медузы и Хора утопленных. Как устроены атаки — enemy_moves.gd.
## Правило босса: поёт не весь хор. Кто молчит, там тихо; кто сбился, того и бей.
const S := preload("res://scripts/sunken.gd")
const BOSS := "boss_choir"
const VOICES := [-44, -30, -15, 0, 15, 30, 44]                  # где стоят певцы от ног хора
const SPOTS := [Vector2(-120, 20), Vector2(-60, 96), Vector2(20, 60), Vector2(92, 100), Vector2(140, 24)]   # свечи на полу от BOSS
const SAFE := 40.0                                              # свет последней свечи
const WRONG_PART := 0.03                                        # столько здоровья надо снять у сбившегося, чтобы хор не взял верх
const MUTE := 9000                                              # мс: столько молчат трубы в доме
const MOVES := {
	"net_lash": {"who": "drowned", "range": [0, 80], "cast": 0.6, "rec": 0.35, "cd": 4.5, "mult": 1.25, "row": 0},
	"leg_drag": {"who": "drowned", "range": [44, 150], "cast": 0.75, "rec": 0.4, "cd": 7.0, "mult": 1.1, "row": 1},
	"held_bubble": {"who": "drowned", "range": [50, 220], "cast": 0.95, "rec": 0.35, "cd": 9.0, "mult": 0.8, "row": 2},
	"jelly_touch": {"who": "jellyfish", "range": [0, 72], "cast": 0.5, "rec": 0.3, "cd": 4.0, "mult": 1.2, "row": 0},
	"jelly_shock": {"who": "jellyfish", "range": [0, 130], "cast": 1.05, "rec": 0.5, "cd": 8.0, "mult": 1.5, "row": 1},
	"jelly_link": {"who": "jellyfish", "range": [0, 200], "cast": 0.8, "rec": 0.3, "cd": 9.0, "mult": 1.2, "row": 2},
	"choir_wave": {"who": BOSS, "range": [0, 210], "cast": 0.75, "rec": 0.45, "cd": 5.5, "mult": 1.2, "row": 0},
	"choir_halves": {"who": BOSS, "range": [0, 260], "cast": 1.15, "rec": 0.5, "cd": 9.0, "mult": 1.4, "row": 1},
	"choir_high": {"who": BOSS, "range": [30, 280], "cast": 0.85, "rec": 0.5, "cd": 7.5, "mult": 1.1, "row": 2},
	"choir_low": {"who": BOSS, "range": [0, 260], "cast": 1.0, "rec": 0.5, "cd": 9.0, "mult": 1.3, "row": 3},
	"choir_refrain": {"who": BOSS, "range": [0, 240], "pose": 2.3, "cast": 0.85, "rec": 0.4, "cd": 11.0, "mult": 1.2, "row": 0},
	"choir_mute": {"who": BOSS, "hp": 0.7, "range": [0, 280], "cast": 1.1, "rec": 0.3, "cd": 24.0, "mult": 1.3, "row": 3},
	"choir_hands": {"who": BOSS, "hp": 0.7, "range": [0, 280], "pose": 0.8, "cast": 0.9, "rec": 0.3, "cd": 11.0, "mult": 1.0, "row": 3},
	"choir_whirl": {"who": BOSS, "hp": 0.7, "range": [0, 280], "cast": 1.2, "rec": 0.4, "cd": 15.0, "mult": 1.5, "row": 2},
	"choir_wrong": {"who": BOSS, "hp": 0.7, "range": [0, 280], "cast": 3.4, "rec": 0.6, "cd": 20.0, "mult": 1.6, "row": 1},
	"choir_candles": {"who": BOSS, "hp": 0.35, "range": [0, 300], "cast": 2.2, "rec": 1.4, "cd": 19.0, "mult": 2.2, "row": 2},
}


static func can(m, id: String, e: Dictionary) -> bool:
	match id:
		"jelly_shock":
			return _wet(m, e.pos)
		"jelly_link":
			return not friend(m, e).is_empty()
		"choir_wrong":
			return int(e.get("wrong_until", 0)) < m.now()
	return true


static func water(m):
	return m.host.land.riddles.sunken


static func _wet(m, at: Vector2) -> bool:
	return S.wet(at, water(m).flow, water(m).hall)


## Ближняя к медузе подруга, с которой можно разделить ток.
static func friend(m, e: Dictionary) -> Dictionary:
	var out := {}
	var best := 190.0
	for o in m.host.enemies.values():
		if o.kind == "jellyfish" and o.id != e.id and int(o.hp) > 0 and o.pos.distance_to(e.pos) < best:
			best = o.pos.distance_to(e.pos)
			out = o
	return out


static func voice(e: Dictionary, i: int) -> Vector2:
	return e.pos + Vector2(VOICES[i], 4)


## Голос хора слышен только внутри дома.
static func _sing(m, e: Dictionary, shape: String, at: Vector2, warn: float, args: Dictionary) -> void:
	args.hall = true
	m._zone(e, shape, at, warn, args)


static func build(m, id: String, e: Dictionary, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"net_lash":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 82.0, "half": 0.7, "look": "web", "melee": true, "fx": {"root": 0.7}})
		"leg_drag":                                              # тащит к себе на дно и выбивает воздух
			m._zone(e, "line", o, cast, {"dir": dir, "r": 156.0, "width": 10.0, "look": "water", "fx": {"pull": 90.0, "air": 18.0}})
		"held_bubble":                                           # держит, но дышать в нём можно
			m._zone(e, "circle", aim, cast, {"r": 25.0, "look": "water", "fx": {"bubble": 1.5}})
		"jelly_touch":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 74.0, "half": 0.6, "look": "spark", "melee": true, "fx": {"slow": 1.0}})
		"jelly_shock":                                           # ток идёт только по воде: сухая ступень спасает
			m._zone(e, "circle", o, cast, {"r": 92.0, "look": "spark", "wet": true, "fx": {"slow": 0.8}})
		"jelly_link":
			var to: Dictionary = friend(m, e)
			if not to.is_empty():
				m._zone(e, "line", o, cast, {"dir": o.direction_to(to.pos), "r": o.distance_to(to.pos), "width": 9.0, "stay": 1.6, "pulse": true, "look": "spark", "beam": true})
				m._zone(e, "circle", to.pos, cast, {"r": 40.0, "look": "spark", "wet": true})
		"choir_wave":                                            # волна идёт от ближних к дальним, за ней пусто
			for i in 3:
				_sing(m, e, "ring", o, cast + 0.28 * i, {"r": 78.0 + 66.0 * i, "inner": 12.0 + 66.0 * i, "look": "sound", "fx": {"push": 26.0}})
		"choir_halves":                                          # половины поют по сторонам, напротив среднего тихо
			for side in [-1, 1]:
				_sing(m, e, "cone", o, cast, {"dir": Vector2.DOWN.rotated(1.68 * side), "r": 290.0, "half": 1.46, "look": "sound"})
			_sing(m, e, "cone", o, cast + 1.0, {"dir": Vector2.DOWN, "r": 290.0, "half": 0.32, "look": "sound"})
		"choir_high":                                            # семь голосов сходятся на герое веером
			for i in 7:
				var from := voice(e, i)
				_sing(m, e, "line", from, cast + 0.09 * absi(i - 3), {"dir": from.direction_to(aim + Vector2((i - 3) * 17.0, 0)), "r": 300.0, "width": 7.0, "look": "sound"})
		"choir_low":
			for pid in m.targets(e, 300.0):
				_sing(m, e, "circle", m.host.players[pid].pos, cast, {"r": 50.0, "look": "water", "fx": {"slow": 1.3, "air": 24.0}})
			_sing(m, e, "circle", o, cast + 0.4, {"r": 86.0, "look": "water", "fx": {"push": 48.0, "air": 12.0}})
		"choir_refrain":                                         # раз, два, пауза, три: из круга, в круг, из круга
			_sing(m, e, "circle", aim, cast, {"r": 42.0, "look": "sound"})
			_sing(m, e, "ring", aim, cast + 0.5, {"r": 108.0, "inner": 34.0, "look": "sound"})
			_sing(m, e, "circle", aim, cast + 1.45, {"r": 84.0, "look": "sound"})
		"choir_mute":
			for i in S.HALL_VENTS:
				_sing(m, e, "circle", S.VENTS[i], cast, {"r": 46.0, "look": "water", "fx": {"push": 40.0}})
		"choir_hands":                                           # руки растут по следу и вокруг
			var who: Array = m.targets(e, 300.0)
			for i in maxi(9, who.size() + 6):
				var at: Vector2 = m.host.players[who[i]].pos if i < who.size() else hero + Vector2.from_angle(i * 2.4) * (36.0 + 11.0 * i)
				_sing(m, e, "circle", at, cast + 0.11 * i, {"r": 21.0, "look": "shade", "fx": {"root": 0.8}})
		"choir_whirl":
			var eye := S.HALL.get_center() + Vector2(0, 40)
			_sing(m, e, "ring", eye, cast, {"r": 150.0, "inner": 42.0, "stay": 2.6, "look": "water", "dmg": 0, "fx": {"pull": 34.0}})
			_sing(m, e, "circle", eye, cast + 1.4, {"r": 42.0, "stay": 1.2, "pulse": true, "look": "water", "fx": {"air": 14.0}})
		"choir_wrong":                                           # сбился крайний: он открыт, остальные закрывают его собой
			var i := 0 if hero.x > o.x else 6
			e.wrong_until = m.now() + int(cast * 1000.0)
			e.move.hp = int(e.hp)
			e.guard = {"until": e.wrong_until, "front": 1.5, "back": 0.45, "half": 0.95, "dir": Vector2.LEFT if i == 0 else Vector2.RIGHT}
			m.host._all("c_secret", ["sunken_wrong", [e.id, VOICES[i], cast]])
		"choir_candles":                                         # свечи гаснут по одной; у последней голос не достаёт
			var order := range(SPOTS.size())
			order.sort_custom(func(a, b): return hero.distance_to(S.BOSS + SPOTS[a]) < hero.distance_to(S.BOSS + SPOTS[b]))
			var last: int = order[randi_range(1, 3)]             # не под ногами и не на другом конце зала
			order.erase(last)
			order.shuffle()
			order.append(last)
			e.move.safe = S.BOSS + SPOTS[last]
			m.host._all("c_secret", ["sunken_candles", [order, cast]])


static func finish(m, id: String, e: Dictionary, mv: Dictionary) -> void:
	match id:
		"choir_mute":
			water(m).mute(MUTE)
		"choir_candles":
			_sing(m, e, "ring", mv.safe, 1.1, {"r": 430.0, "inner": SAFE, "look": "shade", "dmg": int(mv.dmg)})
		"choir_wrong":
			e.erase("guard")
			if int(mv.hp) - int(e.hp) < ceili(float(e.max_hp) * WRONG_PART):     # не помешали: сбившийся попал в ноту, и дом содрогнулся
				_sing(m, e, "ring", e.pos, 0.9, {"r": 300.0, "inner": 58.0, "look": "sound", "dmg": int(mv.dmg), "fx": {"push": 40.0, "silence": 1.5}})
			else:
				e.stun_until = maxi(int(e.get("stun_until", 0)), m.now() + 1600)
				m.host._all("c_world_pulse", [e.pos, 60.0, Color(1.0, 0.85, 0.5)])


## Кого зона не трогает: голос не выходит из дома, ток не идёт по сухому.
static func spares(host, z: Dictionary, at: Vector2) -> bool:
	return (z.get("hall", false) and not S.in_hall(at)) or (z.get("wet", false) and not S.wet(at, host.land.riddles.sunken.flow, host.land.riddles.sunken.hall))


static func died(_m, _e: Dictionary) -> void:
	pass


static func tick(_host, _e: Dictionary) -> void:
	pass
