extends RefCounted
## Хост: четыре пугала и погреб, сундук дозорного в тени башни, ямы под пеплом, тайник мародёров по следам.

const S := preload("res://scripts/secrets.gd")
const Progress := preload("res://scripts/progress.gd")
const GOLD := Color(1, 0.85, 0.4)
const REACH := 60.0
const SHARE := 280.0
const PATIENCE := 12                 # поворотов, после которых прилетают вороны
const OPEN_MS := 90000
const PIT_MS := 45000
const PIT_HURT := 0.08
const PIT_HOLD := 1.2
const TRAIL_MS := 480000
const STEP := 13.0                   # через сколько пикселей след

var host
var dirs := [2, 2, 2, 2]             # все смотрят на запад, где бояться нечего
var turns := 0
var open_until := 0
var pit_until := {}                  # номер ямы -> когда корка нарастёт
var trail: PackedVector2Array = []   # следы от лагеря к тайнику
var trail_at := 5000                 # когда мародёры пройдут снова
var weighed := false


func world_seed() -> int:
	return int(host.burnt.plan().seed)


func tell(pid: int, text: String, color := Color.WHEAT) -> void:
	host._to(pid, "c_announce", [text, color])


# ---------- что видят игроки ----------

func farm() -> Dictionary:
	var signs: Array = S.signs(world_seed())
	var crows := []
	if turns >= PATIENCE and open_until == 0:
		for i in 4:
			if not S.right(i, signs[i], dirs[i]):
				crows.append(i)
	return {"dirs": dirs.duplicate(), "signs": signs, "crows": crows, "open": open_until > 0, "shadow": S.shadow_end(world_seed())}


func welcome(pid: int) -> void:
	host._to(pid, "c_secret", ["farm", farm()])
	host._to(pid, "c_secret", ["pits", pit_until.keys()])
	host._to(pid, "c_secret", ["trail", trail])


func tick(t: int) -> void:
	if open_until > 0 and t >= open_until:
		open_until = 0
		turns = 0
		dirs = [2, 2, 2, 2]
		host._all("c_secret", ["farm", farm()])
	_pits(t)
	if t >= trail_at:
		trail_at = t + TRAIL_MS
		if host.players.values().any(func(p): return World.region_at(p.pos) == "burnt"):
			lay_trail()
		else:
			trail_at = t + 5000


# ---------- действия ----------

func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	match what:
		"crow":
			if i >= 0 and i < 4 and p.pos.distance_to(S.CROWS[i]) <= REACH:
				_turn(pid, i)
		"note":
			if p.pos.distance_to(S.NOTE) <= REACH:
				tell(pid, "«Поверни каждое лицом к тому, чего оно боится. Крыло, клык, капля, уголь: спроси себя, где они живут. Тогда и погреб откроется.»")
		"hatch":
			if p.pos.distance_to(S.HATCH) <= REACH:
				_hatch(pid, p)
		"tower":
			if p.pos.distance_to(S.TOWER) <= REACH + 10.0:
				_tower(pid, p)
		"dig":
			if p.pos.distance_to(S.shadow_end(world_seed())) <= REACH:
				_dig(pid, p)
		"stash":
			_stash(pid, p)


func _turn(pid: int, i: int) -> void:
	if open_until > 0:
		tell(pid, "Верёвки ослабли: погреб уже открыт.")
		return
	dirs[i] = (int(dirs[i]) + 1) % 4
	turns += 1
	var signs: Array = S.signs(world_seed())
	if range(4).all(func(k): return S.right(k, signs[k], dirs[k])):
		open_until = host.gifts.now() + OPEN_MS
		for other in host.players:
			if host.players[other].pos.distance_to(S.HATCH) < SHARE:
				tell(other, "Верёвки натянулись, засов погреба отъехал!", GOLD)
		host._all("c_world_pulse", [S.HATCH, 60.0, GOLD])
	elif turns == PATIENCE:
		tell(pid, "Слетелись вороны: они садятся на те пугала, что никого не пугают.")
	host._all("c_secret", ["farm", farm()])


func _hatch(pid: int, p: Dictionary) -> void:
	if open_until == 0:
		tell(pid, "Засов держат четыре верёвки. Они тянутся к пугалам.")
	elif Progress.first(host, pid, "secret:farm", "Погреб старой фермы", roundi(Rules.typical_xp(int(p.level)) * 10.0)):
		_give(pid, p, 60, {"cloth": 4})
		tell(pid, "Погреб: +%s и ткань. Записка литейщика: «Дозорный прятал своё там, куда на закате ложится тень его башни»." % Items.format_coins(60), GOLD)
	else:
		tell(pid, "Погреб ты уже обыскал.")


func _tower(pid: int, p: Dictionary) -> void:
	var at: float = S.phase()
	if "secret:tower" in p.get("firsts", []):
		tell(pid, "Надпись стёрлась: клад дозорного уже у тебя.")
	elif S.dusk(at):
		tell(pid, "«Моё лежит там, где кончается тень.» Солнце садится: иди к концу тени!", GOLD)
	else:
		tell(pid, "«Моё лежит там, где на закате кончается тень.» До заката %s." % clock(S.until_dusk(at)))


