extends SceneTree
## Умения на экране: у каждого свой значок, движение и эффект. Мастерская спрашивает, прежде чем тратить ценное.
const Look := preload("res://scripts/skill_look.gd")
const SkillIcons := preload("res://scripts/skill_icons.gd")
var n := 0
var bad := 0


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func button(box: Node, text: String) -> Button:
	for b in box.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func run() -> void:
	var rules: Node = root.get_node("Rules")
	var items: Node = root.get_node("Items")
	root.get_node("Net").player_name = "Умения"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	for id in rules.SKILLS.keys() + rules.SkillForms.INFO.keys():
		check(SkillIcons.has(id), id + ": свой значок")
	for id in rules.SKILLS:
		check(Look.MOVE.has(id), id + ": своё движение")
		for style in ["slash", "stab", "chop", "shot", "cast"]:
			for row in 4:
				var act := Look.plan(id, style, row, Vector2.RIGHT)
				var late: float = rules.SKILLS[id].get("delay", 0.0)          # то, что падает с неба, хост и сам считает позже
				check(act.contact <= maxf(0.1001, late) and act.len > act.contact, "%s/%s: удар не запаздывает" % [id, style])
				for i in 11:
					var col := Look.column(act, i / 10.0)
					check(col >= 0 and col < 86, "%s/%s: кадр %d есть на листе" % [id, style, col])
	# каждый эффект проигрывается целиком и убирает за собой
	var v = game.player_views[game.my_id]
	var crowd: int = preload("res://scripts/town_day.gd").PEOPLE.size()
	for i in 600:                                    # жители выходят на улицу по одному
		if game.interact.spots.filter(func(s): return s.has("folk")).size() == crowd:
			break
		await create_timer(0.05).timeout
	var before: int = game.entities.get_child_count()
	for id in rules.SKILLS:
		for dir in [Vector2.RIGHT, Vector2.UP]:
			game.client_combat.c_skill_fx(game.my_id, id, dir)
		await process_frame
	check(game.entities.get_child_count() > before, "эффекты видны")
	v.skill("smash", Vector2.DOWN)
	check(not v.act.is_empty(), "движение идёт")
	await create_timer(4.0).timeout
	check(v.act.is_empty() or v.swing_t <= 0.0, "движение кончилось")
	check(game.entities.get_child_count() <= before + 2, "следов не осталось: %d было, %d стало" % [before, game.entities.get_child_count()])
	# мастерская
	var host = game.host
	var p: Dictionary = host.players[1]
	p.materials = {"ingot": 9, "star_iron": 9, "moon_silk": 9, "cloth": 9}
	p.erase("work")
	var spot: Dictionary = host.professions.spot_of("workshop")
	p.pos = Vector2(spot.x, spot.y)
	game.my_pos = p.pos
	host._to(1, "c_teleport", [p.pos, true])
	game.me = p.duplicate(true)
	var panel = game.ui.adventure_panel
	panel.show_page(true)
	var better := button(panel.rows, "Сделать лучше")
	check(better != null and "Зачем: уровень 12 вместо 3" in better.tooltip_text and "Звёздное железо" in better.tooltip_text, "подсказка говорит, что и зачем")
	better.pressed.emit()
	var yes := button(panel.rows, "Да, сделать")
	check(yes != null and not p.has("work"), "сначала вопрос, ничего не потрачено")
	yes.pressed.emit()
	check(not p.has("work") and button(panel.rows, "Да, сделать") != null, "двойной щелчок не тратит")
	button(panel.rows, "Нет").pressed.emit()
	check(button(panel.rows, "Да, сделать") == null and not p.has("work"), "«Нет» отменяет")
	button(panel.rows, "Сделать лучше").pressed.emit()
	panel.close()
	panel.show_page(true)
	check(button(panel.rows, "Да, сделать") == null, "закрытое окно забывает вопрос")
	button(panel.rows, "Сделать лучше").pressed.emit()
	while Time.get_ticks_msec() - panel.shop.asked_at < 320:          # по настоящим часам, как и защита
		await process_frame
	button(panel.rows, "Да, сделать").pressed.emit()
	await process_frame
	check(p.has("work") and str(p.work.get("material", "")) == "star_iron", "«Да» начинает работу из ценного")
	panel.shop._open("supplies")
	check(button(panel.rows, "Сделать лучше") == null, "на расходники ценное не тратится")
	print("OK skill look: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)
