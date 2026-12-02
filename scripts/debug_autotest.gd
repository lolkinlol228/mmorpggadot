extends Node
## Автотест (только debug-сборка, аргумент --autotest). Проигрывает сценарий:
## хост роняет мифик под ноги гостю → гость подбирает → хост предлагает обмен →
## оба кладут по предмету и подтверждают. Пишет итог в консоль и делает скриншоты.
## Запуск:  godot --path . -- --host --autotest --shots=C:/tmp   и   godot --path . -- --join --autotest

var game
var shots_dir := ""
var t := 0.0
var done := {}
var offered := false
var confirmed_at := -1.0
var market_test := OS.get_cmdline_user_args().has("--market-test")
var market_runner
var adventure_test := OS.get_cmdline_user_args().has("--adventure-test")
var circle_test := OS.get_cmdline_user_args().has("--circle-test")     # бег кругами вокруг стаи: сколько урона прилетело
var circle_hp := 0
var circle_dodges := 0


## Наводит мышь на элемент интерфейса (два движения, чтобы запустился таймер подсказки).
func _hover(ctl: Control) -> void:
	var at: Vector2 = game.get_viewport().get_final_transform() * ctl.get_global_rect().get_center()
	for dx in [0.0, 1.0]:
		var ev := InputEventMouseMotion.new()
		ev.position = at + Vector2(dx, 0)
		ev.global_position = ev.position
		ev.relative = Vector2(1, 0)
		Input.parse_input_event(ev)


func _once(key: String) -> bool:
	if done.has(key):
		return false
	done[key] = true
	return true


func _shot(name: String) -> void:
	if shots_dir == "" or DisplayServer.get_name() == "headless":
		return
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [shots_dir, "host" if game.is_host else "guest", name])


func _guest_id() -> int:
	for pid in game.player_views:
		if pid != game.my_id:
			return pid
	return -1


## Подключает отдельный сценарий рынка только по явному флагу теста.
func _ready() -> void:
	if market_test:
		market_runner = load("res://scripts/debug_market_test.gd").new()
		market_runner.game = game
		market_runner.tester = self


func _process(delta: float) -> void:
	t += delta
	if game.is_host:
		_host_steps()
	else:
		_guest_steps()
	_economy_steps()
	_hero_steps()
	if adventure_test:
		_adventure_steps()
	if market_test:
		market_runner.step(t)
	if circle_test and game.is_host:
		_circle_steps(delta)
	if t > (27.0 if circle_test else 0.0) and t > ((52.0 if game.is_host else 46.0) if adventure_test else (36.0 if market_test else 22.0)) and _once("quit"):   # хост ждёт гостя
		print("[autotest] %s: кошелёк %s, в хранилище %d" % [Net.player_name, Items.format_coins(int(game.me.coins)), game.me.get("bank", []).size()])
		print("[autotest] %s: предметов %d, в сумке: %s" % [Net.player_name, game.me.inv.size(),
			", ".join(game.me.inv.map(func(it): return Items.display_name(it)))])
		get_tree().quit()


