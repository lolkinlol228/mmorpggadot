extends "res://scripts/riddle_base.gd"
## Хост: вехи героя — когда о них узнают, как их выбирают и смена набора умений. Данные — feats.gd.

const Feats := preload("res://scripts/feats.gd")
const Questions := preload("res://scripts/town_questions.gd")
const Guard := preload("res://scripts/item_guard.gd")
const Charms := preload("res://scripts/charms.gd")
const CALM := 5000                   # мс без боя, чтобы поменять набор

var look_at := {}                    # герой -> когда снова проверить его вехи и подарок


func handle(pid: int, what: String, i: int) -> void:
	match what:
		"habit", "wake", "path", "sixth": _choose(pid, what, i)
		"charm": _charm(pid, i)
		"favour": _favour(pid, i)
		"skillset": _swap(pid)
		"recall": preload("res://scripts/memory_host.gd").recall(host, pid, i)


## Герой жив, стоит рядом с этим жителем, и тот ждёт именно этого решения.
func _asked(p: Dictionary, what: String, who: String) -> bool:
	return int(p.hp) > 0 and Feats.due(who, p.get("firsts", [])) == what and Questions.places(who).any(func(at): return p.pos.distance_to(at) <= Questions.NEAR)


func _choose(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	var firsts: Array = p.get_or_add("firsts", [])
	if not _asked(p, what, Feats.WHO[what]) or (what == "sixth" and not Feats.ready(Feats.SIXTH, p)):
		return
	var ways: Array = Feats.row(what, p).ways
	if i < 0 or i >= ways.size():
		return
	var key: String = ways[i][0]
	if what != "wake":
		p.gift_state[what] = key
		firsts.append(key)
		Story.show(host, pid, "feat:" + what)
		host._all("c_title", [pid, Feats.Paths.title(p)])
	else:
		if i < ways.size() - 1:
			p.gifts.append(Feats.gifts(p)[i])
		Story.show(host, pid, key)
	host._send_self(pid)


## Свёртки у Горна: герой берёт один, i — номер оберега в Charms.LIST. Без места в сумке ничего не записано, можно вернуться.
func _charm(pid: int, i: int) -> void:
	var p: Dictionary = host.players[pid]
	if int(p.get("trade", 0)) != 0 or not _asked(p, "charm", Feats.WHO.charm):
		return
	if i < 0 or i >= Charms.LIST.size() or Charms.LIST.keys()[i] not in Charms.offers(p):
		return
	var id: String = Charms.LIST.keys()[i]
	var it := _thing(p, id)
	if not _owns(p, it.base):
		if not Items.has_room(p, it):
			tell(pid, "Сумка полна. Освободи место, свёртки подождут.")
			return
		p.inv.append(it)
	p.gift_state.charm = "feat:charm:" + id
	p.firsts.append(p.gift_state.charm)
	Story.show(host, pid, "feat:charm")
	host._send_self(pid)


## Просьба того, кто подарил: 0 — помочь материалами, 1 — отказать.
func _favour(pid: int, i: int) -> void:
	var p: Dictionary = host.players[pid]
	var id := Charms.asks(p.get("firsts", []))
	if id == "" or i < 0 or i > 1 or not _asked(p, "favour", Charms.LIST[id].who):
		return
	if i == 0:
		var ask: Dictionary = Charms.LIST[id].ask
		var need := {}
		for m in ask:
			if int(p.materials.get(m, 0)) < int(ask[m]):
				need[m] = int(ask[m]) - int(p.materials.get(m, 0))
		if not need.is_empty():
			tell(pid, "Не хватает: %s." % Feats.stuff(need))
			return
		for m in ask:
			p.materials[m] = int(p.materials[m]) - int(ask[m])
	p.gift_state.charm = "feat:charm:%s:%s" % [id, ["help", "free"][i]]
	Story.show(host, pid, p.gift_state.charm)
	host._send_self(pid)


func _thing(p: Dictionary, id: String) -> Dictionary:
	var it := Items.make(Charms.base(id), 3, "", false)
	Guard.fit(it, Feats.level_of(p))
	return it


func _owns(p: Dictionary, base: String) -> bool:
	return (p.inv + p.bank + p.equip.values()).any(func(it): return it is Dictionary and it.get("base", "") == base)


## Подарок нельзя потерять: если вещи нигде нет, она молча возвращается в сумку, как только есть место.
func _lost(pid: int, p: Dictionary) -> void:
	var id := Charms.of(p)
	if id == "" or int(p.get("trade", 0)) != 0 or _owns(p, Charms.base(id)):
		return
	var it := _thing(p, id)
	if Items.has_room(p, it):
		p.inv.append(it)
		host._send_self(pid)


func _swap(pid: int) -> void:
	var p: Dictionary = host.players[pid]
	if int(p.hp) <= 0 or Feats.level_of(p) < Feats.SETS:
		return
	if Time.get_ticks_msec() - maxi(int(p.get("hurt_at", -CALM)), int(p.get("atk_at", -CALM))) < CALM:
		tell(pid, "Не до ремней: сначала закончи бой.")
		return
	var before: Array = Rules.class_skills(p)
	Feats.swap(p)
	for id in Rules.class_skills(p):                              # новое умение начинает с перезарядки, как при замене
		if id not in before:
			p.cds[id] = maxi(int(p.cds.get(id, 0)), Time.get_ticks_msec() + int(Rules.skill_cooldown(p, id, host.gifts.mod(pid, "cd")) * 1000.0))
	tell(pid, "Набор умений сменён.", GOLD)
	host._send_self(pid)


## Вести приходят в городе: сначала сама веха, потом то, чем обернулся выбор.
func tick(t: int) -> void:
	var next_at: Dictionary = host.land.riddles.deeds.next_at      # одна очередь с последствиями решений
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if not p.has("hp") or t < int(look_at.get(pid, 0)):
			continue
		look_at[pid] = t + 1000
		_lost(pid, p)
		if int(p.hp) <= 0 or Feats.level_of(p) < Feats.HABIT or World.region_at(p.pos) not in ["town", "cross"] or t < int(next_at.get(pid, 0)):
			continue
		var firsts: Array = p.get("firsts", [])
		var key := ""
		for level in Feats.MARKS:
			if key == "" and Feats.MARKS[level] not in firsts and Feats.ready(level, p):
				key = Feats.MARKS[level]
		if key == "":
			key = Feats.echo(firsts)
		if key != "" and Story.show(host, pid, key):
			next_at[pid] = t + 45000
			host._send_self(pid)
