extends Node2D
## Мир игры. Хост (peer 1) — единственный, кто решает: бой, лут, инвентари, обмены.
## Клиенты шлют хосту намерения (h_*), хост рассылает результаты (c_*).
## Поэтому этот же код потом можно запустить как выделенный сервер.

var client_input
var explore                  # exploration.gd: туман войны на мини-карте
var client_combat
var client_inventory
var client_adventure
var client_session
var client_world
var client_market
var chunks                   # world_chunks.gd — неподвижные предметы, показаны только у экрана
var nodes_layer             # nodes_layer.gd — жилы, деревья, ростки и их выработка
var interact
var open_spot := -1

var WORLD_SIZE := Vector2(2400, 1600)   # берутся из карты (World) в _ready
var SPAWN := Vector2(880, 900)
const SPEED := 120.0
const NET_TICK := 0.05
const PICKUP_RADIUS := 26.0
const TRADE_RANGE := 160.0
const GREY := Color(0.65, 0.65, 0.72)

var is_host := false
var my_id := 1
var me := {}                 # своё полное состояние: inv, equip, gold, hp
var my_pos := SPAWN
var my_facing := Vector2.RIGHT
var camera: Camera2D
var event_view               # event_view.gd: событие на земле и строка с целью
var land_view                # terrain_view.gd: заросли, валуны, прыжок с уступа
var burnt_view               # burnt_view.gd: Сгоревший квартал и путевые камни
var boss_stage               # boss_stage.gd: огонь по краю круга, темнота, колокола
var ui
var fx
var host                     # HostLogic, есть только у хоста
var entities: Node2D          # всё, что стоит на земле, с сортировкой по Y

var player_views := {}
var enemy_views := {}
var loot_views := {}
var pending_pickup := {}
var stamina := 100.0
var dash_left := 0.0
var dash_dir := Vector2.ZERO
const DASH_SPEED := 3.3

func _ready() -> void:
	client_session = preload("res://scripts/client_session.gd").new()
	client_session.game = self
	client_adventure = preload("res://scripts/client_adventure.gd").new()
	client_adventure.game = self
	client_inventory = preload("res://scripts/client_inventory.gd").new()
	client_inventory.game = self
	client_combat = preload("res://scripts/client_combat.gd").new()
	client_combat.game = self
	explore = preload("res://scripts/exploration.gd").new()
	explore.load_from(Save.peek_char(Net.player_name).get("explored", {}))
	client_input = preload("res://scripts/client_input.gd").new()
	client_input.game = self
	client_world = preload("res://scripts/client_world.gd").new()
	client_world.game = self
	client_market = preload("res://scripts/client_market.gd").new()
	client_market.game = self
	client_world.start()

func _process(delta: float) -> void:
	client_world._process(delta)

func _input(event: InputEvent) -> void:
	client_input.release_sword(event)

func _unhandled_input(event: InputEvent) -> void:
	client_input._unhandled_input(event)

# ---------- действия игрока (уходят хосту) ----------

func _to_host(method: StringName, args: Array = []) -> void:
	if is_host:
		callv(method, args)
	else:
		callv("rpc_id", [1, method] + args)

func dash() -> void:
	client_input.dash()

func attack() -> void:
	client_input.attack()

func parry() -> void:
	client_input.parry()

@rpc("any_peer", "call_remote", "reliable")
func h_parry() -> void:
	if host: host.parry()

@rpc("authority", "call_remote", "reliable")
func c_parry(pid: int) -> void:
	client_combat.c_parry(pid)

@rpc("authority", "call_remote", "reliable")
func c_parried(pid: int, enemy_pos: Vector2) -> void:
	client_combat.c_parried(pid, enemy_pos)

func use_skill(id: String) -> void:
	client_input.use_skill(id)

func add_stat(s: String) -> void:
	_to_host("h_stat", [s])

func request_equip(uid: String) -> void:
	client_inventory.request_equip(uid)

func request_unequip(slot: String) -> void:
	client_inventory.request_unequip(slot)

func request_trade_nearest() -> void:
	client_inventory.request_trade_nearest()

func answer_trade(from: int, accept: bool) -> void:
	client_inventory.answer_trade(from, accept)

func send_trade_offer(uids: Array) -> void:
	client_inventory.send_trade_offer(uids)

func confirm_trade() -> void:
	client_inventory.confirm_trade()

func cancel_trade() -> void:
	client_inventory.cancel_trade()

func use_spot() -> void:
	client_adventure.use_spot()

func eco(op: String, arg := "") -> void:
	client_inventory.eco(op, arg)

func send_chat(text: String) -> void:
	_to_host("h_chat", [text])

