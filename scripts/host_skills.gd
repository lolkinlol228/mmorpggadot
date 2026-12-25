extends Node
## Хост: опыт и уровни, очки характеристик, ресурс класса (мана / ярость / энергия),
## умения классов по данным Rules.SKILLS (strike, bolt, multi, heal, buff, blink), усиления (баффы),
## расчёт удара по врагу с учётом характеристик и баффов, дальние атаки.

const Gifts := preload("res://scripts/gifts.gd")

const RAGE_PER_HIT := 6.0
const RAGE_PER_HURT := 4.0
const RAGE_DECAY := 3.0          # в секунду, если 5 сек нет боя
const RES_SYNC := 0.25           # как часто слать ресурс владельцу

var host        # host_logic.gd
var sixth = preload("res://scripts/sixth_host.gd").new()     # чужие приёмы: шестое умение
var _res_acc := 0.0


func _init() -> void:
	sixth.skills = self


func now_ms() -> int:
	return Time.get_ticks_msec()


func has_buff(p: Dictionary, name: String) -> bool:
	return int(p.get("buffs", {}).get(name, 0)) > now_ms()


func cds_left(p: Dictionary) -> Dictionary:
	var out := {}
	for id in p.get("cds", {}):
		var left: float = (int(p.cds[id]) - now_ms()) / 1000.0
		if left > 0.0:
			out[id] = left
	return out


func buffs_left(p: Dictionary) -> Dictionary:
	var out := {}
	for id in p.get("buffs", {}):
		var left: float = (int(p.buffs[id]) - now_ms()) / 1000.0
		if left > 0.0:
			out[id] = left
	return out


## Множитель получаемого урона от баффов (каменная кожа, щит веры, божественный щит).
func damage_taken_mult(p: Dictionary) -> float:
	if has_buff(p, "divine"):
		return 0.0
	var m := 1.0
	if has_buff(p, "stoneskin"):
		m *= maxf(0.0, 1.0 - 0.6 * float(p.get("gift_buff_power", {}).get("stoneskin", 1.0)))
	if has_buff(p, "barrier"):
		m *= maxf(0.0, 1.0 - 0.5 * float(p.get("gift_buff_power", {}).get("barrier", 1.0)))
	return maxf(m, Rules.MIN_DMG_TAKEN)                     # защита складывается, но не до бессмертия


# ---------- ресурс класса ----------

func init_res(p: Dictionary) -> void:
	p.res_max = Rules.res_max(p, host.gifts.factor(int(p.peer_id), "mana"))
	p.res = 0.0 if Rules.res_kind(p) == "rage" else float(p.res_max)


func add_res(p: Dictionary, amount: float) -> void:
	p.res = clampf(float(p.get("res", 0.0)) + amount, 0.0, float(p.get("res_max", 100)))


func res_tick(delta: float) -> void:
	sixth.tick(now_ms())
	_res_acc += delta
	var sync := _res_acc >= RES_SYNC
	if sync:
		_res_acc = 0.0
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if int(p.hp) <= 0:
			continue
		p.res_max = Rules.res_max(p, host.gifts.factor(pid, "mana"))
		add_res(p, 0.0)
		if Rules.res_kind(p) == "rage":
			var idle := now_ms() - maxi(int(p.get("hurt_at", 0)), int(p.get("atk_at", 0)))
			if idle > 5000:
				add_res(p, -RAGE_DECAY * delta)
		else:
			add_res(p, Rules.res_regen(p, host.gifts.factor(pid, "mana_regen")) * delta)
		if sync and [int(p.res), int(p.res_max)] != p.get("_res_sent", []):
			p._res_sent = [int(p.res), int(p.res_max)]
			host._to(pid, "c_res", [int(p.res), int(p.res_max)])


func on_hurt(pid: int) -> void:
	var p: Dictionary = host.players[pid]
	if Rules.res_kind(p) == "rage":
		add_res(p, RAGE_PER_HURT)


# ---------- удар по врагу ----------

