extends RefCounted
## Как выглядят умения, удары и попадания: собирает картину из частей (skill_paint.gd).
## Урон считает хост, здесь только картинка и звук. Радиус каждой волны - настоящий радиус умения.

const Paint := preload("res://scripts/skill_paint.gd")
const HAND := Vector2(0, -12)
const BEHIND := Vector2(0, -1)      # свет встаёт за героем, силуэт остаётся виден
# как летит снаряд умения (projectile.gd): иначе вид берётся от хоста
const SHOTS := {"ice_lance": "ice", "chain_lightning": "lightning", "throwing_knives": "knife", "snare_arrow": "snare", "power_shot": "power",
	"piercing_shot": "power", "fire_pillar": "fire"}

var game


func _p(kind: String, at: Vector2, r: float, dur: float, ramp: String, opt := {}) -> Node2D:
	return Paint.play(game, kind, at, r, dur, ramp, opt)


## Умение героя v: id и aim (вектор от героя к прицелу, как прислал хост).
func skill(v, id: String, aim: Vector2, form := "") -> void:
	var sk: Dictionary = Rules.SkillForms.tune(Rules.SKILLS[id], form)
	var dir := aim.normalized() if aim.length() > 0.01 else Vector2.RIGHT
	var pos: Vector2 = v.position
	var at := Rules.skill_point(sk, pos, dir, aim)
	var mine: bool = v.pid == game.my_id
	var r := float(sk.get("r", 30.0))
	var hit: float = v.act.get("contact", 0.06) if not v.act.is_empty() else 0.06
	var late := float(sk.get("delay", 0.0))
	match id:
		"smash", "judgement":
			var tone := "earth" if id == "smash" else "holy"
			_slam(at, r, hit, tone, mine, 0.25)
			if id == "judgement":
				_p("beam", at, 7.0, 0.35, "holy", {"wait": hit})
		"quake":
			_slam(pos, r, hit, "earth", mine, 0.35)
			_p("wave", pos, r, 0.6, "earth", {"wait": hit + 0.12, "fat": 5.0})
		"cleave":
			_arc(pos, dir, r + 10.0, "steel", hit, {"span": 3.5, "fat": 13.0})
			_p("wave", at, r, 0.3, "steel", {"wait": hit, "fat": 3.0})
			_shake(mine, 0.1, hit)
		"hamstring", "hamstring_cut":
			_arc(pos + Vector2(0, 8), dir, r + 6.0, "blood", hit, {"span": 2.4, "way": -1.0, "flat": 0.4, "fat": 7.0})
			_p("spark", at + Vector2(0, -3), 9.0, 0.2, "blood", {"wait": hit, "dir": dir})
		"bloodletting":
			_arc(pos, dir, r + 8.0, "blood", hit, {"span": 2.6, "fat": 9.0})
			_arc(pos, dir, r + 4.0, "blood", hit + 0.09, {"span": 2.6, "way": -1.0, "fat": 7.0})
			_p("motes", at, 12.0, 0.7, "blood", {"wait": hit, "sign": "drop", "n": 9})
		"shield_bash":
			_p("spark", at + HAND, 20.0, 0.26, "steel", {"wait": hit, "dir": dir})
			_p("wave", at, r, 0.35, "steel", {"wait": hit})
			_shake(mine, 0.15, hit)
		"whirl", "blood_whirl", "blade_fan", "blade_whirl":
			var tone: String = {"whirl": "steel", "blood_whirl": "blood", "blade_fan": "wind", "blade_whirl": "shadow"}[id]
			var n: int = {"blade_fan": 4, "blade_whirl": 3}.get(id, 2)
			for half in [-1, 1]:                                  # задний край дуги прячется за героем
				_p("whirl", pos + Vector2(0, -7), r, 0.42, tone, {"dir": dir, "n": n, "half": half, "z": 4 if half > 0 else 0, "fat": 11.0 if n < 4 else 7.0})
			_p("wave", pos, r, 0.4, "earth", {"fat": 4.0})
			if id == "blood_whirl":
				_p("motes", pos, 16.0, 0.8, "blood", {"sign": "drop", "n": 12})
			_shake(mine, 0.12, 0.05)
		"execute":
			_arc(pos, dir, r + 14.0, "blood", hit - 0.03, {"span": 3.0, "fat": 14.0, "flat": 0.95})
			_slam(at, r, hit, "blood", mine, 0.3)
		"assassinate", "backstab", "deadly_poison":
			var tone: String = {"assassinate": "blood", "backstab": "shadow", "deadly_poison": "poison"}[id]
			_p("smoke", pos, 9.0, 0.45, "shadow", {"n": 6})
			_p("lunge", pos + HAND, r + 30.0, 0.3, tone, {"wait": hit * 0.6, "dir": dir, "fat": 6.0})
			_p("spark", at + HAND, 19.0, 0.28, tone, {"wait": hit, "dir": dir})
			if id != "backstab":
				_p("motes", at, 11.0, 0.7, tone, {"wait": hit, "sign": "drop", "n": 9})
			_shake(mine, 0.2, hit)
		"holy_strike", "chastise":
			if id == "holy_strike":
				_arc(pos, dir, r + 10.0, "holy", hit, {"span": 2.8, "fat": 11.0})
			_p("beam", at, 9.0, 0.35, "holy", {"wait": hit})
			_p("spark", at + HAND, 17.0, 0.25, "holy", {"wait": hit, "dir": dir})
			_p("wave", at, r, 0.35, "holy", {"wait": hit})
			_shake(mine, 0.12, hit)
		"frost_nova":
			_p("wave", pos, r, 0.5, "ice", {"wait": hit * 0.5, "fat": 9.0})
			_p("crystals", pos, r, 0.95, "ice", {"wait": hit * 0.5, "ring": true})
			_shake(mine, 0.15, hit)
		"fire_ring":
			_p("scorch", pos, r, 1.1, "fire")
			_p("wave", pos, r, 0.45, "fire", {"wait": hit * 0.5})
			_p("flames", pos, r, 0.85, "fire", {"wait": hit * 0.5, "ring": true})
			_shake(mine, 0.15, hit)
		"consecration":
			_p("rune", pos, r, 1.1, "holy")
			_p("wave", pos, r, 0.5, "holy", {"wait": hit})
			_p("beam", pos + BEHIND, 10.0, 0.5, "holy", {"wait": hit})
			for i in 6:
				var a := i * TAU / 6.0
				_p("beam", pos + Vector2(cos(a), sin(a) * 0.5) * r * 0.8, 3.0, 0.45, "holy", {"wait": hit + 0.05 * i, "tall": 60.0})
			_shake(mine, 0.15, hit)
		"meteor":
			_p("mark", at, r, late, "fire")
			_p("rock", at + Vector2(0, -8), 11.0, late, "fire")
			_blast(at, r, late, mine)
			_hand(v, dir, "fire", late * 0.6)
		"arrow_rain", "fire_volley", "ice_rain", "blizzard":
			var ice := id in ["ice_rain", "blizzard"]
			var tone: String = "ice" if ice else ("fire" if id == "fire_volley" else "earth")
			_p("mark", at, r, late, tone)
			_p("rain", at, r, late + 0.75, tone, {"stuff": "ice" if ice else ("fire" if id == "fire_volley" else "arrow"), "land": late})
			_p("wave", at, r, 0.45, tone, {"wait": late})
			if id == "blizzard":
				_p("crystals", at, r, 1.0, "ice", {"wait": late, "tall": 20.0})
				_hand(v, dir, "ice", late * 0.6)
			elif id == "fire_volley":
				_p("scorch", at, r, 1.3, "fire", {"wait": late})
			_shake(mine, 0.2, late)
		"wrath_of_heaven", "wrath_of_gods":
			_p("rune", at, r, late + 0.6, "holy")
			if id == "wrath_of_gods":
				_p("maul", at, 15.0, late, "holy")
				_p("bolt", at, r, 0.35, "holy", {"wait": late})
				_slam(at, r, late, "holy", mine, 0.45)
			else:
				_p("beam", at, r * 0.42, 0.7, "holy", {"wait": late})
				_p("wave", at, r, 0.5, "holy", {"wait": late})
				_shake(mine, 0.3, late)
			_hand(v, dir, "holy", late * 0.6)
		"blink", "charge", "shadow_step":
			_dash(v, id, dir)
		"holy_light", "flash_heal", "paladin_light", "self_heal", "lay_hands", "light_for_all", "renew", "heaven_light":
			var tone := "heal" if id in ["flash_heal", "renew", "self_heal"] else "holy"
			_p("rune", pos, maxf(16.0, float(sk.radius) * 0.5) if sk.target == "allies" else 16.0, 0.7, tone)
			if sk.target == "allies":
				_p("wave", pos, float(sk.radius), 0.6, tone, {"wait": hit, "fat": 5.0})
			if id == "heaven_light":
				_p("beam", pos + BEHIND, 13.0, 0.7, "holy")
			_p("motes", pos, 11.0, 0.8, tone, {"sign": "leaf" if id == "renew" else "spark", "n": 10})
		_:
			match str(sk.kind):
				"buff":
					_buff(v, id, sk, hit, mine)
				"bolt", "multi":
					_cast(v, id, dir, str(sk.get("fx", "arcane")))


