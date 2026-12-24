extends SceneTree
## Литейная: пускает нашедшего трёх мастеров, металл идёт по заслонкам, груз поднимает решётку, до любой формы есть путь при любых цепях.
## Горячий жёлоб жжёт, но не добивает; пресс давит машину; звон делят; судьбу колокола решают голосами один раз на мир.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var game
var S
var M
var K
var t := 1000000


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Литейная"
	root.get_node("Save").WORLD_PATH = "user://autotest/foundry_world.json"     # соседние тесты читают общий файл
	S = load("res://scripts/foundry.gd")
	M = load("res://scripts/foundry_moves.gd")
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	K = h.land.riddles.foundry
	p = h.players[1]
	p.level = 25
	p.equip = {}
	p.look = {"race": "human"}
	p.gifts = []
	p.stats = {}
	fresh()
	gate()
	places()
	chains()
	pour()
	stone()
	fight()
	rules()
	fate()
	apron()
	await looks()
	print("OK foundry: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


func fresh() -> void:
	world.bell = ""                                          # чужой прогон мог записать свой выбор в общий файл
	K.read = true
	p.firsts = [S.NEED]
	p.max_hp = 1000
	p.hp = 1000
	p.coins = 500
	p.materials = {}
	p.invuln_until = 0
	p.pos = S.O + Vector2(300, 300)
	K.turned = [0, 0, 0, 0, 0]
	K.flow = {}
	K.hot = []
	K.rest_until = 0
	K.vote = {}
	h.moves.zones.clear()
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)


func step(ms := 100) -> void:
	t += ms
	K.tick(t)


func reach(from: Vector2) -> Dictionary:
	var seen := {}
	var queue: Array = [Vector2i(from / 8.0)]
	seen[queue[0]] = true
	var at := 0
	while at < queue.size():
		var c: Vector2i = queue[at]
		at += 1
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			var v := Vector2(q) * 8.0 + Vector2(4, 4)
			if not seen.has(q) and S.RECT.has_point(v) and not world.blocked(v, 6.0):
				seen[q] = true
				queue.append(q)
	return seen


func near(seen: Dictionary, at: Vector2, r := 24.0) -> bool:
	for x in range(-4, 5):
		for y in range(-4, 5):
			var q := Vector2i(at / 8.0) + Vector2i(x, y)
			if seen.has(q) and (Vector2(q) * 8.0 + Vector2(4, 4)).distance_to(at) <= r:
				return true
	return false


func exit(id: String) -> Dictionary:
	return world.exits.filter(func(e): return e.id == id)[0]


func gate() -> void:
	p.firsts = []
	p.pos = exit("sky_duct").rect.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "sky_duct")
	check(world.region_at(p.pos) == "sky", "без трёх мастеров не пускает")
	p.firsts = [S.NEED]
	p.portal_at = 0
	h.host_players.portal(1, "sky_duct")
	check(world.region_at(p.pos) == "foundry" and not world.blocked(p.pos, 6.0), "с ключами пускает")
	p.pos = exit("foundry_duct").rect.get_center()
	p.portal_at = 0
	h.host_players.portal(1, "foundry_duct")
	check(world.region_at(p.pos) == "sky" and not world.blocked(p.pos, 6.0), "и обратно")


func places() -> void:
	world.shut["pit_gate"] = S.GATE
	var shut := reach(Vector2(exit("sky_duct").to))
	check(not near(shut, S.BOSS, 40.0), "решётка закрывает яму")
	world.shut["pit_gate"] = Rect2()
	var open := reach(Vector2(exit("sky_duct").to))
	check(near(open, S.BOSS, 30.0), "за решёткой путь к Северину")
	for c in S.CAMPS:
		var at: Vector2 = S.O + Vector2(c[1], c[2])
		check(near(open if S.in_pit(at) else shut, at, 26.0), "лагерь достижим: " + str(c))
	for k in S.NODES:
		for at in k[4]:
			check(near(shut, S.O + Vector2(at[0], at[1])), "жила достижима: " + str(at))
	for s in S.spots():
		var at := Vector2(s.x, s.y)
		check(near(open if S.in_pit(at) else shut, at, 30.0), "место достижимо: " + str(s.id))
	check(near(shut, S.STONE + Vector2(0, 20), 14.0), "камень достижим")
	check(near(open, S.ANVIL + Vector2(0, 14), 20.0), "к наковальне можно встать")
	for at in S.PRESSES:
		check(near(open, at + Vector2(0, -4), 14.0), "под пресс можно зайти")
	check(world.region_at(S.TOWN_BELL) == "town" and not world.blocked(S.TOWN_BELL + Vector2(0, 8), 5.0), "на площади есть место для колокола")


