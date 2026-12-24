extends RefCounted
## Навыки добычи: у каждого инструмента свой. Растут от работы и открывают ковку следующего инструмента.
## Простой источник учит только до потолка, дальше нужен источник получше, а за ним новый инструмент и новые земли.

const GatherTools := preload("res://scripts/gather_tools.gd")
const OF := {"pick": "mining", "axe": "logging", "knife": "skinning", "rod": "fishing", "sickle": "herbs"}
const NAMES := {"mining": "Горное дело", "logging": "Рубка леса", "skinning": "Свежевание", "fishing": "Рыбалка", "herbs": "Сбор трав"}
const GATE := {2: 5, 3: 12, 4: 20, 5: 30}         # тир инструмента -> навык, без которого Горн не возьмётся
const CAP := {1: 8, 2: 16, 3: 26, 4: 40, 5: 50}   # тир источника -> до какого уровня он учит
const GAPS := {"fish": [3, 4, 5], "cloth": [3, 5]}   # таких источников в мире нет: за них учит прежний, если инструмент уже лучше
const WORK := 10


## Сколько всего опыта нужно на уровень: на каждый следующий на одну удачную добычу больше.
static func total(level: int) -> int:
	return WORK * (2 * (level - 1) + level * (level - 1) / 2)


## Уровень только по опыту, без поблажки за готовый инструмент: от него быстрее работа и чаще двойная добыча.
static func earned(p: Dictionary, tool: String) -> int:
	var xp := float(p.get("professions", {}).get(OF[tool], 0.0))
	var level := 1
	while level < CAP[5] and xp >= total(level + 1):
		level += 1
	return level


## У кого инструмент уже выкован, тот владеет им не хуже, чем нужно для ковки (старые сохранения).
static func level(p: Dictionary, tool: String) -> int:
	return maxi(earned(p, tool), int(GATE.get(GatherTools.tier(p, tool), 1)))


## Доля пути до следующего уровня.
static func share(p: Dictionary, tool: String) -> float:
	var now := level(p, tool)
	if now >= CAP[5]:
		return 1.0
	var xp := float(p.get("professions", {}).get(OF[tool], 0.0))
	return clampf((xp - total(now)) / (total(now + 1) - total(now)), 0.0, 1.0)


## Навык для ковки следующего инструмента; 0 — лучше уже некуда.
static func gate(p: Dictionary, tool: String) -> int:
	return int(GATE.get(GatherTools.tier(p, tool) + 1, 0))


static func ready(p: Dictionary, tool: String) -> bool:
	return level(p, tool) >= gate(p, tool)


static func cap(p: Dictionary, kind: String, tier: int) -> int:
	var own := GatherTools.tier(p, GatherTools.FOR_KIND[kind])
	var t := clampi(tier, 1, GatherTools.MAX_TIER)
	while t < own and t + 1 in GAPS.get(kind, []):
		t += 1
	return CAP[t]


## Хост: добыча засчитана. Возвращает слова для героя.
static func train(host, pid: int, kind: String, tier: int) -> String:
	var p: Dictionary = host.players[pid]
	var tool: String = GatherTools.FOR_KIND[kind]
	var skill: String = OF[tool]
	var was := level(p, tool)
	if was >= cap(p, kind, tier):
		return "" if was >= CAP[5] else " · здесь уже нечему учиться, ищи добычу посложнее"
	p.professions[skill] = maxf(float(p.professions.get(skill, 0.0)), total(was))
	host.professions.gain_xp(pid, skill, WORK)
	var now := level(p, tool)
	if now > was:
		var news := "%s: уровень %d." % [NAMES[skill], now]
		var need := gate(p, tool)
		if was < need and now >= need:
			news += " Горн теперь возьмётся за новый инструмент: %s." % GatherTools.name_of(tool, GatherTools.tier(p, tool) + 1)
		host._to(pid, "c_announce", [news, Color(1.0, 0.85, 0.4)])
	return " · %s, ур. %d" % [NAMES[skill].to_lower(), now]


## Слова под курсором: что за инструмент, чему учит, что дальше.
static func words(p: Dictionary, tool: String) -> String:
	var out := "%s\n%s: уровень %d из %d" % [GatherTools.title(p, tool), NAMES[OF[tool]], level(p, tool), CAP[5]]
	var need := gate(p, tool)
	if need > 0:
		out += "\nДальше: %s. Нужен навык %d, куёт Горн." % [GatherTools.name_of(tool, GatherTools.tier(p, tool) + 1), need]
	return out + "\nИзнос %.0f из 10" % GatherTools.wear(p, tool)
