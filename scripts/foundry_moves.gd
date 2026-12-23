extends RefCounted
## Литейная: атаки литейщика, машины и Северина. Как устроены атаки — enemy_moves.gd.
## Правило босса: бьёт цехом. Прессы ломают его же машины, вдвоём под звоном легче, а чертёж повторяет знакомых боссов.
const F := preload("res://scripts/foundry.gd")
const Burnt := preload("res://scripts/burnt_moves.gd")
const BOSS := "boss_severin"
const TOLL := 64.0                                              # так близко стоят, чтобы делить звон
const OPEN := 2600                                              # мс: столько перегретая машина стоит с открытой топкой
const TEMPER := 6000
const DRAFTS := ["Атаман", "Зеркальный", "Хор", "Буревестник"]
const MOVES := {
	"founder_swing": {"who": "founder", "range": [0, 88], "cast": 0.6, "rec": 0.45, "cd": 4.0, "mult": 1.3, "row": 0},
	"founder_spill": {"who": "founder", "range": [30, 190], "pose": 0.75, "cast": 0.9, "rec": 0.35, "cd": 8.0, "mult": 0.8, "row": 1},
	"founder_temper": {"who": "founder", "range": [0, 260], "cast": 0.9, "rec": 0.3, "cd": 14.0, "mult": 0.0, "row": 2},
	"machine_piston": {"who": "furnace_machine", "range": [0, 120], "cast": 0.65, "rec": 0.5, "cd": 5.0, "mult": 1.5, "row": 0},
	"machine_steam": {"who": "furnace_machine", "range": [0, 130], "cast": 0.85, "rec": 0.4, "cd": 7.0, "mult": 1.0, "row": 1},
	"machine_spin": {"who": "furnace_machine", "hp": 0.6, "range": [0, 140], "pose": 2.4, "cast": 0.9, "rec": 2.6, "cd": 13.0, "mult": 1.3, "row": 2},
	"sev_hammer": {"who": BOSS, "range": [0, 130], "cast": 0.75, "rec": 0.45, "cd": 4.5, "mult": 1.5, "row": 0},
	"sev_seam": {"who": BOSS, "range": [30, 330], "cast": 0.9, "rec": 0.5, "cd": 7.0, "mult": 1.3, "row": 3},
	"sev_melt": {"who": BOSS, "range": [0, 420], "pose": 0.9, "cast": 1.6, "rec": 0.3, "cd": 13.0, "mult": 1.5, "row": 2},
	"sev_hand": {"who": BOSS, "range": [70, 330], "cast": 0.8, "rec": 0.5, "cd": 8.0, "mult": 0.9, "row": 1},
	"sev_chains": {"who": BOSS, "range": [0, 420], "cast": 1.0, "rec": 0.3, "cd": 11.0, "mult": 0.8, "row": 2},
	"sev_mold": {"who": BOSS, "range": [0, 420], "pose": 0.9, "cast": 0.9, "rec": 0.2, "cd": 14.0, "mult": 1.9, "row": 1},
	"sev_signs": {"who": BOSS, "range": [0, 420], "pose": 1.2, "cast": 1.5, "rec": 0.2, "cd": 10.0, "mult": 1.2, "row": 2},
	"sev_draft": {"who": BOSS, "hp": 0.7, "range": [0, 420], "cast": 1.5, "rec": 0.5, "cd": 12.0, "mult": 1.3, "row": 2},
	"sev_floor": {"who": BOSS, "hp": 0.7, "range": [0, 420], "pose": 1.2, "cast": 1.5, "rec": 0.3, "cd": 17.0, "mult": 1.4, "row": 3},
	"sev_toll": {"who": BOSS, "hp": 0.35, "range": [0, 420], "cast": 3.0, "rec": 0.8, "cd": 19.0, "mult": 3.0, "row": 0},
}


static func works(m):
	return m.host.land.riddles.foundry


## Кого литейщик может закалить: соседа без брони.
static func kin(m, e: Dictionary) -> Dictionary:
	for o in m.host.enemies.values():
		if o != e and o.kind in ["founder", "furnace_machine"] and o.pos.distance_to(e.pos) < 150.0 and not o.has("guard") and int(o.hp) > 0 and World.region_at(o.pos) == World.region_at(e.pos):
			return o
	return {}