## Один удар по одному врагу. opts: slow (сек), execute (порог здоровья для ×2), leech (доля урона в лечение).
const Affixes := preload("res://scripts/gear_affixes.gd")
const RelicSkills := preload("res://scripts/relic_skills.gd")
const Forms := preload("res://scripts/skill_forms.gd")
const Forge := preload("res://scripts/weapon_forge.gd")

func hit_enemy(pid: int, eid: int, mult: float, crit_bonus: float, opts: Dictionary = {}) -> void:
	var p: Dictionary = host.players[pid]
	var e: Dictionary = host.enemies.get(eid, {})
	if e.is_empty() or int(e.get("bout", pid)) != pid:       # наёмника в круге бьёт только вызвавший
		return
	var w: Dictionary = p.equip.get("weapon", {})
	var forge: String = w.get("forge", "")
	var gifts = host.gifts
	var skill := bool(opts.get("skill", false))
	var ctx := {"eid": eid, "enemy": e, "skill": skill}
	var bonus := crit_bonus + float(gifts.mod(pid, "crit", ctx))
	if skill:
		bonus += float(gifts.mod(pid, "skill_crit", ctx)) + 0.02 * Affixes.stacks(p, "focus")
	var crit := randf() < clampf(Rules.base_crit_chance(p) + bonus + float(p.get("gift_crit_chain", 0.0)), 0.0, Gifts.CAPS.crit)
	if Forge.consume_critical(p, w):
		crit = true
	gifts.combat(pid, ctx)
	if Gifts.has_flag(p, "first_crit"):
		var hits: Dictionary = p.get_or_add("gift_first", {})
		crit = crit or not hits.has(eid)
		hits[eid] = true
	var shade: bool = gifts.paths.sure(p)
	crit = crit or shade
	var cmult := (Rules.crit_mult(p) + (1.0 if shade else 0.0)) * float(gifts.factor(pid, "crit_dmg", ctx))
	if has_buff(p, "dirty_trick"):                   # подлый приём: гарантированный крит ×3
		crit = true
		cmult += float(p.get("gift_buff_power", {}).get("dirty_trick", 1.0))
		p.buffs.erase("dirty_trick")
	var luck: Array = host.land.riddles.bog.strike(pid, p, e, crit)       # в топях удача наоборот
	crit = luck[0]
	var gift_mult: float = gifts.attack_factor(pid, eid, skill, ctx)
	var dmg := Rules.base_damage(p) * mult * gift_mult * randf_range(0.85, 1.15) * (cmult if crit else 1.0) * float(luck[1]) * preload("res://scripts/tract_moves.gd").alien(e, pid)
	var sunder: Array = e.get("sunder", [0.0, 0])
	if now_ms() < int(sunder[1]):
		dmg *= 1.0 + float(sunder[0])
	dmg *= float(e.get("cracked", 1.0))                   # Голем после загадки Круга
	if crit and Gifts.has_flag(p, "fate_blade"):
		p.gift_state.fate_blade = mini(2500, int(p.gift_state.get("fate_blade", 0)) + 1)
		host._send_self(pid)
	if Gifts.has_flag(p, "crit_chain"):
		p.gift_crit_chain = minf(Gifts.CAPS.crit, float(p.get("gift_crit_chain", 0.0)) + 0.10) if crit else 0.0
	dmg *= host.land.ambush(pid) * host.events.rift.power(pid)                            # первый удар из зарослей
	if has_buff(p, "warcry"):
		dmg *= 1.0 + 0.4 * float(p.get("gift_buff_power", {}).get("warcry", 1.0))
	if int(p.get("riposte_until", 0)) > now_ms():          # ответный удар после парирования
		dmg *= maxf(float(p.get("gift_riposte", Rules.PARRY.riposte)), 2.0 if forge == "riposte" else 0.0)
		p.erase("gift_riposte")
		p.riposte_until = 0
	if luck[2]:                                           # Матка пьёт удачу героя: этот удар её вылечил
		return
	if e.kind not in preload("res://scripts/boss_kinds.gd").FULL and opts.has("execute") and float(e.hp) < float(e.max_hp) * float(opts.execute):
		dmg *= 2.0
	if e.kind not in preload("res://scripts/boss_kinds.gd").FULL and not e.get("elite", false) and Gifts.has_flag(p, "execute15") and gifts.ratio(e) < 0.15:
		dmg = maxf(dmg, e.hp)
	if forge == "crusher" and now_ms() < int(e.get("stun_until", 0)):
		dmg *= 1.4
	var guard: float = host.combat.defend(e, pid, skill)          # уклонение / блок зверя
	host.combat.provoked(e, pid)
	if guard <= 0.0:
		return
	dmg *= guard * float(opts.get("splash", 1.0))
	opts.impact = maxi(1, int(dmg))
	var d: int = host.mine.damage(pid, e, opts.impact, forge == "silence" and opts.get("projectile", false))
	Combo.contact(host,pid,e,opts,now_ms())
	if Forge.third_hit(p, w):
		e.stun_until = maxi(int(e.get("stun_until", 0)), now_ms() + 500)
		host.mine.interrupt(e, pid, now_ms())
	var dealt := mini(int(e.hp), d)
	e.hp = maxi(0, int(e.hp) - d)
	host._all("c_enemy_hit", [eid,e.hp,d,crit,pid] if opts.has("combo_swing") else [eid,e.hp,d,crit])
	if crit and dealt > 0 and e.hp > 0:
		Affixes.critical(host, p, e, now_ms())
	var drain := 0.0
	if skill and dealt > 0 and opts.get("cast_weapon", "") == RelicSkills.weapon(p):
		drain = RelicSkills.contact(host, pid, eid, dealt, crit, now_ms())
	if opts.has("slow"):
		e.slow_factor = 0.5
		e.slow_until = now_ms() + int(float(opts.slow) * 1000.0 * (Gifts.BOSS_RULES.cc_mult if e.kind in preload("res://scripts/boss_kinds.gd").FULL or e.get("elite", false) else 1.0))
	var leech := clampf(drain + float(opts.get("leech", 0.0)) + host.events.rift.leech(pid) + float(gifts.mod(pid, "lifesteal", ctx)), 0.0, Gifts.CAPS.lifesteal)
	_heal(pid, int(dealt * leech))
	if forge == "bleed" and e.hp > 0:
		e.get_or_add("wounds", []).append({"pid": pid, "hid": p.hid, "start": now_ms(), "amount": dealt, "tick": 0})
	ctx.damage = dealt
	ctx.raw_damage = d
	gifts.fire(pid, "hit", ctx)
	host.talents.hit(pid, eid, e, dealt)
	if e.hp <= 0 and host.enemies.has(eid):
		host._kill(eid, pid)
	gifts.after_attack(pid, eid, dealt, ctx)