## При любых цепях каждый конец достижим: перебор всех поворотов.
func chains() -> void:
	for seed in 60:
		var c: Array = S.chains(seed)
		var seen := {}
		for mask in 32:
			var turned := [0, 0, 0, 0, 0]
			for i in 5:
				if mask >> i & 1:
					turned[i] = 1 - turned[i]
					if c[i] >= 0:
						turned[c[i]] = 1 - turned[c[i]]
			seen[S.route(turned)] = true
		if seen.size() != 6:
			check(false, "не все формы достижимы: %d %s" % [seed, c])
	check(S.route([0, 0, 0, 0, 0]) == "pit" and S.route([0, 0, 1, 0, 0]) == "weight", "жёлоб ведёт в яму, груз через третье колесо")
	check(S.chains(5) == S.chains(5) and S.chains(5).count(-1) == 1, "цепи постоянны для мира")


func melt(turned: Array) -> void:
	K.turned = turned.duplicate()
	p.xp = 0                                                 # новый уровень посреди теста пересчитал бы здоровье
	p.max_hp = 1000
	p.hp = 1000
	K.rest_until = 0
	p.pos = S.TAP + Vector2(0, 12)
	K.handle(1, "tap", -1)
	p.pos = S.O + Vector2(700, 480)
	for i in 120:
		step()
		if K.flow.is_empty():
			break


func pour() -> void:
	fresh()
	step()
	check(not K.open and world.shut.pit_gate.has_area(), "сначала решётка закрыта")
	p.pos = S.TAP + Vector2(0, 12)
	K.handle(1, "tap", -1)
	var end: int = K.flow.at
	K.handle(1, "tap", -1)
	check(K.flow.at == end, "вторую плавку поверх первой не пустить")
	p.pos = S.GATES[2] + Vector2(14, 14)
	var before: Array = K.turned.duplicate()
	K.handle(1, "gate", 2)
	check(K.turned != before, "колесо крутится, пока течёт")
	K.handle(1, "gate", 0)
	check(K.turned[0] == before[0] or S.chains(K.world_seed())[2] == 0, "дальнее колесо не достать")
	fresh()
	melt([0, 0, 1, 1, 0])
	check(K.CORNER in p.firsts and p.coins == 680, "угол отлит: %s" % str(p.firsts))
	melt([0, 0, 1, 1, 0])
	check(p.coins == 680, "второй раз без награды")
	melt([1, 1, 0, 0, 0])
	check("secret:foundry_pigs" in p.firsts and int(p.materials.get("star_iron", 0)) == 2, "чушки отлиты")
	melt([1, 0, 0, 0, 0])
	check(h.enemies.values().filter(func(e): return e.kind == "furnace_machine").size() == 1, "детали стали машиной")
	for i in 6:
		melt([1, 0, 0, 0, 0])
	check(h.enemies.size() <= 2, "машин больше двух не копится")
	melt([0, 0, 0, 0, 1])
	check(not K.open and p.hp == 1000, "сток ничего не даёт")
	p.max_hp = 1000
	p.hp = 1000
	K.turned = [0, 0, 0, 0, 0]
	K.rest_until = 0
	p.pos = S.TAP + Vector2(0, 12)
	K.handle(1, "tap", -1)
	p.pos = S.BOSS
	for i in 120:
		step()
	check(p.hp < 1000 and p.hp > 700, "металл в яме обжёг: %d" % p.hp)
	p.hp = 1000
	melt([0, 0, 0, 0, 0])
	p.pos = (S.SPOUT + S.GATES[0]) * 0.5
	for i in 80:
		p.invuln_until = 0
		p.burn_at = 0
		step()
	check(p.hp < 1000 and p.hp >= 100, "горячий жёлоб жжёт и не добивает: %d" % p.hp)
	melt([0, 0, 1, 0, 0])
	step()
	check(K.open and K.WEIGHT in p.firsts and not world.shut.pit_gate.has_area(), "груз поднял решётку")


func stone() -> void:
	fresh()
	var Stones = load("res://scripts/way_stones.gd")
	var Wake = load("res://scripts/stone_wake.gd")
	p.pos = S.STONE + Vector2(0, 20)
	check("угол" in Wake.touch(h, 1, "foundry"), "без угла спит")
	p.firsts.append(K.CORNER)
	Wake.touch(h, 1, "foundry")
	check(Stones.awake(p, "foundry"), "с углом проснулся")
	p.pos = S.PLANS + Vector2(-8, 14)
	var coins: int = p.coins
	K.handle(1, "plans", -1)
	K.handle(1, "plans", -1)
	check(p.coins == coins + 200, "чертежи читают один раз")


