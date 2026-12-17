extends RefCounted
## Храним только ключи. Числа и правила определяет хост.
const DETAILS := {
	"frost": "Иней · +6% урона по замедленным",
	"venom": "Яд · +6% урона по отравленным",
	"blood": "Охота · +6% урона по кровоточащим",
	"break": "Пролом · +7% урона по оглушённым",
	"finish": "Добивание · +5% урона, если у врага меньше 35% здоровья",
	"opening": "Засада · +5% урона, если у врага больше 80% здоровья",
	"focus": "Точность · +2% к шансу крита умений",
	"harvest": "Жатва · +2 маны, ярости или энергии за убийство",
	"resolve": "Стойкость · +4% урона, если у тебя меньше 50% здоровья",
	"hunter": "Вызов · +3% урона по элите и боссам",
	"cast": "Чары · +3% урона умений",
	"edge": "Грань · +3% урона обычных атак",
}
const SIGNATURE := {
	"weapon": "Рваная рана · крит продлевает кровотечение на 1 с один раз",
	"head": "Оберег · 30% лишнего лечения умением в щит до 10% ОЗ",
	"body": "Отпор · парирование сокращает откат умений на 0,5 с",
	"feet": "Второе дыхание · убийство лечит 3% ОЗ раз в 2 с",
	"offhand": "Бастион · парирование даёт щит 4% ОЗ, до 12% ОЗ",
}


static func roll(slot: String, rarity: int, uid: String, saved = null) -> Array:
	var count := clampi(rarity, 0, 3)
	var result := []
	if count == 0 or not (SIGNATURE.has(slot) or slot in ["back", "neck"]):
		return result
	var pool := DETAILS.keys()
	if saved is Array:
		for key in saved:
			if key is String and key in pool:
				result.append(key)
				pool.erase(key)
				if result.size() == count:
					return result
	# Для старой вещи без списка результат одинаков в сумке, на рынке и в банке.
	var rng := RandomNumberGenerator.new()
	rng.seed = (slot + "/" + uid).hash()
	while result.size() < count:
		result.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return result


static func signature(item, slot: String, bases: Dictionary) -> bool:
	return item is Dictionary and int(item.get("rarity", 0)) >= 4 and SIGNATURE.has(slot) and not bases.get(item.get("base", ""), {}).get("relic", false)


static func describe(it: Dictionary, slot: String, bases: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	for key in it.get("affixes", []):
		if DETAILS.has(key):
			lines.append("◆ " + DETAILS[key])
	if signature(it, slot, bases):
		lines.append("★ " + SIGNATURE[slot])
	return lines


static func has_signature(host, p: Dictionary, slot: String) -> bool:
	var it = p.get("equip", {}).get(slot)
	return it is Dictionary and int(it.get("rarity", 0)) >= 4 and signature(it, slot, host.get_node("/root/Items").BASES)


static func stacks(p: Dictionary, key: String) -> int:
	var n := 0
	for it in p.get("equip", {}).values():
		if it is Dictionary and key in it.get("affixes", []):
			n += 1
	return n


static func damage(p: Dictionary, e: Dictionary, skill: bool, now: int) -> float:
	var hp := float(e.get("hp", 1)) / maxf(1.0, float(e.get("max_hp", 1)))
	var poison := false
	var bleed: bool = not e.get("wounds", []).is_empty()
	for dot in e.get("gift_dots", []):
		if dot.expiry > now:
			poison = poison or dot.key == "poison"
			bleed = bleed or dot.key in ["bleed", "bleed_stack"]
	var extra := 0.0
	for it in p.get("equip", {}).values():
		if not it is Dictionary:
			continue
		for key in it.get("affixes", []):
			match key:
				"frost" when int(e.get("slow_until", 0)) > now: extra += 0.06
				"venom" when poison: extra += 0.06
				"blood" when bleed: extra += 0.06
				"break" when int(e.get("stun_until", 0)) > now: extra += 0.07
				"finish" when hp < 0.35: extra += 0.05
				"opening" when hp > 0.8: extra += 0.05
				"resolve" when p.hp * 2 < p.max_hp: extra += 0.04
				"hunter" when e.get("elite", false) or e.get("kind") in ["warden", "golem"]: extra += 0.03
				"cast" when skill: extra += 0.03
				"edge" when not skill: extra += 0.03
	return extra


static func critical(host, p: Dictionary, e: Dictionary, now: int) -> void:
	if not has_signature(host, p, "weapon"):
		return
	for dot in e.get("gift_dots", []):
		if dot.key in ["bleed", "bleed_stack"] and dot.expiry > now and not dot.get("extended", false):
			dot.expiry += 1000
			dot.extended = true
	for wound in e.get("wounds", []):
		if now < wound.start + 3000:
			wound.ticks = 4


static func kill(host, pid: int) -> void:
	var p: Dictionary = host.players[pid]
	if p.hp <= 0:
		return
	var n := stacks(p, "harvest")
	if n > 0:
		host.skills.add_res(p, 2.0 * n)
	var now := Time.get_ticks_msec()
	if p.hp < p.max_hp and now >= int(p.get("_second_wind", 0)) and has_signature(host, p, "feet"):
		p._second_wind = now + 2000
		host.skills._heal(pid, maxi(1, floori(p.max_hp * 0.03)))


static func barrier(host, pid: int, amount: int, limit: float) -> void:
	var p: Dictionary = host.players[pid]
	var room := floori(p.max_hp * limit) - int(p.get("shield", 0))
	if room > 0 and amount > 0:
		host.gifts.shield(pid, mini(amount, room))


static func parry(host, pid: int, now: int) -> void:
	var p: Dictionary = host.players[pid]
	if has_signature(host, p, "offhand"):
		barrier(host, pid, floori(p.max_hp * 0.04), 0.12)
	if not has_signature(host, p, "body"):
		return
	var changed := false
	for id in host.get_node("/root/Rules").class_skills(p):
		if int(p.cds.get(id, 0)) > now:
			p.cds[id] = maxi(now, int(p.cds[id]) - 500)
			changed = true
	if changed:
		host._send_self(pid)
