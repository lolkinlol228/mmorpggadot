extends SceneTree
const W := preload("res://scripts/gear_work.gd")
const SHOTS := "--shots"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	assert(OS.get_cmdline_user_args().has("--autotest"))
	var items = root.get_node("Items")
	var net = root.get_node("Net")
	net.player_name = "Тест кузницы"
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:
			child.queue_free()
	await create_timer(0.4).timeout
	var h = game.host
	var p = h.players[1]
	var spot: Dictionary = h.professions.spot_of("workshop")
	var bench := Vector2(spot.x, spot.y)
	p.pos = bench
	p.inv = []
	var sword = items.apply_level(items.make("sword", 2, "", false), 5)
	sword.dmg = 40
	sword.affixes = ["frost", "edge"]
	p.equip = {"weapon": sword, "body": items.make("robe", 3, "", false), "offhand": items.make("shield", 0, "", false)}
	p.materials = {}
	var up := func(): h.professions.handle(1, "smith", W.request(p.equip.weapon, "weapon"))
	up.call()
	assert(sword.dmg == 40 and int(sword.get("temper", 0)) == 0, "без материалов нельзя")
	p.materials = {"ingot": 2, "silver": 3, "star_iron": 4, "coal": 6}
	var stale := W.request(sword, "weapon")
	p.pos = bench + Vector2(400, 0)
	up.call()
	assert(sword.dmg == 40, "вдали от Горна нельзя")
	p.pos = bench
	up.call()
	assert(sword.dmg == 42 and sword.temper == 1 and p.materials.ingot == 0 and p.materials.coal == 5)
	h.professions.handle(1, "smith", stale)                    # двойной клик не списывает дважды
	assert(sword.temper == 1 and p.materials.silver == 3)
	up.call()
	up.call()
	assert(sword.temper == 3 and sword.dmg == 48 and p.materials.star_iron == 0 and p.materials.coal == 0)
	p.materials = {"ingot": 99, "star_iron": 99, "coal": 99, "gem": 1}
	up.call()
	assert(sword.temper == 3 and p.materials.coal == 99, "предел")
	# Смена свойства
	for bad in [["frost", "edge"], ["frost", "bogus"], ["venom", "cast"], ["frost", ""]]:
		h.professions.handle(1, "smith", W.request(sword, "weapon", bad[0], bad[1]))
		assert(sword.affixes == ["frost", "edge"] and p.materials.gem == 1)
	for junk in ["", "{}", "[1,2,3,4,5]", JSON.stringify(["weapon", sword.uid, "x", "", ""]), JSON.stringify(["body", sword.uid, 3, "", ""]), "x".repeat(600)]:
		h.professions.handle(1, "smith", junk)
	assert(sword.temper == 3 and p.materials.coal == 99)
	h.professions.handle(1, "smith", W.request(sword, "weapon", "frost", "venom"))
	assert(sword.affixes == ["venom", "edge"] and sword.reforged and p.materials.gem == 0 and p.materials.ingot == 95)
	# Сохранение, рынок, подпись
	var saved = items.normalize(JSON.parse_string(JSON.stringify(sword)))
	assert(saved.temper == 3 and saved.reforged and saved.dmg == 48 and saved.affixes == ["venom", "edge"])
	assert(h.market.restore_item(JSON.parse_string(JSON.stringify(sword))).temper == 3)
	assert("+3" in items.display_name(saved) and items.normalize({"base": "sword", "temper": 99}).temper == 3)
	# Массовый разбор бережёт ценное
	var keep := [items.make("sword", 2, "", false), items.make("helm", 0, "", true), items.make("acid_blade", 0, "", false), items.make("boots", 1, "", false)]
	keep[3].temper = 1
	p.inv = keep + [items.make("sword", 0, "", false), items.make("helm", 1, "", false)]
	p.materials = {}
	h.professions.handle(1, "salvage", "*")
	assert(p.inv == keep and not p.materials.is_empty())
	h.professions.handle(1, "salvage", keep[2].uid)
	assert(p.inv.size() == 4, "реликвия цела")
	# Самоцветы: Голем даёт каждому, глубокая жила — иногда, вставка +5%
	p.inv = [items.make("sword", 0, "", false)]
	p.inv[0].dmg = 60
	p.materials = {"gem": 1}
	h.professions.infuse(1, p.inv[0].uid)
	assert(p.inv[0].dmg == 63 and p.materials.gem == 0)
	h.professions.infuse(1, p.inv[0].uid)
	assert(p.inv[0].dmg == 63, "второй раз нельзя")
	h.rewards.distribute({"kind": "golem"}, [1])
	assert(p.materials.gem == 1)
	var found := {1: 0, 2: 0}
	for tier in found:
		for n in 400:
			p.materials = {}
			h.professions.ready_at.clear()
			h.professions.finish_gather(1, {"kind": "ore", "id": "gem_test", "tier": tier})
			found[tier] += int(p.materials.get("gem", 0))
	assert(found[1] == 0 and found[2] > 8 and found[2] < 70, str(found))
	# Окно строится, кнопки отправляют заявку
	game.my_pos = bench
	p.pos = bench
	p.materials = {"ingot": 9, "cloth": 9, "coal": 9, "gem": 2}
	sword.erase("was")                                        # без кнопки «Вернуть»
	h._send_self(1)
	await process_frame
	var ap = game.ui.adventure_panel
	ap.shop.tab = "smith"
	ap.show_page(true)
	ap.shop.smith.slot = "body"
	ap.refresh()
	await shot("smith", ap)
	var robe_rank: int = int(p.equip.body.get("temper", 0))
	p.pos = bench
	press(ap.rows, "Усилить")
	await process_frame
	assert(int(p.equip.body.temper) == robe_rank + 1)
	ap.shop.smith.slot = "weapon"
	ap.refresh()
	assert(not has(ap.rows, "Усилить") and not has(ap.rows, "Заменить"))
	var buttons := func(): return ap.rows.find_children("*", "Button", true, false).size()
	assert(buttons.call() == 2)
	press(ap.rows, "+6% урона по отравленным")
	var same: int = W.Affixes.DETAILS.keys().filter(func(k): return W.Affixes.can_swap(sword, "venom", k)).size()
	assert(same == 6 and buttons.call() == 1 + same + 1 and has(ap.rows, "Сначала выбери"), "на обычное — только обычные")
	press(ap.rows, "+6% урона по замедленным")
	assert(sword.affixes[0] == "venom" and has(ap.rows, "Заменить"), "выбор ничего не тратит")
	await shot("smith-change", ap)
	p.pos = bench
	press(ap.rows, "Заменить")
	await process_frame
	assert(sword.affixes[0] == "frost" and p.materials.gem == 1 and buttons.call() == 3 and has(ap.rows, "Вернуть прежний"))
	for pair in [["gear", "gear"], ["smelt", "smelt"], ["tools", "tools"], ["relics", "relics"], ["misc", "misc"]]:
		ap.shop.tab = pair[0]
		ap.refresh()
		await shot("smith-" + pair[1], ap)
	ap.close()
	p.points = 3
	h._send_self(1)
	game.ui.charwin.toggle()
	await shot("hero", ap)
	var tip = load("res://scripts/item_slot.gd").make_item_tooltip(sword)
	var box := PanelContainer.new()
	box.theme = load("res://scripts/ui_kit.gd").make_theme()
	box.position = Vector2(330, 60)
	box.add_child(tip)
	game.ui.add_child(box)
	await shot("tip", ap)
	box.queue_free()
	ap.show_page(true)
	assert(ap.panel.get_combined_minimum_size().y <= 330, str(ap.panel.get_combined_minimum_size()))
	print("OK gear work: temper, limits, change, stale and bad requests, save, market, safe salvage, window ", ap.panel.get_combined_minimum_size())
	net.leave()
	game.queue_free()
	await process_frame
	await process_frame
	quit()


func has(box: Node, text: String) -> bool:
	return box.find_children("*", "Button", true, false).any(func(b): return (text in b.tooltip_text))


func press(box: Node, text: String) -> void:
	for b in box.find_children("*", "Button", true, false):
		if (text in b.tooltip_text):
			b.pressed.emit()
			return
	assert(false, "нет кнопки " + text)


func shot(title: String, _panel) -> void:
	if SHOTS not in OS.get_cmdline_user_args():
		return
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_temp_dir().path_join("coop-" + title + ".png"))