## Бьёт всех врагов в круге. Возвращает, сколько задел.
func strike(pid: int, center: Vector2, radius: float, mult: float, crit_bonus: float, opts: Dictionary = {}) -> int:
	if opts.get("skill", false):
		radius *= host.gifts.factor(pid, "aoe")
	var hit: Array = []
	for eid in host.enemies.keys():
		var e: Dictionary = host.enemies.get(eid, {})
		if e.is_empty() or eid == opts.get("pierced", -1) or e.pos.distance_to(center) > radius + Items.ENEMIES[e.kind].radius:
			continue
		if World.region_at(e.pos) == World.region_at(host.players[pid].pos):
			hit.append(eid)
	var n := hit.size()
	if host.land.riddles.cross.arena.swing(pid, center, radius, mult, crit_bonus):     # поединок в кулачном круге
		n += 1
	opts.splash = preload("res://scripts/enemy_combat.gd").splash_mult(n, bool(opts.get("skill", false)))
	for eid in hit:                                          # чем больше задето, тем меньше каждому
		hit_enemy(pid, eid, mult, crit_bonus, opts)
	opts.erase("splash")
	if n > 0 and Rules.res_kind(host.players[pid]) == "rage":
		add_res(host.players[pid], RAGE_PER_HIT)
	return n


## Снаряд по прямой — настоящий летящий объект (host_shots.gd): урон, только если долетел до врага.
func bolt(pid: int, dir: Vector2, reach: float, mult: float, aoe: float, crit_bonus: float, look: String, opts: Dictionary = {}) -> void:
	host.shots.player_shot(pid, dir, reach, mult, aoe, crit_bonus, look, opts)