func leave_game() -> void:
	client_world.leave_game()

# ---------- входящие запросы к хосту (вся логика в host_logic.gd) ----------

@rpc("any_peer", "call_remote", "reliable")
func h_register(data: Dictionary) -> void:
	if host: host.register(data)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func h_pos(pos: Vector2, facing: Vector2, sprint := false) -> void:
	if host: host.update_pos(pos, facing, sprint)

@rpc("any_peer", "call_remote", "reliable")
func h_sword(down: bool, dir: Vector2) -> void:
	if host: host.sword(down, dir)

@rpc("any_peer", "call_remote", "reliable")
func h_attack(dir: Vector2) -> void:
	if host: host.attack(dir)

@rpc("any_peer", "call_remote", "reliable")
func h_pickup(lid: int) -> void:
	if host: host.pickup(lid)

@rpc("any_peer", "call_remote", "reliable")
func h_equip(uid: String) -> void:
	if host: host.equip(uid)

@rpc("any_peer", "call_remote", "reliable")
func h_unequip(slot: String) -> void:
	if host: host.unequip(slot)

@rpc("any_peer", "call_remote", "reliable")
func h_trade_req(target: int) -> void:
	if host: host.trader.trade_request(target)

@rpc("any_peer", "call_remote", "reliable")
func h_trade_answer(from: int, accept: bool) -> void:
	if host: host.trader.trade_answer(from, accept)

@rpc("any_peer", "call_remote", "reliable")
func h_trade_offer(uids: Array) -> void:
	if host: host.trader.trade_offer(uids)

@rpc("any_peer", "call_remote", "reliable")
func h_trade_confirm() -> void:
	if host: host.trader.trade_confirm()

@rpc("any_peer", "call_remote", "reliable")
func h_trade_cancel() -> void:
	if host: host.trader.trade_cancel()

@rpc("any_peer", "call_remote", "reliable")
func h_dash(dir: Vector2) -> void:
	if host: host.dash(dir)

@rpc("authority", "call_remote", "reliable")
func c_dash(pid: int) -> void:
	client_combat.c_dash(pid)

@rpc("any_peer", "call_remote", "reliable")
func h_chat(text: String) -> void:
	if host: host.chat(text)

@rpc("any_peer", "call_remote", "reliable")
func h_skill(id: String, dir: Vector2) -> void:
	if host: host.skills.use(id, dir)

@rpc("any_peer", "call_remote", "reliable")
func h_stat(s: String) -> void:
	if host: host.skills.add_stat(s)

@rpc("authority", "call_remote", "reliable")
func c_skill_fx(pid: int, id: String, dir: Vector2, form := "", at := Vector2.INF) -> void:
	client_combat.c_skill_fx(pid, id, dir, form, at)

@rpc("authority", "call_remote", "unreliable_ordered")
func c_res(value: int, max_value: int) -> void:
	client_combat.c_res(value, max_value)

@rpc("authority", "call_remote", "reliable")
func c_shot(from: Vector2, to: Vector2, kind: String, boom: float) -> void:
	client_combat.c_shot(from, to, kind, boom)

@rpc("authority", "call_remote", "reliable")
func c_shot_fly(id: int, from: Vector2, dir: Vector2, speed: float, reach: float, kind: String, shooter := -1) -> void:
	client_combat.c_shot_fly(id, from, dir, speed, reach, kind, shooter)

@rpc("authority", "call_remote", "reliable")
func c_shot_end(id: int, at: Vector2, boom: float) -> void:
	client_combat.c_shot_end(id, at, boom)

@rpc("authority", "call_remote", "reliable")
func c_levelup(pid: int, level: int) -> void:
	client_combat.c_levelup(pid, level)

@rpc("any_peer", "call_remote", "reliable")
func h_eco(op: String, arg: String) -> void:
	if host: host.eco.handle(op, arg)

# ---------- сообщения от хоста (картинка и интерфейс) ----------

@rpc("authority", "call_remote", "reliable")
func c_register_denied(reason: String) -> void:
	client_session.registration_denied(reason)


@rpc("authority", "call_remote", "reliable")
func c_init(ps: Array, es: Array, ls: Array, priv: Dictionary) -> void:
	client_session.c_init(ps, es, ls, priv)

@rpc("authority", "call_remote", "reliable")
func c_self(priv: Dictionary) -> void:
	client_session.c_self(priv)

@rpc("authority", "call_remote", "reliable")
func c_player_joined(pub: Dictionary) -> void:
	client_session.c_player_joined(pub)

@rpc("authority", "call_remote", "reliable")
func c_player_left(pid: int) -> void:
	client_session.c_player_left(pid)

