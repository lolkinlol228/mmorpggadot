extends SceneTree
## Формы умений (ранг 3): выбор, сохранение, окно и действие каждой формы на настоящем хосте.
## Запуск: -- --autotest --day [--shots]
var game
var h
var p
var eid := 900000


func _initialize() -> void:
	call_deferred("_run")


func enemy(at: Vector2) -> Dictionary:
	eid += 1
	h.host_enemies.spawn_at("slime", at)   # слизень не уклоняется и не блокирует
	var id: int = h.enemies.keys().max()
	var e: Dictionary = h.enemies[id]
	e.pos = at
	e.hp = 100000
	e.max_hp = 100000
	e.elite = false
	return e


func clear() -> void:
	for id in h.enemies.keys():
		h.enemies.erase(id)
	h.shots.shots.clear()


func cast(cls: String, slot: int, id: String, form: String, aim := Vector2.RIGHT) -> void:
	p.cls = cls
	p.loadout = ["", "", "", ""]
	p.loadout[slot] = id
	p.skill_uses = {id: 40}
	p.skill_form = {id: form} if form != "" else {}
	p.skill_focus = {}
	p.buffs = {}
	p.cds = {}
	p.shield = 0
	h.skills.perform(1, id, aim.normalized(), false, aim)


func _run() -> void:
	assert(OS.get_cmdline_user_args().has("--autotest"))
	var rules = root.get_node("Rules")
	var items = root.get_node("Items")
	var save = root.get_node("Save")
	var F = rules.SkillForms
	for kind in F.OPTIONS:
		assert(F.OPTIONS[kind].size() == 2)
		for form in F.OPTIONS[kind]:
			assert(F.INFO[form].label != "" and "\n" in F.INFO[form].text)
	for id in rules.SKILLS:
		var before = rules.SKILLS[id].duplicate(true)
		for form in F.INFO:
			F.tune(rules.SKILLS[id], form)
		assert(rules.SKILLS[id] == before, "таблица умений не портится")
	root.get_node("Net").player_name = "Проверка форм"
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	h.set_process(false)
	h.set_physics_process(false)
	p = h.players[1]
	p.level = 20
	p.gifts = []
	p.stats = {}
	p.equip = {"weapon": items.make("sword", 0, "", false)}
	p.pos = Vector2(1500, 900)
	p.max_hp = 1000
	p.hp = 1000
	p.res = 100
	var at: Vector2 = p.pos
	# Выбор: ранг, чужая форма, перезарядка, сохранение
	p.cls = "warrior"
	p.loadout = []
	p.skill_uses = {"smash": 39}
	p.skill_form = {}
	p.cds = {}
	h.skills.set_form("smash", "echo")
	assert(p.skill_form.is_empty(), "до ранга 3 закрыто")
	p.skill_uses.smash = 40
	h.skills.set_form("smash", "blast")
	h.skills.set_form("cleave", "echo")
	assert(p.skill_form.is_empty())
	p.cds.smash = Time.get_ticks_msec() + 9000
	h.skills.set_form("smash", "echo")
	assert(p.skill_form.is_empty())
	p.cds = {}
	h.skills.set_form("smash", "echo")
	assert(p.skill_form == {"smash": "echo"} and game.me.skill_form.smash == "echo")
	assert(save.load_char("Проверка форм").skill_form == {"smash": "echo"})
	assert("Второй удар" in game.ui.hud.skills.slots.smash.slot.tooltip_text)
	# Удар: размах достаёт дальше, эхо бьёт дважды
	clear()
	var far := enemy(at + Vector2(70, 0))
	cast("warrior", 0, "smash", "")
	var reach: float = 28 + 30 + items.ENEMIES.slime.radius
	far.pos = at + Vector2(reach + 5, 0)
	far.hp = 100000
	cast("warrior", 0, "smash", "")
	assert(far.hp == 100000)
	cast("warrior", 0, "smash", "wide")
	assert(far.hp < 100000, "размах достал")
	far.pos = at + Vector2(28, 0)
	far.hp = 100000
	cast("warrior", 0, "smash", "echo")
	var first: int = far.hp
	assert(first < 100000)
	await create_timer(0.7).timeout
	assert(far.hp < first, "эхо ударило")
	# Снаряды
	clear()
	cast("ranger", 0, "power_shot", "")
	assert(h.shots.shots.size() == 1)
	clear()
	cast("ranger", 0, "power_shot", "split")
	assert(h.shots.shots.size() == 3)
	clear()
	cast("ranger", 0, "power_shot", "blast")
	assert(h.shots.shots.values()[0].aoe == 26.0)
	clear()
	cast("ranger", 1, "volley", "more")
	assert(h.shots.shots.size() == 5)
	clear()
	cast("ranger", 1, "volley", "tight")
	assert(h.shots.shots.size() == 3 and h.shots.shots.values()[0].opts.slow == 1.5)
	clear()
	# Лечение: щит с пределом, долгое лечение в сумме больше
	p.hp = 100
	cast("paladin", 1, "lay_hands", "")
	var plain: int = p.hp - 100
	p.hp = 100
	cast("paladin", 1, "lay_hands", "shield")
	assert(p.hp - 100 == plain and p.shield == floori(plain * 0.25))
	p.hp = 100
	cast("paladin", 1, "lay_hands", "regen")
	assert(p.hp - 100 < plain)
	await create_timer(5.4).timeout
	assert(p.hp - 100 > plain, "%d > %d" % [p.hp - 100, plain])
	# Усиление: волна бьёт и не съедает гарантированный крит; лечение
	var near := enemy(at + Vector2(30, 0))
	cast("rogue", 0, "dirty_trick", "burst")
	assert(near.hp < 100000 and near.slow_until > Time.get_ticks_msec() and h.skills.has_buff(p, "dirty_trick"))
	p.hp = 100
	cast("warrior", 2, "warcry", "mend")
	assert(p.hp == 100 + roundi(p.max_hp * 0.1))
	# Рывок: удар на выходе, щит не копится
	p.pos = at
	near.hp = 100000
	cast("mage", 2, "blink", "")
	near.pos = p.pos + Vector2(20, 0)
	p.pos = at
	cast("mage", 2, "blink", "arrive")
	assert(near.hp < 100000)
	p.pos = at
	cast("mage", 2, "blink", "guard")
	var shield: int = p.shield
	assert(shield == floori(p.max_hp * 0.12))
	h.skills.perform(1, "blink", Vector2.LEFT)
	assert(p.shield == shield)
	# Окно: кнопки видны, закрыты до ранга 3, нажатие выбирает
	clear()
	p.cls = "warrior"
	p.loadout = []
	p.skill_uses = {"smash": 20}
	p.skill_form = {}
	p.cds = {}
	h._send_self(1)
	var win = game.ui.skillwin
	win.toggle()
	win.select_slot(0)
	assert(button("Второй удар").disabled)
	p.skill_uses.smash = 80
	h._send_self(1)
	await process_frame
	button("Второй удар").pressed.emit()
	assert(p.skill_form.smash == "echo" and button("Второй удар").disabled and not button("Радиус").disabled)
	await process_frame
	await process_frame
	if "--shots" in OS.get_cmdline_user_args():
		await create_timer(0.3).timeout
		root.get_texture().get_image().save_png("C:/Users/isi08/AppData/Local/Temp/coop-forms.png")
	print("OK skill forms: 12 forms, host rules, save, window")
	root.get_node("Net").leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()


func button(text: String) -> Button:
	for b in game.ui.skillwin.rows.find_children("*", "Button", true, false):
		if b.text.begins_with(text):
			return b
	assert(false, "нет кнопки " + text)
	return null
