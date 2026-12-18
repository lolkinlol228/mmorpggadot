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
	"echo": "Эхо · +45% удара: каждый 5-й обычный удар повторяется",
	"patience": "Терпение · +18% урона, если 3 с не получал урона",
	"tailwind": "Попутный ветер · +25% к бегу и +15% урона на 3 с после парирования",
	"spark": "Искра · +60% удара: крит оставляет искру, она жжёт врагов рядом",
}
## Редкость свойства — по тому, как часто оно работает и насколько необычно:
## 0 — обычное, только при условии; 1 — редкое, работает почти всегда; 2 — уникальное, своё поведение.
const TIER := {"frost": 0, "venom": 0, "blood": 0, "break": 0, "finish": 0, "opening": 0, "resolve": 0,
	"focus": 1, "harvest": 1, "hunter": 1, "cast": 1, "edge": 1,
	"echo": 2, "patience": 2, "tailwind": 2, "spark": 2}
const TIER_NAMES := ["Обычное", "Редкое", "Уникальное"]
const TIER_COLORS := [Color(0.82, 0.82, 0.86), Color(0.45, 0.72, 1.0), Color(1.0, 0.62, 0.95)]
const CHANCE := [0.70, 0.25, 0.05]       # доля каждой редкости среди новых свойств
const UNIQUE_FROM := 2                   # уникальное бывает на вещах от «Редкой»
const PRICE := [0.0, 0.2, 1.0]           # прибавка к цене вещи за каждое свойство
## Старые вещи без списка свойств собираются из прежних двенадцати, чтобы не поменяться после обновления.
const LEGACY := ["frost", "venom", "blood", "break", "finish", "opening", "focus", "harvest", "resolve", "hunter", "cast", "edge"]
const ECHO_EVERY := 5
const ECHO_POWER := 0.45
const PATIENCE := 3000
const SPARK_POWER := 0.6
const SPARK_GAP := 1200
const SIGNATURE := {
	"weapon": "Рваная рана · крит продлевает кровотечение на 1 с один раз",
	"head": "Оберег · 30% лишнего лечения умением в щит до 10% ОЗ",
	"body": "Отпор · парирование сокращает откат умений на 0,5 с",
	"feet": "Второе дыхание · убийство лечит 3% ОЗ раз в 2 с",
	"offhand": "Бастион · парирование даёт щит 4% ОЗ, до 12% ОЗ",
}


## fresh — новая вещь: свойства выпадают по редкости. Иначе список берётся из сохранения,
## а недостающее досыпается по-старому, чтобы старая вещь не поменялась.
static func roll(slot: String, rarity: int, uid: String, saved = null, fresh := false) -> Array:
	var count := clampi(rarity, 0, 3)
	var result := []
	if count == 0 or not (SIGNATURE.has(slot) or slot in ["back", "neck"]):
		return result
	if saved is Array:
		for key in saved:
			if key is String and DETAILS.has(key) and key not in result and (TIER[key] < 2 or (rarity >= UNIQUE_FROM and not _unique(result))):
				result.append(key)
				if result.size() == count:
					return result
	# Для старой вещи без списка результат одинаков в сумке, на рынке и в банке.
	var rng := RandomNumberGenerator.new()
	rng.seed = (slot + "/" + uid).hash()
	if not fresh:
		var pool := LEGACY.filter(func(k): return k not in result)
		while result.size() < count:
			result.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		return result
	while result.size() < count:
		var r := rng.randf()
		var tier := 2 if r < CHANCE[2] and rarity >= UNIQUE_FROM and not _unique(result) else (1 if r < CHANCE[2] + CHANCE[1] else 0)
		var pool := TIER.keys().filter(func(k): return TIER[k] == tier and k not in result)
		result.append(pool[rng.randi_range(0, pool.size() - 1)])
	return result


static func _unique(keys: Array) -> bool:
	return keys.any(func(k): return TIER.get(k, 0) == 2)


## Во сколько раз дороже вещь из-за её свойств.
static func value_mult(it: Dictionary) -> float:
	var add := 0.0
	for key in it.get("affixes", []):
		add += PRICE[TIER.get(key, 0)]
	return 1.0 + add


## Перековка: уникальное не уходит и не выбирается; новое — той же редкости или проще.
## Вернуть прежнее свойство (кнопка «Вернуть») можно всегда.
static func can_swap(it: Dictionary, old: String, fresh: String) -> bool:
	if not DETAILS.has(old) or not DETAILS.has(fresh) or old not in it.get("affixes", []) or fresh in it.get("affixes", []):
		return false
	if it.get("was", []) == [fresh, old]:
		return true
	return TIER[old] < 2 and TIER[fresh] <= TIER[old]


## Уникальное свойство на любой надетой вещи. Две вещи с одним уникальным работают как одна.
static func has(p: Dictionary, key: String) -> bool:
	return stacks(p, key) > 0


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
	if has(p, "patience") and now - int(p.get("hurt_at", 0)) >= PATIENCE:
		extra += 0.18
	if has(p, "tailwind") and now < int(p.get("_tailwind_until", 0)):
		extra += 0.15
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
				"hunter" when e.get("elite", false) or e.get("kind") in preload("res://scripts/boss_kinds.gd").FULL: extra += 0.03
				"cast" when skill: extra += 0.03
				"edge" when not skill: extra += 0.03
	return extra


static func critical(host, p: Dictionary, e: Dictionary, now: int) -> void:
	if has(p, "spark") and now >= int(p.get("_spark_at", 0)):
		p._spark_at = now + SPARK_GAP
		p.get_or_add("_sparks", []).append([now + 400, e.pos])
		host._all("c_world_pulse", [e.pos, 26.0, Color(1.0, 0.62, 0.25)])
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
	if has(p, "tailwind"):
		p._tailwind_until = now + 3000
		if host.gifts.buff_value(p, "speed") <= 0.25:
			host.gifts.buff(p, "speed", 0.25, 3.0)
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

## Обычный удар: каждый пятый с «Эхом» повторится чуть позже.
static func swing(p: Dictionary, dir: Vector2, st: Array, ranged: bool, look: String, now: int) -> void:
	if not has(p, "echo"):
		return
	p._echo_n = int(p.get("_echo_n", 0)) + 1
	if int(p._echo_n) % ECHO_EVERY == 0:
		p._echo = [now + 220, dir, st.duplicate(), ranged, look]


## Отложенное: повтор «Эха» и искры. Мёртвый или ушедший в другую местность герой их теряет.
static func tick(host, pid: int) -> void:
	var p: Dictionary = host.players[pid]
	var now := Time.get_ticks_msec()
	if int(p.hp) <= 0:
		p.erase("_echo")
		p.erase("_sparks")
		return
	if p.has("_echo") and now >= int(p._echo[0]):
		var e: Array = p._echo
		p.erase("_echo")
		var st: Array = e[2]
		if e[3]:
			host.skills.bolt(pid, e[1], float(st[4]), float(st[1]) * ECHO_POWER, 0.0, float(st[3]), e[4], {})
		else:
			host.skills.strike(pid, p.pos + e[1] * float(st[4]), float(st[2]), float(st[1]) * ECHO_POWER, float(st[3]), {})
		host._all("c_world_pulse", [p.pos + e[1] * 20.0, 18.0, TIER_COLORS[2]])
	for s in p.get("_sparks", []).duplicate():
		if now >= int(s[0]):
			p._sparks.erase(s)
			if host.get_node("/root/World").region_at(s[1]) == host.get_node("/root/World").region_at(p.pos):
				host.skills.strike(pid, s[1], 30.0, SPARK_POWER, 0.0, {})