@rpc("authority", "call_remote", "unreliable_ordered")
func c_state(ps: Array, es: Array) -> void:
	client_session.c_state(ps, es)

@rpc("authority", "call_remote", "reliable")
func c_enemy_spawn(d: Array) -> void:
	client_combat.c_enemy_spawn(d)

@rpc("authority", "call_remote", "reliable")
func c_enemy_hit(eid: int, hp: int, dmg: int, crit: bool, attacker:=0) -> void:
	client_combat.c_enemy_hit(eid, hp, dmg, crit, attacker)

@rpc("authority", "call_remote", "reliable")
func c_enemy_died(eid: int) -> void:
	client_combat.c_enemy_died(eid)

@rpc("authority", "call_remote", "reliable")
func c_combo_early() -> void:
	ui.hud.cue.early()

@rpc("authority", "call_remote", "reliable")
func c_combo(code: String) -> void:
	ui.hud.show_combo(code)

@rpc("authority", "call_remote", "reliable")
func c_finisher(pid:int, kind:String, code:String, point:Vector2) -> void:
	client_combat.c_finisher(pid,kind,code,point)

@rpc("authority", "call_remote", "reliable")
func c_swing(pid: int, dir: Vector2, phase:=0, code:="") -> void:
	client_combat.c_swing(pid, dir, phase, code)

@rpc("authority", "call_remote", "reliable")
func c_hp(pid: int, hp: int, max_hp: int, dealt: int) -> void:
	client_combat.c_hp(pid, hp, max_hp, dealt)

@rpc("authority", "call_remote", "reliable")
func c_teleport(pos: Vector2, blink: bool) -> void:
	client_combat.c_teleport(pos, blink)

@rpc("authority", "call_remote", "reliable")
func c_equip(pid: int, equip: Dictionary) -> void:
	client_inventory.c_equip(pid, equip)

@rpc("authority", "call_remote", "reliable")
func c_loot(lid: int, item: Dictionary, pos: Vector2) -> void:
	client_inventory.c_loot(lid, item, pos)

@rpc("authority", "call_remote", "reliable")
func c_loot_gone(lid: int) -> void:
	client_inventory.c_loot_gone(lid)

@rpc("authority", "call_remote", "reliable")
func c_jackpot(finder: String, item: Dictionary) -> void:
	client_inventory.c_jackpot(finder, item)

@rpc("authority", "call_remote", "reliable")
func c_chat(from: String, text: String) -> void:
	client_session.c_chat(from, text)

@rpc("authority", "call_remote", "reliable")
func c_announce(text: String, color: Color) -> void:
	client_session.c_announce(text, color)

@rpc("authority", "call_remote", "reliable")
func c_story(title: String, text: String) -> void:
	ui.story.push(title, text)

@rpc("authority", "call_remote", "reliable")
func c_trade_invite(from: int, from_name: String) -> void:
	client_inventory.c_trade_invite(from, from_name)

@rpc("authority", "call_remote", "reliable")
func c_trade_open(other_name: String) -> void:
	client_inventory.c_trade_open(other_name)

@rpc("authority", "call_remote", "reliable")
func c_trade_state(mine: Array, theirs: Array, my_ok: bool, their_ok: bool) -> void:
	client_inventory.c_trade_state(mine, theirs, my_ok, their_ok)

@rpc("authority", "call_remote", "reliable")
func c_trade_closed(msg: String) -> void:
	client_inventory.c_trade_closed(msg)

@rpc("authority", "call_remote", "reliable")
func c_shield(amount: int) -> void:
	client_combat.c_shield(amount)

@rpc("authority", "call_remote", "reliable")
func c_gift_motion(values: Dictionary) -> void:
	client_combat.c_gift_motion(values)

@rpc("authority", "call_remote", "reliable")
func c_parry_reset() -> void:
	client_combat.c_parry_reset()

var adventure_marks := {}

func adventure(op: String, arg: String = "") -> void:
	client_adventure.adventure(op, arg)

@rpc("any_peer", "call_remote", "reliable")
func h_skill_focus(id: String, choice: String) -> void:
	if host:
		host.skills.set_focus(id, choice)

@rpc("any_peer", "call_remote", "reliable")
func h_skill_form(id: String, form: String) -> void:
	if host:
		host.skills.set_form(id, form)

@rpc("any_peer", "call_remote", "reliable")
func h_loadout(slot: int, id: String) -> void:
	if host:
		host.skills.set_loadout(slot, id)

@rpc("any_peer", "call_remote", "reliable")
func h_admin(op: String, a: Dictionary) -> void:
	if host:
		host.admin.handle(op, a)