func _cast(v, id: String, dir: Vector2, fx: String) -> void:
	var pos: Vector2 = v.position
	var tone: String = {"fire": "fire", "holy": "holy", "arrow": "steel"}.get(fx, "arcane")
	if id == "ice_lance":
		tone = "ice"
	if fx == "arrow":                                         # тетива: короткая вспышка и полоса
		_p("spark", pos + HAND + dir * 14.0, 10.0 if id in ["power_shot", "piercing_shot"] else 7.0, 0.18, "steel", {"dir": dir})
		if id in ["power_shot", "piercing_shot"]:
			_p("lunge", pos + HAND + dir * 10.0, 46.0, 0.28, "wind", {"dir": dir, "fat": 5.0})
			_p("wave", pos, 18.0, 0.3, "earth", {"fat": 3.0})
	else:
		_p("rune", pos, 15.0, 0.45, tone)
		_p("spark", pos + HAND + dir * 14.0, 16.0 if id == "fire_pillar" else 12.0, 0.22, tone, {"dir": dir})
	_restyle(pos, id)


## Снаряды умения уже летят: даём им свой вид.
func _restyle(pos: Vector2, id: String) -> void:
	for pr in game.client_combat.flying.values():
		if is_instance_valid(pr) and pr.t < 0.06 and pr.from.distance_to(pos) < 40.0:
			pr.look = SHOTS.get(id, pr.look)
			pr.big = id in ["fire_pillar"]


