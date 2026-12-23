extends Node
## Экономика на стороне хоста: кошелёк (медяки), стопки предметов, хранилище, торговка,
## зелья, доска заказов. Клиент шлёт h_eco(op, arg); хост проверяет, что игрок стоит рядом
## с нужным объектом, и меняет данные. Всё ценное решается только здесь.

const Stock := preload("res://scripts/shop_stock.gd")
const Guard := preload("res://scripts/item_guard.gd")
const NEAR := 72.0

var host        # host_logic.gd


func _near(p: Dictionary, kind: String) -> bool:
	for it in World.zones.get("interact", []):
		if it.kind == kind and p.pos.distance_to(Vector2(it.x, it.y)) <= NEAR:
			return true
	return false


## Положить предмет в сумку: монеты — в кошелёк, зелья — в стопку. false, если некуда.
func add_item(p: Dictionary, it: Dictionary) -> bool:
	if it.base == "coins":
		p.coins += int(it.get("count", 1))
		return true
	if Items.slot_of(it) == "material":                   # ресурсы — в мешок, если он не переполнен
		var weight := 0
		for amount in p.materials.values():
			weight += int(amount)
		if weight + int(it.count) <= host.professions.carry(p):
			p.materials[it.base] = int(p.materials.get(it.base, 0)) + int(it.count)
			return true
	if Items.is_stack(it):
		var cap: int = Items.BASES[it.base].stack
		for other in p.inv:
			if other.base == it.base and int(other.count) < cap:
				var move := mini(cap - int(other.count), int(it.count))
				other.count = int(other.count) + move
				it.count = int(it.count) - move
				if int(it.count) <= 0:
					return true
	if not Items.has_room(p, it):
		return false
	p.inv.append(it)
	return true


## Положить предмет именно в сумку (минуя мешок ресурсов).
func _to_bag(p: Dictionary, it: Dictionary) -> bool:
	if not Items.has_room(p, it):
		return false
	p.inv.append(it)
	return true


## Заказ засчитывается всем, кто сражается рядом, а не только добившему.
func on_kill(killer: int, kind: String, pos: Vector2) -> void:
	for pid in host.players:
		var at: Vector2 = host.players[pid].pos
		if pid == killer or (at.distance_to(pos) <= Rules.SHARE_XP_RADIUS and World.region_at(at) == World.region_at(pos)):
			_bounty(pid, kind)


func _bounty(pid: int, kind: String) -> void:
	var p: Dictionary = host.players[pid]
	var changed := false
	for b in Items.BOUNTIES:
		if b.kind == kind:
			p.bounties[b.id] = mini(int(b.need), int(p.bounties.get(b.id, 0)) + 1)
			changed = true
	if changed:
		host._send_self(pid)


func handle(op: String, arg: String) -> void:
	var id: int = host._sender()
	var p = host.players.get(id)
	if p == null or int(p.hp) <= 0 or int(p.trade) != 0:
		return
	var msg := ""
	match op:
		"deposit", "withdraw", "deposit_all":
			if not _near(p, "bank"):
				return
			msg = _bank(p, op, arg)
		"sell", "buy":
			if not _near(p, "shop"):
				return
			msg = Stock.buy(host, p, arg) if op == "buy" and arg.begins_with("offer-") else _shop(p, op, arg)
		"look":                                          # открыл лавку: свежий редкий товар
			if not _near(p, "shop"):
				return
		"sell_plain":
			if not _near(p, "shop"):
				return
			msg = _sell_plain(p)
		"sort":
			_sort(p)
		"buyback":
			if not _near(p, "shop"):
				return
			msg = Guard.buyback(host, p, arg)
		"lock":
			msg = Guard.toggle(host, p, arg)
		"toss":
			msg = Guard.toss(host, p, arg)
		"use":
			msg = _use(p, arg)
		"unpack":                                        # мешок ресурсов -> стопка в сумке (обмен, рынок, торговка)
			var n := mini(int(p.materials.get(arg, 0)), 99)
			if n > 0 and Items.BASES.has(arg):
				var it := Items.make(arg, 0, p.name, false)
				it.count = n
				p.materials[arg] = int(p.materials[arg]) - n
				if not _to_bag(p, it):
					p.materials[arg] = int(p.materials[arg]) + n
					msg = "Сумка полна."
		"pack":                                          # стопка из сумки -> обратно в мешок
			var i: int = host._find(p.inv, arg)
			if i >= 0 and Items.slot_of(p.inv[i]) == "material":
				var it: Dictionary = p.inv[i]
				p.inv.remove_at(i)
				p.materials[it.base] = int(p.materials.get(it.base, 0)) + int(it.count)
		"claim":
			if not _near(p, "board"):
				return
			msg = _claim(p, arg)
	host._send_self(id)
	if msg != "":
		host._to(id, "c_announce", [msg, Color(1, 0.84, 0.45)])