func _host_steps() -> void:
	if t > 1.0 and _once("showcase"):
		# витрина: по мечу каждой редкости + пара топоров/кинжалов, надеваем легендарный топор
		var p: Dictionary = game.host.players[game.my_id]
		for r in 6:
			p.inv.append(Items.make("sword", r, "Витрина", false))
		for r in [2, 3, 5]:
			p.inv.append(Items.make("axe", r, "Витрина", false))
		p.inv.append(Items.make("dagger", 4, "Витрина", true))
		p.equip["weapon"] = Items.make("axe", 4, "Витрина", false)
		p.equip["head"] = Items.make("helm", 3, "Витрина", false)
		p.equip["body"] = Items.make("armor", 4, "Витрина", false)
		p.equip["feet"] = Items.make("boots", 1, "Витрина", false)
		game.host._after_equip(game.my_id)
		game.ui.inv_panel.show()
		# враги рядом — для скриншота
		var offsets := {"slime": Vector2(-90, 40), "wolf": Vector2(-70, -50), "golem": Vector2(110, -10)}
		for kind in offsets:
			game.host.spawn_enemy(kind)
			var eid: int = game.host.next_id
			game.host.enemies[eid].pos = game.my_pos + offsets[kind]
			game.host.enemies[eid].cd = 99.0
	if t > 1.9 and _once("swing"):
		game.my_facing = Vector2.RIGHT
		game.attack()
	if t > 2.0 and _once("shot_showcase"):
		_shot("0_weapons")
		game.ui.inv_panel.hide()
	var gid := _guest_id()
	if gid == -1:
		return
	var guest_pos: Vector2 = game.host.players[gid].pos
	if t > 3.0 and _once("drop"):
		game.my_pos = guest_pos + Vector2(60, 0)
		game.host.drop(Items.make("abyss_blade", 5, "", false), guest_pos)
		print("[autotest] хост уронил Клинок Бездны под ноги гостю")
	if t > 3.6 and _once("shot_drop"):
		_shot("1_jackpot")
	if t > 6.0 and _once("trade"):
		game.my_pos = guest_pos + Vector2(60, 0)
		game.request_trade_nearest()
	_trade_steps()


func _guest_steps() -> void:
	if t > 2.55 and _once("dash"):
		game.my_facing = Vector2.LEFT
		game.dash()
	if t > 2.68 and _once("shot_dash"):
		_shot("1b_dash")
	if t > 2.5 and _once("chat"):
		game.send_chat("Привет! Иду к мосту, кто со мной?")
	if game.ui.invite_panel.visible and _once("accept"):
		print("[autotest] гость принимает обмен")
		game.ui._answer(true)
	if t > 3.6 and _once("shot_drop"):
		_shot("1_jackpot")
	_trade_steps()


func _trade_steps() -> void:
	if not game.ui.trading:
		if done.has("traded_shot") == false and offered and _once("traded_shot"):
			_shot("3_after_trade")
		return
	if not offered and not game.me.inv.is_empty():
		offered = true
		var it: Dictionary = game.me.inv[game.me.inv.size() - 1]   # гость отдаёт свежий мифик
		if game.is_host:
			it = game.me.inv[0]
		game.ui.my_offer = [it.uid]
		game.send_trade_offer(game.ui.my_offer)
		print("[autotest] %s кладёт в обмен: %s" % [Net.player_name, Items.display_name(it)])
		confirmed_at = t + 1.5
	if confirmed_at > 0.0 and t > confirmed_at:
		if _once("trade_shot"):
			_shot("2_trade_window")
		confirmed_at = t + 1.0   # повторяем: изменение чужого предложения сбрасывает подтверждение
		game.confirm_trade()


func _spot(kind: String, label := "") -> Dictionary:
	for s in World.zones.interact:
		if s.kind == kind and (label == "" or s.label == label):
			return s
	return {}


func _go(s: Dictionary) -> void:
	game.my_pos = Vector2(s.x, s.y) + Vector2(0, 18)
	if game.host:
		game.host.players[game.my_id].pos = game.my_pos
	else:
		game.rpc_id(1, "h_pos", game.my_pos, Vector2.DOWN)


func _economy_steps() -> void:
	if game.is_host:
		if t > 10.5 and _once("to_bank"):
			_go(_spot("bank"))
		if t > 11.0 and _once("bank"):
			game.ui.shop.open("bank", _spot("bank"))
			game.eco("deposit", game.me.inv[0].uid)
			print("[autotest] хост сдал в хранилище: ", Items.display_name(game.me.inv[0]))
		if t > 11.4 and _once("hover_bag"):           # подсказка вещи у правого края экрана
			_hover(game.ui.inv_grid.get_child(7))
		if t > 11.8 and _once("shot_bank"):
			_shot("4_bank")
		if t > 12.3 and _once("to_shop"):
			_go(_spot("shop"))
		if t > 12.8 and _once("shop"):
			game.ui.shop.open("shop", _spot("shop"))
			game.eco("sell", game.me.inv[0].uid)
			game.eco("buy", "potion")
		if t > 13.6 and _once("shot_shop"):
			_shot("5_shop")
		if t > 14.2 and _once("to_board"):
			_go(_spot("board"))
		if t > 14.7 and _once("board"):
			game.ui.shop.open("board", _spot("board"))
		if t > 15.4 and _once("shot_board"):
			_shot("6_board")
	else:
		if t > 11.0 and _once("to_talk"):
			_go(_spot("talk", "Лина"))
		if t > 11.6 and _once("talk"):
			game.ui.shop.open("talk", _spot("talk", "Лина"))
		if t > 12.2 and _once("shot_talk"):
			_shot("4_talk")