func _heal(pid: int, amount: int, from_skill: bool = false, caster: int = -1) -> void:
	var p: Dictionary = host.players[pid]
	if amount <= 0 or int(p.hp) <= 0 or (from_skill and Gifts.has_flag(p, "no_heal")):
		return
	amount = int(amount * host.gifts.factor(pid, "heal_taken"))
	var excess := maxi(0, int(p.hp) + amount - int(p.max_hp))
	if excess > 0 and Gifts.has_flag(p, "overheal_shield"):
		host.gifts.shield(pid, excess)
	elif from_skill and excess > 0 and Affixes.has_signature(host, p, "head"):
		Affixes.barrier(host, pid, floori(excess * 0.3), 0.1)
	if from_skill and excess > 0:
		host.gifts.paths.overheal(caster, pid, excess)
	var restored := mini(int(p.max_hp) - int(p.hp), amount)
	p.hp += restored
	if from_skill:
		RelicSkills.on_heal(host, caster, pid, restored)
	if caster >= 0 and caster != pid and Gifts.has_flag(host.players[caster], "empath"):
		_heal(caster, int(restored * 0.30), from_skill)
	var health: float = host.gifts.ratio(p)
	if health >= 0.35:
		p.gift_low = false
	if health >= 0.30:
		p.gift_escape = false
	if health >= 0.20:
		p.gift_critical = false
	host._all("c_hp", [pid, p.hp, p.max_hp, 0])


## Живой союзник (или сам герой) в 24 шагах от точки прицела и в радиусе умения; -1 — нет.
func _ally_at(point: Vector2, origin: Vector2, radius: float) -> int:
	var best := -1
	var best_d := 24.0
	for pid in host.players:
		var o: Dictionary = host.players[pid]
		var d: float = o.pos.distance_to(point)
		if int(o.hp) > 0 and d < best_d and o.pos.distance_to(origin) <= radius:
			best = pid
			best_d = d
	return best


## Свойства умения, которые снаряд передаёт в удар: замедление, добивание, вампиризм.
func _skill_opts(sk: Dictionary, p: Dictionary) -> Dictionary:
	var o := {"skill": true, "cast_weapon": RelicSkills.weapon(p)}
	for k in ["slow", "execute", "leech"]:
		if sk.has(k):
			o[k] = sk[k]
	return o


## Выбрать вариант умения в слоте (окно «Умения», K). Перезарядка нового умения — полная.
func set_loadout(slot: int, id: String) -> void:
	var pid: int = host._sender()
	var p = host.players.get(pid)
	if p == null or not Rules.Feats.put(p, slot, id):
		return
	p.cds[id] = maxi(int(p.cds.get(id, 0)), now_ms() + int(Rules.skill_cooldown(p, id, host.gifts.mod(pid, "cd")) * 1000.0))
	host._send_self(pid)


## Выбор действия умения с ранга 3. Условия те же, что у усиления.
func set_form(id: String, form: String) -> void:
	var pid: int = host._sender()
	var p = host.players.get(pid)
	if p == null or Rules.skill_slot(p, id) < 0 or not Forms.valid(str(Rules.SKILLS[id].kind), form):
		return
	if id not in Rules.class_skills(p) or not Rules.skill_unlocked(p, id) or Rules.skill_rank(p, id) < Forms.RANK:
		return
	if int(p.cds.get(id, 0)) > now_ms():
		host._to(pid, "c_announce", ["Дождись перезарядки умения", Color.GOLD])
		return
	p.get_or_add("skill_form", {})[id] = form
	host._send_self(pid)


func set_focus(id: String, choice: String) -> void:
	var pid: int = host._sender()
	var p = host.players.get(pid)
	if p == null or choice not in ["power", "tempo"] or Rules.skill_slot(p, id) < 0:
		return
	if id not in Rules.class_skills(p) or not Rules.skill_unlocked(p, id) or Rules.skill_rank(p, id) < 2:
		return
	if int(p.cds.get(id, 0)) > now_ms():
		host._to(pid, "c_announce", ["Дождись перезарядки умения", Color.GOLD])
		return
	p.get_or_add("skill_focus", {})[id] = choice
	host._send_self(pid)


