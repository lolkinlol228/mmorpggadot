extends RefCounted
## Хост: каждый бой с боссом устроен по-своему. Атаки лежат в enemy_moves.gd, а здесь то, что меняет само поле.
##   Голем — кончается место: край круга загорается и подступает, из земли выходят валуны.
##   Страж — пропадает свет: видно только рядом, а его удар по колоколу глушит его и зажигает лампы.
##   Поджигатель — огонь сам расползается по двору, вода из бочек его гасит (burnt_moves.gd).
##   Вожаки — у каждого один приём, которого нет ни у кого (leader_moves.gd).

const Shape := preload("res://scripts/zone_shape.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
const Burnt := preload("res://scripts/burnt_moves.gd")
const STAGES := [0.7, 0.35]                  # доля здоровья, ниже которой бой меняется
const FIRE := [0.0, 205.0, 145.0]            # Голем: радиус уцелевшего круга по ступеням
const FIRE_WIDTH := 110.0
const FIRE_WAIT := 3000                      # мс: земля трескается, потом горит
const FIRE_STEP := 500
const FIRE_DMG := 0.45                       # доля урона Голема за каждые полсекунды в огне
const STONES := 4
const BELLS := [Vector2(3400, 398), Vector2(3318, 258), Vector2(3478, 262)]
const BELL_R := 15.0
const BELL_CD := 16000
const BELL_LIGHT := 6.0                      # секунд света после звона
const BELL_OPEN := 2200                      # мс: Страж оглушён собственным ударом
const ANGER := {"boss_severin": [1.0, 1.1, 1.2], "boss_stormbird": [1.0, 1.1, 1.2], "boss_choir": [1.0, 1.1, 1.2], "boss_mirror": [1.0, 1.1, 1.2], "boss_ataman": [1.0, 1.1, 1.2], "boss_bog_mother": [1.0, 1.1, 1.2], "boss_pike": [1.0, 1.1, 1.2], "boss_mushroom": [1.0, 1.1, 1.2], "golem": [1.0, 1.15, 1.3], "warden": [1.0, 1.15, 1.3]}

var host


func now() -> int:
	return Time.get_ticks_msec()


static func is_boss(e: Dictionary) -> bool:
	return e.kind in preload("res://scripts/boss_kinds.gd").FULL


static func anger(e: Dictionary) -> float:
	return float(ANGER[e.kind][stage_of(e)]) if is_boss(e) else 1.0


static func stage_of(e: Dictionary) -> int:
	var part := float(e.hp) / maxf(1.0, float(e.max_hp))
	return 2 if part <= STAGES[1] else (1 if part <= STAGES[0] else 0)


func tick() -> void:
	for e in host.enemies.values():
		if not is_boss(e) and not e.has("leader"):
			continue
		if int(e.hp) >= int(e.max_hp):
			if e.has("fight"):                           # все ушли, босс отдохнул: поле снова целое
				over(e)
			continue
		if not e.has("fight"):
			e.fight = {"stage": 0, "at": 0, "lit": 0, "bells": {}}
			_send(e)
		if not is_boss(e) and e.kind != "arsonist":
			continue
		var stage := stage_of(e)
		if stage > int(e.fight.stage):
			_enter(e, stage)
		if e.kind == "golem":
			_burn(e)
		elif e.kind == "arsonist":
			Burnt.crawl(host, e)


func _enter(e: Dictionary, stage: int) -> void:
	e.fight.stage = stage
	e.fight.at = now() + FIRE_WAIT
	if e.kind == "golem":
		var turn := randf() * TAU
		for i in STONES:
			var at: Vector2 = center(e) + Vector2.from_angle(turn + TAU * i / STONES) * float(FIRE[stage]) * 0.55
			if not World.blocked(at, 6.0) and World.region_at(at) == World.region_at(e.pos):
				host.moves.boulder(e, at, 25.0)
	_send(e)


func center(e: Dictionary) -> Vector2:
	return e.get("home", e.pos)


## Огонь по краю круга. Внутри безопасно, проскочить насквозь можно, стоять нельзя.
func _burn(e: Dictionary) -> void:
	var f: Dictionary = e.fight
	if int(f.stage) == 0 or now() < int(f.at) or now() < int(f.get("next", 0)):
		return
	f.next = now() + FIRE_STEP
	var dmg := maxi(1, roundi(float(Items.ENEMIES[e.kind].dmg) * host.combat.dmg_mult(e) * FIRE_DMG))
	for pid in host.players.keys():
		var p: Dictionary = host.players[pid]
		if int(p.get("hp", 0)) > 0 and World.region_at(p.pos) == World.region_at(e.pos) and burning(e, p.pos):
			host._hurt_player(pid, dmg, e.id, "ranged")


func burning(e: Dictionary, at: Vector2) -> bool:
	if not e.has("fight") or int(e.fight.stage) == 0 or e.kind != "golem":
		return false
	var d := at.distance_to(center(e))
	var r := float(FIRE[int(e.fight.stage)])
	return d > r and d < r + FIRE_WIDTH


## Зона врага ударила. Прицельный удар Стража, накрывший колокол, глушит его самого.
func landed(z: Dictionary) -> void:
	if z.shape not in ["line", "cone"] or not host.enemies.has(int(z.eid)):
		return
	var e: Dictionary = host.enemies[int(z.eid)]
	if e.kind != "warden" or not e.has("fight") or int(e.fight.stage) == 0:
		return
	for i in BELLS.size():
		if now() >= int(e.fight.bells.get(i, 0)) and _covers(z, BELLS[i]):
			ring(e, i)
			return


func _covers(z: Dictionary, at: Vector2) -> bool:
	for i in 8:
		if Shape.hits(z, at + Vector2.from_angle(TAU * i / 8.0) * BELL_R):
			return true
	return Shape.hits(z, at)


func ring(e: Dictionary, i: int) -> void:
	for b in BELLS.size():                               # остывают все сразу, иначе Стража можно глушить без конца
		e.fight.bells[b] = now() + BELL_CD
	e.fight.lit = now() + int(BELL_LIGHT * 1000.0)
	host.combat.cancel(e)
	e.phase = ""
	e.ring_at = maxi(int(e.get("ring_at", 0)), now() + 6000)
	e.open_until = now() + BELL_OPEN
	host._all("c_world_pulse", [BELLS[i], 70.0, Color(1.0, 0.84, 0.45)])
	_send(e, i)


func state(e: Dictionary, rung := -1) -> Dictionary:
	var f: Dictionary = e.fight
	var out := {"id": e.id, "kind": e.kind, "name": str(e.get("leader", Items.ENEMIES[e.kind].name)), "stage": int(f.stage),
		"center": center(e), "wait": maxf(0.0, (int(f.at) - now()) / 1000.0), "lit": maxf(0.0, (int(f.lit) - now()) / 1000.0), "rung": rung}
	if e.kind == "golem":
		out.r = FIRE[int(f.stage)]
		out.width = FIRE_WIDTH
	elif e.kind == "warden":
		out.bells = BELLS.map(func(b): return maxf(0.0, (int(f.bells.get(BELLS.find(b), 0)) - now()) / 1000.0))
	return out


func _send(e: Dictionary, rung := -1) -> void:
	host._all("c_boss_fight", [state(e, rung)])


## Герой вошёл в мир посреди чужого боя.
func sync(pid: int) -> void:
	for e in host.enemies.values():
		if e.has("fight"):
			host._to(pid, "c_boss_fight", [state(e)])


func over(e: Dictionary) -> void:
	if e.kind == "arsonist":
		Burnt.clear(host, int(e.id))
	if e.has("fight"):
		e.erase("fight")
		host._all("c_boss_fight", [{"id": e.id, "stage": -1}])
