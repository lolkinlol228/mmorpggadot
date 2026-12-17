extends RefCounted
## Редкий товар лавки: три вещи под класс и уровень героя. Список выводится из героя и времени,
## поэтому повторный вход его не меняет. Меняется каждые полчаса и с новым уровнем.

const Affixes := preload("res://scripts/gear_affixes.gd")
const PERIOD := 1800


static func key(p: Dictionary) -> String:
	return "%s/%s/%d/%d" % [p.hid, p.cls, int(p.level), int(Time.get_unix_time_from_system()) / PERIOD]


static func offers(items: Node, p: Dictionary) -> Array:
	var now := key(p)
	if str(p.get("offers_key", "")) != now:
		p.offers_key = now
		p.offers = roll(items, str(p.cls), int(p.level), now)
	return p.offers


static func roll(items: Node, cls: String, level: int, code: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = code.hash()
	var bases: Array = items.class_bases(cls).duplicate()
	var out := []
	for i in 3:
		var base: String = bases.pop_at(rng.randi_range(0, bases.size() - 1))
		var rarity: int = [1, 2, 3 if rng.randf() < 0.2 else 2][i]
		var it: Dictionary = items.sale_item(base, rarity, level)
		it.uid = "offer-%d-%d" % [code.hash(), i]
		it.affixes = Affixes.roll(items.BASES[base].slot, rarity, it.uid, null, true)
		out.append(it)
	return out


## Покупка: вещь получает собственный номер и уходит с прилавка.
static func buy(host, p: Dictionary, uid: String) -> String:
	var items: Node = host.get_node("/root/Items")
	var list := offers(items, p)
	for i in list.size():
		if list[i].uid != uid:
			continue
		var cost: int = items.shop_price(p, list[i], true)
		if int(p.coins) < cost:
			return "Не хватает денег: нужно %s" % items.format_coins(cost)
		var it: Dictionary = list[i].duplicate(true)
		it.uid = items.new_uid()
		if not host.eco.add_item(p, it):
			return "Сумка полна."
		p.coins -= cost
		list.remove_at(i)
		return "Куплено: %s" % items.display_name(it)
	return "Этот товар уже сменился."