func _allies_near(pos: Vector2, radius: float) -> Array:
	var out := []
	for pid in host.players:
		var o: Dictionary = host.players[pid]
		if o.has("hp") and int(o.hp) > 0 and o.pos.distance_to(pos) <= radius:   # игрок ещё входит в мир — пропускаем
			out.append(pid)
	return out


# ---------- опыт и уровни ----------

const Progress := preload("res://scripts/progress.gd")


func on_kill(killer: int, kind: String, pos: Vector2, ctx: Dictionary = {}) -> void:
	var base_xp: int = Rules.XP_FOR_KILL.get(kind, 5)
	var e: Dictionary = ctx.get("enemy", {})
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if pid == killer or (World.region_at(p.pos) == World.region_at(pos) and p.pos.distance_to(pos) <= Rules.SHARE_XP_RADIUS):
			var xp: int = host.combat.xp_for(e, base_xp, int(p.level)) if not e.is_empty() else base_xp
			var before_kill := int(p.get("_xp_total", 0))
			give_xp(pid, roundi(xp * Progress.on_kill(host, pid, e, xp)), float(Rules.race_of(p).get("xp_mult", 1.0)), ctx)
			p._xp_kills = int(p.get("_xp_kills", 0)) + int(p.get("_xp_total", 0)) - before_kill
			host.host_players.journey(pid, kind)            # слизни и волки засчитываются всей группе рядом


func give_xp(pid: int, amount: int, race_mult: float = 1.0, ctx: Dictionary = {}) -> void:
	var p: Dictionary = host.players[pid]
	var rested := 2.0 if float(p.get("rest", 0.0)) > 0.0 else 1.0
	var earned := int(amount * rested * minf(1.0 + Gifts.CAPS.xp, race_mult * host.gifts.factor(pid, "xp", ctx)) * (1.0 - preload("res://scripts/relic_memory.gd").toll(p)))
	p.xp = int(p.xp) + earned
	p._xp_total = int(p.get("_xp_total", 0)) + earned
	var leveled := false
	while int(p.level) < Rules.MAX_LEVEL and int(p.xp) >= Rules.xp_to_next(int(p.level)):
		p.xp = int(p.xp) - Rules.xp_to_next(int(p.level))
		p.level = int(p.level) + 1
		p.points = int(p.points) + Rules.POINTS_PER_LEVEL
		leveled = true
	if int(p.level) >= Rules.MAX_LEVEL:
		p.xp = mini(int(p.xp), Rules.xp_to_next(int(p.level)))
	if leveled:
		preload("res://scripts/item_guard.gd").fit_all(p)
		p.max_hp = Rules.max_hp(p, host.gifts.factor(pid, "hp"))
		if int(p.hp) > 0:
			p.hp = p.max_hp
		p.res_max = Rules.res_max(p, host.gifts.factor(pid, "mana"))
		host._all("c_levelup", [pid, int(p.level)])
		host._all("c_hp", [pid, p.hp, p.max_hp, 0])
		host.host_players.journey(pid, "level")
	host._send_self(pid)


func add_stat(s: String) -> void:
	var pid: int = host._sender()
	var p = host.players.get(pid)
	if s == "reset":
		if p == null or not host.can_act(p) or int(p.trade) != 0 or not World.in_town(p.pos, 0.0):
			return
		if now_ms() - maxi(int(p.get("hurt_at", 0)), int(p.get("atk_at", 0))) < 5000:
			return
		if not preload("res://scripts/character_training.gd").reset(p):
			return
		p.max_hp = Rules.max_hp(p, host.gifts.factor(pid, "hp"))
		p.hp = mini(int(p.hp), int(p.max_hp))
		p.res_max = Rules.res_max(p, host.gifts.factor(pid, "mana"))
		p.res = minf(float(p.res), float(p.res_max))
		host._all("c_hp", [pid, p.hp, p.max_hp, 0])
		host._send_self(pid)
		return
	if p == null or s not in Rules.STATS or int(p.points) <= 0:
		return
	if s == "spd" and int(p.stats.get(s, 0)) >= Rules.speed_stat_limit(p):
		return
	p.points = int(p.points) - 1
	p.stats[s] = int(p.stats.get(s, 0)) + 1
	p.max_hp = Rules.max_hp(p, host.gifts.factor(pid, "hp"))
	p.res_max = Rules.res_max(p, host.gifts.factor(pid, "mana"))
	host._all("c_hp", [pid, p.hp, p.max_hp, 0])
	host._send_self(pid)


