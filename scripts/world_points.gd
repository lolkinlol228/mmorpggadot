extends RefCounted
## Сгенерировано tools/art/regions.py. Точки Тихих лугов сдвинуты на +2400 по y, а рыбалка на новых
## озёрах дописана руками: локации стали больше (assets/custom/world/atlas.json).

const CAMPS := {"ford": Vector2(880, 900), "east": Vector2(2150, 2360)}
const MINE_GATE := Vector2(2220, 2480)
const CAVE := Rect2(1000, 2900, 600, 320)
const CAVE_ENTER := Vector2(1110, 3065)
const CAVE_OUT := Vector2(3325, 2778)
const SOURCES := [
	["fish", "Рыбалка", Vector2(1030, 4835)],
	["fish", "Рыбалка", Vector2(2020, 2360), 2],
	["chest", "Скрытый тайник", Vector2(3400, 2460)],
	["chest", "Скрытый тайник", Vector2(1330, 4262)],
	["workshop", "Мастерская Горна", Vector2(691, 771)],
	["cave", "Вход в пещеру", Vector2(3325, 2756)],
	["exit", "Выход из пещеры", Vector2(1060, 3065)],
	["camp", "Пристань", Vector2(2150, 2360)],
	["spring", "Родник", Vector2(560, 5010)],
	["shrine", "Камень удачи", Vector2(3160, 2050)],
	["fish", "Рыбалка", Vector2(2216, 4535)],
	["fish", "Рыбалка", Vector2(3955, 2560), 2],
	["fish", "Рыбалка", Vector2(4896, 1130), 2],
	["fish", "Омут у камня", Vector2(4180, 3590), 2],
	["fish", "Рыбалка", Vector2(4182, 3480), 2],
	["fish", "Рыбалка", Vector2(4640, 3232), 2],
	["fish", "Рыбалка", Vector2(4640, 3828), 2],
	["fish", "Рыбалка", Vector2(5045, 3700), 2],
	["fish", "Рыбалка", Vector2(4590, 3600), 2],
	["fish", "Лунная заводь", Vector2(4856, 3384), 2],
	["smelter", "Плавильня", Vector2(622, 745)],                    # печь под навесом у Горна
	["loom", "Ткацкий станок", Vector2(640, 942)]                  # лужайка у западных ворот: лён несут с поля мимо неё
]
const HAZARDS := [
	["cold", Vector2(3150, 1760)], ["fire", Vector2(3100, 2780)], ["poison", Vector2(3030, 2660)], ["trap", Vector2(3180, 2650)]
]
