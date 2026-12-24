extends RefCounted
## Чем лучше материал, тем выше уровень скованной вещи. Один список для хоста и для карточки в мастерской.

## Обычный материал рецепта -> что можно взять вместо него, от лучшего к простому.
const BETTER := {
	"ingot": ["guild_bronze", "star_iron", "cobalt_ore", "rich_ore"],
	"wood": ["bog_oak", "ancient_wood", "ironwood", "rich_wood"],
	"linen": ["sailcloth", "moon_weave", "silk"],
	"cloth": ["sailcloth", "moon_silk", "rich_cloth"],
	"hide": ["griffin_hide", "prime_hide", "thick_hide", "rich_hide"],
}
## Уровень вещи без мастерства. Мастерство добавляет до шести.
const PLAIN := 3
const LEVEL := {
	"silk": 6, "moon_weave": 12,
	"rich_ore": 6, "rich_wood": 6, "rich_cloth": 6, "rich_hide": 6,
	"cobalt_ore": 9, "ironwood": 9, "thick_hide": 9,
	"star_iron": 12, "ancient_wood": 12, "moon_silk": 12, "prime_hide": 12,
	"guild_bronze": 20, "bog_oak": 20, "sailcloth": 20, "griffin_hide": 20,
}
## Материалы дальних земель: у каждого своя первая находка.
const FAR := ["guild_bronze", "bog_oak", "sailcloth", "griffin_hide"]


## Лучший материал, которого хватает на вещь. Пусто — не хватает ни одного.
static func best(materials: Dictionary, base: String, need: int) -> String:
	for key in BETTER.get(base, []):
		if int(materials.get(key, 0)) >= need:
			return key
	return ""


static func level_of(material: String, base: String) -> int:
	return PLAIN if material == base else int(LEVEL.get(material, PLAIN))


## Разбирает заявку «вещь», «вещь:fine» или «вещь:fine:материал» в [вещь, материал].
## Материал назван — берётся только он. Пустой массив — заявка неверна.
static func read(request: String, recipes: Dictionary, materials: Dictionary) -> Array:
	var part := request.split(":")
	if not recipes.has(part[0]) or part.size() > 3 or (part.size() > 1 and part[1] != "fine"):
		return []
	var base := str(recipes[part[0]][1])
	if part.size() == 1:
		return [part[0], base]
	var list: Array = BETTER.get(base, [])
	if part.size() == 3:
		return [part[0], part[2]] if part[2] in list else []
	if list.is_empty():
		return [part[0], ""]
	var top := best(materials, base, int(recipes[part[0]][2]))
	return [part[0], top if top != "" else str(list.back())]
