extends RefCounted
## Как герой двигается в умении: какие позы листа, сколько держать, когда касание.
## Урон хост считает сразу, поэтому касание не позже 0,1 с, а вес даёт долгая проводка.

const Pose := preload("res://scripts/native_pose.gd")
# cols - столбцы листа, ms - сколько держится поза, hit - номер позы касания,
# lift - подъём над землёй, push - выпад вперёд, turn - порядок сторон при вращении
const MOVES := {
	"cast": {"cols": [66, 67, 68, 69, 70, 71], "ms": [24, 30, 24, 100, 130, 60], "hit": 3, "push": [0, -1, 0, 3, 2, 0]},
	"call": {"cols": [66, 68, 68, 69, 70, 71], "ms": [60, 90, 170, 90, 90, 60], "hit": 3},
	"bless": {"cols": [66, 67, 68, 68, 71], "ms": [40, 50, 200, 150, 70], "hit": 2, "lift": [0, 0, 1, 2, 0]},
	"sky": {"cols": [66, 67, 68, 69, 70, 71], "ms": [30, 40, 50, 70, 130, 70], "hit": 4},
	"shot": {"cols": [31, 32, 33, 34, 34, 35], "ms": [16, 18, 26, 40, 150, 60], "hit": 3, "push": [0, 0, 0, -3, -2, 0]},
	"roar": {"cols": [72, 73, 74, 75, 76, 77], "ms": [40, 50, 50, 230, 110, 70], "hit": 2, "lift": [0, 0, 2, 0, 0, 0]},
	"slam": {"cols": [78, 79, 80, 81, 82, 83], "ms": [16, 34, 40, 60, 190, 80], "hit": 3, "lift": [0, 6, 9, 0, 0, 0], "push": [0, 2, 5, 6, 6, 2]},
	"crush": {"cols": [61, 62, 63, 64, 65], "ms": [40, 24, 60, 130, 60], "hit": 2, "push": [-1, 1, 4, 4, 1]},
	"slash": {"cols": [19, 20, 21, 22, 23], "ms": [40, 24, 60, 110, 60], "hit": 1, "push": [-1, 2, 4, 3, 1]},
	"back": {"cols": [43, 44, 45, 46, 47], "ms": [40, 24, 60, 110, 60], "hit": 1, "push": [-1, 2, 4, 3, 1]},
	"thrust": {"cols": [49, 50, 51, 52, 53], "ms": [44, 18, 90, 120, 60], "hit": 1, "push": [-3, 4, 9, 7, 2]},
	"spin": {"cols": [84, 84, 85, 85, 84, 84, 85, 85, 84], "ms": [36, 36, 38, 38, 40, 42, 46, 50, 60], "hit": 1, "turn": true, "lift": [0, 1, 2, 2, 2, 1, 1, 0, 0]},
	"dash": {"cols": [51, 52, 53], "ms": [110, 130, 70], "hit": 0, "push": [5, 3, 0]},
	"hide": {"cols": [72, 73, 73, 77], "ms": [50, 120, 260, 80], "hit": 1}}
const MOVE := {
	"smash": "slam", "cleave": "slash", "hamstring": "back", "shield_bash": "thrust", "whirl": "spin", "quake": "slam", "blood_whirl": "spin",
	"throwing_knives": "slash", "warcry": "roar", "berserk_rage": "roar", "war_horn": "roar", "aura_of_speed": "bless", "bulwark": "hide",
	"execute": "slam", "charge": "dash", "self_heal": "bless",
	"fireball": "cast", "ice_lance": "cast", "arcane_missiles": "cast", "holy_fire": "cast", "frost_nova": "slam", "fire_ring": "slam",
	"chain_lightning": "cast", "chastise": "crush", "blink": "dash", "mana_shield": "bless", "haste": "bless", "swift_faith": "bless", "meteor": "call",
	"blizzard": "call", "fire_pillar": "cast", "wrath_of_heaven": "call",
	"holy_light": "bless", "flash_heal": "cast", "paladin_light": "bless", "smite": "cast", "barrier": "bless", "blessing": "bless", "aura_of_guard": "bless",
	"renew": "bless", "heaven_light": "bless",
	"power_shot": "shot", "snare_arrow": "shot", "double_shot": "shot", "volley": "shot", "fan_of_arrows": "shot", "piercing_shot": "shot",
	"bloodletting": "back", "hunter_pace": "roar", "camouflage": "hide", "battle_spirit": "roar", "shadow_step": "dash", "arrow_rain": "sky",
	"fire_volley": "sky", "ice_rain": "sky", "deadly_poison": "thrust",
	"dirty_trick": "hide", "hamstring_cut": "back", "pounce": "roar", "vanish": "hide", "blade_fan": "spin", "blade_whirl": "spin",
	"assassinate": "thrust", "backstab": "thrust",
	"holy_strike": "slash", "judgement": "slam", "lay_hands": "bless", "light_for_all": "bless", "valor_aura": "roar", "divine_shield": "roar",
	"consecration": "slam", "wrath_of_gods": "call",
	"own_golem": "slam", "own_ataman": "slash", "own_mirror": "cast", "own_choir": "bless", "own_storm": "roar", "own_severin": "crush"}
const FOR_BOW := {"cast": "shot", "call": "sky", "bless": "roar", "slash": "shot", "back": "shot", "thrust": "shot", "crush": "shot", "slam": "shot"}
const NO_BOW := {"shot": "cast", "sky": "call"}
# по часовой стрелке, если смотреть сверху: вниз, влево, вверх, вправо -> [строка листа, отражение]
const SIDES := [[0, false], [2, true], [1, false], [2, false]]


## Движение для умения с учётом оружия в руках. dir - куда смотрит герой.
static func plan(id: String, style: String, row: int, dir: Vector2) -> Dictionary:
	var name: String = MOVE.get(id, "cast")
	name = (FOR_BOW if style == "shot" else NO_BOW).get(name, name)
	var act: Dictionary = MOVES[name].duplicate()
	act.name = name
	act.dir = dir
	act.first = {0: 0, 1: 2}.get(row, 1 if dir.x < 0.0 else 3)
	act.len = 0.0
	act.contact = 0.0
	for i in act.ms.size():
		if i < int(act.hit):
			act.contact += act.ms[i] * 0.001
		act.len += act.ms[i] * 0.001
	return act


static func step(act: Dictionary, progress: float) -> int:
	return Pose.key_at(act.ms, progress)


static func column(act: Dictionary, progress: float) -> int:
	return act.cols[step(act, progress)]


## [строка, отражение] для вращения; пустой массив - герой смотрит туда же.
static func side(act: Dictionary, progress: float) -> Array:
	return SIDES[(int(act.first) + step(act, progress)) % 4] if act.get("turn", false) else []


## Сдвиг фигуры: выпад вперёд и прыжок. Тень остаётся на месте.
static func shift(act: Dictionary, progress: float) -> Vector2:
	var i := step(act, progress)
	var push: Array = act.get("push", [])
	var lift: Array = act.get("lift", [])
	var out: Vector2 = act.dir * float(push[i]) if i < push.size() else Vector2.ZERO
	return (out * Vector2(1, 0.7) - Vector2(0, lift[i] if i < lift.size() else 0)).round()