static func clock(seconds: int) -> String:
	return "%d с" % seconds if seconds < 60 else "%d мин %02d с" % [seconds / 60, seconds % 60]


func _dig(pid: int, p: Dictionary) -> void:
	if not S.dusk(S.phase(), 0.01):
		tell(pid, "Без тени не понять, где копать. До заката %s." % clock(S.until_dusk(S.phase())))
	elif Progress.first(host, pid, "secret:tower", "Клад дозорного", roundi(Rules.typical_xp(int(p.level)) * 12.0)):
		_give(pid, p, 90, {"ingot": 2})
		var gear: Dictionary = Items.apply_level(Items.roll_drop(false, {"rare_find": 2.0}, 1, str(p.cls)), int(p.level))
		host.rewards.reserve(gear, p.pos + Vector2(0, 16), pid, 120, false)
		tell(pid, "Клад дозорного: +%s, слитки и вещь рядом с тобой." % Items.format_coins(90), GOLD)
		host._all("c_world_pulse", [S.shadow_end(world_seed()), 50.0, GOLD])
	else:
		tell(pid, "Яма пуста: клад уже у тебя.")


func _give(pid: int, p: Dictionary, coins: int, mats: Dictionary) -> void:
	p.coins += coins
	for m in mats:
		p.materials[m] = mini(999, int(p.materials.get(m, 0)) + int(mats[m]))
	host._send_self(pid)


# ---------- ямы ----------

## Корка держит шаг и ломается под бегом. Рывок перелетает яму.
func _pits(t: int) -> void:
	var changed := false
	for i in pit_until.keys():
		if t >= int(pit_until[i]):
			pit_until.erase(i)
			changed = true
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if not p.get("sprinting", false) or int(p.hp) <= 0 or int(p.get("invuln_until", 0)) > Time.get_ticks_msec() or World.region_at(p.pos) != "burnt":
			continue
		var all: Array = S.pits(World)
		for i in all.size():
			if pit_until.has(i) or p.pos.distance_to(all[i]) > S.PIT_R:
				continue
			pit_until[i] = t + PIT_MS
			changed = true
			host._hurt_player(pid, maxi(1, roundi(float(p.max_hp) * PIT_HURT)), -1, "pit")
			host._to(pid, "c_hero_effect", ["pit", PIT_HOLD, Vector2.ZERO])
			break
	if changed:
		host._all("c_secret", ["pits", pit_until.keys()])


# ---------- следы ----------

## Мародёры прошли от своего лагеря к тайнику, обходя ямы. Следы видны только вблизи.
func lay_trail() -> void:
	var g: AStarGrid2D = host.nav.grid("burnt")
	if not weighed:
		weighed = true
		for at in S.pits(World):
			var c: Vector2i = host.nav._cell(g, at)
			for x in range(-1, 2):
				for y in range(-1, 2):
					if g.is_in_boundsv(c + Vector2i(x, y)):
						g.set_point_weight_scale(c + Vector2i(x, y), 12.0)
	var camps: Array = World.zones.camps.filter(func(c): return c.kind == "looter" and World.region_at(Vector2(c.x, c.y)) == "burnt")
	var r: Rect2 = World.regions.burnt.rect.grow(-70)
	for attempt in 60:
		var camp: Dictionary = camps.pick_random()
		var to := Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y)).round()
		if World.blocked(to, 14.0) or S.on_road(World, to, 40.0) or to.distance_to(Vector2(camp.x, camp.y)) < 320.0 or S.pits(World).any(func(q): return q.distance_to(to) < 60.0):
			continue
		var way: PackedVector2Array = g.get_point_path(host.nav._free_cell(g, host.nav._cell(g, Vector2(camp.x, camp.y))), host.nav._cell(g, to))
		if way.size() < 16:
			continue
		trail = PackedVector2Array()
		var left := 0.0
		for k in way.size() - 1:
			var d: float = way[k].distance_to(way[k + 1])
			while left < d:
				trail.append(way[k].lerp(way[k + 1], left / d).round())
				left += STEP
			left -= d
		trail.append(to)
		host._all("c_secret", ["trail", trail])
		return


func _stash(pid: int, p: Dictionary) -> void:
	if trail.is_empty() or p.pos.distance_to(trail[-1]) > REACH:
		return
	var at := trail[-1]
	trail = PackedVector2Array()
	host._all("c_secret", ["trail", trail])
	for other in host.players:
		var q: Dictionary = host.players[other]
		if q.pos.distance_to(at) > SHARE:
			continue
		var coins := randi_range(25, 40)
		_give(other, q, coins, {"cloth": 2, "coal": 2})
		host.skills.give_xp(other, roundi(Rules.typical_xp(int(q.level)) * 2.0))
		tell(other, "Тайник мародёров: +%s, ткань и уголь." % Items.format_coins(coins), GOLD)
