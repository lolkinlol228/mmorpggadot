extends SceneTree
const A := preload("res://scripts/gear_affixes.gd")
const Forge := preload("res://scripts/weapon_forge.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	assert(OS.get_cmdline_user_args().has("--autotest"))
	var items = root.get_node("Items")
	var save = root.get_node("Save")
	var net = root.get_node("Net")
	var variants := {}
	for base in items.BASES:
		var slot = items.BASES[base].slot
		for rarity in 6:
			var it = items.make(base, rarity, "", false)
			var count := mini(3, rarity) if slot in items.SLOTS and not items.BASES[base].get("keepsake", false) else 0   # подарок без случайных свойств
			assert(it.affixes.size() == count)
			for key in it.affixes:
				assert(it.affixes.count(key) == 1 and A.DETAILS[key] in items.tooltip(it))
			assert(items.normalize(JSON.parse_string(JSON.stringify(it))).affixes == it.affixes)
			if A.SIGNATURE.has(slot) and rarity >= 4:
				assert((A.SIGNATURE.get(slot, "нет особого свойства") in items.tooltip(it)) != items.is_relic(it))
			if count == 2:
				variants[str(it.affixes)] = true
	assert(variants.size() > 1)
	var sword = items.make("sword", 2, "", false)
	sword.erase("affixes")
	var old = items.normalize(sword)
	assert(old.affixes.size() == 2 and old.affixes == items.normalize(sword).affixes)
	sword.affixes = ["focus","focus",{},123,"bogus","cast","edge"]
	assert(items.normalize(sword).affixes == ["focus","cast"])
	assert(items.shop_item("rare_shield").affixes == items.shop_item("rare_shield").affixes)
	net.player_name = "Тест свойств"
	save.store_char({"name":net.player_name, "cls":"warrior", "inv":[old], "bank":[old], "equip":{"weapon":old}})
	var saved = save.load_char(net.player_name)
	assert(saved.inv[0].affixes == old.affixes and saved.bank[0].affixes == old.affixes and saved.equip.weapon.affixes == old.affixes)
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	await create_timer(0.4).timeout
	var h = game.host
	var p = h.players[1]
	var tip_item = items.make("acid_blade", 4, "Проверка", true)
	tip_item.serial = 42
	tip_item.golden = true
	tip_item.forge = "riposte"
	tip_item.affixes = ["finish", "resolve", "focus"]
	var tip = load("res://scripts/item_slot.gd").make_item_tooltip(tip_item)
	tip.theme = load("res://scripts/ui_kit.gd").make_theme()
	root.add_child(tip)
	await process_frame
	print("Tooltip ", tip.get_combined_minimum_size())
	assert(tip.get_combined_minimum_size().y <= 340 and tip.get_combined_minimum_size().x <= 620)
	tip.queue_free()
	h.players[2] = p.duplicate(true)
	h.players[2].inv = []
	h.players[2].peer_id = 2
	h.trader.trades[123] = {"a":1, "b":2, "offer":{1:[old.uid],2:[]}}
	h.trader._execute_trade(123)
	assert(p.inv.is_empty() and h.players[2].inv[0].affixes == old.affixes)
	h.players.erase(2)
	var now := Time.get_ticks_msec()
	assert(h.market.restore_item(old).affixes == old.affixes)
	sword.erase("affixes")
	assert(h.market.restore_item(sword).affixes == old.affixes)
	p.hp = 40
	p.max_hp = 100
	p.gifts = []
	p.equip = {}
	var eid = h.host_enemies.spawn_at("slime", p.pos + Vector2.RIGHT * 12)
	var e = h.enemies[eid]
	e.hp = 30
	e.max_hp = 100
	e.slow_until = now + 2000
	e.stun_until = now + 2000
	e.elite = true
	e.gift_dots = [{"key":"poison","expiry":now+4000},{"key":"bleed","expiry":now+4000}]
	p.equip.weapon = items.make("sword", 4, "", false)
	for pair in [["frost",0.06],["blood",0.06],["venom",0.06],["break",0.07],["finish",0.05],["resolve",0.04],["hunter",0.03],["cast",0.03]]:
		p.equip.weapon.affixes = [pair[0]]
		assert(is_equal_approx(A.damage(p,e,true,now),pair[1]),pair[0])
	e.hp = 90
	p.equip.weapon.affixes = ["edge","opening","focus"]
	assert(is_equal_approx(A.damage(p,e,false,now),0.08))
	assert(A.stacks(p,"focus") == 1)
	e.wounds = [{"pid":1,"hid":p.hid,"start":now,"amount":10,"tick":0}]
	A.critical(h,p,e,now)
	A.critical(h,p,e,now+500)
	assert(e.gift_dots[1].expiry == now+5000 and e.gift_dots[0].expiry == now+4000)
	Forge.bleed(h,now+4000)
	assert(e.wounds.is_empty() and e.hp == 86)
	e.gift_dots = []
	p.equip = {}
	assert(A.damage(p,e,false,now) == 0.0)
	for base in ["helm","armor","shield","boots"]:
		p.equip[items.BASES[base].slot] = items.make(base,4,"",false)
	p.shield = 0
	p.hp = 100
	h.skills._heal(1,100,true,1)
	assert(p.shield == 10)
	p.shield = 0
	p.cds = {"smash":now+5000}
	p.parry_until = now + 1500
	h._hurt_player(1,20,eid)
	assert(p.cds.smash == now+4500 and p.shield == 4)
	p.res = 0
	p.hp = 50
	p.equip.feet.affixes = ["harvest"]
	var n := A.stacks(p, "harvest")
	p.firsts = ["kill:" + str(h.enemies[eid].kind)]           # без премии за первого врага: новый уровень лечит целиком
	h._kill(eid,1)
	assert(p.res == 2*n and p.hp == 53)
	A.kill(h,1)
	assert(p.hp == 53)
	print("OK gear affixes, catalog, old gear, bank, market, trade, tooltip, 12 effects, 5 signatures and caps")
	net.leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
