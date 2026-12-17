extends SceneTree
## Run with -- --autotest --day. Exercises the real host, skill window and HUD.
func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	assert(OS.get_cmdline_user_args().has("--autotest"))
	var rules = root.get_node("Rules")
	var items = root.get_node("Items")
	var book = load("res://scripts/skill_book.gd")
	root.get_node("Net").player_name = "Проверка умений"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	await create_timer(0.4).timeout
	var host = game.host
	var p = host.players[1]
	p.admin_god = true
	p.level = 6
	p.stats = {"spi": 12}
	p.skill_uses = {"smash": 14, "cleave": 80}
	p.res = 100
	p.gifts = []
	p.loadout = []
	p.cds = {}
	p.cls = "warrior"
	p.equip = {"weapon": items.make("sword", 0, "", false)}
	var bar = game.ui.hud.skills
	host.skills.set_loadout(0, "smash")
	assert(p.cds.is_empty())
	p.skill_focus = {}
	host.skills.set_focus("smash", "power")
	host.skills.set_focus("cleave", "power")
	assert(p.skill_focus.is_empty())
	var t = Time.get_ticks_msec()
	host.skills.use("smash", Vector2.RIGHT)
	assert(rules.skill_rank(p, "smash") == 2)
	var cd = 6.0 * 0.95 / (1.0 + rules.stat(p, "spi") * rules.STAT_PER.spi_cd)
	assert(absf(bar.cd_total.smash - cd) < 0.001)
	assert(p.cds.smash >= t + int(cd * 1000) - 1 and p.cds.smash <= Time.get_ticks_msec() + int(cd * 1000) + 1)
	assert(("%.1f с" % cd) in bar.slots.smash.slot.tooltip_text)
	host.skills.set_loadout(0, "cleave")
	assert(is_equal_approx(bar.cd_total.cleave, rules.skill_cooldown(p, "cleave")))
	assert(bar.cd_left("cleave") > 0)
	var deadline = Time.get_ticks_msec() + 20000
	p.cds.smash = deadline
	host.skills.set_loadout(0, "smash")
	assert(p.cds.smash == deadline)
	var win = game.ui.skillwin
	win.toggle()
	host.skills.set_focus("smash", "tempo")
	assert(p.skill_focus.is_empty() and p.cds.smash == deadline)
	p.cds.clear()
	host.skills.set_focus("smash", "invalid")
	assert(p.skill_focus.is_empty())
	win.select_slot(0)
	var header = win.rows.get_child(0).get_child(0).get_child(0)
	header.get_child(2).pressed.emit()
	assert(is_equal_approx(rules.rank_power(p, "smash"), 1.1 * 1.15))
	assert(game.me.skill_focus.smash == "power")
	assert("Урон +15%" in bar.slots.smash.slot.tooltip_text)
	host.skills.set_focus("smash", "tempo")
	assert(is_equal_approx(rules.rank_power(p, "smash"), 1.1))
	assert(is_equal_approx(bar.cd_total.smash, cd * 0.85))
	var saved = root.get_node("Save").load_char(root.get_node("Net").player_name)
	assert(saved.skill_focus == {"smash":"tempo"})
	host.skills.set_loadout(0, "cleave")
	host.skills.set_loadout(0, "smash")
	assert(game.me.skill_focus.smash == "tempo")
	p.cds.clear()
	p.res = 100
	host.skills.use("smash", Vector2.RIGHT)
	assert(absf((p.cds.smash - Time.get_ticks_msec()) / 1000.0 - cd * 0.85) < 0.1)
	var key = InputEventKey.new()
	key.physical_keycode = KEY_3
	key.pressed = true
	game.client_input._unhandled_input(key)
	assert(win.slot == 2 and not p.cds.has("warcry"))
	for cls in book.OPTIONS:
		var hero = game.me.duplicate(true)
		hero.cls = cls
		hero.loadout = ["", "", "", ""]
		hero.gifts = ["blood_price"] if cls == "mage" else []
		hero.equip = {}
		hero.skill_uses = {}
		for i in 4:
			for id in book.OPTIONS[cls][i]:
				hero.skill_uses[id] = 149
			for pick in book.OPTIONS[cls][i]:
				hero.loadout[i] = pick
				hero.skill_focus = {}
				var base_cd = rules.skill_cooldown(hero, pick)
				var power = rules.rank_power(hero, pick)
				hero.skill_focus[pick] = "tempo"
				assert(is_equal_approx(rules.skill_cooldown(hero, pick), base_cd * 0.85))
				hero.skill_focus[pick] = "power"
				if rules.SKILLS[pick].kind != "blink":
					assert(is_equal_approx(rules.rank_power(hero, pick), power * 1.15))
				win.slot = i
				win.refresh(hero)
				await process_frame
				await process_frame
				assert(win.rows.get_child_count() == 4)
				assert(win.panel.get_rect().end.y <= 360.0)
				for card in win.rows.get_children():
					for line in card.get_child(0).get_children():
						assert(line.size.x <= card.size.x, "Overflow in "+cls)
					assert(card.size.x <= win.rows.get_parent().size.x)
				assert(win.rows.size.y <= win.rows.get_parent().size.y, "Hidden option in "+cls)
	win.toggle()
	p.cls = "mage"
	p.equip = {"weapon": items.make("staff", 0, "", false)}
	p.gifts = ["blood_price"]
	p.loadout = []
	p.cds.clear()
	p.skill_uses.blink = 15
	var full_cost = rules.skill_cost(p, "blink")
	host.skills.set_focus("blink", "power")
	assert(rules.skill_cost(p, "blink") == ceili(full_cost * 0.75))
	p.res = 0
	var cost = rules.skill_cost(p, "fireball")
	p.hp = cost
	host._send_self(1)
	assert(bar.blood and bar.hp_available == cost - 1)
	assert("Здоровье" in bar.slots.fireball.slot.tooltip_text)
	host.skills.use("fireball", Vector2.RIGHT)
	assert(p.hp == cost and not p.cds.has("fireball"))
	p.hp = cost + 1
	host.skills.use("fireball", Vector2.RIGHT)
	assert(p.hp == 1 and p.cds.has("fireball"))
	for cls in book.OPTIONS:
		var base = rules.CLASSES[cls].kit[0]
		var actor = {"cls":cls, "look":{"race":"human"}, "equip":{"weapon":items.make(base, 0, "", false)}}
		var style = items.style_of(actor.equip.weapon)
		var profile = items.attack_profile(style)
		var crit = rules.base_crit_chance(actor) + profile[3]
		var factor = rules.base_damage(actor) * (1 + crit * (rules.crit_mult(actor)-1)) * rules.attack_speed(actor) * 1000.0 / profile[0]
		print("[dps] %s %s %.2f -> %.2f" % [cls,base,factor*(1.05 if style in ["bolt","shot"] else profile[1]),factor*profile[1]])
	print("OK: 6 classes, 24 slots, 96 options, hotkeys, rank-up, focus, save/load, host cooldown, swap, blood cost threshold")
	root.get_node("Net").leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