func _bank(p: Dictionary, op: String, uid: String) -> String:
	match op:
		"deposit":
			var i: int = host._find(p.inv, uid)
			if i < 0 or p.bank.size() >= Items.bank_capacity(p):
				return "Хранилище полно." if i >= 0 else ""
			p.bank.append(p.inv[i])
			p.inv.remove_at(i)
		"withdraw":
			var i: int = host._find(p.bank, uid)
			if i < 0:
				return ""
			var it: Dictionary = p.bank[i]
			if not add_item(p, it.duplicate()):
				return "Сумка полна."
			p.bank.remove_at(i)
		"deposit_all":
			var moved := 0
			for it in p.inv.duplicate():
				if it.base == "potion" or Items.is_trophy(it) or Guard.locked(it) or p.bank.size() >= Items.bank_capacity(p):
					continue
				p.bank.append(it)
				p.inv.erase(it)
				moved += 1
			return "В хранилище: %d предм." % moved if moved > 0 else ""
	return ""


## Простые вещи, которые не лучше надетых. Не больше, чем Мира придержит для выкупа: всё можно вернуть.
static func plain(p: Dictionary) -> Array:
	var out := []
	for it in p.inv:
		if Items.slot_of(it) in Items.SLOTS and int(it.rarity) == 0 and not it.get("shiny", false) and not Guard.locked(it) and not Rules.is_upgrade(p, it):
			out.append(it)
	return out.slice(0, Guard.BUYBACK)


func _sell_plain(p: Dictionary) -> String:
	var before := int(p.coins)
	var list := plain(p)
	for it in list:
		_shop(p, "sell", it.uid)
	return "Продано простых вещей: %d за %s. Любую можно выкупить." % [list.size(), Items.format_coins(int(p.coins) - before)] if not list.is_empty() else ""


## Порядок в сумке: зелья и свитки, оружие, броня, ресурсы; лучшее впереди.
func _sort(p: Dictionary) -> void:
	var order := ["use", "weapon", "offhand", "head", "body", "feet", "back", "neck"]
	var rank := func(it) -> Array:
		var at := order.find(Items.slot_of(it))
		return [at if at >= 0 else 99, -int(it.rarity), -int(it.get("lvl", 1)), str(it.base), str(it.uid)]
	p.inv.sort_custom(func(a, b): return rank.call(a) < rank.call(b))


func _shop(p: Dictionary, op: String, arg: String) -> String:
	if op == "sell":
		var i: int = host._find(p.inv, arg)
		if i < 0:
			return ""
		if Guard.locked(p.inv[i]):
			return Guard.refuse(p.inv[i])
		var price := Items.shop_price(p, p.inv[i], false)
		Guard.remember(p, p.inv[i], price)
		var name := Items.display_name(p.inv[i])
		p.inv.remove_at(i)
		p.coins += price
		return "Продано: %s за %s" % [name, Items.format_coins(price)]
	var special: bool = arg == "rare_shield" and host.gifts.has(p, "shop_extra")
	if arg not in Items.SHOP_STOCK and not special:
		return ""
	var it := Items.shop_item(arg, int(p.level))
	var cost := Items.shop_price(p, it, true)
	if int(p.coins) < cost:
		return "Не хватает денег: нужно %s" % Items.format_coins(cost)
	if not add_item(p, it):
		return "Сумка полна."
	p.coins -= cost
	return "Куплено: %s" % Items.display_name(it)


func _use(p: Dictionary, uid: String) -> String:
	var i: int = host._find(p.inv, uid)
	if i < 0:
		return ""
	var it: Dictionary = p.inv[i]
	if Items.BASES[it.base].has("map"):                         # карта местности: изучить и потратить
		var region := str(Items.BASES[it.base].map)
		if region in p.get("maps", []):
			return "Эту местность вы уже знаете."
		p.get_or_add("maps", []).append(region)
		it.count = int(it.count) - 1
		if it.count <= 0:
			p.inv.remove_at(i)
		return "Карта изучена: %s. Пути и лагеря зверей теперь на мини-карте." % World.regions.get(region, {}).get("name", region)
	if Items.BASES[it.base].has("teaches"):                      # рецепт реликвии: изучить и потратить
		var msg: String = preload("res://scripts/relics.gd").learn(host, host._sender(), str(Items.BASES[it.base].teaches))
		if msg == "":
			it.count = int(it.count) - 1
			if it.count <= 0:
				p.inv.remove_at(i)
		return msg
	if it.base in ["meal", "keeper_soup", "scroll", "book"]:
		it.count = int(it.count) - 1
		if it.count <= 0:
			p.inv.remove_at(i)
		return host.professions.consume(host._sender(), it)
	if not Items.BASES[it.base].has("heal"):
		return ""
	if Rules.Gifts.has_flag(p, "no_heal"):
		return "Дар не позволяет пить зелья."
	if int(p.hp) >= int(p.max_hp) and not Rules.Gifts.has_flag(p, "overheal_shield"):
		return "Здоровье и так полное."
	host.skills._heal(host._sender(), int(Items.BASES[it.base].heal))
	it.count = int(it.count) - 1
	if int(it.count) <= 0:
		p.inv.remove_at(i)
	return ""


func _claim(p: Dictionary, bid: String) -> String:
	for b in Items.BOUNTIES:
		if b.id == bid and int(p.bounties.get(bid, 0)) >= int(b.need):
			p.bounties[bid] = 0
			var pay: int = preload("res://scripts/deeds.gd").bounty(p, b)
			p.coins += pay
			var xp: int = preload("res://scripts/progress.gd").bounty_xp(b, int(p.level))
			host.skills.give_xp(host._sender(), xp)
			return "Заказ «%s» выполнен: +%s, +%d опыта" % [b.title, Items.format_coins(pay), xp]
	return ""
