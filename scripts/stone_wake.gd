extends RefCounted
## Хост: как будят путевые камни старых мест. У каждого места своё дело, проснувшийся камень хранится
## в firsts как "stone:<id>" и засчитывается всем, кто стоял рядом.

const Stones := preload("res://scripts/way_stones.gd")
const Progress := preload("res://scripts/progress.gd")
# Полевые цветы Тихих лугов: ключ, название, где растёт, цвет лепестков.
const FLOWERS := [["poppy", "Мак", Vector2(1000, 4400), Color(0.86, 0.22, 0.2)],
	["cornflower", "Василёк", Vector2(2600, 4250), Color(0.35, 0.5, 0.95)],
	["buttercup", "Лютик", Vector2(2300, 4900), Color(0.98, 0.85, 0.25)]]
const CAMPFIRE := Vector2(4100, 1180)     # костёр у входа на перевал
const EMBER := 25000                      # мс: столько живёт огонь в руках
const HOWL := 12000                       # мс тишины после ответа на вой
const WOLF_CALM := 180000                 # мс: стая не отвечает тому, кто недавно убил волка
const ECHO := 6000                        # мс неподвижности после удара в пещере
const SHARE := 200.0                      # кто стоит так близко к камню, будит его вместе
const LEECHES := 3                       # столько пиявок спит под мхом у камня топей
const XP := 10.0                          # в «врагах», как открытие нового места
const NEVER := -(1 << 40)


static func install(data: Dictionary) -> void:
	for i in FLOWERS.size():
		var f: Array = FLOWERS[i]
		data.zones.interact.append({"kind": "burnt", "action": "flower", "id": str(i), "label": "Сорвать: " + str(f[1]), "x": f[2].x, "y": f[2].y, "h": 30})
	data.props.append({"k": "campfire0", "x": CAMPFIRE.x, "y": CAMPFIRE.y})
	data.rects.append([CAMPFIRE.x - 7, CAMPFIRE.y - 6, 14, 6])
	data.zones.interact.append({"kind": "burnt", "action": "ember", "id": "", "label": "Взять огонь", "x": CAMPFIRE.x, "y": CAMPFIRE.y + 8, "h": 34})


static func state(p: Dictionary) -> Dictionary:
	return p.get_or_add("wake", {})


## Что видит клиент: сорванные цветы и сколько секунд ещё горит огонь.
static func private(p: Dictionary) -> Dictionary:
	var w := state(p)
	return {"flowers": w.get("flowers", []).duplicate(), "ember": maxf(0.0, float(int(w.get("ember", 0)) - Time.get_ticks_msec()) / 1000.0)}


static func act(host, pid: int, what: String, id: String) -> String:
	var p: Dictionary = host.players[pid]
	var w := state(p)
	var t := Time.get_ticks_msec()
	match what:
		"flower":
			var i := int(id) if id.is_valid_int() else -1
			if i < 0 or i >= FLOWERS.size() or p.pos.distance_to(FLOWERS[i][2]) > 62.0 or Stones.awake(p, "meadow"):
				return ""
			var have: Array = w.get_or_add("flowers", [])
			if FLOWERS[i][0] in have:
				return "%s уже у тебя." % FLOWERS[i][1]
			have.append(FLOWERS[i][0])
			return "%s сорван. Цветов: %d из 3. Отнеси их к путевому камню лугов." % [FLOWERS[i][1], have.size()]
		"ember":
			if p.pos.distance_to(CAMPFIRE) > 62.0 or Stones.awake(p, "highlands"):
				return ""
			w.ember = t + EMBER
			w.ember_from = t
			host._all("c_world_pulse", [p.pos, 22.0, Color(1.0, 0.6, 0.25)])
			return "Огонь в руках. %d секунд, чтобы донести его до камня на севере. Одна рана, и ветер его задует." % (EMBER / 1000)
		"wake":
			return touch(host, pid, id)
	return ""


## Герой трогает спящий камень: принёс ли он то, что камень просит.
static func touch(host, pid: int, id: String) -> String:
	var p: Dictionary = host.players[pid]
	if not Stones.STONES.has(id) or p.pos.distance_to(Stones.STONES[id].pos) > Stones.NEAR or Stones.awake(p, id):
		return ""
	var w := state(p)
	var t := Time.get_ticks_msec()
	match id:
		"meadow":
			if w.get("flowers", []).size() >= FLOWERS.size():
				w.erase("flowers")
				wake(host, pid, id)
				return ""
			return "Камень ждёт три разных цветка: мак, василёк и лютик. У тебя %d." % w.get("flowers", []).size()
		"highlands":
			return "Камень холодный. Огонь берут у костра у входа на перевал."
		"forest":
			if host.get_node("/root/World").night < 0.5:
				return "Днём камень молчит. Приходи ночью и ответь на вой."
			if t - int(p.get("wolf_at", -WOLF_CALM)) < WOLF_CALM:
				return "Ты недавно убил волка. Стая не ответит, пока не пройдёт три минуты."
			w.howl = t
			host._all("c_world_pulse", [p.pos, 40.0, Color(0.7, 0.8, 1.0)])
			return "Ты завыл в ответ. Теперь стой тихо и не поднимай оружие."
		"sands":
			return "Стекло помнит камень, а земля нет. Встань на его место и не шевелись."
		"foundry":
			if "secret:foundry_corner" in p.get("firsts", []):
				wake(host, pid, id)
				return ""
			return "У камня отбит угол, на сколе видна форма. Такая же лежит в литейном дворе, у западной стены. Отлей ему недостающий угол."
		"sky":
			var have: int = range(3).filter(func(k): return "secret:sky_chunk%d" % k in p.get("firsts", [])).size()
			if have == 3:
				wake(host, pid, id)
				return ""
			return "Камень раскололся вместе с горой. Осколков у тебя: %d из 3. Они на мельнице, у камнерезов и на козьем выпасе." % have
		"sunken":
			return "Огонь в камне не дышит. Возьми пузырь у трубы и донеси его сюда, не получив ни одной раны."
		"swamp":
			if w.has("leeches"):
				return "Пиявки ещё живы: отбейся от них у камня."
			w.leeches = []
			for k in LEECHES:
				var at: Vector2 = host.Sites.open_point(host.get_node("/root/World"), Stones.STONES.swamp.pos + Vector2.from_angle(TAU * k / LEECHES + 0.5) * 62.0)
				var eid: int = host.host_enemies.spawn_at("leech", at, maxi(13, int(p.level)), "warrior", true)
				host.combat.provoked(host.enemies[eid], pid)
				w.leeches.append(eid)
			host._all("c_world_pulse", [Stones.STONES.swamp.pos, 40.0, Color(0.7, 0.3, 0.35)])
			return "Под мхом спали пиявки! Отбейся от них, и камень проснётся."
		"cave":
			return "Ударь рядом с камнем один раз и замри, пока не стихнет эхо."
	return str(Stones.STONES[id].how) + "."


