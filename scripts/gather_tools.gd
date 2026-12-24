extends RefCounted
## Инструменты добычи. У героя пять своих инструментов (tools.axe/pick/knife/rod/sickle, тир 1–5)
## и износ у каждого свой (tools.wear_<инструмент>): сломанный нож не мешает рубить и косить. Тир 2 выковывается у Горна и открывает редкие источники.
## Спрайты — assets/custom/tools.png (art/redesign/production): столбец = COLUMN, строка = тир - 1.

const SHEET := preload("res://assets/custom/tools.png")
const CELL := 20
const GRIP := Vector2(4, 16)          # точка хвата в клетке листа
const COLUMN := {"axe": 0, "pick": 1, "knife": 2, "rod": 3, "sickle": 4, "hammer": 5}
const FOR_KIND := {"wood": "axe", "ore": "pick", "coal": "pick", "hide": "knife", "fish": "rod", "cloth": "sickle", "herb": "sickle"}
const TOOLS := {
	"axe": {"basic": "Простой топор", "name": "Топор", "craft": "Топор лесоруба", "unlocks": "Сосна в лесу и дуб на перевале",
		"cost": {"ingot": 2, "wood": 2}, "coins": 30},
	"pick": {"basic": "Простая кирка", "name": "Кирка", "craft": "Кирка рудокопа", "unlocks": "Глубокая жила — серебряная руда",
		"cost": {"ingot": 3, "wood": 2}, "coins": 30},
	"knife": {"basic": "Простой нож", "name": "Нож", "craft": "Нож свежевальщика", "unlocks": "шкуры медведя и вожаков — крепкая шкура",
		"cost": {"ingot": 2, "hide": 2}, "coins": 25},
	"rod": {"basic": "Простая удочка", "name": "Удочка", "craft": "Удочка рыбака", "unlocks": "рыбалка у Пристани — крупная рыба",
		"cost": {"wood": 3, "cloth": 2}, "coins": 20},
	"sickle": {"basic": "Простой серп", "name": "Серп", "craft": "Серп травника", "unlocks": "паучье гнездо — тонкий шёлк",
		"cost": {"ingot": 2, "wood": 2}, "coins": 20},
}


static func wear(p: Dictionary, tool: String) -> float:
	return float(p.get("tools", {}).get("wear_" + tool, 0.0))


## Самый изношенный инструмент (для строки в мастерской).
static func worn_any(p: Dictionary) -> bool:
	for tool in TOOLS:
		if wear(p, tool) > 0.0:
			return true
	return false


const MAX_TIER := 5
const BRONZE := {"axe": "Бронзовый топор", "pick": "Бронзовая кирка", "knife": "Бронзовый нож", "rod": "Бронзовая удочка", "sickle": "Бронзовый серп"}
const COBALT := {"axe":"Кобальтовый топор", "pick":"Кобальтовая кирка", "knife":"Кобальтовый нож", "rod":"Кобальтовая удочка", "sickle":"Кобальтовый серп"}
# тир 3 — серебряный: серебряный слиток + сосна или дуб. Быстрее и с шансом двойной добычи.
const SILVER := {"axe": "Серебряный топор", "pick": "Серебряная кирка", "knife": "Серебряный нож",
	"rod": "Серебряная удочка", "sickle": "Серебряный серп"}
const SILVER_COINS := 80
## Из чего куётся инструмент нужного тира — для отказа у точки добычи.
const FORGED_OF := {2: "в мастерской Пепельного Брода", 3: "из серебра и дуба или сосны", 4: "из кобальтовой руды, угля и железной древесины",
	5: "из гильдейской бронзы с дальних земель"}


static func tier(p: Dictionary, tool: String) -> int:
	return clampi(int(p.get("tools", {}).get(tool, 1)), 1, MAX_TIER)


## Название инструмента героя с учётом тира.
static func title(p: Dictionary, tool: String) -> String:
	return name_of(tool, tier(p, tool))


## Как называется инструмент этого тира.
static func name_of(tool: String, t: int) -> String:
	match clampi(t, 1, MAX_TIER):
		5: return str(BRONZE[tool])
		4: return str(COBALT[tool])
		3: return str(SILVER[tool])
		2: return str(TOOLS[tool].craft)
	return str(TOOLS[tool].basic)


## Шанс двойной добычи.
static func double_chance(t: int) -> float:
	return 0.35 if t >= 5 else (0.2 if t >= 3 else 0.0)


## Что нужно, чтобы выковать следующий тир: {mats, coins, name}. Пусто — уже максимум.
static func forge_cost(p: Dictionary, tool: String) -> Dictionary:
	match tier(p, tool):
		4:
			var second := "sailcloth" if tool == "rod" else "star_iron"
			return {"mats": {"guild_bronze": 4, second: 2, "ancient_wood": 2}, "coins": 320, "name": str(BRONZE[tool])}
		3: return {"mats":{"cobalt_ore":4,"coal":2,"ironwood":3},"coins":180,"name":str(COBALT[tool])}
		1: return {"mats": TOOLS[tool].cost, "coins": int(TOOLS[tool].coins), "name": str(TOOLS[tool].craft)}
		2:
			var mats := {"silver": 2}
			var oak := clampi(int(p.get("materials", {}).get("oak", 0)), 0, 2)
			if oak > 0:
				mats.oak = oak
			if oak < 2:
				mats.rich_wood = 2 - oak
			return {"mats": mats, "coins": SILVER_COINS, "name": str(SILVER[tool])}
	return {}


## У каждого тира собственный материал и рисунок.
static func icon(tool: String, t: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = SHEET
	a.region = Rect2(COLUMN.get(tool, 0) * CELL, (clampi(t, 1, MAX_TIER) - 1) * CELL, CELL, CELL)
	return a


## Хватит ли материалов и монет на ковку.
static func can_forge(p: Dictionary, tool: String) -> bool:
	var c := forge_cost(p, tool)
	if c.is_empty() or int(p.get("coins", 0)) < int(c.coins):
		return false
	for m in c.mats:
		if int(p.get("materials", {}).get(m, 0)) < int(c.mats[m]):
			return false
	return true


## Старые сохранения: один общий tier → у всех пяти инструментов тот же тир.
static func sanitize(raw: Variant) -> Dictionary:
	var out := {"wear": 0.0}
	var legacy := 1
	if raw is Dictionary:
		if raw.get("wear") is float or raw.get("wear") is int:
			out.wear = 0.0 if float(raw.wear) >= 10.0 else maxf(0.0, float(raw.wear)) # старый сломанный набор чиним при переносе
		if raw.get("tier") is float or raw.get("tier") is int:
			legacy = clampi(int(raw.tier), 1, 2)
	for tool in TOOLS:
		var v = raw.get(tool) if raw is Dictionary else null
		out[tool] = clampi(int(v), 1, MAX_TIER) if (v is float or v is int) else legacy
		var w = raw.get("wear_" + tool) if raw is Dictionary else null      # старый общий износ — на каждый инструмент
		out["wear_" + tool] = clampf(float(w), 0.0, 10.0) if (w is float or w is int) else float(out.wear)
	out.erase("wear")
	return out
