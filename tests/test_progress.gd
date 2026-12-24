extends SceneTree
## Прокачка: темп, опыт за заказы и первые разы, усталость места, отдых.
var P
var n := 0
var bad := 0


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func hours(rules, a: int, b: int) -> float:
	var sum := 0.0
	for l in range(a, b):
		sum += rules.level_hours(l)
	return sum


func run() -> void:
	P = load("res://scripts/progress.gd")
	var rules: Node = root.get_node("Rules")
	var items: Node = root.get_node("Items")
	var save: Node = root.get_node("Save")
	root.get_node("Net").player_name = "Тест темпа"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.5).timeout
	var h = game.host
	root.get_node("World").zones.camps = []
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	var p: Dictionary = h.players[1]
	p.gifts = []
	# Темп по отрезкам
	for row in [[1, 13, 9.0, 13.0], [13, 26, 17.0, 22.0], [26, 50, 36.0, 44.0], [50, 100, 75.0, 90.0]]:
		var t := hours(rules, row[0], row[1])
		print("уровни %d–%d: %.1f ч" % [row[0], row[1], t])
		check(t >= row[2] and t <= row[3], "темп %d–%d: %.1f ч" % [row[0], row[1], t])
	for l in range(1, 100):
		check(rules.xp_to_next(l + 1) > rules.xp_to_next(l), "порог растёт на %d" % l)
	check(rules.xp_to_next(1) <= 80, "первый уровень быстрый")
	# Первый раз бывает один
	p.level = 6
	p.xp = 0
	p.firsts = []
	p.race = p.get("race", "")
	var wolf := {"kind": "wolf", "level": 6, "camp": 3, "hp": 1, "max_hp": 1, "id": 900, "pos": p.pos}
	var one: int = h.combat.xp_for(wolf, rules.XP_FOR_KILL.wolf, 6)
	h.skills.on_kill(1, "wolf", p.pos, {"enemy": wolf})
	var got: int = p.xp
	check(got >= one * 9 and "kill:wolf" in p.firsts, "первый волк стоит как девять")
	h.skills.on_kill(1, "wolf", p.pos, {"enemy": wolf})
	check(int(p.xp) - got < one * 2, "второй — как обычный")
	# Усталость места
	p.tired = {}
	for i in P.TIRED_KILLS:
		check(P.tired(h, 1, 3) == 1.0, "место ещё учит")
	check(P.tired(h, 1, 3) == P.TIRED_MULT and P.tired(h, 1, 4) == 1.0, "надоел только один лагерь")
	p.tired[3][1] -= P.TIRED_MS + 1
	check(P.tired(h, 1, 3) == 1.0, "место отдохнуло")
	# Заказ: засчитан и даёт опыт, слабый почти не учит
	var bounty: Dictionary = items.BOUNTIES.filter(func(b): return b.id == "wolf5")[0]
	check(P.bounty_xp(bounty, 6) >= one * 7, "заказ стоит больше самих волков")
	check(P.bounty_xp(bounty, 12) < P.bounty_xp(bounty, 6) / 5, "слабый заказ почти не учит")
	var board: Dictionary = root.get_node("World").zones.interact.filter(func(s): return s.kind == "board")[0]
	p.pos = Vector2(board.x, board.y)
	p.bounties = {"wolf5": 5}
	var was: int = p.xp
	h.eco.handle("claim", "wolf5")
	check(int(p.xp) > was and p.bounties.wolf5 == 0, "заказ принёс опыт")
	# Отдых
	p.seen = Time.get_unix_time_from_system() - P.REST_AFTER - 5
	P.arrive(h, 1)
	check(float(p.rest) == P.REST_TIME, "после суток — двойной опыт")
	p.xp = 0
	h.skills.give_xp(1, 10)
	check(int(p.xp) >= 20, "опыт удвоен")
	P.tick(h, 1, 5000.0)
	p.xp = 0
	h.skills.give_xp(1, 10)
	check(int(p.xp) < 20, "отдых кончается")
	# Сохранение
	var back: Dictionary = save.sanitize_char(JSON.parse_string(JSON.stringify(save.sanitize_char(p))))
	check("kill:wolf" in back.firsts, "первые разы сохраняются")
	# После 10 уровня обычные враги учат меньше, боссы и вожаки как прежде
	check(P.pace(1) == 1.0 and P.pace(10) == 1.0 and is_equal_approx(P.pace(12), 0.75) and P.pace(14) == 0.5 and P.pace(100) == 0.5, "темп: плавно с 11 по 14 уровень")
	p.level = 15
	for row in [["bogman", {}, 0.5], ["bogman", {"leader": "Пень"}, 1.0], ["boss_bog_mother", {}, 1.0]]:
		var foe := {"kind": row[0], "level": 15, "camp": -1, "hp": 1, "max_hp": 1, "id": 901, "pos": p.pos}
		foe.merge(row[1])
		check(P.on_kill(h, 1, foe, 100) == row[2], "темп на 15 уровне: %s %s" % [row[0], row[1]])
	p.level = 6
	# Новая локация
	p.pos = root.get_node("World").regions.cave.rect.get_center()
	P.tick(h, 1, 2.0)
	check("region:cave" in p.firsts, "новая локация замечена")
	# Первый час игры по шагам: сколько врагов нужно на уровень, если делать всё подряд
	print("врагов своего уровня на уровень: " + ", ".join([2, 4, 6, 8, 10, 12].map(func(l): return "%d — %d" % [l, rules.xp_to_next(l) / rules.typical_xp(l)])))
	print("OK progress: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)
