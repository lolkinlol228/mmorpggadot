extends SceneTree
## Проверяет игровые цепочки новых даров через реальные подсистемы хоста.

const Gifts := preload("res://scripts/gifts.gd")
const Sites := preload("res://scripts/adventure_sites.gd")

class LocalGame:
	extends RefCounted
	var my_id := 1
	var hits := 0
	var elite := false
	var moves := 0
	func c_levelup(_pid: int, _level: int) -> void: pass
	func c_work(_pid: int, _kind: String, _seconds: float, _at: Vector2, _tier: int) -> void: pass
	func c_node(_id: String, _seconds: float, _pos: Vector2) -> void: pass
	func c_nodes(_states: Dictionary) -> void: pass
	func c_announce(_message: String, _color: Color) -> void: pass
	func c_self(_data: Dictionary) -> void: pass
	func c_hp(_pid: int, _hp: int, _max_hp: int, _damage: int) -> void: pass
	func c_world_pulse(_point: Vector2, _radius: float, _color: Color) -> void: pass
	func c_enemy_hit(_eid: int, _hp: int, _dmg: int, _crit: bool) -> void: hits += 1
	func c_enemy_elite(_eid: int, _hp: int, _max_hp: int) -> void: elite = true
	func c_teleport(_position: Vector2, _blink: bool) -> void: moves += 1
	func c_enemy_died(_eid: int) -> void: pass

var host
var local := LocalGame.new()
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func expect(condition: bool, detail: String) -> void:
	if not condition:
		printerr(detail)
		failures += 1


## Создаёт персонажа через тот же слой миграции, что и игра.
func player(gifts: Array, pid: int, position: Vector2) -> Dictionary:
	var p: Dictionary = root.get_node("Save").sanitize_char({"name": "Проверка", "gifts": gifts, "coins": 200})
	p.merge({"peer_id": pid, "hp": 100, "max_hp": 100, "pos": position, "buffs": {}, "cds": {}, "res": 100.0, "res_max": 100})
	return p


## Проверяет время работы, прерывание и начисление профильного опыта.
func professions() -> void:
	var craft = host.professions
	var workshop: Dictionary = craft.spot_of("workshop")
	var p := player(["miner", "born_miner", "careful", "nimble_fingers", "steady_craft"], 1, Vector2(workshop.x, workshop.y))
	host.players = {1: p}
	expect(craft.near_workshop(p), "Мастерская доступна")
	var materials: Dictionary = p.materials
	craft.start_gather(1, "ore", "sample", 1, p.pos)
	expect(p.work.done - p.work.started < 2200, "Шахтёр уменьшает время добычи")
	p.work.done = 0
	craft.update()
	expect(materials.ore == 1 and is_equal_approx(p.tools.wear_pick, 0.7), "Добыча руды и износ инструмента")
	expect(is_equal_approx(p.professions.mining, 15.0), "Профильный опыт добычи")
	materials.ore = 4                                         # плавка: 2 руды + уголь → слиток
	materials.coal = 1
	expect(craft.craft(1, "smelt:5").contains("1"), "Плавка ограничена углём")
	p.work.done = 0
	craft.update()
	expect(materials.ingot == 1 and materials.ore == 2 and materials.coal == 0, "Выплавлен слиток: списаны 2 руды и уголь")
	materials.merge({"ore": 6, "coal": 2}, true)            # печь плавит по одному и сама берётся за следующий
	craft.craft(1, "smelt:9")
	for left in [1, 0]:
		p.work.done = 0
		craft.update()
		expect(int(materials.coal) == left and p.has("work") == (left > 0), "Слиток за слитком, пока есть уголь")
	var loom: Dictionary = craft.spot_of("loom")             # лён, ткань, мантия: всё на станке, а не у Горна
	materials.merge({"cloth": 6}, true)
	craft.handle(1, "make", "weave:3")
	expect(not p.has("work"), "У Горна не ткут")
	p.pos = Vector2(loom.x, loom.y)
	craft.handle(1, "make", "weave:3")
	for left in 3:
		p.work.done = 0
		craft.update()
	expect(materials.linen == 3 and materials.cloth == 0 and not p.has("work"), "Три отреза из шести волокон")
	craft.handle(1, "make", "sword")
	expect(not p.has("work"), "На станке меч не куют")
	craft.handle(1, "make", "robe")
	expect(p.work.key == "robe", "Мантию шьют на станке")
	craft.stop_work(1)
	p.pos = Vector2(workshop.x, workshop.y)
	materials.merge({"ore": 2, "ingot": 1}, true)
	expect(craft.craft(1, "smelt:1").contains("уголь"), "Без угля плавить нельзя")
	materials.ingot = 5
	craft.craft(1, "sword")
	expect(p.work.done - p.work.started < 3000, "Дар ускорил крафт")
	p.work.done = 0
	craft.update()
	expect(p.inv.size() == 1 and p.inv[0].base == "sword" and materials.ingot == 3, "Меч куётся из двух слитков")
	p.gifts = ["transmuter", "recycler"]
	materials.ore = 9
	craft.transmute(1, "ore")
	expect(materials.ore == 4 and materials.rich_ore == 1, "Трансмутация списывает пять ресурсов")
	craft.salvage(1, p.inv[0].uid)
	expect(materials.ingot >= 5 and p.inv.is_empty(), "Разбор с даром возвращает удвоенные слитки")
	p.gifts = ["endless_tools"]
	p.tools.wear_pick = 10.0
	craft.start_gather(1, "ore", "deep", 2, p.pos)
	expect(p.has("work"), "Вечный инструмент добывает ресурс второго тира")
	p.work.done = 0
	craft.update()
	expect(is_equal_approx(p.tools.wear_pick, 10.0) and materials.rich_ore == 2, "Неуязвимый инструмент не расходуется")
	for spot in craft.spots:
		var world := root.get_node("World")
		expect(not world.blocked(Vector2(spot.x, spot.y), 9.0), "Точка доступна: " + spot.label)


