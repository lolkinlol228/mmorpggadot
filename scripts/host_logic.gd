extends Node
## Логика мира, которая работает только у хоста: враги, бой, лут, инвентари, обмены.
## Клиентам доверяется только позиция (это кооп), всё ценное проверяется здесь.

const Sites := preload("res://scripts/adventure_sites.gd")
const RESPAWN_TIME := 8.0
const BOSS_RESPAWN := 120.0

var game                     # game.gd
var players := {}            # peer_id -> {name, pos, facing, hp, max_hp, inv, equip, gold, trade, invite, ...}
var enemies := {}            # eid -> {kind, pos, hp, max_hp, cd, wander, wander_t}
var loots := {}              # lid -> {item, pos}
var trader
var next_id := 0
var serial := 0
var boss_timer := 45.0
var regen_acc := 0.0
var net_acc := 0.0
var rewards
var mine
var market
var eco                      # host_economy.gd
var gifts
var talents
var professions
var enemy_gift_ai
var admin                    # host_admin.gd: команды админки (F1), только для хоста
var combat                   # enemy_combat.gd: уровни, замахи, блок/уклонение, стая
var burnt                    # burnt_host.gd: загадка Сгоревшего квартала и путевые камни
var land                     # terrain_host.gd: прыжки с уступов, валуны, заросли, тайники
var events                   # world_events.gd: события, которые случаются сами
var fights                   # boss_fights.gd: поле боя меняется вместе с боссом
var moves                    # enemy_moves.gd: особые атаки врагов и опасные зоны
var host_enemies
var host_players
var skills                   # host_skills.gd
var shots                    # host_shots.gd — летящие снаряды
var nav                      # host_nav.gd — пути врагов в обход препятствий
var veins                    # host_veins.gd — жилы на случайных местах


func _ready() -> void:
	rewards = preload("res://scripts/boss_rewards.gd").new()
	mine = preload("res://scripts/host_mine.gd").new()
	host_players = preload("res://scripts/host_players.gd").new()
	host_enemies = preload("res://scripts/host_enemies.gd").new()
	for part in [rewards, mine, host_players, host_enemies]:
		part.host = self
	mine.setup()
	skills = preload("res://scripts/host_skills.gd").new()
	skills.host = self
	add_child(skills)
	shots = preload("res://scripts/host_shots.gd").new()
	shots.host = self
	nav = preload("res://scripts/host_nav.gd").new()
	veins = preload("res://scripts/host_veins.gd").new()
	veins.host = self
	gifts = preload("res://scripts/host_gifts.gd").new()
	gifts.host = self
	add_child(gifts)
	talents = preload("res://scripts/host_talents.gd").new()
	talents.host = self
	professions = preload("res://scripts/host_professions.gd").new()
	professions.host = self
	professions.setup()
	enemy_gift_ai = preload("res://scripts/enemy_gift_ai.gd").new()
	enemy_gift_ai.host = self
	combat = preload("res://scripts/enemy_combat.gd").new()
	combat.host = self
	moves = preload("res://scripts/enemy_moves.gd").new()
	moves.host = self
	fights = preload("res://scripts/boss_fights.gd").new()
	fights.host = self
	events = preload("res://scripts/world_events.gd").new()
	events.host = self
	events.Sites.siege = false
	events.wait = INF if "--autotest" in OS.get_cmdline_user_args() else events.FIRST
	burnt = preload("res://scripts/burnt_host.gd").new()
	land = preload("res://scripts/terrain_host.gd").new()
	for part in [burnt, land]: part.host = self
	admin = preload("res://scripts/host_admin.gd").new()
	admin.host = self
	trader = preload("res://scripts/host_trade.gd").new()
	trader.host = self
	market = preload("res://scripts/host_market.gd").new()
	market.host = self
	market.load_state()


func start_world() -> void:
	eco = preload("res://scripts/host_economy.gd").new()
	eco.host = self
	add_child(eco)
	serial = int(Save.load_world().get("serial", 0))
	host_enemies.camps_start()
	veins.shuffle_all()                                       # руда каждый раз в новых местах
	_all("c_nodes", [professions.node_states()])


# ---------- утилиты ----------

func _sender() -> int:
	var s := multiplayer.get_remote_sender_id()
	return game.my_id if s == 0 else s


func _to(pid: int, method: StringName, args: Array = []) -> void:
	if pid == game.my_id:
		game.callv(method, args)
	elif multiplayer.get_peers().has(pid):
		game.callv("rpc_id", [pid, method] + args)