func _buff(v, id: String, sk: Dictionary, hit: float, mine: bool) -> void:
	var pos: Vector2 = v.position
	var tone: String = {"warcry": "blood", "stoneskin": "earth", "barrier": "ice", "divine": "holy", "pounce": "wind", "dirty_trick": "poison"}.get(str(sk.buff), "holy")
	var far := maxf(26.0, float(sk.allies))
	match id:
		"vanish", "camouflage", "dirty_trick":
			_p("smoke", pos, 15.0, 0.7, "shadow" if id != "camouflage" else "heal", {"n": 16})
		"bulwark":
			_p("chunks", pos, 22.0, 0.5, "earth", {"wait": hit})
			_p("crack", pos, 24.0, 0.7, "earth", {"wait": hit})
			_shake(mine, 0.15, hit)
		"divine_shield":
			_p("beam", pos + BEHIND, 14.0, 0.6, "holy")
			_p("wave", pos, 60.0, 0.5, "holy", {"wait": hit})
			_shake(mine, 0.15, hit)
		"warcry", "berserk_rage", "war_horn", "valor_aura", "battle_spirit":
			if id in ["war_horn", "valor_aura"]:
				tone = "holy"
			elif id == "battle_spirit":
				tone = "ice"
			_p("shout", pos + Vector2(0, -22), 34.0, 0.5, tone, {"wait": hit})
			_p("wave", pos, far, 0.55, tone, {"wait": hit, "fat": 8.0})
			_shake(mine, 0.15, hit)
		_:
			_p("rune", pos, 18.0, 0.7, tone)
			_p("wave", pos, far, 0.55, tone, {"wait": hit, "fat": 5.0})
			_p("motes", pos, 12.0, 0.8, tone, {"sign": "up" if sk.buff == "pounce" else "spark", "n": 11})
	if float(sk.allies) > 0.0:                                # усиление видно и на союзниках
		for other in game.player_views.values():
			if other != v and is_instance_valid(other) and not other.npc and other.hp > 0 and other.position.distance_to(pos) <= float(sk.allies):
				other.auras[str(sk.buff)] = float(sk.dur)
				_p("motes", other.position, 10.0, 0.7, tone, {"wait": hit + 0.1, "sign": "up" if sk.buff == "pounce" else "spark"})


