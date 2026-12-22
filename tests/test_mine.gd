extends SceneTree

const Quest := preload("res://scripts/mine_quest.gd")
const Sites := preload("res://scripts/adventure_sites.gd")

class LocalGame:
	extends RefCounted
	var my_id := 1
	var last_crit := false
	func c_enemy_hit(_pid: int, _hp: int, _dmg: int, crit: bool) -> void: last_crit = crit
	func c_parried(_pid: int, _pos: Vector2) -> void: pass
	func c_swing(_pid: int, _dir: Vector2) -> void: pass
	var removed: Array[int] = []
	func c_enemy_died(eid: int) -> void: removed.append(eid)
	var messages: Array = []
	func c_work(_pid: int, _kind: String, _seconds: float, _at: Vector2, _tier: int) -> void: pass
	func c_node(_id: String, _seconds: float, _pos: Vector2) -> void: pass
	func c_nodes(_states: Dictionary) -> void: pass
	func c_announce(message: String, _color: Color) -> void: messages.append(message)
	func c_self(_data: Dictionary) -> void: pass
	func c_shot(_from: Vector2, _to: Vector2, _kind: String, _aoe: float) -> void: pass
	func c_shot_fly(_id: int, _from: Vector2, _dir: Vector2, _speed: float, _reach: float, _kind: String, _shooter := -1) -> void: pass
	func c_shot_end(_id: int, _at: Vector2, _boom: float) -> void: pass
	func c_levelup(_pid: int, _level: int) -> void: pass
	func c_teleport(_pos: Vector2, _snap: bool) -> void: pass
	func c_hp(_pid: int, _hp: int, _max: int, _damage: int) -> void: pass
	func c_enemy_spawn(_row: Array) -> void: pass
	func c_enemy_elite(_id: int, _hp: int, _max: int, _elite := true) -> void: pass
	func c_equip(_pid: int, _equip: Dictionary) -> void: pass
	func c_loot(_id: int, _item: Dictionary, _pos: Vector2) -> void: pass
	func c_loot_gone(_id: int) -> void: pass

var host
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")


func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr(label)


func player(id: int, pos: Vector2) -> Dictionary:
	var p: Dictionary = root.get_node("Save").sanitize_char({"name": "Герой%d" % id})
	p.merge({"peer_id": id, "hp": 100, "max_hp": 100, "pos": pos, "trade": 0, "buffs": {}, "cds": {}, "res": 100, "res_max": 100})
	return p