func fight() -> void:
	fresh()
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at(M.BOSS, S.BOSS, 26)]
	for key in M.MOVES:
		var who: String = M.MOVES[key].who
		var at: Vector2 = S.BOSS if who == M.BOSS else S.O + Vector2(1360, 960)
		var foe: Dictionary = e if who == M.BOSS else h.enemies[h.host_enemies.spawn_at(who, at, 24)]
		p.pos = at + Vector2(-50, 40)
		p.hp = 1000
		check(M.can(h.moves, key, foe) or key == "founder_temper", "атака возможна: " + key)
		for draft in (4 if key == "sev_draft" else 1):
			var zones: int = h.moves.zones.size()
			h.moves.start(key, foe, 1, {"dmg": 10, "cooldown": 1.0}, 1.0)
			check(foe.has("move") and foe.move.id == key, "атака началась: " + key)
			check(h.moves.zones.size() > zones or key in ["founder_temper", "sev_toll"], "атака видна заранее: " + key)
			foe.move.until = 0
			h.moves.tick(foe)
			h.moves.drop_zones(foe.id)
			foe.erase("move")
			foe.erase("guard")
			foe.erase("dash")
	for i in M.DRAFTS.size():
		M._draft(h.moves, e, i, p.pos, Vector2.RIGHT, p.pos, 1.0)
		check(not h.moves.zones.is_empty(), "чертёж бьёт: " + M.DRAFTS[i])
		h.moves.drop_zones(e.id)


func rules() -> void:
	fresh()
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at(M.BOSS, S.BOSS, 26)]
	check(M.sees(e, S.BOSS + Vector2(60, 20)) and not M.sees(e, S.O + Vector2(760, 900)), "босс видит только яму")
	check(h.moves.guard(e, S.O + Vector2(760, 960)) == 0.0 and h.moves.guard(e, S.BOSS) > 0.0, "сверху его не достать")
	e.pos = S.O + Vector2(760, 700)
	M.tick(h, e)
	check(S.in_pit(e.pos), "из ямы не выходит")
	e.pos = S.BOSS
	p.pos = S.TAP + Vector2(0, 12)
	e.hp = int(e.max_hp * 0.9)
	K.handle(1, "tap", -1)
	check(K.flow.is_empty(), "в бою летка его")
	step()
	check(K.slam_next == 0, "при полном здоровье прессы стоят")
	e.hp = int(e.max_hp * 0.6)
	p.pos = S.BOSS + Vector2(0, 60)
	for i in 30:
		step()
	var made: Array = K._machines()
	check(made.size() == 1, "собрал машину: %d" % made.size())
	for i in 60:
		if K.slam_at > 0:
			break
		step()
	check(K.slam_at > t and not h.moves.zones.is_empty(), "пресс предупреждает")
	if not made.is_empty():
		made[0].pos = K.plate(K.slam_i)
	step(1400)
	check(K._machines().is_empty() and int(e.get("stun_until", 0)) > Time.get_ticks_msec(), "машина раздавлена, босс оглушён")
	h.moves.zones.clear()
	var toll := func(at: Vector2) -> int:
		p.hp = 1000
		p.invuln_until = 0
		p.pos = at
		M._toll(h.moves, e, {"marked": 1, "dmg": 200})
		return 1000 - int(p.hp)
	var alone: int = toll.call(S.BOSS + Vector2(200, 0))
	var anvil: int = toll.call(S.ANVIL + Vector2(0, 14))
	check(alone > anvil and anvil > 0, "наковальня берёт половину звона: %d и %d" % [alone, anvil])
	h._kill(e.id, 1)
	check("kill:boss_severin" in p.firsts and "story:severin_end" in p.firsts, "победа записана")