static func can(m, id: String, e: Dictionary) -> bool:
	return id != "founder_temper" or not kin(m, e).is_empty()


static func build(m, id: String, e: Dictionary, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"founder_swing":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 86.0, "half": 0.62, "look": "melt", "melee": true})
		"founder_spill":                                         # три лужи: под ноги и по обе стороны
			for i in 3:
				Burnt.pool(m, e, aim + dir.orthogonal() * [0.0, 36.0, -36.0][i] - dir * absf([0.0, 12.0, 12.0][i]), cast + 0.12 * i, 20.0, 3.0)
		"machine_piston":
			m._zone(e, "line", o, cast, {"dir": dir, "r": 124.0, "width": 13.0, "look": "rock", "melee": true, "fx": {"push": 74.0}})
		"machine_steam":
			m._zone(e, "cone", o, cast, {"dir": dir, "r": 132.0, "half": 0.42, "look": "steam", "fx": {"slow": 1.2}})
		"machine_spin":
			m._zone(e, "circle", o, cast, {"r": 72.0, "stay": 1.5, "look": "steam", "pulse": true})
		"sev_hammer":                                            # удар и волна по плитам следом
			var at := o + dir * 46.0
			m._zone(e, "circle", at, cast, {"r": 50.0, "look": "rock", "melee": true})
			m._zone(e, "ring", at, cast + 0.5, {"r": 104.0, "inner": 54.0, "look": "sound"})
		"sev_seam":
			m._zone(e, "line", o, cast, {"dir": dir, "r": 300.0, "width": 15.0, "look": "rock"})
			for i in 5:
				var at := o + dir * (66.0 + 54.0 * i)
				if F.in_pit(at):
					Burnt.pool(m, e, at, cast + 0.08 * i, 19.0, 4.0)
		"sev_melt":                                              # открыл летку: одно русло, а под конец сразу два
			var own := 0
			for i in 3:
				if F.LANES[i].has_point(hero):
					own = i
			var hot := [own]
			if float(e.hp) <= float(e.max_hp) * 0.35:
				hot.append((own + (1 if randf() < 0.5 else 2)) % 3)
			for i in hot:
				var lane: Rect2 = F.LANES[i]
				m._zone(e, "line", Vector2(lane.get_center().x, lane.position.y), cast, {"dir": Vector2.DOWN, "r": lane.size.y, "width": lane.size.x * 0.5 - 6.0, "stay": 1.3, "look": "melt", "pulse": true})
			works(m).pour_lanes(hot, cast)
		"sev_hand":
			m._zone(e, "line", o, cast, {"dir": dir, "r": 330.0, "width": 12.0, "look": "chain", "fx": {"pull": 300.0}})
		"sev_chains":                                            # падают сверху, потом ещё раз туда, куда отбежал
			for pid in m.targets(e, 460.0):
				var p: Dictionary = m.host.players[pid]
				m._zone(e, "circle", p.pos, cast, {"r": 26.0, "look": "chain", "fx": {"root": 1.1}})
				m._zone(e, "circle", F.hold(m.host.combat.predict(p, cast + 0.7)), cast + 0.7, {"r": 32.0, "look": "chain", "fx": {"root": 1.1}})
		"sev_mold":                                              # створки сходятся: рывок вырывает, потом форму сжимает
			m._zone(e, "circle", aim, cast, {"r": 36.0, "look": "mold", "dmg": 0, "fx": {"root": 1.9}})
			m._zone(e, "circle", aim, cast + 1.5, {"r": 42.0, "look": "mold"})
			m.host._all("c_secret", ["fd_mold", [aim, cast, cast + 1.5]])
		"sev_signs":
			for i in 9:
				var at := F.hold(hero + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * 2.4) * (34.0 + 15.0 * i)))
				m._zone(e, "circle", at, cast + 0.1 * i, {"r": 25.0, "look": "chalk", "sign": i % 3})
		"sev_draft":
			e.move.draft = randi() % DRAFTS.size()
			m.host._all("c_secret", ["fd_draft", [e.id, e.move.draft, cast + 0.6]])
			_draft(m, e, int(e.move.draft), aim, dir, hero, cast)
		"sev_floor":                                             # плиты калятся через одну, потом наоборот
			var first := randi() % 2
			for i in 6:
				m._zone(e, "line", Vector2(F.PIT.position.x, F.PIT.position.y + 22.0 + 43.5 * i), cast + (0.0 if i % 2 == first else 1.3), {"dir": Vector2.RIGHT, "r": F.PIT.size.x, "width": 17.0, "look": "melt"})
		"sev_toll":
			var here: Array = m.targets(e, 460.0)
			e.move.marked = here.pick_random() if not here.is_empty() else -1
			m.host._all("c_secret", ["fd_toll", [e.move.marked, cast]])