func _all(method: StringName, args: Array = []) -> void:
	for pid in players.keys():
		_to(pid, method, args)


func _nid() -> int:
	next_id += 1
	return next_id


func _public(pid: int) -> Dictionary:
	var p: Dictionary = players[pid]
	return {"id": pid, "name": p.name, "pos": p.pos, "equip": p.equip.duplicate(true), "look": p.look,
		"hp": p.hp, "max_hp": p.max_hp, "cls": p.cls, "title": Rules.Feats.Paths.title(p), "gifts": p.gifts.duplicate()}


func _private(pid: int) -> Dictionary:
	var p: Dictionary = players[pid]
	return {"mine_open": mine.opened, "quests": p.quests.duplicate(), "hid": p.hid, "inv": p.inv.duplicate(true), "equip": p.equip.duplicate(true), "coins": p.coins, "look": p.look,
		"offers": preload("res://scripts/shop_stock.gd").offers(Items, p).duplicate(true), "bank": p.bank.duplicate(true), "buyback": p.get("buyback", []).duplicate(true), "bounties": p.bounties.duplicate(),
		"materials": p.materials.duplicate(), "professions": p.professions.duplicate(), "tools": p.tools.duplicate(), "recipes": p.get("recipes", []).duplicate(), "loadout": p.get("loadout", []).duplicate(), "maps": p.get("maps", []).duplicate(), "skill_uses": p.get("skill_uses", {}).duplicate(),
		"skill_focus": p.get("skill_focus", {}).duplicate(), "skill_form": p.get("skill_form", {}).duplicate(),
		"visited": p.visited.duplicate(), "temp_gifts": p.get("temp_gifts", {}).duplicate(), "cross_skill": p.cross_skill,
		"hp": p.hp, "max_hp": p.max_hp, "pos": p.pos, "level": p.level, "xp": p.xp, "points": p.points, "firsts": p.get("firsts", []).duplicate(), "book": p.get("book", {}).duplicate(true), "rest": p.get("rest", 0.0), "quarter": burnt.private(pid),
		"stats": p.stats.duplicate(), "skill_cd_bonus": gifts.mod(pid, "cd"), "cds": skills.cds_left(p), "buffs": skills.buffs_left(p),
		"cls": p.cls, "gifts": p.gifts.duplicate(), "res": int(p.res), "res_max": int(p.res_max), "gift_state": p.gift_state.duplicate(), "shield": int(p.get("shield", 0)),
		"gift_motion": p.get("gift_motion", {}).duplicate(), "gift_buff_power": p.get("gift_buff_power", {}).duplicate(), "gift_speed": gifts.buff_value(p, "speed"), "gift_aspd": gifts.buff_value(p, "aspd")}


func _find(inv: Array, uid: String) -> int:
	for i in inv.size():
		if inv[i].uid == uid:
			return i
	return -1


func _send_self(pid: int) -> void:
	_to(pid, "c_self", [_private(pid)])


# ---------- игроки ----------

func register(data: Dictionary) -> void:
	host_players.register(data)


func on_peer_disconnected(id: int) -> void:
	host_players.on_peer_disconnected(id)


func update_pos(pos: Vector2, facing: Vector2, sprint := false) -> void:
	host_players.update_pos(pos, facing, sprint)


func _process(delta: float) -> void:
	host_players.sync_local()
	Combo.tick(self, Time.get_ticks_msec())
	preload("res://scripts/weapon_forge.gd").bleed(self, Time.get_ticks_msec())
	rewards.tick(Time.get_ticks_msec())
	mine.tick()
	nav.warm(players.values())
	_enemy_ai(delta)
	shots.tick(delta)
	moves.update()
	fights.tick()
	events.tick(delta)
	burnt.tick()
	land.tick(delta)
	gifts.update()
	professions.update()
	market.tick(delta)
	_players_tick(delta)
	boss_timer -= delta
	if boss_timer <= 0.0:
		boss_timer = BOSS_RESPAWN
		if not _boss_alive():
			spawn_enemy("golem")
			for pid in players:
				if int(players[pid].level) >= 9:                   # новичку к боссу рано
					_to(pid, "c_announce", ["⚠ Каменный Голем пробудился в Круге Голема (тропа на северо-восток Волчьего леса). Из него падает лучший лут.", Color(1, 0.5, 0.3)])
	host_enemies.camps_tick(delta)
	net_acc += delta
	if net_acc >= game.NET_TICK:
		net_acc = 0.0
		_broadcast_state()