func fate() -> void:
	fresh()
	var kept: Dictionary = root.get_node("Save").load_world()
	world.bell = ""
	K.read = true
	p.pos = S.BELL + Vector2(0, 16)
	K.handle(1, "fate", -1)
	check(K.vote.is_empty(), "без победы не голосуют")
	p.firsts.append(K.SEVERIN)
	K.handle(1, "fate", -1)
	check(K.vote.who == [1], "голосование открыто")
	K.handle(1, "vote", 7)
	check(K.vote.picked.is_empty(), "чужого выбора нет")
	step(31000)
	check(world.bell == "" and K.vote.is_empty(), "никто не выбрал: колокол ждёт")
	K.handle(1, "fate", -1)
	K.handle(1, "vote", 1)
	K.handle(1, "vote", 0)
	check(K.vote.picked == {1: 1}, "голос не переиграть")
	var coins: int = p.coins
	step()
	check(world.bell == "smash" and p.coins == coins + 400 and "story:smash" in p.firsts, "решено: разбить")
	check(root.get_node("Save").load_world().bell == "smash", "судьба сохранена")
	K.handle(1, "fate", -1)
	check(K.vote.is_empty(), "второй раз не решают")
	var Talk = load("res://scripts/town_talk.gd")
	check(not Talk._bell("Стражник", p).is_empty() and Talk._bell("Стражник", p) != (func(): world.bell = "recast"; return Talk._bell("Стражник", p)).call(), "город говорит о выборе по-разному")
	world.bell = "smash"
	var spot := {"label": "Стражник", "x": 858.0}
	check(Talk.lines(spot, p) == Talk._bell("Стражник", p), "победитель слышит о колоколе")
	p.firsts = ["kill:boss_ataman"]
	check("Перекрёсток" in Talk.lines(spot, p)[0], "новичку в том же мире не забывают сказать про дорогу")
	world.bell = ""
	root.get_node("Save").store_world({"bell": str(kept.get("bell", ""))})


func apron() -> void:
	fresh()
	var Relic = load("res://scripts/relic_skills.gd")
	p.equip = {"body": {"base": "master_apron", "rarity": 4, "lvl": 25}}
	p.pos = S.O + Vector2(1360, 960)
	var foes: Array = range(3).map(func(i): return h.enemies[h.host_enemies.spawn_at("founder", p.pos + Vector2(20 * i, 0), 24)])
	var now := Time.get_ticks_msec() + 100000
	Relic.contact(h, 1, foes[0].id, 5, false, now)
	check(foes.all(func(e): return e.hp == e.max_hp), "холодный фартук молчит")
	p._glow = 3
	Relic.contact(h, 1, foes[0].id, 5, false, now + 10)
	check(foes.all(func(e): return e.hp < e.max_hp) and p._glow == 0, "жар достаёт всех рядом и уходит")
	var hp: int = foes[0].hp
	p._glow = 3
	Relic.contact(h, 1, foes[0].id, 5, false, now + 500)
	check(foes[0].hp == hp, "чаще раза в четыре секунды не жжёт")
	p.equip = {}


func looks() -> void:
	fresh()
	p.pos = S.O + Vector2(700, 640)
	game.my_pos = p.pos
	game.me.firsts = p.firsts.duplicate()
	await create_timer(0.3).timeout
	var v = game.land_view.riddles.foundry
	check(v.visible and v.air.visible and not v.bell.visible and not v.town.visible, "цех виден, колокола ещё нет")
	check("прямо" in v.label("riddle:gate:0", "?"), "колесо говорит, куда пойдёт металл")
	v.streams = []
	v.c_flow([S.SPOUT, S.GATES[0], 0.1, 0.3])
	v.c_lanes([[0, 2], 0.1, 0.2])
	v.c_press([0, 0.1])
	v.air.c_toll([1, 0.4])
	v.air.c_mold([p.pos, 0.1, 0.3])
	await create_timer(0.3).timeout
	check(v.streams.size() == 1, "струя видна")
	await create_timer(0.7).timeout
	check(v.streams.is_empty(), "струя остыла")
	game.me.firsts = [v.SEVERIN]
	await create_timer(0.1).timeout
	check(v.bell.visible and v.iv.visible and v.spot_visible("riddle:fate:-1"), "после победы колокол и Ив на месте")
	v.c_vote({"left": 20.0, "who": [1], "picked": {}})
	check(v.vote.visible and v.vote.ok.disabled, "окно ждёт выбора")
	v.vote._choose(0)
	check(not v.vote.ok.disabled, "выбор подтверждают")
	v.c_vote({})
	check(not v.vote.visible, "окно закрылось")
	v.c_state({"turned": [1, 0, 1, 0, 0], "chains": [1, -1, 0, 2, 0], "open": true, "bell": "recast", "rest": 0})
	await create_timer(0.1).timeout
	check(v.town.visible and world.shut.town_bell.has_area() and not v.bell.visible and world.bell == "recast", "колокол стоит на площади")
	for kind in ["founder", "furnace_machine", "boss_severin"]:
		var e: Dictionary = h.enemies[h.host_enemies.spawn_at(kind, p.pos + Vector2(60, 0), 24)]
		await create_timer(0.1).timeout
		check(game.enemy_views.has(e.id) and game.enemy_views[e.id].sheet_rows == (8 if kind == "boss_severin" else 6), "лист кадров: " + kind)
	world.bell = ""