static func tick(host) -> void:
	var t := Time.get_ticks_msec()
	for pid in host.players.keys():
		var p: Dictionary = host.players[pid]
		var w: Dictionary = p.get("wake", {})
		if int(p.hp) <= 0:
			for key in ["ember", "howl", "echo", "leeches"]:
				w.erase(key)
			continue
		if w.has("ember"):
			_ember(host, pid, p, w, t)
		if w.has("howl"):
			_howl(host, pid, p, w, t)
		if w.has("leeches"):
			_leeches(host, pid, p, w)
		_echo(host, pid, p, w, t)


static func _ember(host, pid: int, p: Dictionary, w: Dictionary, t: int) -> void:
	var stone: Vector2 = Stones.STONES.highlands.pos
	if int(p.get("hurt_at", 0)) > int(w.ember_from) or t > int(w.ember):
		w.erase("ember")
		host._to(pid, "c_announce", ["Огонь погас. Вернись к костру.", Color.ORANGE])
		host._send_self(pid)
	elif p.pos.distance_to(stone) <= Stones.NEAR:
		w.erase("ember")
		host._all("c_world_pulse", [stone, 40.0, Color(1.0, 0.6, 0.25)])
		wake(host, pid, "highlands")


static func _leeches(host, pid: int, p: Dictionary, w: Dictionary) -> void:
	if p.pos.distance_to(Stones.STONES.swamp.pos) > SHARE * 1.5:
		w.erase("leeches")
		host._to(pid, "c_announce", ["Ты ушёл, и мох снова закрыл камень.", Color.ORANGE])
	elif not w.leeches.any(func(eid): return host.enemies.has(eid)):
		w.erase("leeches")
		wake(host, pid, "swamp")


static func _howl(host, pid: int, p: Dictionary, w: Dictionary, t: int) -> void:
	var stone: Vector2 = Stones.STONES.forest.pos
	var start := int(w.howl)
	if p.pos.distance_to(stone) > Stones.NEAR + 20.0 or int(p.get("atk_at", NEVER)) > start or int(p.get("hurt_at", NEVER)) > start:
		w.erase("howl")
		host._to(pid, "c_announce", ["Стая замолчала. Ответь на вой ещё раз и стой тихо.", Color.ORANGE])
	elif t - start >= HOWL:
		w.erase("howl")
		host._all("c_announce", ["Издалека отвечает стая.", Color(0.7, 0.8, 1.0)])
		wake(host, pid, "forest")


static func _echo(host, pid: int, p: Dictionary, w: Dictionary, t: int) -> void:
	var stone: Vector2 = Stones.STONES.cave.pos
	if p.pos.distance_to(stone) > Stones.NEAR + 20.0 or Stones.awake(p, "cave"):
		w.erase("echo")
		return
	var hit := int(p.get("atk_at", 0))
	if not w.has("echo"):
		if hit > 0 and t - hit < 400:
			w.echo = hit
			host._all("c_world_pulse", [stone, 30.0, Color(0.6, 0.75, 0.9)])
			host._to(pid, "c_announce", ["Удар ушёл эхом по пещере. Замри.", Color(0.6, 0.75, 0.9)])
		return
	var start := int(w.echo)
	if hit > start or int(p.get("moved_at", NEVER)) > start + 150 or int(p.get("hurt_at", NEVER)) > start:
		w.erase("echo")
		host._to(pid, "c_announce", ["Эхо сбилось. Ударь ещё раз и не двигайся.", Color.ORANGE])
	elif t - start >= ECHO:
		w.erase("echo")
		wake(host, pid, "cave")


## Будит камень для героя и всех, кто стоит рядом с камнем.
static func wake(host, pid: int, id: String) -> void:
	var stone: Vector2 = Stones.STONES[id].pos
	for other in host.players.keys():
		var q: Dictionary = host.players[other]
		if other != pid and (int(q.hp) <= 0 or q.pos.distance_to(stone) > SHARE):
			continue
		if Stones.awake(q, id):
			continue
		Progress.first(host, other, "stone:" + id, "путевой камень «%s» проснулся" % Stones.STONES[id].name, roundi(Rules.typical_xp(int(q.level)) * XP))
		host._send_self(other)
	host._all("c_world_pulse", [stone, 52.0, Color(0.5, 0.9, 0.88)])