## Классы: хост поднимает себе уровень до 6 (открыты все 4 умения), заполняет ресурс всем,
## ставит двух слизней впереди и по очереди жмёт 1-2-3-4 со снимком после каждого. Гость бьёт базовой атакой
## и жмёт первое умение своего класса.
func _hero_steps() -> void:
	if game.is_host:
		if t > 16.0 and _once("xp"):
			game.my_pos = World.spawn + Vector2(0, 80)
			game.host.skills.give_xp(game.my_id, 900)
			var hp: Dictionary = game.host.players[game.my_id]           # своё оружие класса, без чужих лат
			hp.equip["weapon"] = Items.make(Rules.class_of(hp).kit[0], 3, "тест", false)
			hp.equip.erase("head")
			game.host._after_equip(game.my_id)
			for i in 2:
				game.host.spawn_enemy("slime")
				game.host.enemies[game.host.next_id].pos = game.my_pos + Vector2(40 + i * 14, 4 - i * 10)
				game.host.enemies[game.host.next_id].cd = 99.0
			game.my_facing = Vector2.RIGHT
		if t > 16.3 and _once("res"):
			for pid in game.host.players:
				game.host.players[pid].res = float(game.host.players[pid].res_max)
		if t > 16.6 and _once("stats"):
			for st in ["str", "vit", "int", "def", "luk", "spd"]:
				game.add_stat(st)
			game.ui.shop.close_all()
			game.ui.inv_panel.hide()
			game.ui.charwin.toggle()
		if t > 16.9 and _once("hover_crit"):          # подсказка по наведению: последний ряд окна героя
			_hover(game.ui.charwin.stat_cells["str"][0])
		if t > 17.4 and _once("log_stats"):
			var line := PackedStringArray()
			for st in Rules.STATS:
				line.append("%s=%d" % [st, Rules.stat(game.me, st)])
			print("[autotest] характеристики: ", " ".join(line), " очков ", game.me.points, " броня ", Rules.armor(game.me), " крит ×", Rules.crit_mult(game.me))
		if t > 17.5 and _once("shot_hero"):
			_shot("7_hero")
			game.ui.charwin.toggle()
		var ids: Array = Rules.class_skills(game.me) if not game.me.is_empty() else []
		for i in ids.size():
			var at := 18.0 + i * 0.6
			if t > at - 0.3 and _once("aim%d" % i):           # прицел: зажатая клавиша показывает зону
				game.client_input.aim_override = Vector2(64, 6)
				if game.client_input.needs_aim(ids[i]):
					game.client_input.aiming = ids[i]
			if t > at - 0.15 and _once("shot_aim%d" % i) and game.client_input.aiming != "":
				_shot("%d_aim_%s" % [8 + i, ids[i]])
			if t > at and _once("skill%d" % i):
				game.client_input.aiming = ""
				game.my_facing = Vector2.RIGHT
				game.use_skill(ids[i])
			if t > at + 0.15 and _once("shot_skill%d" % i):
				_shot("%d_%s" % [8 + i, ids[i]])
			if Rules.SKILLS[ids[i]].has("delay") and t > at + float(Rules.SKILLS[ids[i]].delay) + 0.08 and _once("shot_land%d" % i):
				_shot("%d_%s_land" % [8 + i, ids[i]])
		if t > 20.6 and _once("hero_log"):
			print("[autotest] герой: класс %s, уровень %d, %s %d/%d, здоровье %d, перезарядки %s, дары %s" % [
				Rules.class_id(game.me), int(game.me.level), Rules.res_kind(game.me), int(game.me.get("res", 0)),
				int(game.me.get("res_max", 0)), int(game.me.max_hp), str(game.me.cds.keys()), str(game.me.get("gifts", []))])
		if t > 20.8 and _once("parry") and Rules.can_parry(game.me):     # парирование: удар врага в окно гасится
			game.stamina = 100.0
			game.parry()
		if t > 20.9 and _once("parry_hit") and game.host.players[game.my_id].has("parry_until") and not game.host.enemies.is_empty():
			var eid: int = game.host.enemies.keys()[0]
			var hp_before: int = int(game.host.players[game.my_id].hp)
			game.host._hurt_player(game.my_id, 12, eid)
			print("[autotest] парирование: здоровье %d -> %d, враг оглушён: %s" % [hp_before,
				int(game.host.players[game.my_id].hp), str(int(game.host.enemies[eid].get("stun_until", 0)) > Time.get_ticks_msec())])
		if t > 21.0 and _once("shot_parry"):
			_shot("12_parry")
		if t > 21.2 and _once("relic_chain"):          # трофеи → компонент → реликвия → её дары у героя
			var R = preload("res://scripts/relics.gd")
			var hp2: Dictionary = game.host.players[game.my_id]
			var gel := Items.make("slime_gel", 0, "", false)
			gel.count = 20
			game.host.eco.add_item(hp2, gel)
			var ess := Items.make("acid_essence", 0, "", false)
			game.host.eco.add_item(hp2, ess)
			hp2.materials["herb"] = 2
			hp2.materials["star_iron"] = 5
			var m1: String = R.craft(game.host, game.my_id, "acid_essence")
			var locked: String = R.craft(game.host, game.my_id, "acid_blade")      # без рецепта — отказ
			var scroll := Items.make("recipe_acid_blade", 3, "", false)
			game.host.eco.add_item(hp2, scroll)
			game.host.eco._use(hp2, scroll.uid)                                  # изучить рецепт
			var scraps := Items.make("recipe_scrap", 0, "", false)
			scraps.count = 10
			game.host.eco.add_item(hp2, scraps)
			hp2.materials["herb"] = 2
			hp2.materials["gem"] = 1
			var m2: String = R.craft(game.host, game.my_id, "scrap")             # рецепт из обрывков
			print("[autotest] рецепты: без рецепта «%s»; изучено %s; из обрывков «%s»" % [locked, str(hp2.get("recipes", [])), m2])
			R.craft(game.host, game.my_id, "acid_blade")
			var blade_uid := ""
			for it in hp2.inv:
				if it.base == "acid_blade":
					blade_uid = it.uid
			hp2.equip["weapon"] = hp2.inv[game.host._find(hp2.inv, blade_uid)] if blade_uid != "" else hp2.equip.get("weapon")
			game.host._after_equip(game.my_id)
			print("[autotest] реликвия: %s; клинок %s; дары героя %s; стиль %s" % [m1, "есть" if blade_uid != "" else "НЕТ",
				str(Rules.Gifts.ids(hp2)), Items.style_of(hp2.equip.get("weapon"))])
		if t > 21.4 and _once("admin"):                # админка: уровень, дар, предмет, бессмертие
			var ad = game.host.admin
			var lv := int(game.host.players[game.my_id].level)
			ad.handle("level", {"n": 2})
			ad.handle("gift_add", {"id": "berserk"})
			ad.handle("give", {"base": "bow", "rarity": 5, "count": 1})
			ad.handle("god", {})
			var hpa: Dictionary = game.host.players[game.my_id]
			game.host._hurt_player(game.my_id, 50, -1)
			print("[autotest] админка: уровень %d -> %d, дары %s, лук %s, бессмертие %s, здоровье %d/%d" % [lv, int(hpa.level),
				str(hpa.gifts), str(hpa.inv.any(func(it): return it.base == "bow" and int(it.rarity) == 5)), str(hpa.get("admin_god", false)),
				int(hpa.hp), int(hpa.max_hp)])
			ad.handle("god", {})
			ad.handle("mat", {"key": "*", "n": 20})           # мешок ресурсов, серебро, инструменты до 3 тира
			game.eco("unpack", "wood")
			var stack_in_bag: bool = hpa.inv.any(func(it): return it.base == "wood")
			for it in hpa.inv.duplicate():
				if it.base == "wood":
					game.eco("pack", it.uid)                    # обратно в мешок
			var pr = game.host.professions
			var silver_msg: String = pr.finish_craft(game.my_id, "smelt_silver", "3")
			hpa.coins = 1000
			var t1: String = pr.finish_craft(game.my_id, "tool:axe", "")
			var t2: String = pr.finish_craft(game.my_id, "tool:axe", "")
			game._to_host("h_loadout", [0, "cleave"])          # замена умения в слоте 1
			hpa.cds.erase("cleave")
			hpa.res = 100.0
			hpa.skill_uses = {"cleave": 14}
			game.host.skills.use("cleave", Vector2.RIGHT * 40.0)
			hpa.coins = 1000                                   # карта у картографа Лины
			var map_msg: String = game.host.professions.order_map(game.my_id, "forest")
			for it in hpa.inv.duplicate():
				if it.base == "map_forest":
					game.eco("use", it.uid)
			print("[autotest] картограф: " + map_msg)
			var sal: String = game.host.professions.salvage_all(game.my_id)
			print("[autotest] разбор: " + sal)
			game.explore.reveal(World.regions.meadow.rect.get_center())
			print("[autotest] карты: изучены %s, туман сохраняется: %s" % [str(hpa.get("maps", [])), str(game.explore.dump().has("meadow"))])
			var ap = game.ui.adventure_panel                        # мастерская: все вкладки строятся
			ap.show_page(true)
			var counts := PackedStringArray()
			for tb in ap.shop.TABS:
				ap.shop.tab = tb[0]
				ap.refresh()
				counts.append("%s=%d" % [tb[0], ap.rows.get_child_count()])
			ap.close()
			print("[autotest] мастерская: " + ", ".join(counts))
			print("[autotest] умения: слоты %s, ранг Рассекающего %d, всего умений %d" % [str(Rules.class_skills(hpa)),
				Rules.skill_rank(hpa, "cleave"), Rules.SKILLS.size()])
			print("[autotest] ресурсы: берёза в сумке %s, в мешке %d; %s; %s / %s; тир топора %d" % [str(stack_in_bag),
				int(hpa.materials.get("wood", 0)), silver_msg, t1, t2, int(hpa.tools.axe)])
		if t > 21.6 and _once("shot_relic"):
			game.attack()
			_shot("13_relic")
	else:
		if t > 16.5 and _once("basic"):
			game.my_facing = Vector2.RIGHT
			game.attack()
		if t > 16.62 and _once("shot_basic"):
			_shot("7_basic_attack")
		if t > 17.0 and _once("skill0"):
			game.use_skill(Rules.class_skills(game.me)[0])
		if t > 17.15 and _once("shot_skill0"):
			_shot("8_" + Rules.class_skills(game.me)[0])
		if t > 17.6 and _once("guest_log"):
			print("[autotest] гость: класс %s, %s %d, оружие %s, дары %s" % [Rules.class_id(game.me), Rules.res_kind(game.me),
				int(game.me.get("res", 0)), str(game.me.equip.get("weapon", {}).get("base", "-")), str(game.me.get("gifts", []))])