## Рывок: силуэты на пройденном пути, полосы и вспышки на концах.
func _dash(v, id: String, dir: Vector2) -> void:
	var from: Vector2 = v._last_pos if v.is_me else v.position
	var to: Vector2 = v.position if v.is_me else v.target
	if from.distance_to(to) < 6.0 or from.distance_to(to) > 120.0:
		from = to - dir * 40.0
	var tone: String = {"blink": "arcane", "shadow_step": "shadow", "charge": "earth"}[id]
	v.ghosts(from, to, tint(tone))
	_p("streaks", to, 10.0, 0.35, "steel" if id == "charge" else tone, {"dir": to - from})
	match id:
		"blink":
			for at in [from, to]:
				_p("rune", at, 14.0, 0.45, "arcane")
				_p("spark", at + HAND, 16.0, 0.28, "arcane")
		"shadow_step":
			_p("smoke", from, 13.0, 0.6, "shadow", {"n": 12})
			_p("smoke", to, 10.0, 0.45, "shadow", {"n": 8})
		"charge":
			_p("chunks", from, 14.0, 0.4, "earth")
			_p("wave", to + dir * 10.0, 26.0, 0.35, "earth")
			_p("spark", to + dir * 16.0 + HAND, 13.0, 0.22, "steel", {"dir": dir})


static func tint(tone: String) -> Color:
	return preload("res://scripts/pixel_paint.gd").ramp(tone)[1]


func _slam(at: Vector2, r: float, wait: float, tone: String, mine: bool, shake: float) -> void:
	_p("crack", at, r, 1.0, "earth", {"wait": wait} if tone == "earth" else {"wait": wait, "hot": tone})
	_p("chunks", at, r * 0.8, 0.55, "earth", {"wait": wait})
	_p("wave", at, r, 0.4, tone, {"wait": wait, "fat": 8.0})
	_p("spark", at + Vector2(0, -5), minf(22.0, r * 0.7), 0.24, tone if tone != "earth" else "steel", {"wait": wait})
	_shake(mine, shake, wait)


func _arc(pos: Vector2, dir: Vector2, r: float, tone: String, wait: float, opt: Dictionary) -> void:
	opt.wait = maxf(0.0, wait - 0.03)
	opt.dir = dir
	_p("arc", pos + HAND, r, 0.32, tone, opt)


## Сила собирается в поднятой руке, пока заклинание падает.
func _hand(v, dir: Vector2, tone: String, dur: float) -> void:
	_p("gather", v.position + Vector2(signf(dir.x) * 3.0, -38), 14.0, maxf(0.15, dur), tone)
	_p("rune", v.position, 17.0, 0.6, tone)


func _blast(at: Vector2, r: float, wait: float, mine: bool) -> void:
	_p("scorch", at, r, 1.6, "fire", {"wait": wait})
	_p("crack", at, r, 1.3, "earth", {"wait": wait, "hot": "fire"})
	_p("boom", at + Vector2(0, -12), r * 0.62, 0.6, "fire", {"wait": wait})
	_p("wave", at, r * 1.05, 0.45, "fire", {"wait": wait, "fat": 10.0})
	_p("flames", at, r, 0.9, "fire", {"wait": wait + 0.05, "tall": 17.0})
	_p("chunks", at, r, 0.7, "earth", {"wait": wait})
	game.get_tree().create_timer(wait).timeout.connect(func():
		if is_instance_valid(game):
			Sfx.play_at("hit_stone", at, game.my_pos))
	_shake(mine, 0.4, wait)


