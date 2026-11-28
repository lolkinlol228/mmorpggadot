extends RefCounted
## Сгенерировано tools/art/regions.py — не править руками, перегенерировать.

const CAMPS := {"ford": Vector2(1020, 1005), "east": Vector2(2150, 2360)}
const MINE_GATE := Vector2(2220, 2480)
const CAVE := Rect2(1000, 2900, 600, 320)
const CAVE_ENTER := Vector2(1110, 3065)
const CAVE_OUT := Vector2(3220, 2700)
const SOURCES := [
	["ore", "Рудная жила", Vector2(1338, 2320)],
	["ore", "Глубокая жила", Vector2(3260, 2660), 2],
	["wood", "Древесина", Vector2(2400, 2190)],
	["wood", "Старая сосна", Vector2(2990, 1920), 2],
	["cloth", "Лён", Vector2(440, 2360)],
	["cloth", "Шёлк", Vector2(2820, 2600), 2],
	["fish", "Рыбалка", Vector2(1030, 2435)],
	["fish", "Рыбалка", Vector2(2020, 2360), 2],
	["herb", "Лечебные травы", Vector2(690, 2070)],
	["chest", "Скрытый тайник", Vector2(3400, 2460)],
	["chest", "Скрытый тайник", Vector2(1330, 1862)],
	["workshop", "Мастерская Горна", Vector2(931, 976)],
	["cave", "Вход в пещеру", Vector2(3250, 2750)],
	["exit", "Выход из пещеры", Vector2(1060, 3065)],
	["camp", "Пристань", Vector2(2150, 2360)],
	["spring", "Родник", Vector2(560, 2610)],
	["shrine", "Камень удачи", Vector2(3160, 2050)]
]
const HAZARDS := [
	["cold", Vector2(3150, 1760)], ["fire", Vector2(3100, 2780)], ["poison", Vector2(3030, 2660)], ["trap", Vector2(3320, 2650)]
]
