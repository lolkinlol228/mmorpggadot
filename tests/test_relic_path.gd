extends SceneTree
## Мешок трофеев и путь к реликвии: место в сумке, обмен, хранилище, счёт цепочки, окна.

var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	assert(ok, what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var R = load("res://scripts/relics.gd")
	var Path = load("res://scripts/relic_path.gd")
	root.get_node("Net").player_name = "Путь реликвии"
	var items := root.get_node("Items")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	await create_timer(0.4).timeout
	var h = game.host
	var p: Dictionary = h.players[1]
	h.set_process(false)
	h.set_physics_process(false)
	var stack := func(base: String, n: int) -> Dictionary:
		var it: Dictionary = items.make(base, 0, "", false)
		it.count = n
		return it

	# полная сумка: трофей ложится в мешок, вещь — нет
	p.gifts = []
	p.temp_gifts = {}
	p.recipes = []
	p.materials = {}
	p.inv = []
	for i in items.bag_capacity(p):
		p.inv.append(items.make("boots", 0, "", false))
	check(not h.eco.add_item(p, items.make("sword", 0, "", false)), "сумка полна")
	check(h.eco.add_item(p, stack.call("slime_gel", 5)) and R.count(p.inv, "slime_gel") == 5, "трофей ушёл в мешок")
	check(items.bag_used(p.inv) == items.bag_capacity(p), "мешок места не занимает")
	while items.trophies(p.inv) < items.POUCH:
		p.inv.append(stack.call("wolf_fang", 99))
	check(not h.eco.add_item(p, stack.call("echo_dust", 1)), "мешок не бездонный")
	p.inv.remove_at(0)
	check(h.eco.add_item(p, stack.call("echo_dust", 1)), "лишняя стопка занимает место сумки")
	check(not h.eco.add_item(p, items.make("sword", 0, "", false)), "и место кончилось")

	# «сложить всё» не трогает мешок и запертое
	var shut: Dictionary = items.make("sword", 0, "", false)
	shut.lock = true
	p.inv = [stack.call("slime_gel", 5), items.make("boots", 0, "", false), shut]
	p.bank = []
	h.eco._bank(p, "deposit_all", "")
	check(p.bank.size() == 1 and p.inv.size() == 2 and shut in p.inv, "в хранилище ушли только сапоги")

	# обмен: полная сумка принимает трофей, но не вещь
	p.inv = []
	for i in items.bag_capacity(p):
		p.inv.append(items.make("boots", 0, "", false))
	check(not h.trader._overfull(p, [], [stack.call("slime_gel", 5)]) and h.trader._overfull(p, [], [shut]), "обмен считает место так же")

	# счёт цепочки: одно железо не засчитывается дважды
	p.inv = [stack.call("elite_mark", 5), stack.call("golem_shard", 2)]
	p.materials = {"star_iron": 5}
	var all: Array = Path.steps(p, "mountain_hammer")
	var by := {}
	for s in all:
		by[s.base] = s
	check(by.champion_seal.parts[1].have == 3 and by.star_iron.have == 2 and by.star_iron.need == 10, "железо делится между печатью и молотом")
	check(by.golem_heart.parts[0].have == 2 and by.golem_heart.parts[0].need == 5, "осколки 2 из 5")
	check(Path.next(p, "mountain_hammer") == "создай «Печать чемпиона»", "следующий шаг: " + Path.next(p, "mountain_hammer"))
	var before: float = Path.progress(p, "mountain_hammer")
	check(R.craft(h, 1, "champion_seal") != "" and Path.progress(p, "mountain_hammer") > before, "часть готова — путь короче")

	# путь каждой реликвии проходится до конца и растёт без провалов
	for key in R.RELICS:
		p.inv = []
		p.materials = {}
		p.recipes = []
		var last: float = Path.progress(p, key)
		check(last == 0.0 and Path.next(p, key) != "", key + " с нуля")
		p.inv.append(items.make("recipe_" + key, 3, "", false))
		check("рецепт" in Path.next(p, key), key + " свиток в сумке")
		p.inv = []
		p.recipes = [key]
		var turns := 0
		while not R.can_make(p, key) and turns < 40:
			turns += 1
			var made := false
			for s in Path.steps(p, key):
				if s.have < s.need and R.COMPONENTS.has(s.base) and R.can_make(p, s.base):
					R.craft(h, 1, s.base)
					made = true
					break
				for q in (s.parts if not s.parts.is_empty() else [s]):
					if q.have < q.need and not made:
						if items.BASES[q.base].slot == "trophy":
							h.eco.add_item(p, stack.call(q.base, q.need - q.have))
						else:
							p.materials[q.base] = int(p.materials.get(q.base, 0)) + q.need - q.have
						made = true
				if made:
					break
			var now: float = Path.progress(p, key)
			check(now > last, "%s: %.2f → %.2f" % [key, last, now])
			last = now
		check(R.can_make(p, key) and Path.percent(p, key) == 100 and "всё собрано" in Path.next(p, key), key + " готова")

	# окна
	p.inv = [items.make("boots", 0, "", false), stack.call("slime_gel", 20), items.make("sword", 0, "", false)]
	p.recipes = []
	p.materials = {"herb": 4}
	h._send_self(1)
	await process_frame
	game.ui.toggle_inventory()
	var bag = game.ui.bag
	check(bag.inv_slots[1].item.base == "sword" and bag.pouch_slots[0].item.base == "slime_gel", "вещи и трофеи в своих ячейках")
	bag._open_low("pouch")
	bag.pouch_slots[0].clicked.emit()
	check(bag.picked == ["inv", p.inv[1].uid], "щелчок по трофею выбирает его")
	bag.inv_slots[1].clicked.emit()
	check(bag.picked == ["inv", p.inv[2].uid], "щелчок по мечу выбирает меч")
	game.ui.toggle_inventory()
	var panel = game.ui.adventure_panel
	panel.show_page(true)
	panel.shop._open("relics")
	for key in R.RELICS:
		panel.shop.open_path(key)
		check(panel.rows.get_child_count() >= 5, "путь на экране: " + key)
	panel.shop.open_path("")
	check(panel.rows.get_child_count() > R.RELICS.size(), "назад к списку")
	print("test_relic_path: %d проверок пройдено" % checks)
	quit()