## Проверяет немедленные, периодические и постоянные эффекты в бою.
func battle() -> void:
	var p := player(["last_stand", "arrow_catcher", "beast_friend", "vampire_curse", "devourer"], 1, Sites.CAVE.position + Vector2(70, 20))
	host.players = {1: p}
	var e := {"id": 7, "kind": "undead", "hp": 58, "max_hp": 58, "pos": p.pos + Vector2(42, 0)}
	host.enemies = {7: e}
	p.gifts.erase("arrow_catcher")
	host._hurt_player(1, 20, 7, "ranged")
	var unprotected := 100 - int(p.hp)
	p.hp = 100
	p.gifts.append("arrow_catcher")
	host._hurt_player(1, 20, 7, "ranged")
	expect(100 - int(p.hp) < unprotected, "Ловец стрел уменьшает дальний урон поверх брони")
	p.hp = 30
	host.gifts.health_events(1, {})
	expect(not p.has("invuln_until"), "Последний рубеж не срабатывает на 30% HP")
	p.hp = 19
	host.gifts.health_events(1, {})
	expect(p.invuln_until > host.gifts.now() and p.gift_last_stand_at - host.gifts.now() > 89000, "Последний рубеж срабатывает ниже 20% и уходит на 90 с")
	p.gifts = ["undead_bane", "cave_dweller", "cursed_chosen", "second_heart", "devourer"]
	expect(is_equal_approx(host.gifts.mod(1, "dmg", {"enemy": e}), 0.38), "Условия пещеры и нежити складываются")
	var items := root.get_node("Items")
	host.enemy_gift_ai.target(e, items.ENEMIES.undead)
	expect(e.elite and local.elite and e.max_hp == 87, "Проклятие создаёт элитного противника")
	var item: Dictionary = items.make("sword", 1, "", false)
	item.affixes = ["frost"]                       # обычное свойство: цену меняет только золото
	host.gifts.effect(1, "golden_item", 1.0, {"item": item})
	expect(items.normalize(item).golden and items.value(item) == 108, "Золотой предмет сохраняет повышенную стоимость")
	p.hp = 0
	host.gifts.health_events(1, {})
	expect(p.hp == 40 and p.gift_dungeon_revived, "Второе сердце воскрешает на месте")
	p.hp = 0
	host.gifts.health_events(1, {})
	expect(p.hp == 0, "Второе сердце срабатывает раз за посещение")
	var ctx := {}
	host.talents.killed(1, {"kind": "golem"}, ctx)
	var save := root.get_node("Save")
	expect(save.sanitize_char(p).gift_state.devourer == 1, "Пожиратель сохраняет победу над боссом")


