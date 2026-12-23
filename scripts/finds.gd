extends RefCounted
## Суперредкие находки: у каждого врага одна вещь, ради которой его хочется искать.
## Счётчик «след удачи» у каждого героя свой, лежит в p.book вместе с убийствами и виден в книге врагов.

const OF := {"slime": "slime_tear", "wasp": "wasp_amber", "boar": "split_tusk", "wolf": "silver_fang", "spider": "live_thread",
	"bear": "bear_claw", "bat": "mute_throat", "undead": "name_plate", "shell": "bell_bronze", "ringer": "cracked_bell",
	"golem": "core_spark", "warden": "severin_seal",
	"looter": "family_locket", "crab": "lake_pincer", "water_snake": "reed_scale", "ember_dog": "live_ember",
	"arsonist": "scorched_key", "mushroomer": "violet_spore", "firefly": "amber_light", "boss_pike": "pike_hook", "boss_mushroom": "mother_pearl", "scorpion": "glass_sting", "glass_double": "blank_face", "boss_mirror": "mirror_shard", "drowned": "drowned_watch", "jellyfish": "jelly_lamp", "boss_choir": "choir_candle", "griffin": "griffin_quill", "founder": "founder_ladle", "furnace_machine": "machine_valve", "boss_severin": "severin_chalk", "stone_bird": "stone_heart", "boss_stormbird": "storm_crest", "shield_bandit": "caravan_seal", "bow_bandit": "red_fletching", "boss_ataman": "ataman_coin", "leech": "blood_pearl", "bogman": "bog_lantern", "boss_bog_mother": "crooked_shard",
	"shade": "spare_minute"}
const SURE := 600                # на этом счёте находка выпадает точно
const ODDS := 300.0              # обычный враг: 1 к 300
const WARM := 300                # с этого счёта шанс растёт
const LEADER := 12               # вожак стоит двенадцати врагов: 1 к 25, точно на пятидесятом
const BOSS := 24                 # босс: примерно 1 к 12, точно на двадцать пятом
const SHADE := 40                # Тень из Разлома: примерно 1 к 7, точно на пятнадцатой
const DUST := "luck_dust"
const PRICE := 5                 # порций пыли за любую находку на выбор
const HOLD := 180                # секунд находку поднимает только её герой


static func weight(e: Dictionary) -> int:
	if e.kind == "shade":
		return SHADE
	return BOSS if e.kind in preload("res://scripts/boss_kinds.gd").FULL else (LEADER if e.has("leader") or e.get("gold", false) else 1)


## Находка, которую носят: в пыль не идёт и на пыль не меняется.
static func wearable(base: String) -> bool:
	return not Items.BASES[base].has("stack")


## Шанс этого броска. luck — счёт до броска.
static func chance(luck: int, w: int) -> float:
	if luck + w >= SURE:
		return 1.0
	return w / ODDS * (1.0 + 2.0 * maxf(0.0, float(luck - WARM) / WARM))


static func page(p: Dictionary, kind: String) -> Dictionary:
	return p.get_or_add("book", {}).get_or_add(kind, {"kills": 0, "luck": 0, "found": 0})


## Хост, смерть врага: каждый, кто рядом, бросает свою удачу. Находка ложится на землю и ждёт своего героя.
static func on_kill(host, e: Dictionary, party: Array) -> void:
	for pid in party:
		var p: Dictionary = host.players[pid]
		var row := page(p, e.kind)
		row.kills = int(row.kills) + 1
		var w := weight(e)
		if randf() < chance(int(row.luck), w):
			row.luck = 0
			row.found = int(row.found) + 1
			give(host, pid, e)
		else:
			row.luck = int(row.luck) + w


static func give(host, pid: int, e: Dictionary) -> void:
	var p: Dictionary = host.players[pid]
	var base: String = OF[e.kind]
	var item: Dictionary = Items.make(base, load("res://scripts/relics.gd").RELIC_RARITY if wearable(base) else 0, p.name, false)
	load("res://scripts/item_guard.gd").fit(item, int(p.level))
	host.rewards.reserve(item, e.pos, pid, HOLD, false)
	host._all("c_world_pulse", [e.pos, 90.0, Items.color(item)])
	host._all("c_announce", ["Редчайшая находка! %s: %s" % [p.name, Items.BASES[item.base].name], Items.color(item)])


## Мастерская: «dust:вещь» — лишняя находка в пыль, «find:вещь» — пыль в любую находку на выбор.
static func craft(host, pid: int, key: String) -> String:
	var p: Dictionary = host.players[pid]
	var relics := load("res://scripts/relics.gd")
	var base := key.get_slice(":", 1)
	if base not in OF.values() or wearable(base):
		return ""
	var to_dust := key.begins_with("dust:")
	if to_dust:
		var stack := stack_of(p, base)
		if stack.is_empty():
			return ""
		if load("res://scripts/item_guard.gd").locked(stack):
			return load("res://scripts/item_guard.gd").refuse(stack)
	elif relics.count(p.inv, DUST) < PRICE:
		return "Нужно пыли удачи: %d." % PRICE
	var made: Dictionary = Items.make(DUST if to_dust else base, 0, p.name, false)
	if not Items.has_room(p, made) and stack_of(p, made.base).is_empty():
		return "Освободи место в сумке: ничего не потрачено."
	relics._take(p.inv, base if to_dust else DUST, 1 if to_dust else PRICE)
	if not host.eco.add_item(p, made):
		host.drop(made, p.pos)
	return "Получено: %s." % Items.BASES[made.base].name


static func stack_of(p: Dictionary, base: String) -> Dictionary:
	for it in p.inv:
		if it.base == base and int(it.get("count", 1)) < int(Items.BASES[base].stack):
			return it
	return {}


static func sanitize(d) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for kind in OF:
			var row = d.get(kind)
			if row is Dictionary:
				out[kind] = {}
				for field in ["kills", "luck", "found"]:
					var v = row.get(field, 0)
					out[kind][field] = clampi(int(v), 0, SURE if field == "luck" else 9999999) if v is int or v is float else 0
	return out
