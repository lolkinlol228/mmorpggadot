extends RefCounted
## Общие цены и предпросмотр. Хост сам находит надетую вещь и вычисляет результат.
const Affixes := preload("res://scripts/gear_affixes.gd")
const TIERS := {
	"ingot": ["ingot", "silver", "star_iron"],
	"wood": ["wood", "oak", "ancient_wood"],
	"cloth": ["cloth", "rich_cloth", "moon_silk"],
	"hide": ["hide", "rich_hide", "prime_hide"],
}
const LIMIT := 3


static func price(material: String, rank: int, change: bool, rarity: int) -> Dictionary:
	if change:
		return {material: 2 + rarity, "gem": 1}
	if rank < 0 or rank >= LIMIT:
		return {}
	var key: String = TIERS[material][rank]
	return {key: 2 + rank, "coal": 1 + rank}


static func stat_of(slot: String) -> String:
	return "dmg" if slot == "weapon" else "armor"


## Прибавка за ступень: около 6% от текущего значения, но не меньше единицы.
static func gain(it: Dictionary, slot: String) -> int:
	return maxi(1, roundi(int(it.get(stat_of(slot), 0)) * 0.06))


## Самоцвет в оружии: +5% урона, но не меньше единицы.
static func gem_gain(it: Dictionary) -> int:
	return maxi(1, roundi(int(it.get("dmg", 0)) * 0.05))


static func enough(p: Dictionary, cost: Dictionary) -> bool:
	if cost.is_empty():
		return false
	for key in cost:
		if int(p.get("materials", {}).get(key, 0)) < cost[key]:
			return false
	return true


static func bulk_allowed(it: Dictionary, items) -> bool:
	return items.slot_of(it) in items.SLOTS and not it.get("lock", false) and int(it.rarity) <= 1 and not items.is_relic(it) and not items.BASES[it.base].get("keepsake", false) \
		and not items.is_jackpot(it) and it.get("forge", "") == "" and not it.get("socketed", false) \
		and not it.get("reforged", false) and int(it.get("temper", 0)) == 0


static func request(it: Dictionary, slot: String, old := "", replacement := "") -> String:
	return JSON.stringify([slot, it.uid, int(it.get("temper", 0)), old, replacement])


static func apply(host, pid: int, arg: String) -> String:
	var p: Dictionary = host.players[pid]
	if not host.can_act(p) or p.trade != 0 or p.has("work") or p.has("rescue") or not host.professions.near_workshop(p):
		return "Подойди к Горну и заверши текущее действие."
	if arg.length() > 512:
		return "Неверная заявка."
	var data = JSON.parse_string(arg)
	if not data is Array or data.size() != 5 or not data[0] is String or not data[1] is String \
			or not data[3] is String or not data[4] is String:
		return "Неверная заявка."
	var items = host.get_node("/root/Items")
	var slot: String = data[0]
	var it: Dictionary = p.equip.get(slot, {})
	if it.is_empty() or slot not in items.SLOTS or items.slot_of(it) != slot or it.uid != data[1]:
		return "Экипировка изменилась. Выбери вещь заново."
	if items.BASES[it.base].get("keepsake", false):
		return load("res://scripts/item_guard.gd").KEEP
	var rank := int(it.get("temper", 0))
	var old: String = data[3]
	var replacement: String = data[4]
	var change := old != "" or replacement != ""
	if not (data[2] is float or data[2] is int) or int(data[2]) != rank:
		return "Ступень уже изменилась."
	var keys: Array = it.get("affixes", [])
	if change and Affixes.TIER.get(old, 0) == 2:
		return "Уникальное свойство заменить нельзя."
	if change and not Affixes.can_swap(it, old, replacement):
		return "Выбери свойство той же редкости или проще."
	if not change and rank >= LIMIT:
		return "Уже достигнут максимум."
	var material: String = host.professions.salvage_yield(it)[0]
	var cost := price(material, rank, change, int(it.rarity))
	if not enough(p, cost):
		return "Не хватает материалов."
	for key in cost:
		p.materials[key] -= cost[key]
	if change:
		keys[keys.find(old)] = replacement
		it.reforged = true
		it.was = [old, replacement]              # прежний бонус помнится: вернуть его можно одной кнопкой за ту же цену
	else:
		it[stat_of(slot)] += gain(it, slot)
		it.temper = rank + 1
		load("res://scripts/item_guard.gd").fit(it, int(p.level))
	host._all("c_equip", [pid, p.equip.duplicate(true)])
	if change:
		return "Новое свойство · " + Affixes.DETAILS[replacement]
	return "Горн улучшил предмет · " + items.display_name(it)