## Волна от формы умения: эхо, ударная волна усиления, удар на выходе из рывка.
func wave(id: String, at: Vector2, mine: bool) -> void:
	var r: float = Rules.SkillForms.wave_radius(Rules.SKILLS[id])
	_p("wave", at, r, 0.45, "holy", {"fat": 9.0})
	_p("wave", at, r * 0.7, 0.45, "arcane", {"wait": 0.06, "fat": 5.0})
	_p("spark", at + Vector2(0, -6), r * 0.45, 0.25, "holy")
	Sfx.play_at("hit", at, game.my_pos)
	_shake(mine, 0.12)


## Конец полёта снаряда: взрыв, столп света или искры, по виду снаряда.
func impact(kind: String, at: Vector2, boom: float) -> void:
	var tone: String = {"fire": "fire", "holy": "holy", "arcane": "arcane", "ice": "ice", "lightning": "ice", "goo": "poison", "rock": "earth", "clod": "earth"}.get(kind, "steel")
	if boom > 0.0:                                            # взрыв виден по настоящему радиусу
		_p("wave", at, boom, 0.4, tone)
	match kind:
		"fire":
			_p("boom", at + HAND, maxf(11.0, boom * 0.55), 0.5, "fire")
			_p("scorch", at, maxf(8.0, boom * 0.7), 0.9, "fire")
			if boom > 24.0:
				_p("flames", at, boom, 0.7, "fire")
		"holy":
			_p("beam", at, 6.0 + boom * 0.15, 0.35, "holy")
			_p("spark", at + HAND, 14.0, 0.24, "holy")
		"ice":
			_p("crystals", at, 11.0, 0.7, "ice", {"tall": 13.0})
			_p("spark", at + HAND, 13.0, 0.22, "ice")
		"rock":
			_p("chunks", at, 18.0, 0.5, "earth")
		_:
			_p("spark", at + HAND, 12.0 if kind in ["arcane", "lightning", "power"] else 8.0, 0.22, tone)


## Взмах оружием ближнего боя, у которого нет следа на клинке.
func swing(v, dir: Vector2) -> void:
	var style := Items.style_of(v.equip.get("weapon"))
	if style in ["bolt", "shot", "slash"] or not v.act.is_empty():      # у целого героя след уже нарисован
		return
	if style == "stab":
		_p("lunge", v.position + HAND, 30.0, 0.16, "steel", {"wait": 0.05, "dir": dir, "fat": 3.0})
	else:
		_arc(v.position, dir, 30.0, "steel", 0.16, {"span": 2.4, "fat": 9.0})


## Попадание по врагу: искры, на крите крупнее и лёгкая тряска.
func enemy_hit(ev, crit: bool) -> void:
	var at: Vector2 = ev.position + Vector2(randf_range(-4, 4), -10 + randf_range(-4, 4))
	_p("spark", at, 15.0 if crit else 9.0, 0.24 if crit else 0.18, "holy" if crit else "steel", {"dir": Vector2.from_angle(randf() * TAU)})
	ev.knock(game.my_pos, 6.0 if crit else 3.5)          # отдача: отлетает от удара
	game.fx.burst(ev.position + Vector2(0, -8), ev.data.color, 3 if not crit else 6, false)   # клочья шерсти, брызги слизи
	if crit:
		game.fx.shake = maxf(game.fx.shake, 0.08)


## Лечение героя: зелёные кресты вверх и кольцо у ног.
func healed(v) -> void:
	_p("wave", v.position, 17.0, 0.4, "heal", {"fat": 4.0})
	_p("motes", v.position, 11.0, 0.8, "heal", {"sign": "plus", "n": 9})


func _shake(mine: bool, amount: float, wait := 0.0) -> void:
	if not mine:
		return
	if wait > 0.0:
		game.get_tree().create_timer(wait).timeout.connect(func():
			if is_instance_valid(game):
				game.fx.shake = maxf(game.fx.shake, amount))
	else:
		game.fx.shake = maxf(game.fx.shake, amount)
