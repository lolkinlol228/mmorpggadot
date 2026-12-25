extends SceneTree
## Новые герои: все сочетания собираются, поза каждого кадра на месте, удар на ходу не сбивает шаг.
const Baker = preload("res://scripts/char_baker.gd")
const Kin = preload("res://scripts/kin_baker.gd")
const Motion = preload("res://scripts/kin_motion.gd")
const Pose = preload("res://scripts/native_pose.gd")
var fails := 0


func check(ok: bool, text: String) -> void:
	if not ok:
		fails += 1
		push_error(text)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	await process_frame
	var items = root.get_node("Items")
	Kin._load()
	for race in Kin.RACES:
		for sex in ["m", "f"]:
			for pair in [["hair", "hair"], ["beard", "beards"], ["marks", "marks"], ["eyes", "eyes"], ["skin", "tones"]]:
				for value in Baker.options(race, pair[1]):
					var look := Baker.sanitize_look({"race": race, "sex": sex, pair[0]: value})
					for stack in Kin.stacks({}, look):
						for part in stack:
							if part[0] != "" and not part[0].ends_with("-none") and not part[0].ends_with("-bald") and not part[0].begins_with("locks-"):
								check(Kin._layer(race, part[0]) != null, "Нет слоя " + part[0])
	var plain := Baker.sanitize_look({})
	var bare := Baker.bake({}, plain)
	check(bare.has_meta("kin") and Pose.authored(bare) and Pose.cell_size(bare) == 64, "Человек собран старым способом")
	check(Baker.bake({}, plain) == bare, "Одинаковый герой собирается дважды")
	# каждая вещь видна на герое, редкость меняет её цвет
	for slot in Kin.ARTS:
		for art in Kin.ARTS[slot]:
			var shown := Baker.bake({slot: {"base": art, "rarity": 0}}, plain).get_image().get_data()
			check(shown != bare.get_image().get_data(), "Вещь не видна: " + art)
			if art in ["dawn_crown", "dawn_scepter"]:
				continue                                     # цвет реликвии рассвета не зависит от редкости
			check(Baker.bake({slot: {"base": art, "rarity": 4}}, plain).get_image().get_data() != shown, "Редкость не видна: " + art)
	for base in items.BASES:
		var slot := str(items.BASES[base].get("slot", ""))
		if slot in Kin.ARTS:
			check(Kin.supported({slot: {"base": base, "rarity": 0}}, plain), "Нет рисунка для " + base)
	# у каждой расы все позы стоят на земле, ничего не обрезано краем клетки, рука с оружием на месте
	var worn := {"weapon": {"base": "sword", "rarity": 1}, "body": {"base": "armor", "rarity": 1}, "feet": {"base": "boots", "rarity": 0}}
	var sheets := {}
	for race in Kin.RACES:
		for sex in ["m", "f"]:
			var look := Baker.sanitize_look({"race": race, "sex": sex})
			var sheet := Baker.bake(worn, look)
			check(sheet.has_meta("kin"), "Раса собрана старым способом: " + race)
			sheets[race + sex] = sheet.get_image().get_data()
			var kin = Kin.bake(worn, look).get_meta("kin")      # у целого воина слоёв нет, его смотрит test_whole_hero
			var face := sheet.get_image().get_region(Rect2i(Pose.portrait_region(sheet)))
			check(face.get_pixel(8, 8).a == 1.0 and face.get_pixel(5, 9).a == 1.0, "Портрет мимо лица: " + race)
			var legs: Image = kin.legs.get_image()
			var upper: Image = kin.upper.get_image()
			var back: Image = kin.back.get_image()
			for row in 3:
				for col in int(Kin.data.columns):
					var at := "%s %d:%d" % [race, row, col]
					var cell := Rect2i(col * 64, row * 64, 64, 64)
					var foot := legs.get_region(cell).get_used_rect()
					var top := upper.get_region(cell).get_used_rect()
					check(foot.end.y >= 43 and foot.end.y <= 49, "Ноги висят: " + at)
					check(top.position.x > 0 and top.end.x < 64 and top.position.y > 0, "Рисунок обрезан: " + at)
					var hand := cell.position + Vector2i(kin.grip(row, col) + Pose.PIVOT)
					check(upper.get_pixelv(hand).a > 0.0 or back.get_pixelv(hand).a > 0.0, "Рука не на месте: " + at)
				for col in range(2, 18):
					var next := col + 1 if col != 9 and col != 17 else col - 7
					check(row != 2 or legs.get_region(Rect2i(col * 64, row * 64, 64, 64)).get_data() != legs.get_region(Rect2i(next * 64, row * 64, 64, 64)).get_data(), "Ноги замерли: %s %d" % [race, col])
	for a in sheets:
		for b in sheets:
			check(a == b or sheets[a] != sheets[b], "Не отличить: %s и %s" % [a, b])
	# каждый цвет кожи и каждая черта меняют облик, шлем прячет кошачьи уши
	for race in Kin.RACES:
		for pair in [["skin", "tones"], ["hair", "hair"], ["eyes", "eyes"], ["beard", "beards"], ["marks", "marks"]]:
			var seen := {}
			for value in Baker.options(race, pair[1]):
				var data := Baker.bake({}, Baker.sanitize_look({"race": race, pair[0]: value})).get_image().get_data()
				check(not seen.has(data), "Не видно разницы: %s %s" % [race, value])
				seen[data] = true
	for part in Kin.stacks({"head": {"base": "helm", "rarity": 0}}, Baker.sanitize_look({"race": "felin"}))[2]:
		check(not part[0].begins_with("ears"), "Уши торчат сквозь шлем")
	# касание попадает внутрь позы реза
	for style in Motion.CONTACT:
		var length: float = load("res://scripts/player_view.gd").STYLES[style][1]
		var at := Motion.column(style, 1, -1, Motion.CONTACT[style] / length) % 6
		check(at in [2, 3] if style != "shot" else at in [1, 2], "Касание не в резе: " + style)
	for f in 3:
		check(Motion.column("slash", 3, f, 0.0) == 48 + f * 6, "Концовка %d начинается не с замаха" % f)
		check(Motion.column("slash", 3, f, 1.0) == 53 + f * 6, "Концовка %d не завершается" % f)
	var start := Time.get_ticks_msec()
	Baker.bake({"weapon": {"base": "sword", "rarity": 2}}, Baker.sanitize_look({"hair": "long", "hair_color": "red"}))
	var spent := Time.get_ticks_msec() - start
	print("сборка героя: %d мс" % spent)
	check(spent < 600, "Сборка героя слишком долгая")
	print("OK" if fails == 0 else "Ошибок: %d" % fails)
	quit(0 if fails == 0 else 1)
