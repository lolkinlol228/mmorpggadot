extends RefCounted
## Защита вещей от случайной потери: замок, выкуп у торговки, рост реликвий вместе с героем.
## Правило: ценное закрыто само, и ни один одиночный клик не уничтожает его навсегда.

const Memory := preload("res://scripts/relic_memory.gd")
const BUYBACK := 8               # сколько последних проданных вещей торговка придерживает
const RELIC_MULT := 5.2          # реликвия бьёт как мифическая вещь своего типа; сила — в дарах, а не в числе
const KEEP_MULT := 2.6           # подарок соседа: брони вдвое меньше, чем у реликвии
const KEEP := "Это подарок. Такое не продают и не выбрасывают."
const WORN_OVER := 5             # вещь сильнее героя больше чем на столько уровней раскрывается не полностью


## Подарок соседа (charms.gd): всегда под замком, и открыть его нельзя.
static func kept(it) -> bool:
	return it is Dictionary and bool(Items.BASES.get(it.get("base", ""), {}).get("keepsake", false))


## Подарок бывает один: лишние копии из старого или чужого сохранения пропадают.
static func single(p: Dictionary) -> void:
	var seen: Array = p.equip.values().filter(kept).map(func(it): return it.base)
	for field in ["inv", "bank"]:
		var left := []
		for it in p[field]:
			if kept(it):
				if it.base in seen:
					continue
				seen.append(it.base)
			left.append(it)
		p[field] = left
	p.buyback = p.buyback.filter(func(lot): return not kept(lot.item))


## Ценное запирается само: реликвии, уникальные, легендарные, сияющие, части реликвий.
static func precious(it: Dictionary) -> bool:
	var b: Dictionary = Items.BASES.get(it.get("base", ""), {})
	if b.get("relic", false) or b.get("unique", false) or b.get("component", false) or b.get("find", false):
		return true
	return b.get("slot", "") in Items.SLOTS and (int(it.get("rarity", 0)) >= 4 or bool(it.get("shiny", false)))


static func locked(it: Dictionary) -> bool:
	if kept(it):
		return true
	return bool(it.lock) if it.has("lock") else precious(it)


static func refuse(it: Dictionary) -> String:
	if kept(it):
		return KEEP
	return "%s под замком. Правый клик по вещи в сумке — открыть замок." % Items.display_name(it)


## Открыть или закрыть замок. Работает только для вещи в сумке.
static func toggle(host, p: Dictionary, uid: String) -> String:
	var i: int = host._find(p.inv, uid)
	if i < 0:
		return ""
	var it: Dictionary = p.inv[i]
	if kept(it):
		return KEEP
	it.lock = not locked(it)
	return "%s: %s" % [Items.display_name(it), "замок закрыт, вещь не потеряется" if it.lock else "замок открыт, вещь можно продать, разобрать или отдать"]


## Выбросить на землю. Сама такая вещь в сумку не прыгает: её поднимают клавишей E, свой герой или друг.
static func toss(host, p: Dictionary, uid: String) -> String:
	var i: int = host._find(p.inv, uid)
	if i < 0:
		return ""
	var it: Dictionary = p.inv[i]
	if locked(it):
		return refuse(it)
	p.inv.remove_at(i)
	it.tossed = true
	host.drop(it, p.pos + Vector2(0, 12))
	return "Выброшено: %s. Поднять — E" % Items.display_name(it)


## Проданное лежит у торговки до выхода из мира и возвращается за ту же цену.
static func remember(p: Dictionary, it: Dictionary, price: int) -> void:
	var list: Array = p.get_or_add("buyback", [])
	list.push_front({"item": it, "price": price})
	if list.size() > BUYBACK:
		list.resize(BUYBACK)


static func buyback(host, p: Dictionary, uid: String) -> String:
	var list: Array = p.get("buyback", [])
	for i in list.size():
		var lot: Dictionary = list[i]
		if lot.item.uid != uid:
			continue
		if int(p.coins) < int(lot.price):
			return "Не хватает денег: нужно %s" % Items.format_coins(int(lot.price))
		if not host.eco._to_bag(p, lot.item):
			return "Сумка полна."
		p.coins -= int(lot.price)
		list.remove_at(i)
		return "Вернулось: %s" % Items.display_name(lot.item)
	return ""


## Реликвия всегда уровня своего владельца: не превращается в мусор и не делает новичка непобедимым.
static func fit(it, level: int) -> void:
	if kept(it):
		it.lvl = clampi(level, 1, 100)
		it.dmg = 0
		it.armor = roundi(float(Items.BASES[it.base].armor) * KEEP_MULT * (1.0 + Items.LEVEL_STEP * (it.lvl - 1)))
		return
	if not Items.is_relic(it):
		return
	var b: Dictionary = Items.BASES[it.base]
	var rise := RELIC_MULT * (1.0 + Items.LEVEL_STEP * (level - 1))
	var own: float = float(Items.BASES[Items.art_base(it.base)].dmg) * rise
	var work := 1.0 + 0.06 * int(it.get("temper", 0)) + (0.05 if it.get("socketed", false) else 0.0)
	if it.get("awake", false):
		work *= load("res://scripts/relic_awake.gd").POWER
	var tame: float = Memory.tame(it) if Memory.way(it) == "clean" else 1.0
	it.lvl = clampi(level, 1, 100)
	it.armor = roundi(float(b.armor) * rise * work * (tame if int(b.dmg) == 0 else 1.0))
	if int(b.dmg) == 0:
		it.dmg = 0
		return
	it.dmg = roundi(maxf(own, float(b.dmg) * minf(3.8, 1.0 + 0.25 * level)) * work * tame)


static func fit_all(p: Dictionary) -> void:
	for list in [p.get("inv", []), p.get("bank", []), p.get("equip", {}).values()]:
		for it in list:
			fit(it, int(p.get("level", 1)))


## Доля силы вещи, которую герой может раскрыть: подарок от друга 50 уровня не ломает игру на пятом.
static func worn(it: Dictionary, level: int) -> float:
	var lvl := int(it.get("lvl", 1))
	if lvl <= level + WORN_OVER:
		return 1.0
	return (1.0 + Items.LEVEL_STEP * (level + WORN_OVER - 1)) / (1.0 + Items.LEVEL_STEP * (lvl - 1))