func encounters() -> bool:
	var m = host.mine
	check(m.open_mine() and not m.open_mine(), "Первое открытие")
	m.setup()
	check(m.opened and host.game.messages.size() == 1, "Открытый мир пережил загрузку")
	m.tick()
	check(host.enemies.size() == 6, "Шесть мест встречи")
	var e: Dictionary = host.enemies[m.occupants[0]]
	e.facing = Vector2.RIGHT
	var arc=preload("res://scripts/mine_arc.gd")
	for angle in [0.0, PI*0.25, -PI*0.5, PI]:
		var edge=arc.sector(angle,20.0)
		var dir=Vector2.from_angle(angle)
		check(arc.hits(Vector2.ZERO,dir,20,edge[13]*0.999),"Край предупреждения")
		check(not arc.hits(Vector2.ZERO,dir,20,edge[13]*1.001),"Вне дальности")
		for side in [-1,1]:
			var ray=edge[1 if side<0 else 25]*0.8
			check(arc.hits(Vector2.ZERO,dir,20,ray.rotated(-side*0.01)),"Внутри сектора")
			check(not arc.hits(Vector2.ZERO,dir,20,ray.rotated(side*0.01)),"За краем сектора")
	check(m.armor(e, e.pos + Vector2.RIGHT, 100, 10) == 20 and m.armor(e, e.pos + Vector2.LEFT, 100, 10) == 100, "Лицевая броня")
	e.open_until = 1510
	check(m.armor(e, e.pos + Vector2.RIGHT, 100, 1509) == 200 and m.armor(e, e.pos + Vector2.RIGHT, 100, 1510) == 20, "Время уязвимости")
	var r: Dictionary = host.enemies[m.occupants[1]]
	host.players[1].pos = r.pos
	var stats: Dictionary = root.get_node("Items").ENEMIES.ringer
	r.ring_at = 10
	m.brain(r, 1, stats, 0.0, 10)
	m.brain(r, 1, stats, 0.0, 3009)
	check(r.phase == "ring" and host.enemies.size() == 6, "Звон длится три секунды")
	m.brain(r, 1, stats, 0.0, 3010)
	check(host.enemies.size() == 8, "Два подкрепления")
	m.brain(r, 1, stats, 0.0, 15010)
	m.damage(1, r, ceili(r.max_hp * 0.15) - 1)
	check(r.phase == "ring", "Слабое попадание оставляет звон")
	m.damage(1, r, ceili(r.max_hp * 0.15))
	m.brain(r, 1, stats, 0.0, Time.get_ticks_msec())
	check(r.phase == "" and host.enemies.size() == 8, "Прерывание отменило призыв")
	var now := Time.get_ticks_msec()
	r.phase = "ring"
	r.until = now
	host.players[1].parry_until = now + 300
	m.brain(r, 1, stats, 0.0, now)
	check(host.enemies.size() == 8 and r.phase == "" and r.stun_until > now, "Парирование последнего звона")
	var boss: Dictionary = host.enemies[m.occupants[5]]
	m.killed(boss, 1)
	host.enemies.erase(boss.id)
	check(m.next_spawn[5] - now >= 180000, "Три минуты до появления Стража")
	m.next_spawn[5] = 0
	m.tick()
	check(not m.occupants.has(5), "Возрождение ждёт выхода группы")
	host.players[1].pos = Sites.CAMPS.ford
	m.tick()
	check(m.occupants.has(5), "Возрождение в пустой шахте")
	return true



func reinforcements() -> bool:
	var m = host.mine
	var p: Dictionary = host.players[1]
	var posts: Array = m.occupants.values()
	var ringer: Dictionary = host.enemies[m.occupants[3]]
	var warden: Dictionary = host.enemies[m.occupants[5]]
	var stats: Dictionary = root.get_node("Items").ENEMIES
	p.pos = ringer.pos
	warden.hp = 799
	for enemy in [ringer, warden, ringer]:
		enemy.ring_at = 0
		m.brain(enemy, 1, stats[enemy.kind], 0.0, 20000)
		m.brain(enemy, 1, stats[enemy.kind], 0.0, 23000)
	check(host.enemies.size() == posts.size() + 2, "Звонари и Страж делят два места для подкреплений")
	var defeated: int = m.reinforcements.front()
	host._kill(defeated, 1)
	warden.ring_at = 0
	m.brain(warden, 1, stats.warden, 0.0, 35000)
	m.brain(warden, 1, stats.warden, 0.0, 38000)
	check(host.enemies.size() == posts.size() + 2 and not m.reinforcements.has(defeated), "Следующий звон восполняет одно свободное место")
	host.players[2] = player(2, ringer.pos)
	p.pos = Sites.CAMPS.ford
	m.tick()
	check(host.enemies.size() == posts.size() + 2, "Подкрепления остаются рядом с последним гостем")
	var expected: Array = m.reinforcements.duplicate()
	var xp: int = p.xp
	var loot: int = host.loots.size()
	host.game.removed.clear()
	ringer.phase = "ring"
	ringer.until = 40000
	host.players.erase(2)
	m.tick()
	m.brain(ringer, -1, stats.ringer, 0.0, 40000)
	check(host.enemies.keys() == posts and m.reinforcements.is_empty(), "После выхода гостя остаются все постоянные посты, отложенный звон не призывает врагов")
	check(host.game.removed == expected and p.xp == xp and host.loots.size() == loot, "Клиент получил снятие обоих подкреплений без наград за убийство")
	return true