@rpc("any_peer", "call_remote", "reliable")
func h_adventure(op: String, arg: String) -> void:
	if host:
		host.adventure(op, arg)

@rpc("authority", "call_remote", "reliable")
func c_adventure_control(stun: bool, seconds: float) -> void:
	client_adventure.c_adventure_control(stun, seconds)

@rpc("authority", "call_remote", "reliable")
func c_work(pid: int, kind: String, seconds: float, at: Vector2, tier: int) -> void:
	client_adventure.c_work(pid, kind, seconds, at, tier)

@rpc("authority", "call_remote", "reliable")
func c_node(id: String, seconds: float, pos: Vector2) -> void:
	client_adventure.c_node(id, seconds, pos)

@rpc("authority", "call_remote", "reliable")
func c_nodes(states: Dictionary) -> void:
	client_adventure.c_nodes(states)

@rpc("authority", "call_remote", "reliable")
func c_adventure_mark(id: String, pos: Vector2, show_mark: bool) -> void:
	client_adventure.c_adventure_mark(id, pos, show_mark)

@rpc("authority", "call_remote", "reliable")
func c_land(what: String, i: int, to: Vector2, seconds: float) -> void:
	land_view.c_land(what, i, to, seconds)

@rpc("authority", "call_remote", "reliable")
func c_secret(what: String, data) -> void:
	land_view.secrets.c_secret(what, data)

@rpc("authority", "call_remote", "reliable")
func c_path(pid: int, what: String, value: int, at: Vector2) -> void:
	preload("res://scripts/path_view.gd").play(self, pid, what, value, at)

@rpc("authority", "call_remote", "reliable")
func c_sixth(pid: int, id: String, at: Vector2, to: Vector2, ids: Array) -> void:
	preload("res://scripts/sixth_fx.gd").play(self, player_views.get(pid), id, at, to, ids)

@rpc("authority", "call_remote", "reliable")
func c_recall(id: String, at: Vector2) -> void:
	preload("res://scripts/relic_memory.gd").recall(self, id, at)

@rpc("authority", "call_remote", "reliable")
func c_title(pid: int, title: String) -> void:
	client_session.c_title(pid, title)

@rpc("authority", "call_remote", "reliable")
func c_world_pulse(pos: Vector2, radius: float, color: Color) -> void:
	client_adventure.c_world_pulse(pos, radius, color)

@rpc("authority", "call_remote", "reliable")
func c_enemy_elite(eid: int, hp: int, maximum: int, elite := true) -> void:
	client_combat.c_enemy_elite(eid, hp, maximum, elite)

@rpc("authority", "call_remote", "reliable")
func c_enemy_level(eid: int, level: int) -> void:
	client_combat.c_enemy_level(eid, level)

@rpc("authority", "call_remote", "reliable")
func c_enemy_windup(eid: int, dur: float, point: Vector2, mode := "melee") -> void:
	client_combat.c_enemy_windup(eid, dur, point, mode)

@rpc("authority", "call_remote", "reliable")
func c_zone(z: Dictionary) -> void:
	client_combat.c_zone(z)

@rpc("authority", "call_remote", "reliable")
func c_event(state: Dictionary) -> void:
	event_view.apply(state)

@rpc("authority", "call_remote", "reliable")
func c_boss_fight(state: Dictionary) -> void:
	boss_stage.apply(state)

@rpc("authority", "call_remote", "reliable")
func c_zone_end(ids: Array) -> void:
	client_combat.c_zone_end(ids)

@rpc("authority", "call_remote", "reliable")
func c_hero_effect(kind: String, seconds: float, shove: Vector2) -> void:
	client_combat.c_hero_effect(kind, seconds, shove)

@rpc("authority", "call_remote", "reliable")
func c_enemy_miss(eid: int) -> void:
	client_combat.c_enemy_miss(eid)

@rpc("authority", "call_remote", "reliable")
func c_enemy_evade(eid: int, how: String) -> void:
	client_combat.c_enemy_evade(eid, how)

@rpc("authority", "call_remote", "reliable")
func c_dash_reset() -> void:
	client_combat.c_dash_reset()

@rpc("authority", "call_remote", "reliable")
func c_adventure_decoy(pid: int, pos: Vector2, duration: float) -> void:
	client_adventure.c_adventure_decoy(pid, pos, duration)


## Запрос к рынку проверяет только хост.
@rpc("any_peer", "call_remote", "reliable")
func h_market(op: String, arg: Dictionary) -> void:
	if host: host.market.handle(op, arg)


## Результат поиска или сделки получает владелец окна.
@rpc("authority", "call_remote", "reliable")
func c_market(data: Dictionary) -> void:
	client_market.receive(data)