## Проверяет парное действие, выбор умения и копирование дара.
func party() -> void:
	var camp: Vector2 = Sites.CAMPS.ford
	var p := player(["medic", "reborn", "copycat", "world_wanderer"], 1, camp)
	var ally := player(["inspiring", "healing_aura"], 2, camp + Vector2(20, 0))
	host.players = {1: p, 2: ally}
	p.hp = 80
	host.talents.tick(2, host.gifts.now())
	expect(p.hp == 81 and is_equal_approx(host.gifts.mod(1, "dmg"), 0.08), "Групповые ауры лечат и усиливают союзника")
	host.talents.action(1, "cross", "fireball")
	expect("fireball" in root.get_node("Rules").class_skills(p), "Чужое умение добавлено на панель")
	host.talents.action(1, "copy", "")
	expect("inspiring" in Gifts.ids(p) and "inspiring" not in p.gifts, "Дар копируется временно")
	ally.hp = 0
	host.talents.begin_revive(1)
	expect(p.rescue.until - p.rescue.started == 2000, "Медик поднимает союзника за две секунды")
	p.rescue.until = 0
	host.talents.update_revive(1)
	expect(ally.hp == 40, "Союзник поднят на месте")
	host.talents.action(1, "recall", "east")
	expect(local.moves == 0, "Переход в непосещённый город отклонён")
	p.visited.east = true
	host.talents.action(1, "recall", "east")
	expect(local.moves == 1 and p.pos.distance_to(Sites.CAMPS.east) < 50.0, "Переход в посещённое поселение")


## Пять инструментов: старые сохранения, ковка у Горна, редкие источники только с выкованным.
func forged_tools() -> void:
	var T = load("res://scripts/gather_tools.gd")
	var skill = load("res://scripts/gather_skill.gd")
	for tool in T.TOOLS:                                      # лестница проходима: у каждого инструмента есть чем дорасти до следующего
		var kinds: Array = T.FOR_KIND.keys().filter(func(k): return T.FOR_KIND[k] == tool and k != "coal")
		for t in range(1, T.MAX_TIER):
			var best: int = {"fish": mini(t, 2), "cloth": t if t != 3 else 2}.get(kinds[0], t)
			expect(skill.cap({"tools": {tool: t}}, kinds[0], best) >= skill.GATE[t + 1], "До следующего инструмента можно дорасти: %s %d" % [tool, t])
	var old: Dictionary = T.sanitize({"tier": 2, "wear": 3.0})
	expect(old.axe == 2 and old.knife == 2 and is_equal_approx(old.wear_axe, 3.0), "Старый тир 2 переходит на все инструменты")
	expect(T.sanitize({}).pick == 1, "Новый герой — простые инструменты")
	var craft = host.professions
	var workshop: Dictionary = craft.spot_of("workshop")
	var p := player([], 1, Vector2(workshop.x, workshop.y))
	host.players = {1: p}
	expect(craft.start_gather(1, "wood", "old_pine", 2, p.pos).contains("Топор лесоруба"), "Старая сосна просит выкованный топор")
	expect(not p.has("work"), "Простым топором редкое не рубится")
	p.materials = {"ingot": 2, "wood": 1}
	p.coins = 100
	expect(not T.can_forge(p, "axe"), "Не хватает древесины — ковать нельзя")
	p.materials.wood = 2
	expect(craft.craft(1, "tool:axe").contains("рано") and not p.has("work"), "Без навыка Горн не куёт")
	for i in 18:                                              # восемнадцать берёз: пятый уровень рубки
		skill.train(host, 1, "wood", 1)
	expect(skill.level(p, "axe") == 5 and skill.level(p, "pick") == 1, "Навык растёт у своего инструмента")
	for i in 200:
		skill.train(host, 1, "wood", 1)
	expect(skill.level(p, "axe") == 8, "Простая берёза учит только до восьмого")
	craft.craft(1, "tool:axe")
	expect(p.has("work"), "Ковка топора началась")
	p.work.done = 0
	craft.update()
	expect(p.tools.axe == 2 and p.coins == 70 and int(p.materials.ingot) == 0 and int(p.materials.wood) == 0, "Топор выкован из слитков, 30 мед. списаны")
	craft.start_gather(1, "wood", "old_pine", 2, p.pos)
	expect(p.has("work"), "Выкованным топором старая сосна рубится")
	craft.stop_work(1)
	expect(T.tier(p, "pick") == 1, "Кирка осталась простой — инструменты раздельные")


func _run() -> void:
	var script := load("res://scripts/host_logic.gd") as GDScript
	if script == null or not script.can_instantiate():
		printerr("Хост не компилируется")
		quit(1)
		return
	host = script.new()
	host.game = local
	host.set_process(false)
	root.add_child(host)
	host.set_process(false)
	host.eco = load("res://scripts/host_economy.gd").new()
	host.eco.host = host
	host.add_child(host.eco)
	professions()
	forged_tools()
	battle()
	party()
	host.free()
	if failures == 0:
		print("OK: добыча, ремёсла, пещера, редкие эффекты, спасение союзников и переходы.")
	else:
		printerr("Ошибок: %d" % failures)
	quit(0 if failures == 0 else 1)