func _players_tick(delta: float) -> void:
	host_players._players_tick(delta)


const RelicWorn := preload("res://scripts/relic_worn.gd")
const SpareMinute := preload("res://scripts/spare_minute.gd")

func dash(dir: Vector2) -> void:
	var id := _sender()
	var p = players.get(id)
	if not can_act(p) or not dir.is_finite() or dir.is_zero_approx() or skills.sixth.held(p):
		return
	if not p.gift_dash.consume(p, skills.has_buff(p, "pounce")):
		return
	preload("res://scripts/weapon_forge.gd").on_dash(p)
	p.invuln_until = maxi(int(p.get("invuln_until", 0)), Time.get_ticks_msec() + 260)
	var from: Vector2 = p.pos
	var end := World.move(from, dir.normalized() * game.SPEED * game.DASH_SPEED * 0.2 * Rules.Gifts.factor(p, "dash_dist"))
	if land.leap(id, from, dir.normalized()) == Vector2.INF and gifts.has(p, "blink_dash"):
		talents.travel(id, end)
	_all("c_dash", [id])
	if gifts.has(p, "dash_reset_hit"):
		for eid in gifts.nearby(from, from.distance_to(end) + 22.0):
			var point: Vector2 = enemies[eid].pos
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point, from, end)) <= 22.0:
				gifts.deal(id, eid, maxi(1, roundi(Rules.damage(p) * 0.30)))
				p.gift_dash.used.clear()
				_to(id, "c_dash_reset")
				break
	gifts.fire(id, "dash", {"from": from, "end": end})
	RelicWorn.dash(self, id, from, Time.get_ticks_msec())
	events.rift.dash(id, from)


## Парирование: открывает окно, в которое удар врага полностью гасится (см. _hurt_player).
func parry() -> void:
	var id := _sender()
	var p = players.get(id)
	if not can_act(p) or not Rules.can_parry(p):
		return
	var now := Time.get_ticks_msec()
	if now < int(p.get("parry_ready", 0)):
		return
	p.parry_ready = now + int(Rules.PARRY.cd * 1000.0)
	p.parry_until = now + int(Rules.PARRY.window * gifts.factor(id, "parry_window") * 1000.0)
	_all("c_parry", [id])


## Удар врага eid по игроку. Броня режет урон, но не ниже Rules.ENEMY_MIN_DMG от удара —
## иначе толстая броня делает героя бессмертным, и враги перестают что-то значить.
func _hurt_player(pid: int, dmg: int, eid: int = -1, kind: String = "melee") -> void:
	var p: Dictionary = players[pid]
	var now := Time.get_ticks_msec()
	if p.hp <= 0 or now < int(p.get("invuln_until", 0)) or p.get("admin_god", false):
		return                                              # мёртв, неуязвим или бессмертие из админки
	if kind == "melee" and eid >= 0 and now < int(p.get("parry_until", 0)) and enemies.has(eid):
		p.parry_until = 0
		p.parry_ready = now + 600                            # удачное парирование быстро готово снова
		p.erase("gift_riposte")
		p.riposte_until = now + int(Rules.PARRY.riposte_time * 1000.0)
		var e: Dictionary = enemies[eid]
		mine.interrupt(e, pid, now)
		e.stun_until = now + int(Rules.PARRY.stun * (Rules.Gifts.BOSS_RULES.cc_mult if e.kind in preload("res://scripts/boss_kinds.gd").FULL else 1.0) * 1000.0)
		if Rules.res_kind(p) == "rage":
			skills.add_res(p, Rules.PARRY.rage)
		var ctx := {"eid": eid, "enemy": e, "damage": dmg}
		gifts.combat(pid, ctx)
		gifts.fire(pid, "parry", ctx)
		preload("res://scripts/gear_affixes.gd").parry(self, pid, now)
		RelicWorn.parry(self, pid, now)
		_all("c_parried", [pid, e.pos])
		if p.parry_ready == 0:
			_to(pid, "c_parry_reset")
		return
	var mult: float = skills.damage_taken_mult(p) * skills.sixth.hurt(p, eid)
	if mult <= 0.0:
		return                                              # божественный щит
	var ctx := {"eid": eid, "enemy": enemies.get(eid, {}), "damage": dmg}
	gifts.combat(pid, ctx)
	var dodge := clampf(gifts.mod(pid, "dodge", ctx) + Rules.dodge_bonus(p), 0.0, Rules.Gifts.CAPS.dodge)
	if randf() < dodge:
		gifts.fire(pid, "dodge", ctx)
		return
	if Rules.Gifts.has_flag(p, "block30") and now >= int(p.get("gift_block_at", 0)):
		p.gift_block_at = now + 30000
		return
	var floor_dmg := maxi(1, int(dmg * Rules.ENEMY_MIN_DMG))
	var armor := float(Rules.armor(p, gifts.factor(pid, "armor", ctx)))
	mult = maxf(Rules.MIN_DMG_TAKEN, mult * gifts.factor(pid, "dmg_taken_" + kind, ctx) * talents.resistance(pid, str(ctx.enemy.get("kind", "")))) * events.rift.power(pid)
	var dealt: int = gifts.protect(pid, maxi(floor_dmg, int(dmg * (1.0 - armor / (armor + 60.0)) * mult)), floor_dmg)   # броня режет долю, а не вычитает
	dealt = land.riddles.cross.arena.spare(pid, talents.intervene(pid, dealt))
	if dealt >= int(p.hp) and SpareMinute.save(self, pid, eid): return
	skills.on_hurt(pid)
	ctx.damage = mini(int(p.hp), dealt)
	p.hp = maxi(0, int(p.hp) - dealt)
	p.hurt_at = now
	gifts.fire(pid, "hurt", ctx)
	gifts.health_events(pid, ctx)
	RelicWorn.hurt(self, pid, eid, int(ctx.damage), now)
	_all("c_hp", [pid, p.hp, p.max_hp, dealt])
	var thorns := clampf(gifts.mod(pid, "thorns", ctx), 0.0, Rules.Gifts.CAPS.thorns)
	gifts.deal(pid, eid, int(ctx.damage * thorns))
	if p.hp == 0:
		Combo.clear(p)
		p.dead_t = RESPAWN_TIME
		_all("c_announce", ["%s пал в бою. Союзник может помочь клавишей R." % p.name, Color(1, 0.4, 0.4)])