func quest() -> bool:
	var p: Dictionary = host.players[1]
	for actor in ["smith", "fisher", "smith"]:
		var spot: Dictionary = root.get_node("World").zones.interact.filter(func(s): return s.get("actor") == actor)[0]
		p.pos = Vector2(spot.x, spot.y)
		host.mine.action(1, "talk", actor)
	check(p.quests.step == 1, "Кузнец ждёт осколок")
	p.inv.append(root.get_node("Items").make("golem_shard", 0, "", false))
	host.mine.action(1, "talk", "smith")
	check(p.quests.step == 2 and p.inv.size() == 1, "Показ трофея")
	for event in ["warden", "interrupt", "shell", "shell", "shell", "warden", "interrupt", "interrupt", "warden"]:
		Quest.progress(p.quests, event)
	check(p.quests.step == 5 and root.get_node("Save").sanitize_char(p).quests == p.quests, "Порядок и сохранение цепочки")
	return true



func forge() -> bool:
	var p: Dictionary = host.players[1]
	var items := root.get_node("Items")
	var spot: Dictionary = host.professions.spot_of("workshop")
	p.pos = Vector2(spot.x, spot.y)
	p.equip.weapon = items.make("sword", 0, "", false)
	p.inv[0].count = 2
	host.adventure("forge", "pierce")
	check(p.inv[0].count == 2 and not p.equip.weapon.has("forge"), "Свойство другого стиля отклонено")
	host.adventure("forge", "riposte")
	host.adventure("forge", "riposte")
	check(p.equip.weapon.forge == "riposte" and p.inv[0].count == 1, "Списание одного осколка")
	host.adventure("forge", "cleave")
	check(p.inv.is_empty() and items.normalize(p.equip.weapon).forge == "cleave", "Перековка хранится в вещи")
	check("50%" in items.tooltip(p.equip.weapon), "Свойство в подсказке")
	return true



func swing(e: Dictionary) -> int:
	e.hp = 10000
	seed(762)
	host.skills.hit_enemy(1, e.id, 1.0, -1.0)
	return 10000 - int(e.hp)


