extends SceneTree
var Effects


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	assert(OS.get_cmdline_user_args().has("--autotest"))
	Effects = load("res://scripts/relic_skills.gd")
	var saves = root.get_node("Save")
	var net = root.get_node("Net")
	var items = root.get_node("Items")
	saves.store_fate({"cls":"mage", "gifts":["bleeder"], "rerolls":0})
	var menu = load("res://scripts/menu.gd").new()
	root.add_child(menu)
	menu._new_hero()
	assert(menu.cls == "mage" and menu.fate.gifts == ["bleeder"])
	var seen := {}
	for i in 30:
		assert(menu.reroll_btn.visible and not menu.reroll_btn.disabled)
		menu.reroll_btn.pressed.emit()
		assert(menu.fate.gifts == net.player_gifts and menu.fate.gifts.size() in [1,2,3])
		seen[str(menu.fate.gifts)] = true
	assert(seen.size() > 1 and saves.load_fate() == menu.fate and not menu.fate.has("rerolls"))
	var draft = menu.fate.duplicate(true)
	saves.store_char({"name":"Тест реликвий","cls":"warrior","gifts":["first_strike"]})
	menu.name_edit.text = "Тест реликвий"
	menu._refresh_fate()
	menu._reroll()
	assert(menu.locked and not menu.reroll_btn.visible and menu.fate == draft)
	assert(net.player_gifts == ["first_strike"])
	menu.queue_free()
	await process_frame
	print("OK 30 rerolls from zero, saved draft, existing hero locked")
	net.player_name = "Тест реликвий"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	await create_timer(0.4).timeout
	var h = game.host
	var p = h.players[1]
	p.gifts = []
	p.level = 10
	var a = h.host_enemies.spawn_at("slime", p.pos + Vector2.RIGHT * 12)
	var b = h.host_enemies.spawn_at("slime", p.pos + Vector2.RIGHT * 25)
	var e = h.enemies[a]
	var other = h.enemies[b]
	for enemy in [e, other]:
		enemy.hp = 5000
		enemy.max_hp = 5000
	var now := Time.get_ticks_msec()
	for base in Effects.TEXT:
		if items.BASES[base].slot != "weapon" or base in ["tusk_axe", "silent_dagger"]:
			continue                                         # новые шесть — в test_relics_new.gd
		var w = items.make(base, 4, "", false)
		assert(Effects.TEXT[base] in items.tooltip(w))
		p.equip = {"weapon": w}
		assert(Effects.hint(p, "heal" if base == "dawn_scepter" else "strike") == Effects.TEXT[base])
		match base:
			"acid_blade":
				h.gifts.add_dot(1, e, "poison", 0.2, {})
				h.skills.hit_enemy(1, a, 1.0, 0.0, h.skills._skill_opts(root.get_node("Rules").SKILLS.smash, p))
				assert(other.gift_dots.size() == 1 and other.gift_dots[0].key == "poison")
			"moon_bow":
				e.slow_until = now + 2000
				var hp = other.hp
				Effects.contact(h, 1, a, 100, false, now)
				Effects.contact(h, 1, a, 100, false, now + 500)
				assert(other.hp == hp - 35)
			"mountain_hammer":
				Effects.contact(h, 1, a, 100, false, now)
				assert(e.stun_until == now + 600)
				e.elite = true
				Effects.contact(h, 1, a, 100, false, now + 200)
				assert(e.stun_until == now + 600)
				e.elite = false
			"bell_hammer":
				e.kind = "warden"
				e.phase = "ring"
				h.skills.hit_enemy(1, a, 0.1, 0.0, {"skill":true, "cast_weapon":"sword"})
				assert(e.phase == "ring")
				h.skills.perform(1, "smash", Vector2.RIGHT)
				assert(e.phase == "")
				e.kind = "slime"
			"soul_lantern":
				p.res = 0
				Effects.contact(h, 1, a, 100, false, now)
				assert(p.res == 0)
				Effects.contact(h, 1, a, 100, true, now)
				Effects.contact(h, 1, a, 100, true, now + 1000)
				assert(p.res == 5)
			"shadow_fang":
				e.gift_dots = [{"key":"bleed","expiry":now + 500}]
				assert(Effects.contact(h, 1, a, 100, false, now) == 0.12)
				assert(Effects.contact(h, 1, a, 100, false, now + 501) == 0.0)
			"dawn_scepter":
				p.hp = 20
				p.max_hp = 100
				p.shield = 0
				h.skills._heal(1, 40, true, 1)
				assert(p.shield == 10)
				h.skills._heal(1, 120, true, 1)
				assert(p.shield == 15)
				p.shield = 0
				h.skills._heal(1, 120, true, 1)
				assert(p.shield == 0)
	print("OK 7 relics, hit conditions, lockouts, healing cap and weapon swap")
	net.leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