# ---------- умения ----------

func use(id: String, dir: Vector2) -> void:
	var pid: int = host._sender()
	var p = host.players.get(pid)
	if not host.can_act(p) or not dir.is_finite() or not Rules.SKILLS.has(id) or id not in Rules.class_skills(p):
		return
	if not Rules.skill_unlocked(p, id) or not Rules.has_class_weapon(p) or int(p.cds.get(id, 0)) > now_ms() or now_ms() < int(p.get("silenced_until", 0)) or sixth.refuse(pid, p, id):
		return
	var cost := Rules.skill_cost(p, id)
	if Rules.pays_hp(p):
		if int(p.hp) <= cost:
			return
		p.hp -= cost
		host.gifts.health_events(pid, {})
		host._all("c_hp", [pid, p.hp, p.max_hp, 0])
	else:
		if float(p.get("res", 0.0)) < cost:
			return
		add_res(p, -cost)
	var uses: Dictionary = p.get_or_add("skill_uses", {})        # умение качается от применения
	var before := Rules.skill_rank(p, id)
	uses[id] = int(uses.get(id, 0)) + 1
	if Rules.skill_rank(p, id) > before:
		var tip := "Выбери новое действие [K]" if before == Forms.RANK - 1 and Rules.skill_slot(p, id) >= 0 and Rules.common_skill(id) else "Выбери усиление [K]" if before == 1 and Rules.skill_slot(p, id) >= 0 else "Перезарядка сократилась."
		host._to(pid, "c_announce", [("%s — ранг %d! " + tip) % [Rules.SKILLS[id].name, Rules.skill_rank(p, id)], Color(1.0, 0.85, 0.4)])
	# В момент повышения ранга и сила, и время восстановления относятся к новому рангу.
	p.cds[id] = now_ms() + int(Rules.skill_cooldown(p, id, host.gifts.mod(pid, "cd")) * 1000.0)
	host.events.rift.blow(pid, "skill", id)
	sixth.used(p, id)                                           # последнее умение вернёт Зеркальный и повторит двойник
	perform(pid, id, dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT, false, dir)


