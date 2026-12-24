extends SceneTree
## Жители: у каждого свой рисунок и занятие, все стоят на земле, на виду и рядом со своим разговором.
var Folk
var fails := 0


func check(ok: bool, text: String) -> void:
	if not ok:
		fails += 1
		push_error(text)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	await process_frame
	Folk = load("res://scripts/folk_view.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for i in 5:
		await process_frame
	# мир рисуется только у экрана, но всё, что рядом с героем, на месте
	var here := Vector2i((game.camera.global_position / game.chunks.SIDE).floor())
	check(game.chunks.shown.has(here) and game.chunks.shown.size() < 30 and game.chunks.chunks.size() > 100, "Показаны только квадраты у экрана: %d из %d" % [game.chunks.shown.size(), game.chunks.chunks.size()])
	for at in game.chunks.chunks:
		for box in game.chunks.chunks[at]:
			check(box.visible == game.chunks.shown.has(at), "Квадрат %s показан вовремя" % at)
	var shown := {}
	for e in game.entities.get_children():
		if e.get_script() == Folk:
			shown[e.folk] = e
	var zones: Dictionary = root.get_node("World").zones
	check(shown.size() == zones.npcs.size() + 9 and shown.has("luka") and shown.size() == Folk.data.size(), "Не все жители на месте: %d" % shown.size())
	var talks: Array = zones.interact.filter(func(s): return s.kind in ["talk", "shop"])
	talks.append_array(load("res://scripts/bog.gd").spots().filter(func(s): return s.id in ["riddle:luka", "riddle:lukahome"]))   # Лука живёт в топях
	talks.append_array(load("res://scripts/caravan.gd").spots().filter(func(s): return s.id.begins_with("riddle:suspect")))   # трое у западных ворот
	talks.append_array(load("res://scripts/crossroads.gd").spots() + zones.interact.filter(func(s): return s.kind == "bank"))   # Перекрёсток
	talks.append_array(load("res://scripts/sands.gd").spots())
	talks.append_array(load("res://scripts/sunken.gd").spots())
	talks.append_array(load("res://scripts/sky.gd").spots())
	talks.append_array(load("res://scripts/foundry.gd").spots())
	talks.append_array(load("res://scripts/eve.gd").spots().filter(func(s): return s.id == "riddle:evevera"))   # Вера ждёт в Изнанке
	for id in shown:
		var v = shown[id]
		var img: Image = v.sheet.get_image()
		var frames := img.get_width() / 64
		var used := {}
		for step in Folk.info(id).steps:
			check(step[0] < frames and step[1] >= 60, "Плохой шаг у " + id)
			used[int(step[0])] = true
		check(used.size() == frames and frames >= 4, "Лишние или пропавшие кадры у " + id)
		for f in frames:
			var box := img.get_region(Rect2i(f * 64, 0, 64, 64)).get_used_rect()
			check(box.end.y >= 45 and box.end.y <= 49, "Не стоит на земле: %s %d" % [id, f])
			check(box.position.x > 0 and box.end.x < 64 and box.position.y > 0, "Обрезан: %s %d" % [id, f])
		var close := false
		for spot in talks:
			close = close or Vector2(spot.x, spot.y).distance_to(v.position) < 45.0
		check(close, "Не с кем говорить рядом: " + id)
		# занятие идёт по кругу и не застревает
		var seen := {}
		for i in 400:
			v._process(0.05)
			seen[v.frame] = true
		check(seen.size() == frames, "Замер: " + id)
	# речь дальних земель: коротко, и слышно только со стороны
	var Far = load("res://scripts/far_talk.gd")
	var ends := RegEx.create_from_string("[.!?…]+[»\\s]|[.!?…]+$")
	for id in Far.WORDS:
		check(Far.WORDS[id][-1][0] == "", "Без первых слов: " + id)
		for row in Far.WORDS[id]:
			check(row[1].length() <= 200 and ends.search_all(row[1] + ".").size() <= 4, "Длинно: %s %d %s" % [id, row[1].length(), row[1]])
	for id in Far.ALOUD:
		check(Folk.data.has(id), "Некому говорить: " + id)
		for line in Far.ALOUD[id]:
			check(line.length() <= 75, "Длинно вслух: " + line)
	var one = shown["savva"]
	game.set_process(false)
	for id in shown:
		shown[id].set_process(false)
	Folk.hush = 0
	game.my_pos = one.position + Vector2(100, 0)
	one._aloud(100000)
	check(one.bubble.visible and one.bubble.text in Far.ALOUD.savva, "Савва говорит вслух")
	shown["marta"]._aloud(100001)
	check(not shown["marta"].bubble.visible, "Хором не говорят")
	game.my_pos = one.position + Vector2(20, 0)
	one._aloud(100002)
	check(not one.bubble.visible, "Подошли вплотную, замолчал")
	# башни и прилавок не закрывают жителя
	for p in root.get_node("World").props:
		if str(p.k).begins_with("campfire"):
			for id in shown:
				check(Vector2(p.x, p.y).distance_to(shown[id].position) > 18, "Стоит в костре: " + id)
		if not str(p.k) in ["tower", "stall", "market_stall"]:
			continue
		for id in shown:
			var d: Vector2 = Vector2(p.x, p.y) - shown[id].position
			check(d.y <= 0 or d.y > 40 or absf(d.x) > 14, "Закрыт постройкой: " + id)
	print("OK" if fails == 0 else "Ошибок: %d" % fails)
	quit(0 if fails == 0 else 1)