## Дополнительная проверка клиента: добыча через RPC и изготовление у верстака.
func _adventure_steps() -> void:
	var sites := preload("res://scripts/adventure_sites.gd")
	var vein: Dictionary = World.nodes.values().filter(func(n): return n.sprite == "vein_iron")[0]
	var ore := Vector2(vein.x, vein.y) + Vector2(0, 16)                   # встать у жилы
	var workshop := Vector2(sites.SOURCES.filter(func(s): return s[0] == "workshop")[0][2])
	if game.is_host:
		var guest := _guest_id()
		if guest == -1:
			return
		var p: Dictionary = game.host.players[guest]
		if t > 22.0 and _once("ore_setup"):
			for enemy in game.host.enemies.values():
				if enemy.pos.distance_to(ore) <= 350.0:
					enemy.stun_until = Time.get_ticks_msec() + 20000
			game.host.talents.travel(guest, ore)
		if int(p.materials.get("ore", 0)) >= 1 and _once("craft_setup"):
			p.materials.ore = 0
			p.materials.ingot = 2                                          # слитки на меч (плавка проверяется в тестах)
			p.get_or_add("temp_gifts", {})["steady_craft"] = Time.get_ticks_msec() + 30000
			game.host.talents.travel(guest, workshop)
			game.host._send_self(guest)
		return
	if t > 19.0 and game.my_pos.distance_to(ore) < 40.0 and _once("ore_request"):
		game.adventure("node", str(vein.id))
	var got: Dictionary = game.me.get("materials", {})
	if (int(got.get("ore", 0)) >= 1 or int(got.get("ingot", 0)) >= 2) and _once("ore_result"):   # руда сразу меняется на слитки
		print("[autotest] гость добыл руду через RPC")
	if done.has("ore_result") and game.my_pos.distance_to(workshop) < 40.0 and _once("craft_request"):
		game.ui.adventure_panel.show_page(true)
		game.adventure("make", "sword")
	if done.has("craft_request") and game.me.inv.any(func(it): return it.base == "sword") and _once("craft_result"):
		if int(game.me.get("materials", {}).get("ingot", 0)) != 0:
			push_error("[autotest] не списаны материалы")
		else:
			print("[autotest] гость изготовил меч через RPC")
			_shot("13_workshop")
	if t > 39.0 and _once("adventure_result") and not done.has("craft_result"):
		push_error("[autotest] этапы гостя: %s, позиция %s" % [str(done.keys()), str(game.my_pos)])