## Выполняет оплаченное умение или бесплатный повтор.
## aim — вектор от героя к курсору (для умений по точке и лечения союзника под курсором).
func perform(pid: int, id: String, dir: Vector2, repeat: bool = false, aim: Vector2 = Vector2.ZERO) -> void:
	var p: Dictionary = host.players[pid]
	var form := Rules.skill_form(p, id)
	var sk: Dictionary = Rules.skill_data(p, id)
	var power := Rules.rank_power(p, id)
	match str(sk.kind):
		"strike":
			var opts := _skill_opts(sk, p)
			var at := Rules.skill_point(sk, p.pos, dir, aim)
			if form == "echo":
				Forms.echo(self, pid, id, sk, at, float(sk.mult) * power, _skill_opts(sk, p))
			if sk.has("delay"):                           # метеор и град стрел падают не сразу
				get_tree().create_timer(float(sk.delay)).timeout.connect(func():
					if host.players.has(pid):
						strike(pid, at, float(sk.r), float(sk.mult) * power, float(sk.crit), opts))
			else:
				strike(pid, at, float(sk.r), float(sk.mult) * power, float(sk.crit), opts)
		"bolt", "multi":
			volley(pid, sk, dir, power, _skill_opts(sk, p))
		"heal":
			host.talents.phoenix(pid, float(sk.get("radius", 120.0)))
			cast_heal(pid, id, sk, p.pos, aim, form)
		"sixth":
			sixth.cast(pid, id, dir, aim, repeat)
		"buff":
			if form == "burst":                              # до усиления: волна не тратит гарантированный крит
				var opts := _skill_opts(sk, p)
				opts.slow = 1.5
				Forms.wave(self, pid, id, sk, p.pos, power, opts)
			if sk.has("taunt"):
				host.combat.taunt(pid, float(sk.taunt), float(sk.dur) * power * host.gifts.factor(pid, "buff_dur"))
			var targets: Array = [pid] if float(sk.allies) <= 0.0 else _allies_near(p.pos, float(sk.allies))
			for other in targets:
				var powers: Dictionary = host.players[other].get_or_add("gift_buff_power", {})
				powers[sk.buff] = host.gifts.factor(pid, "buff_power")
				host.players[other].buffs[sk.buff] = now_ms() + int(float(sk.dur) * Rules.rank_power(p, id) * host.gifts.factor(pid, "buff_dur") * 1000.0)
				if form == "mend":
					_heal(other, roundi(float(host.players[other].max_hp) * 0.1), true, pid)
				if other != pid:
					host._to(other, "c_announce", ["%s: %s!" % [p.name, sk.name], Color(1, 0.75, 0.4)])
					host._send_self(other)
		"blink":
			for i in 18:
				p.pos = World.move(p.pos, dir * 5.0)
			p.moved_at = now_ms()
			host._to(pid, "c_teleport", [p.pos, true])
			if form == "arrive":
				Forms.wave(self, pid, id, sk, p.pos, 1.3 * power, _skill_opts(sk, p))
			elif form == "guard":
				Forms.top_up(self, pid, float(p.max_hp) * 0.12, 0.12)
	host._all("c_skill_fx", [pid, id, aim if aim.length() > 1.0 else dir, form])
	if not repeat:
		host.talents.skill(pid, dir)
		host.gifts.fire(pid, "skill", {"id": id, "dir": dir})
	host._send_self(pid)


## Снаряд или веер снарядов умения. opts.from — откуда летят, если не от героя.
func volley(pid: int, sk: Dictionary, dir: Vector2, power: float, opts: Dictionary) -> void:
	var n := int(sk.get("count", 1))
	for i in n:
		var a := (i - (n - 1) / 2.0) * float(sk.get("spread", 0.0))
		bolt(pid, dir.rotated(a), float(sk.range), float(sk.mult) * power, float(sk.get("aoe", 0.0)), float(sk.get("crit", 0.0)), str(sk.fx), opts)


## Лечение умением из точки at; part — доля силы (двойник лечит слабее).
func cast_heal(pid: int, id: String, sk: Dictionary, at: Vector2, aim: Vector2, form: String, part := 1.0) -> void:
	var p: Dictionary = host.players[pid]
	var amount := int((float(sk.base) + Rules.stat(p, "spi") * float(sk.spi)) * (1.0 + Rules.stat(p, "spi") * 0.04) * host.gifts.factor(pid, "heal") * Rules.rank_power(p, id) * part)
	var radius: float = float(sk.get("radius", 120.0)) * host.gifts.factor(pid, "aoe")
	match "allies" if Gifts.has_flag(p, "heal_splash") else str(sk.target):
		"self":
			Forms.heal(self, pid, pid, amount, form)
		"allies":
			for other in _allies_near(at, radius):
				Forms.heal(self, pid, other, amount, form)
		"lowest":
			var best := pid
			var worst := 2.0
			var aimed := _ally_at(at + aim, at, radius)
			if aim.length() > 1.0 and aimed != -1:               # союзник под курсором важнее самого раненого
				best = aimed
				worst = -1.0
			for other in _allies_near(at, radius):
				var o: Dictionary = host.players[other]
				var ratio := float(o.hp) / maxf(1.0, float(o.max_hp))
				if ratio < worst:
					worst = ratio
					best = other
			Forms.heal(self, pid, best, amount, form)


# ---------- базовая атака ----------
const Combo := preload("res://scripts/sword_combo.gd")

