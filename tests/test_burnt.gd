extends SceneTree
## Сгоревший квартал: проход, портрет и погреб, путевые камни, кража, огонь Поджигателя, пожар, речь жителей.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var Q
var Stones
var Moves


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func heal() -> void:
	p.max_hp = 100000
	p.hp = 100000
	p.erase("hurt_at")
	p.invuln_until = 0
	p.burn_at = -999


func clear() -> void:
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	h.moves.zones.clear()


func pause(sec: float) -> void:
	await create_timer(sec).timeout


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Квартал"
	Q = load("res://scripts/burnt_quarter.gd")
	Stones = load("res://scripts/way_stones.gd")
	Moves = load("res://scripts/burnt_moves.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await pause(0.4)
	h = game.host
	p = h.players[1]
	p.quarter = load("res://scripts/burnt_host.gd").blank()      # герой теста мог остаться с прошлого запуска
	p.visited = {}
	h.set_process(false)
	place()
	clear()
	passage(game)
	puzzle()
	stones()
	talk()
	thief()
	await boss(game)
	await fire(game)
	saves()
	poses()
	print("OK burnt: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


## Всё стоит на своих местах и ни до чего не закрыт путь.
func place() -> void:
	check(world.regions.has("burnt"), "квартал есть на карте")
	var camps: Array = world.zones.camps.filter(func(c): return world.region_at(Vector2(c.x, c.y)) == "burnt")
	check(camps.size() == 12, "лагерей шесть в квартале и шесть в саду")
	for i in world.zones.camps.size():
		if world.zones.camps[i] in camps:
			check(h.host_enemies._camp_alive(i) == int(world.zones.camps[i].n), "лагерь %d заселён" % i)
	var g: AStarGrid2D = h.nav.grid("burnt")
	var cell := func(at: Vector2) -> Vector2i: return Vector2i((at - g.offset).round() / g.cell_size)
	var from: Vector2i = cell.call(Vector2(2100, 3075))
	check(not g.is_point_solid(from), "место входа свободно")
	var points := {"двор": Q.YARD, "портрет": Q.FRAME + Vector2(0, 14), "камень": Q.STONE + Vector2(0, 18), "колодец": Q.WELL + Vector2(0, 16)}
	for i in Q.HOUSES.size():
		points["дом %d" % i] = Q.HOUSES[i] + Vector2(-6, 14)
	for i in Q.BARRELS.size():
		points["бочка %d" % i] = Q.BARRELS[i] + Vector2(0, 14)
	for i in Q.FIRES.size():
		points["очаг %d" % i] = Q.FIRES[i]
	for node in world.nodes.values():
		if str(node.id).begins_with("burnt"):
			points["жила %s" % node.id] = load("res://scripts/adventure_sites.gd").open_point(world, Vector2(node.x, node.y + 22))
	for key in points:
		check(not world.blocked(points[key], 5.0), "место свободно: " + key)
		check(_near_path(g, from, points[key]), "дойти можно: " + key)
	var t: AStarGrid2D = h.nav.grid("town")
	var a := Vector2i((world.spawn - t.offset).round() / t.cell_size)
	var b := Vector2i((Vector2(1353, 1350) - t.offset).round() / t.cell_size)
	check(not t.is_point_solid(b) and not t.get_id_path(a, b).is_empty(), "из центра Брода до прохода можно дойти")
	for c in camps:
		var reach: float = float(c.r) + float(root.get_node("Items").ENEMIES[c.kind].aggro)
		check(Vector2(c.x, c.y).distance_to(Q.STONE + Vector2(0, 20)) > reach, "у камня квартала не нападает " + str(c.kind))
	for id in Stones.STONES:
		check(world.region_at(Stones.STONES[id].pos) == Stones.STONES[id].region and not world.blocked(Stones.STONES[id].pos + Stones.STONES[id].get("stand", Vector2(0, 20)), 6.0), "у камня есть где встать: " + id)


## Сетка путей крупнее героя: хватит открытой клетки рядом с точкой.
func _near_path(g: AStarGrid2D, from: Vector2i, at: Vector2) -> bool:
	var c := Vector2i((at - g.offset).round() / g.cell_size)
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			var to := c + Vector2i(dx, dy)
			if g.is_in_boundsv(to) and not g.is_point_solid(to) and g.get_point_position(to).distance_to(at) <= 26.0 and not g.get_id_path(from, to).is_empty():
				return true
	return false


func passage(game) -> void:
	p.level = 2
	p.pos = Q.TOWN_GATE.get_center()
	h.host_players.portal(1, "town_s")
	check(world.region_at(p.pos) == "town", "со второго уровня рано")
	p.level = 3
	h.host_players.portal(1, "town_s")
	check(world.region_at(p.pos) == "burnt", "с третьего уровня проход открыт")
	p.pos = Vector2(2100, 3020)
	h.host_players.portal(1, "burnt_n")
	check(world.region_at(p.pos) == "town" and world.exit_at(p.pos).is_empty(), "обратно в Брод, и не сразу назад")


func puzzle() -> void:
	heal()
	var plans := {}
	for i in 60:
		var l: Dictionary = Q.layout("герой%d" % i)
		check(l.shards.size() == 4 and l.shards.all(func(x): return x >= 0 and x < 6 and l.shards.count(x) == 1), "четыре разных дома")
		plans["%s" % l] = true
	check(plans.size() > 40, "у каждого мира своя раскладка")
	var plan: Dictionary = h.burnt.plan()
	p.pos = Vector2(1000, 1000)
	h.burnt.handle(1, "house:0")
	check(h.burnt.notes(1).searched.is_empty(), "издалека дом не обыскать")
	h.burnt.handle(1, "house:99")
	h.burnt.handle(1, "house:")
	h.burnt.handle(1, "")
	var wrong: int = (int(plan.cellar) + 1) % 6
	stand(wrong)
	h.burnt.handle(1, "house:%d" % wrong)
	var before: int = h.enemies.size()
	h.burnt.handle(1, "house:%d" % wrong)
	check(h.enemies.size() == before + 2 and not p.quarter.cellar, "ошибся домом: засада из двух мародёров")
	h.burnt.handle(1, "house:%d" % wrong)
	check(h.enemies.size() == before + 2, "засаду нельзя вызывать без конца")
	for i in 6:
		check(int(h.burnt.private(1).sign) == -1 or p.quarter.shards.size() == 4, "знак не виден раньше времени")
		if i not in p.quarter.searched:
			stand(i)
			h.burnt.handle(1, "house:%d" % i)
	check(p.quarter.shards.size() == 4 and int(h.burnt.private(1).sign) == int(plan.cellar), "портрет собран, знак виден")
	p.dig_at = 0
	stand(plan.cellar)
	var coins: int = p.coins
	var loot: int = h.loots.size()
	h.burnt.handle(1, "house:%d" % plan.cellar)
	check(p.quarter.cellar and p.coins == coins + 160 and h.loots.size() == loot + 1, "погреб: монеты и вещь")
	p.dig_at = 0
	coins = p.coins
	h.burnt.handle(1, "house:%d" % plan.cellar)
	check(p.coins == coins and h.loots.size() == loot + 1, "погреб открывается один раз")
	# чужой мир: найденное остаётся, обыскивать можно заново
	var old: Dictionary = p.quarter.duplicate(true)
	p.quarter.seed = 5
	h.burnt.notes(1)
	check(p.quarter.searched.is_empty() and p.quarter.cellar and p.quarter.shards.size() == 4, "в чужом мире находки целы")
	p.quarter = old
	clear()


func stand(i: int) -> void:
	p.pos = Q.HOUSES[i] + Vector2(-6, 14)


func stones() -> void:
	var plan: Dictionary = h.burnt.plan()
	p.pos = Stones.STONES.town.pos + Vector2(0, 20)
	h.burnt.handle(1, "travel:burnt")
	check(not p.has("trip"), "спящий камень не пускает")
	p.pos = Q.STONE + Vector2(0, 18)
	h.burnt.handle(1, "stone")
	check(p.quarter.stone == 1 and not Stones.awake(p, "burnt"), "имя прочитано, но камень ещё спит")
	for i in 3:
		if i != plan.neighbor:
			at_npc(Q.NEIGHBORS[i])
			h.burnt.handle(1, "read:" + Q.NEIGHBORS[i])
			check(p.quarter.stone == 1, "чужой сосед имени не знает")
	p.pos = Vector2(2100, 3100)
	h.burnt.handle(1, "read:" + Q.NEIGHBORS[plan.neighbor])
	check(p.quarter.stone == 1, "издалека имя не прочесть")
	at_npc(Q.NEIGHBORS[plan.neighbor])
	h.burnt.handle(1, "read:" + Q.NEIGHBORS[plan.neighbor])
	check(p.quarter.stone == 2, "сосед узнал имя: камень проснулся")
	p.pos = Stones.STONES.town.pos + Vector2(0, 20)
	p.hurt_at = Time.get_ticks_msec()
	h.burnt.handle(1, "travel:burnt")
	check(not p.has("trip"), "из боя не уйти")
	p.erase("hurt_at")
	h.burnt.handle(1, "travel:pier")
	check(not p.has("trip") or p.visited.has("east"), "Пристань закрыта, пока там не был")
	h.burnt.handle(1, "travel:burnt")
	check(p.has("trip"), "переход начат")
	p.pos += Vector2(20, 0)
	Stones.tick(h)
	check(not p.has("trip") and world.region_at(p.pos) == "town", "шагнул — переход сорван")
	h.burnt.handle(1, "travel:burnt")
	p.trip.at = 0
	p.trip.from = 0
	Stones.tick(h)
	check(world.region_at(p.pos) == "burnt" and p.pos.distance_to(Q.STONE) < 50.0, "пришёл к камню квартала")
	h.burnt.handle(1, "travel:burnt")
	h.burnt.handle(1, "travel:нигде")
	check(not p.has("trip"), "в тот же камень и в никуда не ходят")


func at_npc(who: String) -> void:
	for s in world.zones.interact:
		if s.label == who:
			p.pos = Vector2(s.x, s.y + 10)


func talk() -> void:
	var me: Dictionary = h._private(1)
	for level in [1, 3, 9]:
		for mine in [false, true]:
			for stone in [0, 1, 2]:
				for cellar in [false, true]:
					me.level = level
					me.mine_open = mine
					me.quarter.stone = stone
					me.quarter.name = 0
					me.quarter.neighbor = 1
					me.quarter.cellar = cellar
					world.update_mine(me)
					for s in world.zones.interact:
						if s.kind == "talk":
							check(not s.lines.is_empty() and s.lines.all(func(l): return str(l).length() > 5 and "1–3" not in l and "3–6" not in l), "%s знает, что сказать" % s.label)
	me.quarter.stone = 1
	world.update_mine(me)
	var said := {}
	for s in world.zones.interact:
		if s.kind == "talk":
			said[s.label] = s.lines[0]
	check("сосед" in said["Лина"] and "Поспрашивай других" in said["Старый Ив"], "сосед узнаёт имя, остальные отправляют дальше")


func thief() -> void:
	clear()
	heal()
	p.coins = 100
	p.pos = Vector2(2340, 3400)
	var e: Dictionary = h.enemies[h.host_enemies.spawn_at("looter", p.pos + Vector2(20, 0), 3)]
	Moves.steal(h, 1, e)
	check(p.coins == 87 and e.stolen.sum == 13, "украл немного")
	check(not Moves.can(h.moves, "looter_steal", e), "второй раз тот же вор не крадёт")
	var piles: int = h.loots.size()
	h._kill(e.id, 1)
	check(h.loots.values().any(func(l): return l.item.base == "coins" and int(l.item.get("count", l.item.get("amount", 0))) >= 19) or h.loots.size() > piles, "догнал: украденное на земле")
	p.coins = 5
	e = h.enemies[h.host_enemies.spawn_at("looter", p.pos + Vector2(20, 0), 3)]
	Moves.steal(h, 1, e)
	check(p.coins == 0, "больше, чем есть, не взять")
	e.stolen.until = 0
	Moves.tick(h, e)
	check(p.coins == 2 and not e.has("stolen"), "ушёл — половину обронил")
	p.coins = 50
	Moves.steal(h, 1, e)
	check(p.coins == 50, "один вор крадёт один раз")
	p.coins = 0
	e = h.enemies[h.host_enemies.spawn_at("looter", p.pos + Vector2(20, 0), 3)]
	Moves.steal(h, 1, e)
	check(not e.has("stolen"), "с пустого кошелька брать нечего")
	clear()


func boss(game) -> void:
	heal()
	p.pos = Q.YARD + Vector2(60, 0)
	var at := -1
	for i in world.zones.camps.size():
		if world.zones.camps[i].kind == "arsonist":
			at = i
	h.host_enemies.spawn_in_camp(at, true)
	var e: Dictionary = h.enemies.values().filter(func(o): return o.kind == "arsonist")[0]
	check(e.get("leader", "") == "Поджигатель" and int(e.level) == 5 and int(e.max_hp) > 600 and int(e.max_hp) < 950, "вожак пятого уровня, здоровья %d" % e.max_hp)
	check(h.moves.list_for(e).size() == 10, "десять приёмов")
	var stats: Dictionary = root.get_node("Items").ENEMIES.arsonist
	for id in h.moves.list_for(e):                          # каждый приём ставит зону или зовёт помощь и заканчивается
		h.moves.zones.clear()
		e.pos = Q.YARD
		p.pos = Q.YARD + Vector2(70, 10)
		heal()
		var foes: int = h.enemies.size()
		h.moves.start(id, e, 1, stats, 3.0)
		if id == "fire_bottle":
			check(bottles(game).is_empty(), "Нет вылета до замаха")
		check(e.has("move"), id + ": начат")
		var zones: int = h.moves.zones.size()
		e.move.until = 0
		if e.move.has("dash"):
			e.move.dash.at = 0
		h.moves.tick(e)
		if id == "fire_bottle":
			var shots := bottles(game)
			check(shots.size() == 1, "Бутыль вылетает в конце замаха")
			if shots.size() == 1:
				var m: Dictionary = Moves.MOVES.fire_bottle
				check(is_equal_approx(shots[0].dur + m.pose, m.cast), "Время полёта до появления огня")
				check(shots[0].launch_offset == Vector2(22, -38), "Выпуск из руки при броске вправо")
		check(not e.has("move") and (zones > 0 or h.enemies.size() == foes + 2), id + ": зоны или псы, и конец")
		check(not world.blocked(e.pos, 4.0) and world.region_at(e.pos) == "burnt", id + ": не застрял")
	for eid in h.enemies.keys():
		if eid != e.id:
			h.host_enemies.despawn(eid)
	h.moves.zones.clear()
	for key in ["recover_until", "guard"]:
		e.erase(key)
	e.pos = Q.YARD
	e.home = Q.YARD
	e.hp = int(e.max_hp) * 0.6
	h.fights.tick()
	h.fights.tick()
	check(int(e.fight.stage) == 1, "вторая ступень боя")
	for i in 40:
		e.crawl_at = 0
		Moves.crawl(h, e)
	var fires: Array = h.moves.zones.values().filter(func(z): return z.get("crawl", false))
	check(fires.size() >= 4 and fires.size() <= Moves.PATCHES[1], "огонь расползся: %d пятен" % fires.size())
	check(fires.all(func(z): return z.pos.distance_to(Q.YARD) <= 142.0), "и не вышел со двора")
	e.hp = int(e.max_hp) * 0.2
	h.fights.tick()
	for i in 60:
		e.crawl_at = 0
		Moves.crawl(h, e)
	fires = h.moves.zones.values().filter(func(z): return z.get("crawl", false))
	check(fires.size() <= Moves.PATCHES[2], "места во дворе всегда остаётся: %d" % fires.size())
	# стоять в огне больно, но пятна рядом жгут один раз
	var z: Dictionary = fires[0]
	for f in h.moves.zones.values():
		f.at = 0
	p.pos = z.pos
	heal()
	h.moves.update()
	var lost: int = 100000 - int(p.hp)
	check(lost > 0 and lost <= Moves.burn(e), "огонь жжёт: %d" % lost)
	# бочка гасит огонь и мочит Поджигателя
	p.pos = Q.BARRELS[0] + Vector2(0, 14)
	e.pos = Q.BARRELS[0] + Vector2(30, 20)
	Moves.pool(h.moves, e, Q.BARRELS[0] + Vector2(20, 30), 0.0, 15.0, 9.0)
	h.burnt.handle(1, "barrel:0")
	check(not h.moves.zones.values().any(func(f): return f.look == "fire" and f.pos.distance_to(Q.BARRELS[0]) <= h.burnt.SPLASH and f.get("stay", 0.0) > 0.0), "вода погасила пятна рядом")
	check(int(e.get("stun_until", 0)) > Time.get_ticks_msec() and h.moves.guard(e, p.pos) > 1.0, "мокрый Поджигатель открыт")
	e.stun_until = 0
	h.burnt.handle(1, "barrel:0")
	check(int(e.stun_until) == 0, "пустая бочка не помогает")
	h._kill(e.id, 1)
	check(h.moves.zones.values().all(func(f): return int(f.eid) != int(e.id)), "с его смертью огонь гаснет")
	# угли пса
	var dog: Dictionary = h.enemies[h.host_enemies.spawn_at("ember_dog", Vector2(2500, 3400), 4)]
	h._kill(dog.id, 1)
	check(h.moves.zones.values().any(func(f): return int(f.eid) == int(dog.id) and float(f.warn) >= 1.0 and int(f.dmg) > 0), "угли мёртвого пса вспыхнут через секунду")
	await pause(0.1)
	clear()


func fire(game) -> void:
	var V = h.events
	p.pos = Q.WELL + Vector2(0, 20)
	game.my_pos = p.pos
	heal()
	V.event = {}
	check(V.begin("fire"), "пожар начинается")
	check(V.event.fires.size() == 5 and V.state().fires.size() == 5, "пять очагов")
	var first: int = V.event.fires[0]
	p.pos = Q.FIRES[first] + Vector2(10, 0)
	h.burnt.handle(1, "fire:%d" % first)
	check(first in V.event.fires, "без воды не потушить")
	V.event.t = 0.0
	V.tick(0.01)
	check(V.event.fires.size() == 6, "огонь перекинулся")
	for e in h.enemies.keys():
		h.host_enemies.despawn(e)
	var trips := 0
	while not V.event.is_empty() and trips < 20:
		trips += 1
		p.pos = Q.WELL + Vector2(0, 16)
		h.burnt.handle(1, "well")
		for k in 3:
			if V.event.is_empty() or V.event.fires.is_empty():
				break
			var i: int = V.event.fires[0]
			p.pos = Q.FIRES[i] + Vector2(8, 0)
			h.burnt.handle(1, "fire:%d" % i)
		var xp: int = p.xp + p.level * 100000
		V.tick(0.01)
		if V.event.is_empty():
			check(p.xp + p.level * 100000 > xp, "за пожар дают опыт")
	check(trips == 2, "потушен за два похода к колодцу")
	p.pos = Q.WELL + Vector2(0, 16)
	p.bucket = 0
	h.burnt.handle(1, "well")
	check(int(p.bucket) == 0, "без пожара вода не нужна")
	check(V.begin("fire"), "ещё один")
	V.event.left = 0.0
	V.tick(0.01)
	check(V.event.is_empty(), "не успели — кончился сам")
	V.wait = INF
	await pause(0.05)
	clear()


func saves() -> void:
	var save: Node = root.get_node("Save")
	var text := JSON.stringify(h._private(1))
	var back: Dictionary = save.sanitize_char(JSON.parse_string(text))
	check(back.quarter.cellar and back.quarter.stone == 2 and back.quarter.shards.size() == 4 and not back.quarter.has("sign"), "загадка переживает сохранение")
	var H = load("res://scripts/burnt_host.gd")
	for junk in [null, 5, [], "x", {"seed": "a", "searched": [9, -1, "b", 2, 2], "shards": [4, 1], "cellar": 1, "stone": 99}]:
		var q: Dictionary = H.sanitize(junk)
		check(q.searched.size() <= 1 and q.shards.size() <= 1 and q.cellar == false and int(q.stone) <= 2, "мусор в файле не ломает")
	check("burnt" in save.sanitize_char({"name": "А", "maps": ["burnt"]}).maps, "карта квартала сохраняется")


func bottles(game) -> Array:
	var projectile = load("res://scripts/projectile.gd")
	return game.get_children().filter(func(child): return child.get_script() == projectile and child.kind == "fire_bottle")


func poses() -> void:
	var S = load("res://scripts/sheet_pose.gd")
	for rows in [6, 8]:
		for dying in [false, true]:
			for windup in [0.0, 0.01, 0.5, 1.0]:
				for after in [0.0, 0.2, 0.41, 9.0]:
					for row in 4:
						for roar in [0.0, 0.01, 0.9]:
							var c: Vector2i = S.pose({"rows": rows, "moving": row > 1, "gait": 3.7, "idle": 2.2, "dying": dying, "death": after, "windup": windup, "windup_dur": 1.0, "after": after, "row": row, "hit": 0.05 * row, "roar": roar})
							check(c.x >= 0 and c.x < 8 and c.y >= 0 and c.y < rows, "кадр внутри листа")
	var V = load("res://scripts/enemy_view.gd")
	for kind in ["looter", "ember_dog", "arsonist"]:
		var s: Dictionary = V.SPRITES[kind]
		var counts := [4, 8, 8, 8, 8, 8, 8, 6] if kind == "arsonist" else [4, 8, 6, 6, 6, 5]
		check(s.tex.get_width() == s.w * 8 and s.tex.get_height() == int(s.h) * counts.size(), kind + ": размер листа")
		var img := Image.new()
		check(img.load_png_from_buffer(FileAccess.get_file_as_bytes(s.tex.resource_path)) == OK, kind + ": PNG")
		for row in counts.size():
			for col in 8:
				var rect := img.get_region(Rect2i(col * s.w, row * s.h, s.w, s.h)).get_used_rect()
				check(rect.has_area() == (col < counts[row]), "%s · ячейка %d,%d" % [kind, col, row])
				if row == 0 and col < 4:
					check(rect.end.y == s.h, kind + ": опора в покое")
	check(V.SCORCHED.get_size() == V.SPRITES.arsonist.tex.get_size(), "Подкладка огня совпадает с листом босса")
	for pair in [[0.59, 4, 5], [0.60, 0, 4], [0.99, 2, 4], [1.0, 3, 4], [1.39, 5, 4]]:
		var pose: Vector2i = S.pose({"kind": "ember_dog", "rows": 6, "dying": true, "death": pair[0]})
		check(pose == Vector2i(pair[1], pair[2]), "Вспышка пса на отметке 1 с")
