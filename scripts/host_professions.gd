extends RefCounted
## Добыча, инструменты, ремёсла и расходники. Все сделки выполняет хост.

const Gifts := preload("res://scripts/gifts.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
const GatherTools := preload("res://scripts/gather_tools.gd")
const Skill := preload("res://scripts/gather_skill.gd")
const Tiers := preload("res://scripts/craft_tiers.gd")
const GearWork := preload("res://scripts/gear_work.gd")
const Guard := preload("res://scripts/item_guard.gd")
const Progress := preload("res://scripts/progress.gd")
const NAMES := {"ore": "Железная руда", "coal": "Уголь", "ingot": "Железный слиток", "silver": "Серебряный слиток", "wood": "Берёзовая древесина", "cloth": "Льняное волокно", "hide": "Шкура", "fish": "Рыба", "herb": "Травы",
	"rich_ore": "Серебряная руда", "oak": "Дубовая древесина", "rich_wood": "Сосновая древесина", "rich_cloth": "Тонкий шёлк", "rich_hide": "Крепкая шкура",
	"moon_trout": "Лунная форель", "rich_fish": "Крупная рыба", "rich_herb": "Редкие травы", "gem": "Самоцвет", "ancient_wood": "Древняя древесина",
	"moon_silk": "Лунный шёлк", "prime_hide": "Отборная шкура", "star_iron": "Звёздное железо",
	"cobalt_ore":"Кобальтовая руда", "cobalt": "Кобальтовый слиток", "linen": "Льняная ткань", "silk": "Шёлковая ткань", "moon_weave": "Лунная ткань", "ironwood":"Железная древесина", "frostleaf":"Морозник", "moonflower":"Луноцвет", "bog_iron": "Болотное железо", "thick_hide":"Толстая медвежья шкура",
	"guild_bronze": "Гильдейская бронза", "bog_oak": "Морёный дуб", "sailcloth": "Парусная ткань", "griffin_hide": "Шкура грифона"}
const RECIPES := {
	"keeper_soup": ["cook", "moon_trout", 1],
	"frost_potion":["cook","frostleaf",3], "moon_potion":["cook","moonflower",3],
	"sword": ["smith", "ingot", 2], "shield": ["smith", "ingot", 2], "robe": ["tailor", "linen", 3],
	"jerkin": ["tanner", "hide", 3], "staff": ["carpenter", "wood", 3], "meal": ["cook", "fish", 2],
	"axe": ["smith", "ingot", 3], "hammer": ["smith", "ingot", 3], "dagger": ["smith", "ingot", 2],
	"armor": ["smith", "ingot", 4], "helm": ["smith", "ingot", 2], "bow": ["carpenter", "wood", 3], "wand": ["carpenter", "wood", 2],
	"hood": ["tailor", "linen", 2], "boots": ["tanner", "hide", 2],
	"scroll": ["scribe", "herb", 2], "book": ["scribe", "cloth", 3]
}
# Картограф Лина (у колодца в городе) рисует карты местности на заказ: монеты + материалы для пергамента и красок.
const CARTOGRAPHER := Vector2(910, 988)
const MAP_ORDERS := {"foundry": {"coins": 280, "mats": {"ingot": 6, "gem": 2}},
	"sky": {"coins": 260, "mats": {"rich_hide": 3, "gem": 2}},
	"sunken": {"coins": 220, "mats": {"rich_hide": 3, "gem": 2}},
	"sands": {"coins": 190, "mats": {"rich_hide": 3, "gem": 1}},
	"tract": {"coins": 160, "mats": {"rich_hide": 2, "ingot": 2}},
	"swamp": {"coins": 140, "mats": {"rich_cloth": 2, "herb": 2}},
	"mine": {"coins":90,"mats":{"rich_cloth":1,"coal":2}},
	"highlands": {"coins":90,"mats":{"rich_cloth":1,"coal":2}},
	"meadow": {"coins": 15, "mats": {"cloth": 1}}, "burnt": {"coins": 25, "mats": {"cloth": 1, "coal": 1}}, "forest": {"coins": 45, "mats": {"cloth": 2, "hide": 1}},
	"cave": {"coins": 90, "mats": {"rich_cloth": 1, "herb": 2}}, "arena": {"coins": 90, "mats": {"rich_cloth": 1, "coal": 2}}}
const PROFESSIONS := {"mining": "Горное дело", "smith": "Кузнечное дело", "tailor": "Ткачество",
	"tanner": "Кожевничество", "carpenter": "Плотницкое дело", "cook": "Кулинария", "scribe": "Письмо",
	"logging": "Рубка леса", "skinning": "Свежевание", "fishing": "Рыбалка", "herbs": "Сбор трав"}
const MAX_WEAR := 10.0
const BASE_CARRY := 150
const RESPAWN_MS := 25000
const SMELT := {"ore": 2, "coal": 1}      # плавильня Горна: 2 куска руды + уголь → 1 слиток
const GEM_CHANCE := 0.08            # самоцвет из жилы второго уровня и выше
const SMELT_SILVER := {"rich_ore": 2, "coal": 1}   # серебряная руда (глубокие жилы, железная кирка) → серебряный слиток
const SMELTS := {"smelt": ["ingot", SMELT, 6], "smelt_silver": ["silver", SMELT_SILVER, 10], "smelt_cobalt": ["cobalt", {"cobalt_ore": 2, "coal": 1}, 14],
	"weave": ["linen", {"cloth": 2}, 5], "weave_silk": ["silk", {"rich_cloth": 2}, 9], "weave_moon": ["moon_weave", {"moon_silk": 1, "linen": 1}, 14]}   # что выходит, что уходит, опыт ремесла
const AT_WORK := {"smelter": ["smith", "На слиток нужно: %s.", "Печь гудит, руда пошла. Слитков: %d.", "Руда или уголь закончились."],
	"loom": ["tailor", "На ткань нужно: %s.", "Станок застучал. Отрезов: %d.", "Нитки закончились."]}
const SMELT_TIME := 1.8             # один слиток; следующий начинается сам, пока есть руда и уголь
const NODE_RESPAWN_MS := {"ore": 60000, "coal": 60000, "wood": 75000, "cloth": 40000, "herb": 45000}   # жилы, деревья, ростки

var host
var spots: Array = []
var ready_at := {}
var carcasses := {}


## Готовит общие для мира точки ресурсов.
func setup() -> void:
	spots = Sites.spots(World)


## Валидирует команду, владельца и расстояние перед выполнением действия.
func handle(pid: int, op: String, arg: String) -> void:
	var p: Dictionary = host.players[pid]
	var message := ""
	if op == "spot" and arg.is_valid_int():
		var i := int(arg)
		if i >= 0 and i < spots.size() and near(p, spots[i]):
			message = use_spot(pid, spots[i])
	elif op == "node" and World.nodes.has(arg):
		var n: Dictionary = World.nodes[arg]
		if p.pos.distance_to(Vector2(n.x, n.y)) <= 48.0:
			message = start_gather(pid, str(n.res), "n:" + arg, int(n.tier), Vector2(n.x, n.y))
	elif op == "field":
		message = field(pid)
	elif op == "map" and p.pos.distance_to(CARTOGRAPHER) <= 80.0:
		message = order_map(pid, arg)
	elif op in ["forge", "make", "repair", "salvage", "transmute", "relic", "smith"] and near_station(p, arg if op == "make" else ""):
		match op:
			"smith": message = GearWork.apply(host, pid, arg)
			"forge":
				message = preload("res://scripts/weapon_forge.gd").apply(p, Items.style_of(p.equip.get("weapon")), arg)
				host._all("c_equip", [pid, p.equip.duplicate(true)])
			"relic": message = preload("res://scripts/relics.gd").craft(host, pid, arg)
			"make": message = craft(pid, arg)
			"repair":
				if p.coins >= 12 and GatherTools.worn_any(p):
					p.coins -= 12
					for t in GatherTools.TOOLS:
						p.tools["wear_" + t] = 0.0
					message = "Инструменты восстановлены."
			"salvage": message = salvage(pid, arg) if arg != "*" else salvage_all(pid)
			"transmute": message = transmute(pid, arg)
	if message != "":
		host._to(pid, "c_announce", [message, Color(0.95, 0.82, 0.54)])
		host._send_self(pid)


## Проверяет, что точка доступна игроку.
func near(p: Dictionary, spot: Dictionary) -> bool:
	return p.pos.distance_to(Vector2(spot.x, spot.y)) <= 64.0


## Сколько слитков можно выплавить из того, что в сумке.
static func smelt_max(p: Dictionary, key := "smelt") -> int:
	var n := 99
	var table: Dictionary = SMELTS[key][1]
	for m in table:
		n = mini(n, int(p.get("materials", {}).get(m, 0)) / int(table[m]))
	return n


## Выработанные точки добычи и сколько им осталось — для героя, который только вошёл в мир.
func node_states() -> Dictionary:
	var out := {}
	var now: int = host.gifts.now()
	for id in ready_at:
		if str(id).begins_with("n:") and int(ready_at[id]) > now:
			out[str(id).trim_prefix("n:")] = [(int(ready_at[id]) - now) / 1000.0, Vector2.ZERO]
	for id in World.nodes:                                 # жилы — с текущим (случайным) местом
		if host.veins.is_vein(id):
			var left: float = out.get(id, [0.0])[0]
			out[id] = [left, Vector2(World.nodes[id].x, World.nodes[id].y)]
	return out


## Особое место по действию (мастерская, рыбалка…) — для тестов и автотестов.
func spot_of(action: String) -> Dictionary:
	for s in spots:
		if s.action == action:
			return s
	return {}


## Где делают вещь: слитки в печи, ткань и одежду из неё на станке, остальное у Горна.
static func station(key: String) -> String:
	if key.begins_with("weave") or str(RECIPES.get(key, [""])[0]) == "tailor":
		return "loom"
	return "smelter" if SMELTS.has(key) else "workshop"


## Плавить можно и от верстака, до печи там два шага.
func near_station(p: Dictionary, request: String) -> bool:
	if station(request.get_slice(":", 0)) == "loom":
		return near(p, spot_of("loom"))
	return near_workshop(p)


## Проверяет расстояние до мастерской.
func near_workshop(p: Dictionary) -> bool:
	return spots.any(func(spot): return spot.action in ["workshop", "smelter"] and near(p, spot))


## Направляет запрос к добыче, тайнику или переходу.
func use_spot(pid: int, spot: Dictionary) -> String:
	var p: Dictionary = host.players[pid]
	match str(spot.action):
		"chest":
			if int(ready_at.get(spot.id, 0)) > host.gifts.now():
				return "Тайник пуст."
			ready_at[spot.id] = host.gifts.now() + 90000
			var reward := roundi(45 * host.gifts.factor(pid, "chest_coin"))
			p.coins += reward
			return "В тайнике: %s" % Items.format_coins(reward)
		"cave":
			host.talents.travel(pid, Sites.CAVE_ENTER)
			p.gift_dungeon_revived = false
			return "Вы вошли в Пещеру эха."
		"exit":
			host.talents.travel(pid, Sites.CAVE_OUT)
			return "Вы вышли из пещеры."
		"camp":
			p.visited.east = true
			return "Поселение открыто: Пристань."
		"spring":                                          # Родник на лугах: полное здоровье раз в минуту
			if host.gifts.now() < int(p.get("spring_at", 0)):
				return "Родник ещё не набрал силу (%d с)." % ceili((int(p.spring_at) - host.gifts.now()) / 1000.0)
			p.spring_at = host.gifts.now() + 60000
			p.hp = p.max_hp
			host._all("c_hp", [pid, p.hp, p.max_hp, 0])
			host._all("c_world_pulse", [p.pos, 40.0, Color(0.5, 0.85, 1.0)])
			return "Холодная вода родника вернула силы."
		"shrine":                                          # Камень удачи в лесу: +20% урона на минуту
			if host.gifts.now() < int(p.get("shrine_at", 0)):
				return "Камень молчит. Вернись позже (%d с)." % ceili((int(p.shrine_at) - host.gifts.now()) / 1000.0)
			p.shrine_at = host.gifts.now() + 300000
			host.gifts.buff(p, "dmg", 0.2, 60.0)
			host._all("c_world_pulse", [p.pos, 46.0, Color(1.0, 0.85, 0.4)])
			return "Камень удачи потеплел под ладонью: урон +20% на минуту."
		"herb":
			if not host.gifts.has(p, "herbs"):
				return "Для сбора этих трав нужен дар травника."
	if spot.action in ["workshop", "smelter", "loom"]:
		return ""
	return start_gather(pid, str(spot.action), str(spot.id), int(spot.tier), Vector2(spot.x, spot.y))


## Разделывает ближайшую тушу, оставленную волком.
func field(pid: int) -> String:
	var p: Dictionary = host.players[pid]
	for id in carcasses.keys():
		var corpse: Dictionary = carcasses[id]
		if corpse.pos.distance_to(p.pos) <= 64.0:
			return start_gather(pid, "hide", id, int(corpse.tier), corpse.pos)
	return ""


## Создаёт временную точку разделки и показывает её игрокам.
func add_carcass(eid: int, e: Dictionary) -> void:
	var id := "hide_%s_%d" % [e.kind, eid]                 # вид зверя в id — клиент рисует нужную тушу
	var tier := 1
	if e.kind == "bear" and int(e.get("level", 1)) >= 10:
		tier = 4 if e.has("leader") else 3
	elif e.get("elite", false) or e.kind == "bear":
		tier = 2
	carcasses[id] = {"pos": e.pos, "tier": tier, "until": host.gifts.now() + 35000}
	if e.kind == "griffin":
		carcasses[id].merge({"pos": ashore(e), "tier": 4, "yield_base": "griffin_hide"}, true)
	host._all("c_adventure_mark", [id, carcasses[id].pos, true])


## Грифон гибнет и над пустотой: туша ложится на ближний к его гнезду край острова.
static func ashore(e: Dictionary) -> Vector2:
	var Sky := preload("res://scripts/sky.gd")
	var at: Vector2 = e.pos
	var home: Vector2 = e.get("home", at)
	while Sky.inside(at) and not Sky.solid(at) and at != home:
		at = at.move_toward(home, 8.0)
	return at


## Удаляет исчезнувшие туши и завершает принятые операции.
func update() -> void:
	var now: int = host.gifts.now()
	for id in carcasses.keys():
		if now >= int(carcasses[id].until):
			remove_carcass(id)
	for pid in host.players.keys():
		var p: Dictionary = host.players[pid]
		var job: Dictionary = p.get("work", {})
		if job.is_empty():
			continue
		if p.hp <= 0 or p.pos.distance_to(job.pos) > 45.0 or int(p.get("hurt_at", 0)) > int(job.started):
			stop_work(pid)
			host._to(pid, "c_announce", ["Работа прервана.", Color.ORANGE])
		elif now >= int(job.done):
			stop_work(pid)
			var message := finish_craft(pid, job.key, job.material) if job.kind == "craft" else finish_gather(pid, job)
			host._to(pid, "c_announce", [message, Color.WHEAT])
			host._send_self(pid)


func remove_carcass(id: String) -> void:
	carcasses.erase(id)
	host._all("c_adventure_mark", [id, Vector2.ZERO, false])


## Резервирует время работы без списания инструментов и материалов.
func begin(pid: int, job: Dictionary, duration: float) -> void:
	var p: Dictionary = host.players[pid]
	job.started = host.gifts.now()
	job.done = int(job.started) + roundi(duration * 1000.0)
	job.pos = p.pos
	p.work = job
	var kind: String = str(job.kind)
	var at: Vector2 = job.get("source_pos", Vector2.ZERO)
	if kind == "craft":
		for spot in spots:
			if spot.action == station(job.key):
				at = Vector2(spot.x, spot.y)
	var tool_tier := 2 if kind == "craft" else GatherTools.tier(p, str(GatherTools.FOR_KIND.get(kind, "pick")))
	host._all("c_work", [pid, "weave" if kind == "craft" and station(job.key) == "loom" else kind, duration, at, tool_tier])


## Работа закончилась или прервана — анимация у всех гаснет.
func stop_work(pid: int) -> void:
	var p: Dictionary = host.players.get(pid, {})
	if p.has("work"):
		p.erase("work")
		host._all("c_work", [pid, "", 0.0, Vector2.ZERO, 1])


func _smelt(pid: int, key: String, count: int) -> void:
	begin(pid, {"kind": "craft", "key": key, "material": str(count)}, SMELT_TIME / maxf(0.1, host.gifts.factor(pid, "craft_speed")))


## Что герой уже делает и сколько осталось — вместо непонятного «завершите работу».
func busy(p: Dictionary) -> String:
	if p.has("rescue"):
		return "Ты поднимаешь союзника. Отойди, чтобы прервать."
	var job: Dictionary = p.work
	var left := maxf(0.0, (int(job.done) - host.gifts.now()) / 1000.0)
	var what: String = "изготовление" if job.kind == "craft" else "добыча: " + str(NAMES.get(job.kind, job.kind)).to_lower()
	return "Уже идёт %s — ещё %.1f с. Отойди на пару шагов, чтобы прервать." % [what, left]


## Проверяет инструмент и доступность источника перед сбором.
func start_gather(pid: int, kind: String, id: String, tier: int, pos: Vector2) -> String:
	var p: Dictionary = host.players[pid]
	if p.has("work") or p.has("rescue"):
		return busy(p)
	if host.gifts.now() < int(ready_at.get(id, 0)):
		return "Здесь уже всё собрано — вырастет через %d с." % ceili((int(ready_at[id]) - host.gifts.now()) / 1000.0)
	var reinforced: bool = host.gifts.has(p, "tool_tier_up")
	var tool: String = GatherTools.FOR_KIND.get(kind, "pick")
	if GatherTools.wear(p, tool) >= MAX_WEAR and not reinforced:
		return "%s изношен — почините его в мастерской. Остальные инструменты целы." % GatherTools.title(p, tool)
	var tool_tier := GatherTools.tier(p, tool) + int(reinforced)
	if tool_tier < tier:
		return "Нужно: %s. Куётся у Горна, %s." % [GatherTools.name_of(tool, tier), GatherTools.FORGED_OF[clampi(tier, 2, GatherTools.MAX_TIER)]]
	var speed: float = host.gifts.factor(pid, "gather_" + kind) * (1.0 + maxi(0, tool_tier - tier) * 0.15 + 0.01 * (Skill.earned(p, tool) - 1))
	begin(pid, {"kind": kind, "id": id, "tier": tier, "source_pos": pos}, 2.2 / maxf(0.1, speed))
	return "Начата добыча: %s." % NAMES.get(yield_of(id, kind, tier), NAMES[kind])


## Что даёт источник: у туши и точки может быть свой ресурс, иначе решают вид и тир.
func yield_of(id: String, kind: String, tier: int) -> String:
	var item := kind if tier == 1 else "rich_" + kind
	if tier == 3:
		item = str({"wood":"ironwood", "ore":"cobalt_ore", "herb":"frostleaf", "hide":"thick_hide"}.get(kind, item))
	elif tier >= 4:
		item = str({"wood":"ancient_wood", "ore":"star_iron", "herb":"moonflower", "cloth":"moon_silk", "hide":"prime_hide"}.get(kind, item))
	var source: Dictionary = carcasses.get(id, World.nodes.get(id.trim_prefix("n:"), {}))
	return str(source.get("yield_base", item))


## Начисляет ресурсы и применяет срабатывания добычи до расхода источника.
func finish_gather(pid: int, job: Dictionary) -> String:
	var p: Dictionary = host.players[pid]
	if host.gifts.now() < int(ready_at.get(job.id, 0)) or (job.kind == "hide" and not carcasses.has(job.id)):
		return "Источник уже использован."
	var context := {"resource": job.kind, "amount": 1, "bonus": {}, "deplete": true}
	host.gifts.fire(pid, "gather", context)
	host.gifts.fire(pid, "gather_" + str(job.kind), context)
	var item := yield_of(str(job.id), str(job.kind), int(job.tier))
	if job.kind == "fish" and host.land.lake.trout(p, Vector2(job.get("source_pos", Vector2.INF))):
		item = "moon_trout"
	if job.kind == "herb" and int(job.tier) == 1 and randf() < 0.15:
		item = "rich_herb"
	var additions: Dictionary = context.bonus.duplicate()
	additions[item] = int(additions.get(item, 0)) + int(context.amount)
	var used_tool: String = GatherTools.FOR_KIND.get(job.kind, "pick")
	if randf() < 0.01 * (Skill.earned(p, used_tool) - 1):
		additions[item] += 1
	if randf() < GatherTools.double_chance(GatherTools.tier(p, str(GatherTools.FOR_KIND.get(job.kind, "pick")))):
		additions[item] += 1                                 # с серебряного инструмента: шанс двойной добычи
	if job.kind == "ore" and int(job.tier) >= 2 and randf() < GEM_CHANCE:      # глубокие жилы и жилы перевала
		additions["gem"] = int(additions.get("gem", 0)) + 1
	if not add_materials(pid, additions):
		return "Ресурсы слишком тяжёлые. Освободите место в мастерской."
	if context.deplete:
		if job.kind == "hide":
			remove_carcass(job.id)
		else:
			var wait: int = int(NODE_RESPAWN_MS.get(job.kind, RESPAWN_MS)) if str(job.id).begins_with("n:") else RESPAWN_MS
			ready_at[job.id] = host.gifts.now() + wait
			if str(job.id).begins_with("n:"):                  # все видят: жила выработана, дерево срублено
				var nid := str(job.id).trim_prefix("n:")
				var moved: Vector2 = host.veins.relocate(nid) if host.veins.is_vein(nid) else Vector2.ZERO   # жила вырастет в другом месте
				host._all("c_node", [nid, wait / 1000.0, moved])
	if not host.gifts.has(p, "tool_tier_up"):
		var used := "wear_" + str(GatherTools.FOR_KIND.get(job.kind, "pick"))
		p.tools[used] = minf(MAX_WEAR, float(p.tools.get(used, 0.0)) + host.gifts.factor(pid, "tool_wear"))
	var learned := Skill.train(host, pid, str(job.kind), int(job.tier))
	if job.kind == "ore":
		host.host_players.journey(pid, "ore")
	var discovery := item if item == "moon_trout" or item in Tiers.FAR else "%s%d" % [job.kind, int(job.tier)]
	Progress.first_of(host, pid, "gather", discovery, str(NAMES[item]))
	if job.kind == "fish":
		host.land.lake.fished(pid, Vector2(job.get("source_pos", Vector2.INF)))
	var gained := PackedStringArray()
	for key in additions:
		gained.append("%s ×%d" % [NAMES[key], additions[key]])
	return "Добыто: " + ", ".join(gained) + learned


## Вместимость мешка ресурсов (сумма всех материалов).
func carry(p: Dictionary) -> int:
	return floori(BASE_CARRY * Rules.Gifts.factor(p, "carry"))


## Прибавляет материалы вместе, только если помещается вся добыча.
func add_materials(pid: int, additions: Dictionary) -> bool:
	var p: Dictionary = host.players[pid]
	var weight := 0
	for amount in p.materials.values():
		weight += int(amount)
	for amount in additions.values():
		weight += int(amount)
	if weight > floori(BASE_CARRY * host.gifts.factor(pid, "carry")):
		return false
	for key in additions:
		p.materials[key] = int(p.materials.get(key, 0)) + int(additions[key])
	return true


## Проверяет рецепт и оставляет материалы в сумке до конца работы.
func craft(pid: int, requested: String) -> String:
	var p: Dictionary = host.players[pid]
	if p.has("work") or p.has("rescue"):
		return busy(p)
	if requested.begins_with("tool:"):
		var tool := requested.trim_prefix("tool:")
		if not GatherTools.TOOLS.has(tool) or not GatherTools.can_forge(p, tool):
			return "Для ковки не хватает материалов или монет."
		if not Skill.ready(p, tool):
			return "Горн смотрит на твои руки: рано. %s: %d, а нужно %d." % [Skill.NAMES[Skill.OF[tool]], Skill.level(p, tool), Skill.gate(p, tool)]
		begin(pid, {"kind": "craft", "key": requested, "material": ""}, 3.0 / maxf(0.1, host.gifts.factor(pid, "craft_speed")))
		return "Горн раздувает горн: %s." % GatherTools.forge_cost(p, tool).name
	if requested.get_slice(":", 0) in SMELTS:
		var kind := requested.get_slice(":", 0)
		var most := smelt_max(p, kind)
		if most < 1:
			return AT_WORK[station(kind)][1] % ", ".join(SMELTS[kind][1].keys().map(func(m): return "%s ×%d" % [str(NAMES[m]).to_lower(), SMELTS[kind][1][m]]))
		var want := clampi(int(requested.get_slice(":", 1)), 1, most)
		_smelt(pid, kind, want)
		return AT_WORK[station(kind)][2] % want
	if requested.begins_with("gem:"):
		return infuse(pid, requested.trim_prefix("gem:"))
	var order := Tiers.read(requested, RECIPES, p.materials)
	if order.is_empty():
		return ""
	var key: String = order[0]
	var material: String = order[1]
	var recipe: Array = RECIPES[key]
	if material == "":
		return "Этот рецепт использует обычные материалы."
	if int(p.materials.get(material, 0)) < int(recipe[2]):
		return "Не хватает: %s ×%d." % [NAMES[material], recipe[2]]
	begin(pid, {"kind": "craft", "key": key, "material": material}, 3.0 / maxf(0.1, host.gifts.factor(pid, "craft_speed")))
	return "Изготовление: %s." % Items.BASES[key].name


## Завершает ремесло и выдаёт предмет с учётом редкости и дара.
func finish_craft(pid: int, key: String, material: String) -> String:
	var p: Dictionary = host.players[pid]
	var context := {"free": false}
	host.gifts.fire(pid, "craft", context)
	if SMELTS.has(key):
		if smelt_max(p, key) < 1:
			return AT_WORK[station(key)][3]
		var bar: String = SMELTS[key][0]
		for m in SMELTS[key][1]:
			p.materials[m] = int(p.materials[m]) - int(SMELTS[key][1][m])
		p.materials[bar] = int(p.materials.get(bar, 0)) + 1
		gain_xp(pid, AT_WORK[station(key)][0], SMELTS[key][2])
		var left := mini(int(material) - 1, smelt_max(p, key))
		if left > 0:
			_smelt(pid, key, left)
		return "Готово: %s.%s" % [str(NAMES[bar]).to_lower(), " Осталось: %d." % left if left > 0 else ""]
	if key.begins_with("tool:"):
		var tool := key.trim_prefix("tool:")
		if not GatherTools.can_forge(p, tool):
			return "Материалы для ковки куда-то делись."
		var cost: Dictionary = GatherTools.forge_cost(p, tool)
		if not context.free:
			for m in cost.mats:
				p.materials[m] = int(p.materials[m]) - int(cost.mats[m])
		p.coins -= int(cost.coins)
		p.tools[tool] = GatherTools.tier(p, tool) + 1
		return "Готово: %s! %s" % [GatherTools.title(p, tool), GatherTools.TOOLS[tool].unlocks if int(p.tools[tool]) == 2 else "Добыча быстрее, чаще двойная."]
	var recipe: Array = RECIPES[key]
	var count := int(recipe[2])
	if int(p.materials.get(material, 0)) < count:
		return "Материалы уже использованы."
	var fail: bool = not host.gifts.has(p, "no_fail") and randf() < 0.10
	if not fail:
		var boosted := 0.12 + float(host.gifts.mod(pid, "craft_rare")) + 0.05 * proficiency(p, str(recipe[0]))
		var rarity := int(material != recipe[1]) + int(randf() < boosted)
		rarity += int(host.gifts.has(p, "craft_rarity_up"))
		if host.gifts.has(p, "craft_mythic") and randf() < 0.02:
			rarity = 5
		var item := Items.make(key, rarity, p.name, false)
		Items.apply_level(item, craft_level(p, key, material))
		if host.gifts.has(p, "craft_extra_affix") and key not in ["meal", "keeper_soup", "scroll", "book"]:
			var affix := "dmg" if randf() < 0.5 else "armor"
			item[affix] += 1
		if not host.eco.add_item(p, item):
			return "Сумка полна."
	if not context.free:
		p.materials[material] -= count
	gain_xp(pid, str(recipe[0]), 5 if fail else 15)
	if not fail:
		Progress.first_of(host, pid, "craft", key, str(Items.BASES[key].name))
	return "Изготовление не удалось." if fail else "Готово: %s." % Items.BASES[key].name


## Разбирает экипировку в ресурс без потери предмета при переполнении.
func salvage(pid: int, uid: String) -> String:
	var p: Dictionary = host.players[pid]
	var index: int = host._find(p.inv, uid)
	if index < 0:
		return "Выберите предмет из сумки."
	var item: Dictionary = p.inv[index]
	var base: Dictionary = Items.BASES[item.base]
	if base.slot not in Items.SLOTS:
		return "Этот предмет нельзя разобрать."
	if Items.is_relic(item):
		return "Реликвии не разбираются."
	if Guard.locked(item):
		return Guard.refuse(item)
	var y := salvage_yield(item)
	var key: String = y[0]
	var amount := roundi(int(y[1]) * host.gifts.factor(pid, "salvage"))
	if not add_materials(pid, {key: amount}):
		return "Не хватает места для материалов."
	p.inv.remove_at(index)
	return "Разобрано: %s → %s ×%d (в мешке ресурсов)." % [Items.display_name(item), NAMES[key], amount]


## Заказ карты у картографа: списать монеты и материалы, выдать карту местности.
func order_map(pid: int, region: String) -> String:
	var p: Dictionary = host.players[pid]
	var o: Dictionary = MAP_ORDERS.get(region, {})
	if o.is_empty():
		return ""
	if int(p.coins) < int(o.coins):
		return "Лине нужно %s за работу." % Items.format_coins(int(o.coins))
	for m in o.mats:
		if int(p.materials.get(m, 0)) < int(o.mats[m]):
			return "Для карты нужно: %s ×%d." % [NAMES[m], int(o.mats[m])]
	for m in o.mats:
		p.materials[m] = int(p.materials[m]) - int(o.mats[m])
	p.coins = int(p.coins) - int(o.coins)
	var it := Items.make("map_" + region, 0, "Лина", false)
	if not host.eco.add_item(p, it):
		host.drop(it, p.pos)
	return "Лина нарисовала: %s. Прочитай её в сумке — откроются пути и лагеря зверей." % Items.BASES["map_" + region].name


## Уровень будущей вещи: материал и мастерство. Для карточки рецепта и самой ковки.
static func craft_level(p: Dictionary, key: String, material: String) -> int:
	var recipe: Array = RECIPES[key]
	return Tiers.level_of(material, str(recipe[1])) + proficiency(p, str(recipe[0]))


## Что даст разбор вещи: [материал, количество]. Для подсказки в мастерской и самого разбора.
static func salvage_yield(item: Dictionary) -> Array:
	var base: Dictionary = Items.BASES[item.base]
	var key := str(base.get("stuff", {"cloth": "cloth", "leather": "hide"}.get(base.get("kind", ""), "ingot")))
	if Items.art_base(item.base) in ["staff", "bow", "wand"]:
		key = "wood"
	elif item.base == "boots":
		key = "hide"
	return [key, int(1 + int(item.rarity) / 2.0 + int(item.get("lvl", 1)) / 12.0)]   # меньше, чем ушло на ковку


## Разобрать разом обычные и необычные вещи. Редкое, сияющее и обработанное Горном остаётся в сумке.
func salvage_all(pid: int) -> String:
	var p: Dictionary = host.players[pid]
	var got := {}
	var n := 0
	var full := false
	for it in p.inv.duplicate():
		if GearWork.bulk_allowed(it, Items):
			var y := salvage_yield(it)
			var amount := roundi(int(y[1]) * host.gifts.factor(pid, "salvage"))
			if not add_materials(pid, {y[0]: amount}):
				full = true
				break
			p.inv.erase(it)
			got[y[0]] = int(got.get(y[0], 0)) + amount
			n += 1
	if n == 0:
		return "Мешок ресурсов полон — сначала потрать или выложи ресурсы." if full else "Обычных и необычных вещей для разбора нет."
	var parts := PackedStringArray()
	for k in got:
		parts.append("%s ×%d" % [NAMES[k], got[k]])
	return "Разобрано вещей: %d → %s (в мешке ресурсов)." % [n, ", ".join(parts)]


## Превращает пять обычных ресурсов в один ресурс следующего тира.
func transmute(pid: int, material: String) -> String:
	var p: Dictionary = host.players[pid]
	var upgraded := "rich_" + material
	if not host.gifts.has(p, "transmute") or not NAMES.has(upgraded):
		return "Преобразование недоступно."
	if int(p.materials.get(material, 0)) < 5:
		return "Нужно пять ресурсов одного вида."
	p.materials[material] -= 5
	p.materials[upgraded] = int(p.materials.get(upgraded, 0)) + 1
	return "Получено: %s." % NAMES[upgraded]


## Записывает опыт общей и профильной профессии.
func gain_xp(pid: int, job: String, amount: int) -> void:
	var p: Dictionary = host.players[pid]
	var factor: float = host.gifts.factor(pid, "craft_xp") * host.gifts.factor(pid, "xp_" + job)
	p.professions[job] = minf(1000000, float(p.professions.get(job, 0.0)) + amount * factor)


## Эффекты еды, свитков и книг.
func consume(pid: int, item: Dictionary) -> String:
	var p: Dictionary = host.players[pid]
	match str(item.base):
		"meal", "keeper_soup":
			var amount := roundi(float(Items.BASES[item.base].get("food", 30)) * host.gifts.factor(pid, "food") * host.gifts.factor(pid, "cook"))
			host.skills._heal(pid, amount)
			if host.gifts.has(p, "food_share"):
				for ally in host.talents.allies(pid, 120.0):
					host.skills._heal(ally, roundi(amount * 0.30))
			return "Вы отдохнули и поели."
		"scroll":
			host.gifts.buff(p, "dmg", 0.15 * (1.2 if host.gifts.has(p, "scroll_boost") else 1.0), 30.0)
			return "Свиток усилил ваши атаки."
		"book":
			host.skills.give_xp(pid, roundi(Rules.typical_xp(int(p.level)) * (3.6 if host.gifts.has(p, "scroll_boost") else 3.0)))
			return "Книга дала боевой опыт."
	return ""



## Вставляет самоцвет в оружие из сумки.
func infuse(pid: int, uid: String) -> String:
	var p: Dictionary = host.players[pid]
	var i: int = host._find(p.inv, uid)
	if i < 0 or Items.slot_of(p.inv[i]) != "weapon" or p.inv[i].get("socketed", false):
		return "Нужно оружие из сумки без самоцвета."
	if int(p.materials.get("gem", 0)) <= 0:
		return "Нужен самоцвет."
	p.materials.gem -= 1
	p.inv[i].dmg += preload("res://scripts/gear_work.gd").gem_gain(p.inv[i])
	p.inv[i].socketed = true
	Guard.fit(p.inv[i], int(p.level))
	return "Самоцвет усилил оружие."


## Повышает качество работы с ростом опыта профессии.
static func proficiency(p: Dictionary, job: String) -> int:
	return clampi(floori(float(p.get("professions", {}).get(job, 0.0)) / 50.0), 0, 6)