func _broadcast_state() -> void:
	var ps := []
	for pid in players:
		ps.append([pid, players[pid].pos, players[pid].facing, players[pid].get("sprinting", false)])
	var es := []
	for eid in enemies:
		var e: Dictionary = enemies[eid]
		var row := [eid, e.pos, e.hp]
		if Sites.MINE.has_point(e.pos):
			row.append_array([e.get("facing", Vector2.LEFT), "open" if Time.get_ticks_msec() < int(e.get("open_until", 0)) else e.get("phase", "")])
		es.append(row)
	for pid in players:
		if pid != game.my_id and multiplayer.get_peers().has(pid):
			# Короткие пакеты ENet. Движение чужих стай вне локации не нужно.
			var region := World.region_at(players[pid].pos)
			var nearby := es.filter(func(row): return World.region_at(row[1]) == region)
			for i in range(0, maxi(1, nearby.size()), 10):
				game.rpc_id(pid, "c_state", ps if i == 0 else [], nearby.slice(i, i + 10))
	game.c_state(ps, es)

func _count(kind: String) -> int:
	return host_enemies._count(kind)


func _boss_alive() -> bool:
	return host_enemies._boss_alive()


func spawn_enemy(kind: String) -> void:
	host_enemies.spawn_enemy(kind)


func _enemy_ai(delta: float) -> void:
	host_enemies._enemy_ai(delta)


func _step(e: Dictionary, d: Vector2, k: Dictionary) -> void:
	host_enemies._step(e, d, k)


const Combo := preload("res://scripts/sword_combo.gd")

func sword(down: bool, dir: Vector2) -> void:
	var id := _sender()
	var p = players.get(id)
	if not can_act(p) or not dir.is_finite():
		if p != null: Combo.clear(p)
		return
	if down:
		Combo.press(p, Time.get_ticks_msec())
	else:
		var key := Combo.release(p, Time.get_ticks_msec())
		if key != "": skills.basic_attack(id, dir, key)


func attack(dir: Vector2) -> void:
	var id := _sender()
	var p = players.get(id)
	if not can_act(p) or not dir.is_finite():
		return
	skills.basic_attack(id, dir)


func _kill(eid: int, killer: int) -> void:
	host_enemies._kill(eid, killer)


func drop(item: Dictionary, pos: Vector2) -> void:
	var lid := _nid()
	loots[lid] = {"item": item, "pos": pos}
	_all("c_loot", [lid, item, pos])


