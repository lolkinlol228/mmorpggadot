extends SceneTree
## «Путь героя» и мир из локаций: шаги цепочки, сохранение, маршрут к цели через переходы,
## закрытые пути к будущим локациям и раскладка локаций.

const Journey := preload("res://scripts/journey.gd")
const Quest := preload("res://scripts/mine_quest.gd")
const Sites := preload("res://scripts/adventure_sites.gd")

var failures := 0
var checks := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)


func _initialize() -> void:
	call_deferred("_run")                                  # автозагрузка World должна успеть прочитать карту


func _run() -> void:
	var world: Node = root.get_node("World")
	var p := {"quests": Quest.sanitize({}), "level": 1, "visited": {}}
	check(Journey.step(p.quests) == 0 and Journey.objective(p.quests).contains("Тихие луга"), "Новый герой начинает с выхода на луга")
	check(Journey.progress(p, "slime").is_empty(), "Чужое событие не засчитывается")
	check(Journey.progress(p, "enter_meadow")[0] > 0 and Journey.step(p.quests) == 1, "Вход на луга закрывает шаг")
	for i in 4:
		check(Journey.progress(p, "slime") == [0, 0], "Слизень %d/5 — только счётчик" % (i + 1))
	check(Journey.objective(p.quests).contains("(4/5)"), "Счётчик виден в цели")
	check(Journey.progress(p, "slime")[0] > 0 and Journey.step(p.quests) == 2, "Пятый слизень закрывает шаг")
	Journey.progress(p, "ore")
	check(Journey.progress(p, "level").is_empty(), "Уровень 1 не закрывает шаг «5-й уровень»")
	p.level = 5
	check(not Journey.progress(p, "check").is_empty() and Journey.step(p.quests) == 4, "Достигнут 5-й уровень")
	p.visited.east = true
	check(not Journey.progress(p, "wolf").is_empty() and Journey.step(p.quests) == 5, "Уже бывал на Пристани — шаг закрыт сразу")
	var saved := Quest.sanitize(JSON.parse_string(JSON.stringify(p.quests)))
	check(saved.journey == 5 and saved.jcount == 0, "Прогресс переживает сохранение")
	check(Quest.sanitize({"golem": true}).journey == Journey.STEPS.size(), "Ветеран, победивший Голема, путь не проходит")
	check(Journey.objective({"journey": Journey.STEPS.size()}) == "", "Пройденный путь не показывает цель")

	# что делать сейчас: сначала решение, потом вещь, потом путь; слова и точка всегда есть вместе
	var hero := {"level": 45, "cls": "ranger", "firsts": [], "quests": {"journey": Journey.STEPS.size()}, "equip": {"weapon": {"base": "moon_bow", "awake": true}}, "inv": []}
	check(Journey.now(world, hero)[1].contains("Волчий лес") and world.region_at(Journey.now(world, hero)[2]) == "forest", "Лук ведёт на своё место")
	hero.equip.weapon.memory = "seen"
	check(Journey.now(world, hero)[1].contains("Горна") and world.region_at(Journey.now(world, hero)[2]) == "town", "Потом к Горну")
	for mark in ["feat:10", "feat:25", "feat:30", "feat:35", "feat:40"]:
		hero.firsts = [mark]
		var row: Array = Journey.now(world, hero)
		check(row[0] == "Тебя ждут" and world.region_at(row[2]) == "town", "Решение ведёт в город: " + mark)
	hero.firsts = ["feat:charm:yana", "feat:charm:yana:later"]
	check(Journey.now(world, hero)[1].contains("Яна"), "Просьба ведёт к тому, кто подарил")
	hero.firsts = []
	hero.equip = {}
	check(Journey.now(world, hero)[0].contains("Литейная") and Journey.now(world, hero)[1].contains("Страж"), "Дорога заперта: сказано, кого победить")
	hero.firsts = ["kill:warden", "kill:boss_bog_mother", "kill:boss_ataman", "secret:masters", "secret:first_master", "secret:second_master", "secret:third_master"]
	check(Journey.now(world, hero)[0].contains("Литейная") and world.region_at(Journey.now(world, hero)[2]) == "foundry", "Дел нет: зовёт в дальнее место, где ещё не был")
	var last: Dictionary = Journey.next_boss(world, {"level": 45, "firsts": []})
	check(last.level == 26 and Journey.next_boss(world, {"level": 45, "firsts": ["kill:boss_severin"]}).level < 26, "Земли открыты: напоминает о непобеждённом боссе")
	hero.level = 1
	hero.firsts = ["stone:meadow"]
	check(Journey.now(world, hero).is_empty(), "Дел нет и всё по силам пройдено: строки нет")
	hero.firsts = []
	hero.level = 45
	hero.quests = {"journey": 0}
	check(Journey.now(world, hero)[1].contains("Тихие луга"), "Без дел ведёт путь героя")

	# новичка не ведут к Голему, пока он слаб: сначала места по силам, у стрелки понятное слово
	var young := {"level": 6, "cls": "mage", "firsts": ["stone:burnt"], "equip": {}, "inv": [], "quests": {"journey": 6}}
	var grow: Array = Journey.now(world, young)
	check(grow[1].contains("10-го") and grow[1].contains("Загляни") and world.region_at(grow[2]) not in ["arena", ""], "Слабого героя зовут расти, а не к Голему")
	for k in Journey.STEPS.size():
		young.quests = {"journey": k}
		check(Journey.now(world, young).size() == 4 and str(Journey.now(world, young)[3]) != "", "У стрелки есть слово: шаг %d" % (k + 1))

	# каждый выход стоит на своей земле, и от любого входа в местность до него можно дойти; стрелка не упирается в стену
	var nav = load("res://scripts/host_nav.gd").new()
	for e in world.exits:
		var gate: Vector2 = e.rect.get_center()
		check(world.region_at(gate) == e.region, "Выход %s стоит в своей местности" % e.id)
		if e.locked:
			continue
		for other in world.exits:
			if not other.locked and other.id != e.id and world.region_at(other.to) == e.region:
				var way: PackedVector2Array = nav.path(other.to, gate)
				check(not way.is_empty() and way[-1].distance_to(gate) < 60.0, "От %s до выхода %s есть дорога" % [other.id, e.id])
				var turn := Journey.lead(world, nav, other.to, gate)
				check(turn == gate or nav.clear(other.to, turn, 5.0), "Стрелка от %s к %s не упирается в стену" % [other.id, e.id])

	# дальние земли открываются по очереди: герою говорят, что мешает, и ведут туда, куда он уже может дойти
	var opened: bool = world.mine_open
	world.mine_open = true
	var keys := ["kill:warden", "kill:boss_bog_mother", "kill:boss_ataman", "secret:masters", "secret:first_master", "secret:second_master", "secret:third_master"]
	for k in keys.size() + 1:
		var elder := {"level": 24, "firsts": keys.slice(0, k)}
		var foundry: Vector2 = load("res://scripts/foundry.gd").STONE
		var shut: Dictionary = Journey.barrier(world, elder, foundry)
		check(shut.is_empty() == (k == keys.size()), "Дорога в Литейную: ключей %d" % k)
		if not shut.is_empty():
			var there: String = world.region_at(shut.pos)
			var way: Array = Journey.route(world, "town", "forest" if there == "mine" else there)
			check(way.all(func(e): return e.need in [""] + elder.firsts) and shut.why != "" and Journey._key(world, keys[k])[0] == shut.pos, "Ведут за ключом %s" % keys[k])
	world.mine_open = opened
	for id in load("res://scripts/way_stones.gd").STONES:
		check(Journey.waypoint(world, world.spawn, load("res://scripts/way_stones.gd").STONES[id].pos) != Vector2.INF, "Из Брода есть стрелка: %s" % id)

	# маршрут: из города к Голему — через восточный выход, из леса — через северный
	var spawn: Vector2 = world.spawn
	var golem := Journey.target(world, {"journey": 7})
	check(world.region_at(golem) == "arena", "Цель «Голем» — на арене")
	var first := Journey.waypoint(world, spawn, golem)
	check(world.exit_at(first).get("id", "") == "town_e", "Из города к Голему — через восточные ворота")
	var in_forest := Journey.waypoint(world, Sites.CAMPS.east, golem)
	check(world.exit_at(in_forest).get("id", "") == "forest_n", "Из леса к Голему — через северную тропу")
	check(Journey.waypoint(world, golem + Vector2(30, 0), golem) == golem, "На арене стрелка ведёт прямо к цели")
	var ore := Journey.target(world, {"journey": 2})
	check(world.region_at(ore) == "meadow" and world.exit_at(Journey.waypoint(world, spawn, ore)).get("id", "") == "town_n", "К руде — через северные ворота")

	# каждый открытый выход ведёт в свободную точку другой локации, закрытые — никуда не ведут
	var locked := 0
	for e in world.exits:
		if e.locked:
			locked += 1
			check(world.exit_at(e.rect.get_center()).is_empty(), "Закрытый путь %s не переносит" % e.id)
			continue
		var dest: String = world.region_at(e.to)
		check(dest != "" and dest != e.region and not world.blocked(e.to, 6.0), "Выход %s ведёт в свободную точку" % e.id)
		check(world.exit_at(e.to).is_empty(), "После перехода %s герой не стоит в выходе" % e.id)
	check(locked == 0, "Все три дороги от Перекрёстка открыты")
	for id in world.regions:
		for other in world.regions:
			if id < other:
				check(not world.regions[id].rect.grow(50).intersects(world.regions[other].rect), "Локации %s и %s не пересекаются" % [id, other])
	check(world.blocked(Vector2(1500, 1500), 6.0), "Между локациями — пустота")
	check(world.region_at(Sites.CAVE_ENTER) == "cave" and world.region_at(Sites.CAVE_OUT) == "forest", "Вход и выход пещеры")
	check(world.region_at(Sites.MINE_GATE) == "forest", "Ворота шахты — в лесу у Пристани")

	# жилы: случайные места своей локации, после выработки — новое место, не вплотную к другим
	var Veins = load("res://scripts/host_veins.gd")
	var veins = Veins.new()
	veins.host = {"players": {}}
	var vid: String = world.nodes.keys().filter(func(k): return Veins.is_vein(k))[0]
	var region: String = world.region_at(Vector2(world.nodes[vid].x, world.nodes[vid].y))
	var before := Vector2(world.nodes[vid].x, world.nodes[vid].y)
	var moved: Vector2 = veins.relocate(vid, false)
	check(moved == before and world.region_at(moved) == region and world.blocked(moved, 6.0), "Жила остаётся на месте и непроходима")
	veins.shuffle_all()
	var clash := false
	for a in world.nodes:
		for b in world.nodes:
			if a < b and Veins.is_vein(a) and Veins.is_vein(b):
				clash = clash or Vector2(world.nodes[a].x, world.nodes[a].y).distance_to(Vector2(world.nodes[b].x, world.nodes[b].y)) < 50.0
	check(not clash, "После перемешивания жилы не стоят вплотную друг к другу")
	print("OK: путь героя и локации — %d проверок" % checks if failures == 0 else "FAIL: %d из %d" % [failures, checks])
	quit(int(failures > 0))
