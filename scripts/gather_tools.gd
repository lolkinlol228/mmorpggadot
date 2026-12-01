extends RefCounted
## Инструменты добычи. У героя пять своих инструментов (tools.axe/pick/knife/rod/sickle, тир 1 или 2)
## и износ у каждого свой (tools.wear_<инструмент>): сломанный нож не мешает рубить и косить. Тир 2 выковывается у Горна и открывает редкие источники.
## Спрайты — assets/custom/tools.png (tools/art/tools_art.py): столбец = COLUMN, строка = тир - 1.

const SHEET := preload("res://assets/custom/tools.png")
const CELL := 20
const GRIP := Vector2(4, 16)          # точка хвата в клетке листа
const COLUMN := {"axe": 0, "pick": 1, "knife": 2, "rod": 3, "sickle": 4, "hammer": 5}
const FOR_KIND := {"wood": "axe", "ore": "pick", "coal": "pick", "hide": "knife", "fish": "rod", "cloth": "sickle", "herb": "sickle"}
const TOOLS := {
	"axe": {"basic": "Простой топор", "name": "Топор", "craft": "Топор лесоруба", "unlocks": "Старая сосна — крепкая древесина",
		"cost": {"ingot": 2, "wood": 2}, "coins": 30},
	"pick": {"basic": "Простая кирка", "name": "Кирка", "craft": "Кирка рудокопа", "unlocks": "Глубокая жила — богатая руда",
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


static func tier(p: Dictionary, tool: String) -> int:
	return clampi(int(p.get("tools", {}).get(tool, 1)), 1, 2)


## Название инструмента героя с учётом тира.
static func title(p: Dictionary, tool: String) -> String:
	return str(TOOLS[tool].craft if tier(p, tool) >= 2 else TOOLS[tool].basic)


## Иконка инструмента (тир 1 — простой, 2 — выкованный).
static func icon(tool: String, t: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = SHEET
	a.region = Rect2(COLUMN.get(tool, 0) * CELL, (clampi(t, 1, 2) - 1) * CELL, CELL, CELL)
	return a


## Хватит ли материалов и монет на ковку.
static func can_forge(p: Dictionary, tool: String) -> bool:
	if tier(p, tool) >= 2:
		return false
	var t: Dictionary = TOOLS[tool]
	if int(p.get("coins", 0)) < int(t.coins):
		return false
	for m in t.cost:
		if int(p.get("materials", {}).get(m, 0)) < int(t.cost[m]):
			return false
	return true


## Старые сохранения: один общий tier → у всех пяти инструментов тот же тир.
static func sanitize(raw: Variant) -> Dictionary:
	var out := {"wear": 0.0}
	var legacy := 1
	if raw is Dictionary:
		if raw.get("wear") is float or raw.get("wear") is int:
			out.wear = clampf(float(raw.wear), 0.0, 10.0)
		if raw.get("tier") is float or raw.get("tier") is int:
			legacy = clampi(int(raw.tier), 1, 2)
	for tool in TOOLS:
		var v = raw.get(tool) if raw is Dictionary else null
		out[tool] = clampi(int(v), 1, 2) if (v is float or v is int) else legacy
		var w = raw.get("wear_" + tool) if raw is Dictionary else null      # старый общий износ — на каждый инструмент
		out["wear_" + tool] = clampf(float(w), 0.0, 10.0) if (w is float or w is int) else float(out.wear)
	out.erase("wear")
	return out