func debug_jackpot() -> void:
	var item := Items.make(Items.UNIQUE_BASES.pick_random(), 5, "", randf() < 0.5)
	drop(item, game.my_pos + game.my_facing * 70.0)


# ---------- инвентарь ----------

func pickup(lid: int) -> void:
	var id := _sender()
	var p = players.get(id)
	var l = loots.get(lid)
	if p == null or l == null or int(p.hp) <= 0:
		return
	if not rewards.allowed(lid, id, Time.get_ticks_msec()):
		return
	if p.pos.distance_to(l.pos) > 70.0 * gifts.factor(id, "pickup"):
		return
	var item: Dictionary = l.item
	# полная сумка: вещь лежит на земле, пока герой сам не освободит место
	var full: bool = item.base != "coins" and not Items.has_room(p, item) and not Items.is_stack(item)
	var guard := preload("res://scripts/item_guard.gd")
	if full:
		_to(id, "c_announce", ["Сумка полна: %s осталось лежать." % Items.display_name(item), Color.ORANGE])
		return
	loots.erase(lid)
	guard.fit(item, int(p.level))
	var thrown: bool = item.get("tossed", false)               # переложенную вещь не объявляем второй раз
	if not thrown:
		item.finder = p.name
	if Items.is_jackpot(item) and not thrown:
		serial += 1
		item.serial = serial
		Save.store_world({"serial": serial})
	item.erase("tossed")
	if not eco.add_item(p, item):
		loots[lid] = l                     # не влезло — остаётся лежать
		return
	rewards.reservations.erase(lid)
	_all("c_loot_gone", [lid])
	_send_self(id)
	if thrown:
		return
	if Items.is_jackpot(item):
		_all("c_jackpot", [p.name, item])
	elif int(item.rarity) >= 2:
		_all("c_announce", ["%s подобрал: %s [%s]" % [p.name, Items.display_name(item),
			Items.RARITY_NAMES[int(item.rarity)]], Items.color(item)])


func equip(uid: String) -> void:
	var id := _sender()
	var p = players.get(id)
	if p == null or int(p.trade) != 0:
		return
	var idx := _find(p.inv, uid)
	if idx < 0:
		return
	var item: Dictionary = p.inv[idx]
	var slot := Items.slot_of(item)
	if slot not in Items.SLOTS:
		return
	if slot == "offhand" and Rules.two_handed(p.equip.get("weapon", {})) and not gifts.has(p, "titan_grip"):
		_to(id, "c_announce", ["Щит нельзя надеть вместе с двуручным оружием.", Color.ORANGE])
		return
	if slot == "weapon" and Rules.two_handed(item) and p.equip.has("offhand") and not gifts.has(p, "titan_grip"):
		_to(id, "c_announce", ["Снимите щит перед сменой оружия.", Color.ORANGE])
		return
	p.inv.remove_at(idx)
	if p.equip.has(slot):
		p.inv.append(p.equip[slot])
	p.equip[slot] = item
	_after_equip(id)


func unequip(slot: String) -> void:
	var id := _sender()
	var p = players.get(id)
	if p == null or int(p.trade) != 0 or not p.equip.has(slot) or not Items.has_room(p, p.equip[slot]):
		return
	p.inv.append(p.equip[slot])
	p.equip.erase(slot)
	_after_equip(id)


func _after_equip(id: int) -> void:
	Combo.clear(players[id])
	_send_self(id)
	_all("c_equip", [id, players[id].equip.duplicate(true)])


func chat(text: String) -> void:
	var id := _sender()
	if not players.has(id):
		return
	var t := text.strip_edges().left(120)
	if t != "":
		_all("c_chat", [players[id].name, t])


## Проверяет, может ли герой действовать.
func can_act(p) -> bool:
	return p != null and int(p.hp) > 0 and Time.get_ticks_msec() >= int(p.get("stunned_until", 0))


## Принимает запрос на действие в мире.
func adventure(op: String, arg: String) -> void:
	var pid := _sender()
	var p = players.get(pid)
	if not can_act(p) or int(p.trade) != 0:
		return
	if op == "portal":
		host_players.portal(pid, arg)
	elif op == "burnt":
		burnt.handle(pid, arg)
	elif op == "land":
		land.handle(pid, arg)
	elif op in ["talk", "mine"]:
		mine.action(pid, op, arg)
	elif op in ["rescue", "recall", "time_stop", "copy", "cross", "tame"]:
		talents.action(pid, op, arg)
	else:
		professions.handle(pid, op, arg)