## Бег кругами (радиус 70) вокруг трёх волков 6 ур. 4 секунды — с упреждением звери должны попадать.
func _circle_steps(delta: float) -> void:
	var host = game.host
	var me: Dictionary = host.players[game.my_id]
	if t > 22.2 and _once("circle_start"):
		for eid in host.enemies.keys():
			host.host_enemies.despawn(eid)
		me.admin_god = false
		me.equip = {"weapon": Items.make("sword", 2, "тест", false), "body": Items.make("armor", 1, "тест", false)}   # обычное снаряжение
		me.gifts = []
		me.buffs = {}                                   # без «Глухой обороны» и прочих баффов с прошлых шагов
		me.max_hp = Rules.max_hp(me)
		me.hp = me.max_hp
		host.combat.counts = {"windup": 0, "miss": 0, "strike": 0}
		var center: Vector2 = World.regions.forest.rect.get_center()
		game.my_pos = center + Vector2(70, 0)
		for i in 3:
			var eid: int = host.host_enemies.spawn_at("wolf", center + Vector2.from_angle(i * 2.1) * 20.0)
			host.enemies[eid].level = 6
			host.combat._scale_hp(host.enemies[eid])
		circle_hp = int(me.hp)
	if t > 22.2 and t < 26.2 and not get_meta("circle_done", false):
		var center: Vector2 = World.regions.forest.rect.get_center()
		var a := (t - 22.2) * 2.2                            # ~150 шагов/с по кругу — как бег со спринтом
		game.my_pos = World.move(game.my_pos, (center + Vector2.from_angle(a) * 70.0) - game.my_pos)
	if t > 26.3 and _once("circle_report"):
		set_meta("circle_done", true)
		print("[autotest] круги вокруг 3 волков 6 ур. за 4 с: здоровье %d -> %d (из %d), замахов %s" % [circle_hp, int(me.hp), int(me.max_hp), str(host.combat.counts)])