func properties() -> bool:
	var p := player(1, Sites.MINE_EXIT)
	host.players[1] = p
	var items := root.get_node("Items")
	p.pos = Sites.MINE_EXIT
	host.enemies.clear()
	for i in 3:
		host.host_enemies.spawn_at("ringer", p.pos + Vector2(19 + i * 20, 0))
	var targets: Array = host.enemies.values()
	for target in targets:
		target.max_hp = 10000
		target.hp = 10000
	var e: Dictionary = targets[0]
	var w: Dictionary = items.make("sword", 2, "", false)
	p.equip.weapon = w
	w.affixes = []   # случайные свойства не должны сдвигать точные множители
	w.dmg = 100
	var base := swing(e)
	w.forge = "riposte"
	p.riposte_until = Time.get_ticks_msec() + 1000
	check(absi(swing(e) - base * 2) <= 1, "Удвоенный ответ")
	w.forge = "cleave"
	p.atk_at = -10000
	for target in targets:
		target.hp = 10000
	host.skills.basic_attack(1, Vector2.RIGHT)
	var damage: Array = targets.map(func(target): return 10000 - int(target.hp))
	damage.sort()
	check(damage[0] == 0 and damage[1] > 0 and absi(damage[2] - 2 * damage[1]) <= 1, "Две цели рубящей атаки")
	w.base = "hammer"
	w.forge = "crusher"
	e.stun_until = 0
	base = swing(e)
	e.stun_until = Time.get_ticks_msec() + 1000
	check(absf(swing(e) - base * 1.4) < 1.5, "Усиление по оглушению")
	w.forge = "third"
	e.stun_until = 0
	for i in 2:
		swing(e)
	check(e.stun_until == 0, "Первые два удара без оглушения")
	swing(e)
	check(e.stun_until - Time.get_ticks_msec() > 450, "Третий удар оглушает")
	w.base = "dagger"
	w.forge = "dash_crit"
	var smith := preload("res://scripts/weapon_forge.gd")
	smith.on_dash(p)
	swing(e)
	check(host.game.last_crit, "Первый удар после рывка критический")
	swing(e)
	check(not host.game.last_crit, "Крит рывка потрачен")
	w.forge = "bleed"
	base = swing(e)
	var start: int = e.wounds[0].start
	smith.bleed(host, start + 999)
	check(e.hp == 10000 - base, "Кровотечение не начислено сразу")
	smith.bleed(host, start + 3000)
	check(e.wounds.is_empty() and e.hp == 10000 - base - roundi(base * 0.3), "Кровотечение за три секунды")
	w.base = "bow"
	w.forge = "pierce"
	for target in targets:
		target.hp = 10000
	host.skills.bolt(1, Vector2.RIGHT, 120, 1, 0, 0, "arrow")
	check(targets[0].hp == 10000, "Снаряд не бьёт мгновенно — сначала летит")
	fly()
	check(targets[0].hp < 10000 and targets[1].hp < 10000 and targets[2].hp == 10000, "Снаряд пробивает одну цель")
	e.phase = "ring"
	w.forge = "silence"
	host.skills.bolt(1, Vector2.RIGHT, 120, 1, 0, 0, "arrow")
	fly()
	check(e.phase == "", "Слабый снаряд прерывает звон")
	var hero: Dictionary = host.players[1]
	var hp_before: int = hero.hp
	host.shots.enemy_shot(e.id, hero.pos + Vector2(100, 0), hero.pos, 5)
	hero.pos += Vector2(0, 40)                            # отошёл, пока сгусток летел
	fly()
	check(hero.hp == hp_before, "От снаряда врага можно уйти")
	hero.pos -= Vector2(0, 40)
	return true


## Прокручивает полёт всех снарядов до конца.
func fly() -> void:
	for i in 200:
		if host.shots.shots.is_empty():
			return
		host.shots.tick(0.02)


func rewards() -> bool:
	var at := Sites.MINE_EXIT
	var away := at + Vector2(500, 0)
	host.players = {1: player(1, at), 2: player(2, away), 3: player(3, away),
		4: player(4, away + Vector2(10, 0)), 5: player(5, away + Vector2(95, 0))}
	var e := {"kind": "warden", "pos": at, "max_hp": 1600}
	host.players[4].hp = 0
	host.talents.begin_revive(3)
	host.mine.damage(2, e, 12)
	var reward = host.rewards
	var party: Array = reward.participants(e, 1)
	check(party.size() == 3 and 1 in party and 2 in party and 3 in party, "В радиусе, удалённый боец и поднятие союзника")
	var boss := {"id": 900, "kind": "warden", "pos": at, "max_hp": 1000, "hp": 500}
	for pid in [1, 2, 2, 3]:
		host.combat.join_boss(boss, str(host.players[pid].hid))
	check(boss.max_hp == 2200 and boss.hp == 1100, "Босс крепче на 60% за каждого следующего героя")
	for i in 20:
		host.combat.regen(boss, 1.0)
	check(boss.max_hp == 1000 and boss.hp == 1000 and not boss.has("contributors"), "После отдыха бой с боссом начинается заново")
	var items := root.get_node("Items")
	var helper: Dictionary = host.players[3]
	for i in items.bag_capacity(helper):
		helper.inv.append(items.make("sword", 0, "", false))
	for i in items.POUCH:                                # мешок трофеев тоже полон
		helper.inv.append(items.make("wolf_fang", 0, "", false))
	reward.distribute(e, party)
	for pid in [1, 2]:
		check(host.players[pid].inv.map(func(it): return it.base) == ["bell_tongue", "recipe_scrap"], "Два личных предмета")
	check(reward.reservations.size() == 2 and host.players[5].inv.is_empty(), "Полная сумка и посторонний герой")
	for lid in reward.reservations:
		var lock: Dictionary = reward.reservations[lid]
		check(reward.visible(lid, 2).is_empty() and reward.visible(lid, 3).size() == 3, "Личный предмет видит только владелец")
		check(host.loots[lid].pos == helper.pos and lock.until - Time.get_ticks_msec() > 59000, "60 секунд у ног спасателя")
		host.players[1].pos = helper.pos
		host.pickup(lid)
		check(host.loots.has(lid), "Хост отклонил чужой подбор")
	reward.equipment(items.make("sword", 2, "", false), away, party)
	var rare_id: int = host.next_id
	var first: Dictionary = reward.reservations[rare_id]
	reward.equipment(items.make("bow", 2, "", false), away, party)
	check(first.hid != reward.reservations[host.next_id].hid, "Редкие вещи идут по очереди")
	var other: int = party[1]
	check(reward.visible(rare_id, other)[1].reserved_for == host.players[party[0]].name, "Над вещью имя владельца")
	check(not reward.allowed(rare_id, other, first.until - 1) and reward.allowed(rare_id, other, first.until), "Граница 30 секунд")
	check(first.until - Time.get_ticks_msec() > 29000, "Редкая вещь защищена 30 секунд")
	reward.tick(first.until + 60000)
	check(reward.reservations.is_empty() and not reward.visible(rare_id, other)[1].has("reserved_for"), "После срока вещь общая")
	return true