## Чертежи помнят всех, кого Северин собирал чужими руками.
static func _draft(m, e: Dictionary, i: int, aim: Vector2, dir: Vector2, hero: Vector2, cast: float) -> void:
	match i:
		0:                                                       # залп стрелков с гряды
			for k in 5:
				var x := hero.x + 58.0 * (k - 2)
				if x > F.PIT.position.x and x < F.PIT.end.x:
					m._zone(e, "line", Vector2(x, F.PIT.position.y), cast + 0.1 * k, {"dir": Vector2.DOWN, "r": F.PIT.size.y, "width": 10.0, "look": "arrow"})
		1:                                                       # лучи зеркал сходятся на герое
			for k in 3:
				var d := dir.rotated(k * PI / 3.0)
				m._zone(e, "line", hero - d * 210.0, cast + 0.25 * k, {"dir": d, "r": 420.0, "width": 11.0, "look": "spark"})
		2:                                                       # три голоса: кольцо за кольцом
			for k in 3:
				m._zone(e, "ring", e.pos, cast + 0.5 * k, {"r": 100.0 + 90.0 * k, "inner": 30.0 + 90.0 * k, "look": "sound"})
		3:                                                       # перья падают веером
			for k in 8:
				m._zone(e, "circle", F.hold(hero + Vector2.from_angle(k * 2.4) * (14.0 + 19.0 * k)), cast + 0.07 * k, {"r": 30.0, "look": "wind"})


static func finish(m, id: String, e: Dictionary, mv: Dictionary) -> void:
	match id:
		"founder_temper":
			var o := kin(m, e)
			if not o.is_empty():
				o.guard = {"until": m.now() + TEMPER, "front": 0.45, "back": 0.45, "dir": Vector2.RIGHT}
				o.facing = o.pos.direction_to(e.pos)
				m._guard_view(o, TEMPER / 1000.0, PI)
				m.host._all("c_shot", [e.pos, o.pos, "goo", 0.0])
		"machine_spin":                                          # перегрелась: топка настежь
			e.guard = {"until": m.now() + OPEN, "front": 1.6, "back": 1.6, "dir": mv.dir}
			m.host._all("c_secret", ["fd_hot", [e.id, OPEN / 1000.0]])
		"sev_toll":
			_toll(m, e, mv)


## Звон делится на всех, кто встал рядом. Наковальня берёт на себя половину, если герой один.
static func _toll(m, e: Dictionary, mv: Dictionary) -> void:
	var pid := int(mv.marked)
	if not m.host.players.has(pid) or int(m.host.players[pid].hp) <= 0:
		return
	var at: Vector2 = m.host.players[pid].pos
	var near: Array = m.targets(e, 900.0).filter(func(o): return m.host.players[o].pos.distance_to(at) <= TOLL)
	var parts := near.size() + int(at.distance_to(F.ANVIL) <= TOLL and near.size() == 1)
	m.host._all("c_world_pulse", [at, TOLL, Color(1.0, 0.85, 0.45)])
	for o in near:
		m.host._hurt_player(o, maxi(1, roundi(float(mv.dmg) / parts)), int(e.id), "ranged")


static func died(m, e: Dictionary) -> void:
	if e.kind == BOSS:
		works(m).boss_down()


static func tick(_host, e: Dictionary) -> void:
	if e.kind == BOSS:
		e.pos = F.hold(e.pos)


## Северин видит только тех, кто спустился в яму. Сверху его закрывает колокол.
static func sees(e: Dictionary, at: Vector2) -> bool:
	return e.kind != BOSS or F.in_pit(at)