func basic_attack(pid: int, dir: Vector2, key := "") -> void:
	var p: Dictionary = host.players[pid]
	var style := "stab" if not p.equip.has("weapon") and host.gifts.has(p, "fists") else Items.style_of(p.equip.get("weapon"))
	var st: Array = Items.attack_profile(style, p.equip.get("weapon"))          # перезарядка, урон, радиус, шанс крита, дальность
	var now := now_ms()
	var speed := Rules.attack_speed(p, host.gifts.mod(pid, "aspd") + host.gifts.buff_value(p, "aspd"))
	var remaining := int(p.get("atk_at", 0)) + int(float(st[0]) / speed) - now
	if remaining > 0:
		if not Combo.buffer(p,key,dir,now,remaining) and key!="":host._to(pid,"c_combo_early")
		return
	if now < int(p.get("disarmed_until", 0)):             # кнут Атамана выбил оружие
		return
	p.erase("_sword_next")
	p.atk_at = now
	host.events.rift.blow(pid, "shot" if style in ["bolt", "shot"] else "hit")
	var code := ""
	var opts := {}
	if key != "" and Combo.weapon(p) != "":
		if style in ["bolt","shot"]:
			opts.combo = Combo.tag(p,key)
		else:
			code = Combo.next(p,key,now)
			opts = Combo.tune(st,code,Combo.family(p))
			opts.combo_swing=true
			if code.length()==3: opts.finish_pos=Vector2.INF
	else:
		Combo.clear(p)
	if Gifts.has_flag(p, "combo4"):
		p.gift_combo_count = int(p.get("gift_combo_count", 0)) + 1
		p.gift_combo_attack = int(p.gift_combo_count) % 4 == 0
	dir = dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	var phase:=code.length()
	if key!="" and phase==0:phase=Combo.next(p,key,now).length()
	host._all("c_swing", [pid,dir,phase,code] if phase>0 else [pid,dir])
	Affixes.swing(p, dir, st, style in ["bolt", "shot"], "arrow" if style == "shot" else "arcane", now)
	if style in ["bolt", "shot"]:
		var w: Dictionary = p.equip.get("weapon", {})
		var look := "arrow" if style == "shot" else ("holy" if Items.art_base(w.get("base", "")) == "wand" else "arcane")
		bolt(pid, dir, float(st[4]), float(st[1]), 0.0, float(st[3]), look, opts)
	elif p.equip.get("weapon", {}).get("forge") == "cleave" and host.land.riddles.cross.arena.foe(pid) == -1:
		var center: Vector2 = p.pos + dir * float(st[4])
		var nearby: Array = host.gifts.nearby(center, float(st[2]) + 34)
		nearby.sort_custom(func(a, b): return host.enemies[a].pos.distance_squared_to(center) < host.enemies[b].pos.distance_squared_to(center))
		for eid in nearby:
			var e: Dictionary = host.enemies[eid]
			if e.pos.distance_to(center) > float(st[2]) + Items.ENEMIES[e.kind].radius:
				continue
			var second: Array = host.gifts.nearby(e.pos, 55)
			hit_enemy(pid, eid, float(st[1]), float(st[3]), opts)
			second.erase(eid)
			if opts.has("impact") and not second.is_empty():
				host.gifts.deal(pid, second[0], maxi(1, roundi(opts.impact * 0.5)))
			if Rules.res_kind(p) == "rage":
				add_res(p, RAGE_PER_HIT)
			break
	else:
		strike(pid, p.pos + dir * float(st[4]), float(st[2]), float(st[1]), float(st[3]), opts)
	if code != "":
		Combo.report(host,pid,code,opts.has("impact"),opts.get("finish_pos",Vector2.INF))


## Накапливает дробное лечение до целого HP.
func heal_fraction(pid: int, amount: float, source: String) -> void:
	var p: Dictionary = host.players[pid]
	if p.hp >= p.max_hp:
		return
	var pool: Dictionary = p.get_or_add("fractional_heals", {})
	var total := float(pool.get(source, 0.0)) + amount
	pool[source] = fmod(total, 1.0)
	_heal(pid, floori(total))