func admin_checks() -> bool:
	var p: Dictionary = host.players[1]
	host.admin.handle("stat", {"key":"str","n":8})
	check(p.stats.str == 8, "Хост задаёт характеристику")
	host.admin.handle("ranks", {"maxed":true})
	var rules = root.get_node("Rules")
	check(rules.skill_rank(p,rules.class_skills(p)[0]) == 5, "Хост задаёт ранг")
	host.admin.handle("give", {"base":"axe","rarity":3,"level":8})
	check(p.inv.any(func(it): return it.base == "axe" and it.lvl == 8), "Выдача с уровнем")
	host.admin.handle("take", {"base":"axe","rarity":3,"count":1})
	check(not p.inv.any(func(it): return it.base == "axe"), "Изъятие")
	var it = root.get_node("Items").make("map_highlands",0,"",false)
	p.inv.append(it)
	host.eco._use(p,it.uid)
	check("highlands" in root.get_node("Save").sanitize_char(p).maps and it not in p.inv, "Карта израсходована и записана герою")
	return true


func progress_checks() -> bool:
	var world = root.get_node("World")
	var rules = root.get_node("Rules")
	var p := player(1, Vector2(1240,4020))
	host.players = {1:p}
	p.level = 7
	host.host_players.portal(1,"meadow_n")
	check(world.region_at(p.pos) == "meadow", "Вход закрыт на седьмом уровне")
	p.level = 8
	host.host_players.portal(1,"meadow_n")
	check(world.region_at(p.pos) == "highlands", "Вход открыт на восьмом уровне")
	p.pos = Vector2(4110,1300)
	host.host_players.portal(1,"highlands_s")
	check(world.region_at(p.pos) == "meadow", "Обратный переход")
	for y in range(4020,4101,4):
		check(not world.blocked(Vector2(1240,y), 9), "Путь до ворот свободен")
	var book = load("res://scripts/skill_book.gd")
	for cls in rules.CLASSES:
		var seen := {}
		for row in book.OPTIONS[cls]:
			check(row.size() == 4, "Три замены в каждом слоте")
			for id in row:
				check(not seen.has(id) and rules.SKILLS.has(id), "Умение доступно в одном слоте")
				seen[id] = true
	var combat = host.combat
	check(is_equal_approx(combat.splash_mult(1,false),1.0) and combat.splash_mult(5,false) < 0.3, "Урон по группе уменьшается")
	p.tools.wear_knife = 10
	p.tools.axe = 2
	p.pos = Vector2(3860,1150)
	host.professions.start_gather(1, "wood", "n:oak1250", 2, p.pos)
	p.work.done = 0
	host.professions.update()
	check(p.materials.get("oak",0) == 1 and p.tools.wear_knife == 10 and p.tools.wear_axe == 1, "Сломанный нож не мешает добыть дуб")
	host.professions.start_gather(1, "cloth", "testflax", 1, p.pos)
	p.work.done = 0
	host.professions.update()
	check(p.materials.get("cloth",0) == 1 and p.tools.wear_sickle == 1, "Износ серпа независим")
	var tools = load("res://scripts/gather_tools.gd")
	check(tools.forge_cost(p,"axe").mats == {"silver":2,"oak":1,"rich_wood":1}, "Дуб можно смешать с сосной")
	for source in load("res://scripts/advanced_resources.gd").SOURCES:
		var tool: String = tools.FOR_KIND[source[2]]
		p.pos = Vector2(world.nodes[source[0]].x, world.nodes[source[0]].y) + Vector2(20,0)
		check(not world.blocked(p.pos, 6), "Подход к редкому источнику свободен")
		p.tools[tool] = int(source[7])-1
		host.professions.start_gather(1,source[2],"n:"+source[0],source[7],p.pos)
		check(not p.has("work"), "Инструмент предыдущего тира не добывает источник")
		p.tools[tool] = source[7]
		host.professions.start_gather(1,source[2],"n:"+source[0],source[7],p.pos)
		p.work.done = 0
		host.professions.update()
		check(p.materials.get(source[3],0) >= 1, "Материал получен: " + str(source[3]))
	p.tools.pick = 3
	p.coins = 500
	p.materials.merge({"cobalt_ore":4,"coal":2,"ironwood":3},true)
	check(tools.can_forge(p,"pick"), "Ресурсы третьего тира открывают следующий инструмент")
	host.professions.finish_craft(1,"tool:pick","")
	check(p.tools.pick == 4 and p.materials.cobalt_ore == 0 and p.materials.ironwood == 0 and p.coins == 320, "Кобальтовый инструмент создан с оплатой материалов")
	var saved: Dictionary = root.get_node("Save").sanitize_char(p)
	check(saved.tools.pick == 4 and saved.materials.has("moonflower"), "Новые инструменты и ресурсы сохраняются")
	var items = root.get_node("Items")
	p.hp = 1
	p.max_hp = 300
	p.inv.append(items.make("moon_potion",0,"",false))
	var potion: Dictionary = p.inv.back()
	host.eco._use(p,potion.uid)
	check(p.hp == 141 and potion not in p.inv, "Настой из луноцвета лечит и расходуется")
	return true


func _run() -> void:
	var save := root.get_node("Save")
	var original: String = save.WORLD_PATH
	save.WORLD_PATH = save.ROOT + "test-mine-%d.json" % Time.get_ticks_usec()
	host = load("res://scripts/host_logic.gd").new()
	host.game = LocalGame.new()
	root.add_child(host)
	host.set_process(false)
	host.eco = load("res://scripts/host_economy.gd").new()
	host.eco.host = host
	host.add_child(host.eco)
	host.players[1] = player(1, Sites.CAMPS.ford)
	check(encounters(), "Сценарий encounters завершён")
	check(reinforcements(), "Сценарий подкреплений завершён")
	check(quest(), "Сценарий quest завершён")
	check(forge(), "Сценарий forge завершён")
	check(properties(), "Боевые свойства проверены")
	check(rewards(), "Сценарий rewards завершён")
	check(progress_checks(), "Прогрессия проверена")
	check(admin_checks(), "Админка проверена")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.WORLD_PATH))
	save.WORLD_PATH = original
	host.free()
	if failures == 0:
		print("OK: шахта — %d проверок" % checks)
	quit(int(failures > 0))
