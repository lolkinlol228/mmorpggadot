extends Node
## База предметов, редкости, враги и броски лута.
## Все шансы собраны здесь — крути их, чтобы настроить "радость от дропа".

const Gifts := preload("res://scripts/gifts.gd")
const Affixes := preload("res://scripts/gear_affixes.gd")
const DrawnIcons := preload("res://scripts/drawn_icons.gd")

const MAX_INV := 24
const POUCH := 40                # стопок в мешке трофеев; лишние занимают место в сумке
const MAX_BANK := 48
# Доска заказов: убей N врагов вида kind — получи награду (в медяках). Можно брать снова.
const BOUNTIES := [
	{"id": "slime10", "title": "Очистить топь", "text": "Убей 10 слизней", "kind": "slime", "need": 10, "reward": 60, "lvl": 1},
	{"id": "boar6", "title": "Потоптанные поля", "text": "Убей 6 кабанов на лугах", "kind": "boar", "need": 6, "reward": 90, "lvl": 4},
	{"id": "looter6", "title": "Чужое добро", "text": "Убей 6 мародёров в Сгоревшем квартале", "kind": "looter", "need": 6, "reward": 85, "lvl": 3},
	{"id": "ember5", "title": "Горячий след", "text": "Убей 5 тлеющих псов", "kind": "ember_dog", "need": 5, "reward": 100, "lvl": 4},
	{"id": "arsonist1", "title": "Погасить факел", "text": "Победи Поджигателя", "kind": "arsonist", "need": 1, "reward": 220, "lvl": 5},
	{"id": "founder8", "title": "Последняя смена", "text": "Останови 8 литейщиков Северина", "kind": "founder", "need": 8, "reward": 520, "lvl": 24},
	{"id": "machine6", "title": "Выключить машины", "text": "Сломай 6 машин в Литейной", "kind": "furnace_machine", "need": 6, "reward": 530, "lvl": 24},
	{"id": "severin1", "title": "Мастер колокола", "text": "Победи Северина в яме под печами", "kind": "boss_severin", "need": 1, "reward": 1500, "lvl": 26},
	{"id": "griffin8", "title": "Небесная стража", "text": "Прогони 8 грифонов с Парящих скал", "kind": "griffin", "need": 8, "reward": 480, "lvl": 22},
	{"id": "stonebird8", "title": "Камни с крыльями", "text": "Разбей 8 каменных птиц", "kind": "stone_bird", "need": 8, "reward": 490, "lvl": 22},
	{"id": "storm1", "title": "Усмирить бурю", "text": "Победи Буревестника на Ветряной вышке", "kind": "boss_stormbird", "need": 1, "reward": 1300, "lvl": 24},
	{"id": "drowned8", "title": "Горожане не спят", "text": "Упокой 8 утопцев в Утонувшем городе", "kind": "drowned", "need": 8, "reward": 420, "lvl": 19},
	{"id": "jelly8", "title": "Огни под водой", "text": "Погаси 8 медуз", "kind": "jellyfish", "need": 8, "reward": 430, "lvl": 20},
	{"id": "choir1", "title": "Последняя служба", "text": "Заставь замолчать Хор утопленных", "kind": "boss_choir", "need": 1, "reward": 1100, "lvl": 22},
	{"id": "scorpion8", "title": "Осторожно, жалят", "text": "Убей 8 скорпионов в Стеклянных песках", "kind": "scorpion", "need": 8, "reward": 380, "lvl": 17},
	{"id": "double8", "title": "Чужие отражения", "text": "Разбей 8 стеклянных двойников", "kind": "glass_double", "need": 8, "reward": 390, "lvl": 18},
	{"id": "mirror1", "title": "Хозяин печи", "text": "Победи Зеркального у Солнечной печи", "kind": "boss_mirror", "need": 1, "reward": 950, "lvl": 20},
	{"id": "bandit8", "title": "Чистая дорога", "text": "Убей 8 разбойников со щитом на Западном тракте", "kind": "shield_bandit", "need": 8, "reward": 320, "lvl": 15},
	{"id": "bowman8", "title": "Стрелы из кустов", "text": "Убей 8 разбойников с луком", "kind": "bow_bandit", "need": 8, "reward": 320, "lvl": 15},
	{"id": "ataman1", "title": "Хозяин тракта", "text": "Победи Атамана на перевале", "kind": "boss_ataman", "need": 1, "reward": 800, "lvl": 17},
	{"id": "leech8", "title": "Кровопийцы", "text": "Убей 8 пиявок в Гнилых топях", "kind": "leech", "need": 8, "reward": 260, "lvl": 14},
	{"id": "bogman5", "title": "Ходячая трясина", "text": "Убей 5 болотников", "kind": "bogman", "need": 5, "reward": 300, "lvl": 15},
	{"id": "bogmother1", "title": "Осколок в брюхе", "text": "Победи Болотную Матку", "kind": "boss_bog_mother", "need": 1, "reward": 700, "lvl": 16},
	{"id": "wolf5", "title": "Волчья угроза", "text": "Убей 5 волков за мостом", "kind": "wolf", "need": 5, "reward": 160, "lvl": 6},
	{"id": "crab6", "title": "Клешни у воды", "text": "Убей 6 крабов на Тихом озере", "kind": "crab", "need": 6, "reward": 140, "lvl": 5},
	{"id": "spider8", "title": "Паутина на тропе", "text": "Убей 8 лесных пауков", "kind": "spider", "need": 8, "reward": 190, "lvl": 6},
	{"id": "bear3", "title": "Хозяева чащи", "text": "Убей 3 медведей", "kind": "bear", "need": 3, "reward": 240, "lvl": 8},
	{"id": "bat8", "title": "Шум в пещере", "text": "Убей 8 летучих мышей", "kind": "bat", "need": 8, "reward": 170, "lvl": 9},
	{"id": "undead8", "title": "Покой для мёртвых", "text": "Упокой 8 мертвецов в пещере", "kind": "undead", "need": 8, "reward": 300, "lvl": 10},
	{"id": "golem1", "title": "Пробуждённый камень", "text": "Победи Каменного Голема", "kind": "golem", "need": 1, "reward": 900, "lvl": 12},
	{"id": "warden1", "title": "Последний звон", "text": "Победи Колокольного Стража", "kind": "warden", "need": 1, "reward": 1200, "lvl": 13},
]
# Что продаёт торговка (обычное качество) — по цене value()*3
const SHOP_STOCK := ["potion", "sword", "axe", "dagger", "hammer", "staff", "wand", "bow", "helm", "hood", "armor",
	"jerkin", "robe", "boots"]
const SLOTS := ["weapon", "head", "body", "feet", "offhand", "back", "neck"]
const SLOT_NAMES := {"weapon": "Оружие", "head": "Голова", "body": "Тело", "feet": "Ноги", "offhand": "Щит", "back": "Плащ", "neck": "Амулет", "use": "Расходник", "currency": "Монеты", "trophy": "Трофей", "material": "Ресурс"}

# "icon" — клетка в assets/icons/shikashi_icons.png (сетка 32×32).
const BASES := {
	"shield": {"name": "Щит", "slot": "offhand", "dmg": 0, "armor": 4, "icon": Vector2i(7, 7)},
	"moon_trout": {"name": "Лунная форель", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(3, 16), "stack": 99},
	"keeper_soup": {"name": "Уха смотрителя", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(9, 12), "stack": 10, "food": 60},
	"meal": {"name": "Рыбное рагу", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(9, 12), "stack": 10},
	"scroll": {"name": "Свиток силы", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(2, 10), "stack": 10},
	"book": {"name": "Книга боя", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(3, 10), "stack": 10},
	"sword": {"name": "Меч", "slot": "weapon", "dmg": 5, "armor": 0, "icon": Vector2i(1, 5)},
	"axe": {"name": "Топор", "slot": "weapon", "dmg": 6, "armor": 0, "icon": Vector2i(11, 5)},
	"dagger": {"name": "Кинжал", "slot": "weapon", "dmg": 5, "armor": 0, "icon": Vector2i(6, 5)},
	"staff": {"name": "Посох", "slot": "weapon", "dmg": 6, "armor": 0, "icon": Vector2i(8, 6)},
	"wand": {"name": "Жезл", "slot": "weapon", "dmg": 4, "armor": 0, "icon": Vector2i(9, 6)},
	"bow": {"name": "Лук", "slot": "weapon", "dmg": 5, "armor": 0, "icon": Vector2i(3, 6)},
	"hammer": {"name": "Боевой молот", "slot": "weapon", "dmg": 6, "armor": 0, "icon": Vector2i(11, 5)},
	"helm": {"name": "Шлем", "slot": "head", "dmg": 0, "armor": 2, "kind": "plate", "icon": Vector2i(1, 7)},
	"hood": {"name": "Капюшон", "slot": "head", "dmg": 1, "armor": 1, "kind": "leather", "also": "cloth", "icon": Vector2i(2, 7)},
	"armor": {"name": "Кираса", "slot": "body", "dmg": 0, "armor": 4, "kind": "plate", "icon": Vector2i(5, 7)},
	"jerkin": {"name": "Кожаная куртка", "slot": "body", "dmg": 1, "armor": 3, "kind": "leather", "icon": Vector2i(6, 7)},
	"robe": {"name": "Мантия", "slot": "body", "dmg": 2, "armor": 2, "kind": "cloth", "icon": Vector2i(14, 7)},
	"boots": {"name": "Сапоги", "slot": "feet", "dmg": 0, "armor": 1, "icon": Vector2i(3, 8)},
	"abyss_blade": {"name": "Клинок Бездны", "slot": "weapon", "dmg": 30, "armor": 0, "unique": true, "icon": Vector2i(0, 3)},
	"dawn_crown": {"name": "Корона Рассвета", "slot": "head", "dmg": 5, "armor": 12, "unique": true, "icon": Vector2i(9, 3)},
	"potion": {"name": "Зелье лечения", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(0, 9), "stack": 10, "heal": 45},
	"frost_potion":{"name":"Настой морозника","slot":"use","dmg":0,"armor":0,"icon":Vector2i(0,9),"stack":10,"heal":85},
	"moon_potion":{"name":"Настой луноцвета","slot":"use","dmg":0,"armor":0,"icon":Vector2i(0,9),"stack":10,"heal":140},
	"coins": {"name": "Монеты", "slot": "currency", "dmg": 0, "armor": 0, "icon": Vector2i(10, 12)},
	# материалы ремёсел — живут в мешке ресурсов героя (p.materials); в сумку выкладываются стопкой,
	# чтобы обменять или продать. Подобранный материал сам уходит в мешок (host_economy.add_item).
	"ore": {"name": "Железная руда", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(1, 17), "stack": 99},
	"coal": {"name": "Уголь", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(11, 15), "stack": 99},
	"ingot": {"name": "Железный слиток", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(3, 17), "stack": 99},
	"silver": {"name": "Серебряный слиток", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(4, 17), "stack": 99},
	"wood": {"name": "Берёзовая древесина", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(0, 17), "stack": 99},
	"cloth": {"name": "Льняное волокно", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(5, 17), "stack": 99},
	"hide": {"name": "Шкура", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(8, 17), "stack": 99},
	"fish": {"name": "Рыба", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(3, 16), "stack": 99},
	"herb": {"name": "Травы", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(13, 11), "stack": 99},
	"rich_ore": {"name": "Серебряная руда", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(1, 17), "stack": 99},
	"oak": {"name":"Дубовая древесина", "slot":"material","dmg":0,"armor":0,"icon":Vector2i(0,17),"stack":99},
	"rich_wood": {"name": "Сосновая древесина", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(0, 17), "stack": 99},
	"rich_cloth": {"name": "Тонкий шёлк", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(6, 17), "stack": 99},
	"rich_hide": {"name": "Крепкая шкура", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(8, 17), "stack": 99},
	"rich_fish": {"name": "Крупная рыба", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(3, 16), "stack": 99},
	"rich_herb": {"name": "Редкие травы", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(13, 11), "stack": 99},
	"gem": {"name": "Самоцвет", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 99},
	"ancient_wood": {"name": "Древняя древесина", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(0, 17), "stack": 99},
	"moon_silk": {"name": "Лунный шёлк", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(6, 17), "stack": 99},
	"prime_hide": {"name": "Отборная шкура", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(8, 17), "stack": 99},
	"star_iron": {"name": "Звёздное железо", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(2, 17), "stack": 99},
	"cobalt": {"name": "Кобальтовый слиток", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(1, 17), "stack": 99},
	"linen": {"name": "Льняная ткань", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(7, 17), "stack": 99},
	"silk": {"name": "Шёлковая ткань", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(7, 17), "stack": 99},
	"moon_weave": {"name": "Лунная ткань", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(7, 17), "stack": 99},
	"cobalt_ore":{"name":"Кобальтовая руда","slot":"material","dmg":0,"armor":0,"icon":Vector2i(2,17),"stack":99},
	"ironwood":{"name":"Железная древесина","slot":"material","dmg":0,"armor":0,"icon":Vector2i(0,17),"stack":99},
	"frostleaf":{"name":"Морозник","slot":"material","dmg":0,"armor":0,"icon":Vector2i(13,11),"stack":99},
	"moonflower":{"name":"Луноцвет","slot":"material","dmg":0,"armor":0,"icon":Vector2i(13,11),"stack":99},
	"bog_iron": {"name": "Болотное железо", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(2, 17), "stack": 99},
	"thick_hide":{"name":"Толстая медвежья шкура","slot":"material","dmg":0,"armor":0,"icon":Vector2i(8,17),"stack":99},
	"guild_bronze": {"name": "Гильдейская бронза", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(2, 17), "stack": 99},
	"bog_oak": {"name": "Морёный дуб", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(0, 17), "stack": 99},
	"sailcloth": {"name": "Парусная ткань", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(6, 17), "stack": 99},
	"griffin_hide": {"name": "Шкура грифона", "slot": "material", "dmg": 0, "armor": 0, "icon": Vector2i(8, 17), "stack": 99},
	# трофеи — падают с врагов; из них в мастерской делают компоненты (relics.gd)
	"slime_gel": {"name": "Сгусток слизи", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(2, 18), "stack": 99},
	"wolf_fang": {"name": "Клык вожака", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(9, 17), "stack": 99},
	"golem_shard": {"name": "Осколок ядра голема", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(2, 17), "stack": 99},
	"bell_tongue": {"name": "Язык колокола", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(8, 11), "stack": 99},
	"recipe_bell_hammer": {"name": "Рецепт: Молот глубин", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "bell_hammer"},
	"bell_hammer": {"name": "Молот глубин", "slot": "weapon", "dmg": 24, "armor": 0, "art": "hammer", "relic": true,
		"grants": ["giant_slayer", "armor_breaker"], "glow": Color.CADET_BLUE, "icon": Vector2i(11, 5)},
	"echo_dust": {"name": "Прах эха", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(2, 20), "stack": 99},
	"elite_mark": {"name": "Метка чемпиона", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(4, 18), "stack": 99},
	# компоненты — из трофеев; из компонентов — реликвии
	"acid_essence": {"name": "Кислотная эссенция", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(2, 9), "stack": 20, "component": true},
	"pack_charm": {"name": "Оберег стаи", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(8, 11), "stack": 20, "component": true},
	"golem_heart": {"name": "Сердце голема", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "component": true},
	"lantern_soul": {"name": "Душа фонаря", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(9, 10), "stack": 20, "component": true},
	"champion_seal": {"name": "Печать чемпиона", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 20, "component": true},
	# суперредкие находки: по одной у каждого врага (finds.gd); лишняя разбирается на пыль удачи
	"slime_tear": {"name": "Слеза топи", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.45, 1.0, 0.8)},
	"wasp_amber": {"name": "Янтарь с осой", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.72, 0.25)},
	"split_tusk": {"name": "Расколотый бивень", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.9, 0.7)},
	"silver_fang": {"name": "Серебряный клык", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.75, 0.88, 1.0)},
	"live_thread": {"name": "Живая нить", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.8, 0.6, 1.0)},
	"bear_claw": {"name": "Коготь Шатуна", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.6, 0.85, 1.0)},
	"mute_throat": {"name": "Немая гортань", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.85, 0.65, 0.85)},
	"name_plate": {"name": "Имя на медной пластинке", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.65, 0.42)},
	"scorched_key": {"name": "Закопчённый ключ", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.78, 0.88, 0.96)},
	"violet_spore": {"name": "Лиловая спора", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.78, 0.88, 0.96)},
	"amber_light": {"name": "Янтарная искра", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.78, 0.88, 0.96)},
	"pike_hook": {"name": "Крючок Старой Щуки", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.78, 0.88, 0.96)},
	"mother_pearl": {"name": "Сердце грибницы", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.78, 0.88, 0.96)},
	"lake_pincer": {"name": "Перламутровая клешня", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.7, 0.82, 1.0)},
	"reed_scale": {"name": "Изумрудная чешуйка", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.35, 0.95, 0.75)},
	"founder_ladle": {"name": "Ковш литейщика", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.7, 0.35)},
	"machine_valve": {"name": "Клапан машины", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.55, 0.9, 0.8)},
	"severin_chalk": {"name": "Мел Северина", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.95, 0.93, 0.85)},
	"griffin_quill": {"name": "Маховое перо грифона", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.95, 0.75, 0.5)},
	"stone_heart": {"name": "Сердце каменной птицы", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.5, 0.85, 1.0)},
	"storm_crest": {"name": "Корона Буревестника", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.6, 0.8, 1.0)},
	"drowned_watch": {"name": "Часы утопца", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.5, 0.9, 0.7)},
	"jelly_lamp": {"name": "Огонёк медузы", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.7, 0.85)},
	"choir_candle": {"name": "Свеча Хора", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.85, 0.5)},
	"glass_sting": {"name": "Стеклянное жало", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.8, 0.4)},
	"blank_face": {"name": "Гладкая грань", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.6, 1.0, 0.88)},
	"mirror_shard": {"name": "Осколок Зеркального", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.7, 1.0, 0.95)},
	"caravan_seal": {"name": "Печать обоза", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.75, 0.4)},
	"red_fletching": {"name": "Алое оперение", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.4, 0.4)},
	"ataman_coin": {"name": "Пробитая монета Атамана", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.85, 0.4)},
	"blood_pearl": {"name": "Кровавая жемчужина", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.45, 0.5)},
	"bog_lantern": {"name": "Болотный огонёк", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.7, 1.0, 0.6)},
	"crooked_shard": {"name": "Кривой осколок удачи", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.8, 0.4)},
	"bell_bronze": {"name": "Осколок колокольной бронзы", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(0.95, 0.8, 0.4)},
	"cracked_bell": {"name": "Треснувший колокольчик", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.82, 0.35)},
	"core_spark": {"name": "Искра ядра", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.6, 0.2)},
	"severin_seal": {"name": "Печать Северина", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.4, 0.35)},
	"family_locket": {"name": "Чужой медальон", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.75, 0.55)},
	"live_ember": {"name": "Негаснущий уголёк", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 20, "find": true, "glow": Color(1.0, 0.55, 0.2)},
	"luck_dust": {"name": "Пыль удачи", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(15, 12), "stack": 99, "glow": Color(1.0, 0.85, 0.4)},
	# рецепты реликвий — выбиваются или собираются из обрывков; клик в сумке — изучить навсегда (relics.gd)
	"recipe_scrap": {"name": "Обрывок рецепта", "slot": "trophy", "dmg": 0, "armor": 0, "icon": Vector2i(10, 13), "stack": 99},
	# карты местности — клик в сумке: локация на мини-карте открыта целиком, видны лагеря зверей; карта тратится
	"map_meadow": {"name": "Карта: Тихие луга", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "meadow"},
	"map_burnt": {"name": "Карта: Сгоревший квартал", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "burnt"},
	"map_forest": {"name": "Карта: Волчий лес", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "forest"},
	"map_cave": {"name": "Карта: Пещера эха", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "cave"},
	"map_highlands": {"name": "Карта: Северный перевал", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "highlands"},
	"map_mine": {"name": "Карта: Затопленная шахта", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "mine"},
	"map_arena": {"name": "Карта: Круг Голема", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "arena"},
	"map_foundry": {"name": "Карта: Литейная", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "foundry"},
	"map_sky": {"name": "Карта: Парящие скалы", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "sky"},
	"map_sunken": {"name": "Карта: Утонувший город", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "sunken"},
	"map_sands": {"name": "Карта: Стеклянные пески", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "sands"},
	"map_tract": {"name": "Карта: Западный тракт", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "tract"},
	"map_swamp": {"name": "Карта: Гнилые топи", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(12, 13), "stack": 5, "map": "swamp"},
	"recipe_acid_blade": {"name": "Рецепт: Разъедающий клинок", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "acid_blade"},
	"recipe_moon_bow": {"name": "Рецепт: Лук Лунной стаи", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "moon_bow"},
	"recipe_mountain_hammer": {"name": "Рецепт: Молот Каменной Горы", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "mountain_hammer"},
	"recipe_soul_lantern": {"name": "Рецепт: Фонарь душ", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "soul_lantern"},
	"recipe_shadow_fang": {"name": "Рецепт: Клык тени", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "shadow_fang"},
	"recipe_dawn_scepter": {"name": "Рецепт: Скипетр Рассвета", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "dawn_scepter"},
	"recipe_tusk_axe": {"name": "Рецепт: Топор Вепря", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "tusk_axe"},
	"recipe_silent_dagger": {"name": "Рецепт: Кинжал Тишины", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "silent_dagger"},
	"recipe_weaver_cloak": {"name": "Рецепт: Плащ Ткачихи", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "weaver_cloak"},
	"recipe_backwater_charm": {"name": "Рецепт: Оберег заводи", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "backwater_charm"},
	"recipe_master_apron": {"name": "Рецепт: Фартук мастера", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "master_apron"},
	"recipe_storm_feather": {"name": "Рецепт: Перо Буревестника", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "storm_feather"},
	"recipe_choir_fork": {"name": "Рецепт: Камертон Хора", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "choir_fork"},
	"recipe_mirror_visor": {"name": "Рецепт: Зеркальное забрало", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "mirror_visor"},
	"recipe_ataman_cloak": {"name": "Рецепт: Плащ Атамана", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "ataman_cloak"},
	"recipe_bog_boots": {"name": "Рецепт: Сапоги Дозорного", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "bog_boots"},
	"recipe_hive_amulet": {"name": "Рецепт: Амулет Улья", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "hive_amulet"},
	"recipe_winter_plate": {"name": "Рецепт: Латы Зимы", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "winter_plate"},
	"recipe_deep_shield": {"name": "Рецепт: Щит Глубин", "slot": "use", "dmg": 0, "armor": 0, "icon": Vector2i(11, 13), "stack": 5, "teaches": "deep_shield"},
	# реликвии — именное оружие из компонентов; art — чей спрайт, grants — дары, которые оно даёт владельцу
	"acid_blade": {"name": "Разъедающий клинок", "slot": "weapon", "dmg": 20, "armor": 0, "art": "sword", "relic": true,
		"grants": ["poisoned_blade", "armor_breaker"], "glow": Color(0.5, 1.0, 0.35), "icon": Vector2i(1, 5)},
	"moon_bow": {"name": "Лук Лунной стаи", "slot": "weapon", "dmg": 18, "armor": 0, "art": "bow", "relic": true,
		"grants": ["frost_touch", "steady_aim"], "glow": Color(0.6, 0.8, 1.0), "icon": Vector2i(3, 6)},
	"mountain_hammer": {"name": "Молот Каменной Горы", "slot": "weapon", "dmg": 24, "armor": 0, "art": "hammer", "relic": true,
		"grants": ["knockback", "giant_slayer"], "glow": Color(1.0, 0.7, 0.35), "icon": Vector2i(11, 5)},
	"soul_lantern": {"name": "Фонарь душ", "slot": "weapon", "dmg": 19, "armor": 0, "art": "staff", "relic": true,
		"grants": ["mana_thief", "storm_caller"], "glow": Color(0.7, 0.55, 1.0), "icon": Vector2i(8, 6)},
	"shadow_fang": {"name": "Клык тени", "slot": "weapon", "dmg": 16, "armor": 0, "art": "dagger", "relic": true,
		"grants": ["first_strike", "bleeder"], "glow": Color(0.45, 0.9, 0.5), "icon": Vector2i(6, 5)},
	"dawn_scepter": {"name": "Скипетр Рассвета", "slot": "weapon", "dmg": 15, "armor": 0, "art": "wand", "relic": true,
		"grants": ["gentle_hands", "healing_aura"], "glow": Color(1.0, 0.9, 0.5), "icon": Vector2i(9, 6)},
	"tusk_axe": {"name": "Топор Вепря", "slot": "weapon", "dmg": 23, "armor": 0, "art": "axe", "relic": true,
		"grants": ["stunner", "momentum"], "glow": Color(1.0, 0.82, 0.5), "icon": Vector2i(2, 5)},
	"silent_dagger": {"name": "Кинжал Тишины", "slot": "weapon", "dmg": 16, "armor": 0, "art": "dagger", "relic": true,
		"grants": ["deadly_crit", "counter"], "glow": Color(0.8, 0.55, 0.85), "icon": Vector2i(6, 5)},
	"weaver_cloak": {"name": "Плащ Ткачихи", "slot": "back", "dmg": 0, "armor": 2, "stuff": "cloth", "relic": true,
		"grants": ["evasive", "long_dash"], "glow": Color(0.8, 0.6, 1.0), "icon": Vector2i(6, 7)},
	"backwater_charm": {"name": "Оберег заводи", "slot": "neck", "dmg": 0, "armor": 1, "stuff": "ingot", "relic": true,
		"grants": ["evasive", "poison_immune"], "glow": Color(0.35, 0.95, 0.75), "icon": Vector2i(9, 8)},
	"master_apron": {"name": "Фартук мастера", "slot": "body", "dmg": 0, "armor": 4, "art": "jerkin", "kind": "leather", "relic": true,
		"grants": ["counter", "elemental_heart"], "glow": Color(1.0, 0.62, 0.3), "icon": Vector2i(9, 8)},
	"storm_feather": {"name": "Перо Буревестника", "slot": "neck", "dmg": 0, "armor": 1, "stuff": "ingot", "relic": true,
		"grants": ["long_dash", "storm_caller"], "glow": Color(0.55, 0.85, 1.0), "icon": Vector2i(9, 8)},
	"choir_fork": {"name": "Камертон Хора", "slot": "weapon", "dmg": 21, "armor": 0, "art": "staff", "relic": true,
		"grants": ["quick_cast", "storm_caller"], "glow": Color(0.55, 0.9, 1.0), "icon": Vector2i(8, 6)},
	"mirror_visor": {"name": "Зеркальное забрало", "slot": "head", "dmg": 0, "armor": 4, "kind": "plate", "relic": true,
		"grants": ["evasive", "first_strike"], "glow": Color(0.65, 1.0, 0.92), "icon": Vector2i(1, 7)},
	"ataman_cloak": {"name": "Плащ Атамана", "slot": "back", "dmg": 0, "armor": 3, "stuff": "cloth", "relic": true,
		"grants": ["first_strike", "momentum"], "glow": Color(0.95, 0.45, 0.4), "icon": Vector2i(6, 7)},
	"bog_boots": {"name": "Сапоги Дозорного", "slot": "feet", "dmg": 0, "armor": 3, "art": "boots", "kind": "leather", "relic": true,
		"grants": ["swimmer", "mountain_goat"], "glow": Color(0.7, 0.95, 0.45), "icon": Vector2i(3, 8)},
	"hive_amulet": {"name": "Амулет Улья", "slot": "neck", "dmg": 0, "armor": 1, "stuff": "ingot", "relic": true,
		"grants": ["elemental_heart", "poison_immune"], "glow": Color(1.0, 0.72, 0.25), "icon": Vector2i(9, 8)},
	"winter_plate": {"name": "Латы Зимы", "slot": "body", "dmg": 0, "armor": 5, "art": "armor", "kind": "plate", "relic": true,
		"grants": ["juggernaut", "unbending"], "glow": Color(0.6, 0.85, 1.0), "icon": Vector2i(5, 7)},
	"deep_shield": {"name": "Щит Глубин", "slot": "offhand", "dmg": 0, "armor": 5, "art": "shield", "relic": true,
		"grants": ["blade_dancer", "shield_born"], "glow": Color(0.95, 0.8, 0.4), "icon": Vector2i(7, 7)},
	# добыча из Разлома: не куётся, выпадает с Тени (finds.gd, spare_minute.gd)
	"spare_minute": {"name": "Запасная минута", "slot": "neck", "dmg": 0, "armor": 1, "stuff": "ingot", "relic": true, "find": true,
		"grants": ["time_flow", "quick_cast"], "glow": Color(0.72, 0.55, 1.0), "icon": Vector2i(15, 10)},
	# подарки соседей на 35 уровне: не падают, не куются и не продаются (charms.gd, правила — item_guard.gd)
	"charm_watch": {"name": "Свисток дозора", "slot": "neck", "dmg": 0, "armor": 1, "stuff": "ingot", "keepsake": true, "icon": Vector2i(9, 8)},
	"charm_savva": {"name": "Дорожная бляха", "slot": "neck", "dmg": 0, "armor": 1, "stuff": "ingot", "keepsake": true, "icon": Vector2i(9, 8)},
	"charm_zahra": {"name": "Последний глоток", "slot": "neck", "dmg": 0, "armor": 1, "stuff": "ingot", "keepsake": true, "icon": Vector2i(9, 8)},
	"charm_fekla": {"name": "Стеклянный пузырь", "slot": "neck", "dmg": 0, "armor": 1, "stuff": "ingot", "keepsake": true, "icon": Vector2i(9, 8)},
	"charm_yana": {"name": "Кольцо от каната", "slot": "neck", "dmg": 0, "armor": 1, "stuff": "ingot", "keepsake": true, "icon": Vector2i(9, 8)},
	"charm_til": {"name": "Восковая пробка", "slot": "neck", "dmg": 0, "armor": 1, "stuff": "ingot", "keepsake": true, "icon": Vector2i(9, 8)},
}

# ---- деньги: всё хранится в медяках, показывается номиналами ----
const COIN_VALUES := [2000, 200, 20, 1]                       # платина, золото, серебро, медь
const COIN_NAMES := ["Платиновый Осколок", "Золотой", "Серебряник", "Медяк"]
const COIN_SHORT := ["пл.", "зол.", "сер.", "мед."]
const COIN_SHEET := preload("res://assets/custom/coins.png")     # медь, серебро, золото, платина
# цена предметов в медяках (до множителя редкости)
const VALUE := {"map_foundry": 65, "founder_ladle": 2300, "machine_valve": 2300, "severin_chalk": 4200, "master_apron": 5200, "recipe_master_apron": 1600, "map_sky": 60, "griffin_quill": 2100, "stone_heart": 2100, "storm_crest": 3900, "storm_feather": 4900, "recipe_storm_feather": 1500, "map_sunken": 55, "drowned_watch": 1900, "jelly_lamp": 1900, "choir_candle": 3600, "choir_fork": 4600, "recipe_choir_fork": 1400, "map_sands": 50, "glass_sting": 1700, "blank_face": 1700, "mirror_shard": 3300, "mirror_visor": 4300, "recipe_mirror_visor": 1300, "map_tract": 45, "caravan_seal": 1500, "red_fletching": 1500, "ataman_coin": 3000, "ataman_cloak": 4000, "recipe_ataman_cloak": 1200, "map_swamp": 40, "bog_iron": 26, "blood_pearl": 1500, "bog_lantern": 1500, "crooked_shard": 3000, "bog_boots": 3800, "recipe_bog_boots": 1200, "map_meadow": 10, "map_burnt": 15, "family_locket": 1500, "live_ember": 1500, "map_forest": 20, "map_cave": 30, "map_highlands": 30, "map_mine": 30, "map_arena": 30,
	"ore": 3, "coal": 2, "ingot": 10, "silver": 40, "wood": 2, "cloth": 2, "hide": 3, "fish": 2, "herb": 2, "rich_ore": 12, "oak": 10, "rich_wood": 8, "rich_cloth": 12, "rich_hide": 12, "rich_fish": 8, "rich_herb": 8, "cobalt_ore": 24, "cobalt": 70, "linen": 6, "silk": 30, "moon_weave": 60, "ironwood": 20, "thick_hide": 24, "frostleaf": 12, "moonflower": 25, "frost_potion": 30, "moon_potion": 60, "gem": 60, "ancient_wood": 45, "moon_silk": 45, "prime_hide": 45, "star_iron": 60, "guild_bronze": 90, "bog_oak": 90, "sailcloth": 90, "griffin_hide": 90,
	"bell_tongue": 65, "recipe_bell_hammer": 1500, "bell_hammer": 4500, "recipe_scrap": 25, "recipe_acid_blade": 700, "recipe_moon_bow": 900, "recipe_mountain_hammer": 1500,
	"recipe_soul_lantern": 1100, "recipe_shadow_fang": 1100, "recipe_dawn_scepter": 1200,
	"tusk_axe": 3800, "recipe_tusk_axe": 1200, "silent_dagger": 3800, "recipe_silent_dagger": 1200, "weaver_cloak": 3500, "recipe_weaver_cloak": 1100, "hive_amulet": 3500, "spare_minute": 4200, "recipe_hive_amulet": 1100, "winter_plate": 4200, "recipe_winter_plate": 1400, "deep_shield": 4200, "recipe_deep_shield": 1400,
	"slime_gel": 2, "wolf_fang": 6, "golem_shard": 40, "echo_dust": 5, "elite_mark": 30,
	"acid_essence": 60, "pack_charm": 120, "golem_heart": 300, "lantern_soul": 150, "champion_seal": 260,
	"acid_blade": 2500, "moon_bow": 3000, "mountain_hammer": 4500, "soul_lantern": 3500, "shadow_fang": 3500, "dawn_scepter": 3800,
	"scorched_key": 1500, "violet_spore": 1500, "amber_light": 1500, "pike_hook": 1500, "mother_pearl": 1500,
	"lake_pincer": 1500, "reed_scale": 1500, "backwater_charm": 3500, "recipe_backwater_charm": 1100,
	"slime_tear": 1500, "wasp_amber": 1500, "split_tusk": 1500, "silver_fang": 1500, "live_thread": 1500, "bear_claw": 1500, "mute_throat": 1500, "name_plate": 1500, "bell_bronze": 1500, "cracked_bell": 1500, "core_spark": 3000, "severin_seal": 3000, "luck_dust": 300,
	"shield": 14, "meal": 4, "moon_trout": 32, "keeper_soup": 48, "scroll": 7, "book": 9,"sword": 12, "axe": 15, "dagger": 9, "staff": 14, "wand": 11, "bow": 13, "hammer": 15, "jerkin": 14,
	"helm": 10, "hood": 6, "armor": 18, "robe": 12,
	"boots": 6, "potion": 8, "abyss_blade": 6000, "dawn_crown": 6000}
const LEVEL_VALUE := 0.25          # цена снаряжения: +25% за каждый уровень предмета сверх первого
const RARITY_VALUE := [1, 3, 10, 40, 220, 1500]
const COIN_DROPS := {"founder": [24, 54], "furnace_machine": [26, 58], "boss_severin": [900, 1450], "griffin": [22, 50], "stone_bird": [20, 46], "boss_stormbird": [780, 1280], "drowned": [20, 46], "jellyfish": [16, 38], "boss_choir": [700, 1150], "scorpion": [17, 40], "glass_double": [18, 42], "boss_mirror": [620, 1020], "shield_bandit": [15, 36], "bow_bandit": [13, 32], "boss_ataman": [560, 940], "leech": [10, 24], "bogman": [14, 34], "boss_bog_mother": [500, 850], "mushroomer": [7, 18], "firefly": [8, 19], "boss_pike": [200, 360], "boss_mushroom": [240, 400], "crab": [6, 17], "water_snake": [7, 18], "shade": [30, 60], "looter": [6, 16], "ember_dog": [3, 9], "arsonist": [40, 70], "shell": [12, 22], "ringer": [8, 15], "warden": [600, 950], "slime": [2, 7], "wolf": [8, 34], "boar": [5, 16], "spider": [7, 20], "wasp": [2, 6], "bear": [25, 60], "bat": [5, 12], "golem": [450, 900], "undead": [12, 30]}
const ICON_SHEET := preload("res://assets/icons/shikashi_icons.png")
# Своё оружие (tools/art/gen_art.py): строки — тип, столбцы — редкость 0..5.
const WEAPON_SHEET := preload("res://assets/custom/weapons.png")
const WEAPON_ROWS := ["sword", "axe", "dagger", "abyss_blade", "staff", "wand", "bow", "hammer"]
const UI_ICONS := {"gold": Vector2i(10, 12), "bag": Vector2i(0, 10), "trade": Vector2i(13, 12)}
const SLOT_ICONS := {"weapon": Vector2i(1, 5), "head": Vector2i(1, 7), "body": Vector2i(5, 7), "feet": Vector2i(3, 8), "offhand": Vector2i(7, 7), "back": Vector2i(6, 7), "neck": Vector2i(9, 8)}
var _icon_cache := {}
const COMMON_BASES := ["sword", "axe", "dagger", "staff", "wand", "bow", "hammer", "helm", "hood", "armor", "jerkin",
	"robe", "boots"]
# Как бьёт оружие: ближние стили — взмах, дальние (bolt, shot) — снаряд по прямой.
const WEAPON_STYLE := {"sword": "slash", "abyss_blade": "slash", "axe": "chop", "hammer": "chop", "dagger": "stab",
	"staff": "bolt", "wand": "bolt", "bow": "shot"}
const KIND_NAMES := {"plate": "латы", "leather": "кожа", "cloth": "ткань"}
const UNIQUE_BASES := ["abyss_blade", "dawn_crown"]

const RARITY_NAMES := ["Обычный", "Необычный", "Редкий", "Эпический", "Легендарный", "Мифический"]
const RARITY_COLORS := [
	Color(0.82, 0.82, 0.82), Color(0.35, 0.9, 0.35), Color(0.3, 0.6, 1.0),
	Color(0.75, 0.4, 1.0), Color(1.0, 0.6, 0.1), Color(1.0, 0.22, 0.38),
]
const RARITY_MULT := [1.0, 1.4, 2.0, 2.8, 3.8, 5.2]   # шаг между редкостями заметный
const LEVEL_STEP := 0.15                                # уровень предмета: +15% характеристик за уровень
const SHINY_COLOR := Color(1.0, 0.88, 0.3)

# Веса редкостей на 100 000 бросков.
const MOB_WEIGHTS := [70000, 22000, 6500, 1300, 180, 20]   # мифик ≈ 1 из 5000 дропов
const BOSS_WEIGHTS := [0, 35000, 40000, 20000, 4500, 500]  # мифик ≈ 1 из 200 дропов
const LEADER_WEIGHTS := [0, 56000, 32000, 10500, 1400, 100]   # вожак лагеря: вещь всегда не хуже необычной
const OWN_CLASS_CHANCE := 0.6      # доля находок для класса получателя; остальное — случайное, на обмен и продажу
const MOB_DROP_CHANCE := 0.08      # вещь с обычного врага — примерно 1 из 12 (было почти с каждого); элита и боссы — всегда
const BOSS_DROPS := 4
const SHINY_CHANCE := 0.001          # "сияющая" версия любого предмета: 1 из 1000
const BOSS_UNIQUE_CHANCE := 0.0025   # уникальный предмет босса: ~1% за убийство голема

const ENEMIES := {
	"shell": {"name": "Панцирник", "hp": 560, "dmg": 52, "speed": 62.0, "radius": 16.0,
		"aggro": 142.0, "cooldown": 2.4, "color": Color.SLATE_GRAY},
	"ringer": {"name": "Звонарь", "hp": 330, "dmg": 32, "speed": 61.0, "radius": 12.0,
		"aggro": 146.0, "cooldown": 2.5, "color": Color.GOLDENROD},
	"warden": {"name": "Колокольный Страж", "hp": 6200, "dmg": 80, "speed": 66.0, "radius": 30.0,
		"aggro": 190.0, "cooldown": 2.8, "color": Color.DARK_GOLDENROD},
	"looter": {"name": "Мародёр", "hp": 26, "dmg": 7, "speed": 108.0, "radius": 13.0,
		"aggro": 180.0, "cooldown": 1.3, "color": Color(0.42, 0.32, 0.27)},
	"ember_dog": {"name": "Тлеющий пёс", "hp": 22, "dmg": 7, "speed": 128.0, "radius": 14.0,
		"aggro": 200.0, "cooldown": 1.1, "color": Color(0.95, 0.5, 0.2)},
	"arsonist": {"name": "Поджигатель", "hp": 34, "dmg": 8, "speed": 92.0, "radius": 18.0, "leash": 260.0,
		"aggro": 180.0, "cooldown": 1.7, "color": Color(0.95, 0.45, 0.15)},
	"mushroomer": {"name": "Грибник", "hp": 55, "dmg": 10, "speed": 66.0, "radius": 14.0, "aggro": 165.0, "cooldown": 1.5, "color": Color(0.65, 0.8, 0.68)},
	"firefly": {"name": "Светлячок", "hp": 34, "dmg": 9, "speed": 117.0, "radius": 10.0, "aggro": 165.0, "cooldown": 1.5, "color": Color(0.65, 0.8, 0.68), "fly": true},
	"boss_pike": {"name": "Старая Щука", "hp": 195, "dmg": 11, "speed": 103.0, "radius": 22.0, "aggro": 230.0, "cooldown": 1.5, "color": Color(0.65, 0.8, 0.68)},
	"boss_mushroom": {"name": "Мать-Гриб", "hp": 210, "dmg": 12, "speed": 54.0, "radius": 24.0, "aggro": 230.0, "cooldown": 1.5, "color": Color(0.65, 0.8, 0.68)},
	"founder": {"name": "Литейщик", "hp": 88, "dmg": 15, "speed": 62.0, "radius": 14.0, "aggro": 150.0, "cooldown": 1.5, "color": Color(0.75, 0.5, 0.34)},
	"furnace_machine": {"name": "Машина Северина", "hp": 104, "dmg": 16, "speed": 56.0, "radius": 18.0, "aggro": 150.0, "cooldown": 1.7, "color": Color(0.6, 0.38, 0.32)},
	"boss_severin": {"name": "Северин", "hp": 860, "dmg": 18, "speed": 58.0, "radius": 22.0, "aggro": 340.0, "cooldown": 1.5, "leash": 520.0, "color": Color(0.62, 0.46, 0.34)},
	"griffin": {"name": "Грифон", "hp": 78, "dmg": 14, "speed": 96.0, "radius": 17.0, "aggro": 180.0, "cooldown": 1.5, "color": Color(0.82, 0.58, 0.36), "fly": true},
	"stone_bird": {"name": "Каменная птица", "hp": 84, "dmg": 14, "speed": 60.0, "radius": 14.0, "aggro": 110.0, "cooldown": 1.6, "color": Color(0.62, 0.64, 0.7)},
	"boss_stormbird": {"name": "Буревестник", "hp": 760, "dmg": 17, "speed": 74.0, "radius": 32.0, "aggro": 330.0, "cooldown": 1.5, "leash": 420.0, "color": Color(0.36, 0.48, 0.74), "fly": true},
	"drowned": {"name": "Утопец", "hp": 74, "dmg": 13, "speed": 70.0, "radius": 15.0, "aggro": 180.0, "cooldown": 1.5, "color": Color(0.42, 0.56, 0.6)},
	"jellyfish": {"name": "Медуза", "hp": 48, "dmg": 14, "speed": 62.0, "radius": 13.0, "aggro": 170.0, "cooldown": 1.5, "color": Color(0.8, 0.6, 0.82)},
	"boss_choir": {"name": "Хор утопленных", "hp": 700, "dmg": 16, "speed": 40.0, "radius": 34.0, "aggro": 230.0, "cooldown": 1.6, "leash": 330.0, "color": Color(0.5, 0.66, 0.72)},
	"scorpion": {"name": "Стеклянный скорпион", "hp": 66, "dmg": 12, "speed": 92.0, "radius": 15.0, "aggro": 180.0, "cooldown": 1.4, "color": Color(0.82, 0.58, 0.32)},
	"glass_double": {"name": "Стеклянный двойник", "hp": 50, "dmg": 13, "speed": 98.0, "radius": 14.0, "aggro": 170.0, "cooldown": 1.4, "color": Color(0.45, 0.8, 0.74)},
	"boss_mirror": {"name": "Зеркальный", "hp": 580, "dmg": 15, "speed": 84.0, "radius": 24.0, "aggro": 210.0, "cooldown": 1.4, "leash": 330.0, "color": Color(0.6, 0.95, 0.88)},
	"shield_bandit": {"name": "Разбойник со щитом", "hp": 62, "dmg": 11, "speed": 84.0, "radius": 15.0, "aggro": 185.0, "cooldown": 1.5, "color": Color(0.62, 0.42, 0.28)},
	"bow_bandit": {"name": "Разбойник с луком", "hp": 40, "dmg": 11, "speed": 96.0, "radius": 13.0, "aggro": 220.0, "cooldown": 1.5, "color": Color(0.45, 0.52, 0.32)},
	"boss_ataman": {"name": "Атаман", "hp": 520, "dmg": 14, "speed": 88.0, "radius": 24.0, "aggro": 220.0, "cooldown": 1.4, "leash": 330.0, "color": Color(0.6, 0.25, 0.28)},
	"leech": {"name": "Пиявка", "hp": 32, "dmg": 8, "speed": 92.0, "radius": 13.0, "aggro": 175.0, "cooldown": 1.3, "color": Color(0.62, 0.2, 0.3)},
	"bogman": {"name": "Болотник", "hp": 58, "dmg": 11, "speed": 66.0, "radius": 16.0, "aggro": 170.0, "cooldown": 1.7, "color": Color(0.45, 0.42, 0.28)},
	"boss_bog_mother": {"name": "Болотная Матка", "hp": 480, "dmg": 13, "speed": 62.0, "radius": 30.0, "aggro": 230.0, "cooldown": 1.6, "leash": 340.0, "color": Color(0.5, 0.62, 0.32)},
	"crab": {"name": "Краб", "hp": 46, "dmg": 10, "speed": 90.0, "radius": 14.0,
		"aggro": 170.0, "cooldown": 1.4, "color": Color(0.42, 0.55, 0.66)},
	"water_snake": {"name": "Водяная змея", "hp": 34, "dmg": 11, "speed": 124.0, "radius": 13.0,
		"aggro": 210.0, "cooldown": 1.2, "color": Color(0.36, 0.7, 0.62)},
	"undead": {"name": "Пещерный мертвец", "hp": 58, "dmg": 14, "speed": 95.0, "radius": 15.0,
		"aggro": 180.0, "cooldown": 1.6, "color": Color(0.5, 0.75, 0.55)},
	"slime": {"name": "Слизень", "hp": 24, "dmg": 6, "speed": 82.0, "radius": 14.0,
		"aggro": 260.0, "cooldown": 1.0, "color": Color(0.3, 0.62, 0.55)},
	"wolf": {"name": "Волк", "hp": 40, "dmg": 10, "speed": 132.0, "radius": 15.0,
		"aggro": 320.0, "cooldown": 0.9, "color": Color(0.55, 0.55, 0.62)},
	"boar": {"name": "Кабан", "hp": 55, "dmg": 9, "speed": 104.0, "radius": 15.0,
		"aggro": 150.0, "cooldown": 1.3, "color": Color(0.45, 0.33, 0.24)},
	"spider": {"name": "Лесной паук", "hp": 34, "dmg": 9, "speed": 118.0, "radius": 13.0,
		"aggro": 230.0, "cooldown": 1.2, "color": Color(0.3, 0.27, 0.35)},
	"wasp": {"name": "Луговая оса", "hp": 16, "dmg": 5, "speed": 140.0, "radius": 10.0, "fly": true,
		"aggro": 190.0, "cooldown": 0.8, "color": Color(0.9, 0.72, 0.2)},
	"bear": {"name": "Бурый медведь", "hp": 170, "dmg": 22, "speed": 92.0, "radius": 20.0,
		"aggro": 170.0, "cooldown": 1.8, "color": Color(0.4, 0.28, 0.18)},
	"bat": {"name": "Пещерная мышь", "hp": 22, "dmg": 7, "speed": 150.0, "radius": 10.0, "fly": true,
		"aggro": 220.0, "cooldown": 0.9, "color": Color(0.35, 0.3, 0.4)},
	"shade": {"name": "Тень", "hp": 2300, "dmg": 6, "speed": 120.0, "radius": 13.0,
		"aggro": 300.0, "cooldown": 1.2, "color": Color(0.5, 0.36, 0.82)},
	"golem": {"name": "Каменный Голем", "hp": 1500, "dmg": 22, "speed": 78.0, "radius": 34.0,
		"aggro": 420.0, "cooldown": 1.4, "color": Color(0.55, 0.43, 0.32)},
}


## Разложить сумму в медяках на номиналы: [платина, золото, серебро, медь].
func split_coins(total: int) -> Array:
	var out := []
	var rest := maxi(0, total)
	for v in COIN_VALUES:
		out.append(rest / v)
		rest = rest % v
	return out


func format_coins(total: int) -> String:
	var parts := PackedStringArray()
	var s := split_coins(total)
	for i in 4:
		if s[i] > 0:
			parts.append("%d %s" % [s[i], COIN_SHORT[i]])
	return " ".join(parts) if parts.size() > 0 else "0 мед."


## Иконка монеты по номиналу (0 платина .. 3 медь).
func coin_icon(denom: int) -> AtlasTexture:
	var key := "coin%d" % denom
	if not _icon_cache.has(key):
		var t := AtlasTexture.new()
		t.atlas = COIN_SHEET
		t.region = Rect2([3, 2, 1, 0][denom] * 32, 0, 32, 32)
		_icon_cache[key] = t
	return _icon_cache[key]


func make_coins(amount: int) -> Dictionary:
	var it := make("coins", 0, "", false)
	it.count = maxi(1, amount)
	return it


func make_potion(count := 1) -> Dictionary:
	var it := make("potion", 0, "", false)
	it.count = count
	return it


func is_stack(it: Dictionary) -> bool:
	return BASES[it.base].has("stack")


## Цена в медяках (столько платит торговка; купить у неё — втрое дороже).
func value(it: Dictionary) -> int:
	if it.base == "coins":
		return int(it.get("count", 0))
	if BASES[it.base].get("relic", false) or BASES[it.base].get("unique", false):
		return int(VALUE.get(it.base, 2500)) * 10          # именная вещь: твёрдая цена, иначе одна продажа ломает всю экономику
	var v: int = VALUE.get(it.base, 5) * RARITY_VALUE[int(it.rarity)] * (5 if it.shiny else 1)
	if BASES[it.base].slot in SLOTS:
		v = roundi(v * (1.0 + LEVEL_VALUE * (int(it.get("lvl", 1)) - 1)))
	return roundi(v * Affixes.value_mult(it)) * int(it.get("count", 1)) * (3 if it.get("golden", false) else 1)


## Клетки листа, где нарисована вещь, которая есть в игре: берём наш рисунок, чтобы она везде выглядела одинаково.
const SAME := {Vector2i(5, 7): "armor", Vector2i(0, 9): "potion", Vector2i(1, 5): "sword", Vector2i(1, 6): "shield", Vector2i(15, 12): "gem", Vector2i(3, 17): "ingot",
	Vector2i(0, 17): "wood", Vector2i(3, 16): "fish", Vector2i(7, 17): "cloth", Vector2i(11, 13): "scroll", Vector2i(2, 8): "boots", Vector2i(1, 7): "helm"}
const TOOL_CELLS := {Vector2i(1, 10): 0, Vector2i(2, 10): 1, Vector2i(0, 16): 3, Vector2i(4, 10): 5}      # столбец в tools.png


## Значок 32×32 по клетке листа Shikashi; вещи из игры — нашим рисунком.
func icon_at(cell: Vector2i) -> AtlasTexture:
	if SAME.has(cell):
		return DrawnIcons.get_icon(SAME[cell])
	if not _icon_cache.has(cell) and TOOL_CELLS.has(cell):
		var tool := AtlasTexture.new()
		tool.atlas = preload("res://assets/custom/tools.png")
		tool.region = Rect2(TOOL_CELLS[cell] * 20, 20, 20, 20)
		_icon_cache[cell] = tool
	if not _icon_cache.has(cell):
		var t := AtlasTexture.new()
		t.atlas = ICON_SHEET
		t.region = Rect2(cell.x * 32, cell.y * 32, 32, 32)
		_icon_cache[cell] = t
	return _icon_cache[cell]


func icon(it: Dictionary) -> AtlasTexture:
	if it.base == "coins":
		var s := split_coins(int(it.get("count", 1)))
		for i in 4:
			if s[i] > 0:
				return coin_icon(i)
		return coin_icon(3)
	var drawn := DrawnIcons.get_icon(str(it.base), int(it.get("rarity", 0)))
	if drawn != null:
		return drawn
	var row := WEAPON_ROWS.find(art_base(it.base))
	if row >= 0:
		var key := "w%d_%d" % [row, int(it.rarity)]
		if not _icon_cache.has(key):
			var t := AtlasTexture.new()
			t.atlas = WEAPON_SHEET
			t.region = Rect2(int(it.rarity) * 32, row * 32, 32, 32)
			_icon_cache[key] = t
		return _icon_cache[key]
	return icon_at(BASES[it.base].icon)


func new_uid() -> String:
	return "%d-%d" % [Time.get_ticks_usec(), randi()]


func roll_rarity(weights: Array) -> int:
	var total := 0
	for w in weights:
		total += int(w)
	var r := randi() % total
	for i in weights.size():
		if r < int(weights[i]):
			return i
		r -= int(weights[i])
	return 0


## Вещи, которые носит этот класс: своё оружие, своя броня, обувь, латникам — ещё и щит.
func class_bases(cls: String) -> Array:
	var c: Dictionary = Rules.CLASSES.get(cls, {})
	if c.is_empty():
		return COMMON_BASES
	var own := COMMON_BASES.filter(func(base): return base in c.weapons if BASES[base].slot == "weapon" else Rules.kind_fits(c, BASES[base]))
	if "plate" in c.armor:
		own.append("shield")
	return own


func roll_drop(boss: bool, mods: Dictionary = {}, rarity_shift: int = 0, cls := "", leader := false) -> Dictionary:
	var shiny := randf() < SHINY_CHANCE
	if boss and randf() < BOSS_UNIQUE_CHANCE:
		return make(UNIQUE_BASES.pick_random(), 5, "", shiny)
	var weights: Array = (BOSS_WEIGHTS if boss else LEADER_WEIGHTS if leader else MOB_WEIGHTS).duplicate()
	for i in weights.size():
		var bonus := float(mods.get("rare_find", 0.0)) if i >= 2 else 0.0
		var weight := float(weights[i]) * maxf(0.0, 1.0 + bonus)
		if i >= 4:
			weight *= 1.0 + float(mods.get("mega_rare", 0.0))
		if i == 5:
			weight *= 1.0 + float(mods.get("mythic_find", 0.0))
		weights[i] = roundi(weight * 100.0)
	var rarity := clampi(roll_rarity(weights) + rarity_shift, 0, 5)
	var bases := class_bases(cls) if randf() < OWN_CLASS_CHANCE else COMMON_BASES
	return make(bases.pick_random(), rarity, "", shiny)


func make(base: String, rarity: int, finder: String, shiny: bool) -> Dictionary:
	var b: Dictionary = BASES[base]
	var gift: bool = b.get("keepsake", false)
	if gift:                                               # подарок у всех одинаковый: без случайных свойств и сияния
		rarity = 3
		shiny = false
	var mult: float = RARITY_MULT[rarity] * (1.5 if shiny else 1.0) * randf_range(0.95, 1.05)   # узкий разброс: редкая не сильнее эпической
	var uid := new_uid()
	return {
		"affixes": [] if gift else Affixes.roll(b.slot, rarity, uid, null, true),
		"uid": uid, "base": base, "rarity": rarity, "shiny": shiny,
		"dmg": int(round(b.dmg * mult)), "armor": int(round(b.armor * mult)),
		"finder": finder, "found": Time.get_date_string_from_system(), "serial": 0, "count": 1,
	}


## Приводит предмет из сети/файла к правильным типам. Пустой словарь = мусор.
func normalize(d) -> Dictionary:
	if not (d is Dictionary):
		return {}
	var base := str(d.get("base", ""))
	if not BASES.has(base):
		return {}
	var uid := str(d.get("uid", new_uid())).left(40)
	var rarity := clampi(int(d.get("rarity", 0)), 0, 5)
	var out := {
		"affixes": Affixes.roll(BASES[base].slot, rarity, uid, d.get("affixes")),
		"forge": _forge_of(base, d.get("forge", "")),
		"uid": uid, "base": base,
		"rarity": rarity, "shiny": bool(d.get("shiny", false)), "golden": bool(d.get("golden", false)), "socketed": bool(d.get("socketed", false)),
		"dmg": clampi(int(d.get("dmg", 0)), 0, 99999), "armor": clampi(int(d.get("armor", 0)), 0, 99999),
		"finder": str(d.get("finder", "")).left(20), "found": str(d.get("found", "")).left(12),
		"serial": maxi(0, int(d.get("serial", 0))),
		"count": clampi(int(d.get("count", 1)), 1, 99999999),
		"lvl": clampi(int(d.get("lvl", 1)), 1, 100),
		"temper": clampi(int(d.get("temper", 0)), 0, 3), "reforged": bool(d.get("reforged", false)),
	}
	if BASES[base].get("relic", false):
		if d.get("awake") is bool and d.awake:
			out.awake = true
			if str(d.get("memory", "")) in ["seen", "keep", "clean"]:
				out.memory = str(d.memory)
		elif d.get("trial") is Array and d.trial.size() == 2:
			out.trial = [clampi(int(d.trial[0]), 0, 99), clampi(int(d.trial[1]), 0, 1)]
	if BASES[base].get("keepsake", false):
		out.merge({"affixes": [], "rarity": 3, "shiny": false, "golden": false, "socketed": false, "serial": 0, "count": 1, "temper": 0, "reforged": false}, true)
		return out
	if d.get("lock") is bool:
		out.lock = d.lock
	var was = d.get("was")
	if was is Array and was.size() == 2 and was[0] is String and was[1] is String and Affixes.DETAILS.has(was[0]) and was[1] in out.affixes and was[0] not in out.affixes:
		out.was = [was[0], was[1]]
	return out


## Уровень предмета = уровень врага, с которого он упал (или ремесла): сильнее зона — сильнее вещи.
func apply_level(it: Dictionary, lvl: int) -> Dictionary:
	if BASES[it.base].slot not in SLOTS:
		return it
	it.lvl = clampi(lvl, 1, 100)
	var k := 1.0 + LEVEL_STEP * (int(it.lvl) - 1)
	it.dmg = int(round(int(it.dmg) * k))
	it.armor = int(round(int(it.armor) * k))
	return it


## Товар лавки без случайного разброса: на витрине и после покупки числа одинаковы.
func sale_item(base: String, rarity: int, level: int) -> Dictionary:
	var it := make(base, rarity, "Лавка Миры", false)
	it.dmg = roundi(BASES[base].dmg * RARITY_MULT[rarity])
	it.armor = roundi(BASES[base].armor * RARITY_MULT[rarity])
	return apply_level(it, level)


## Обычные вещи лавки растут с героем и всегда на уровень ниже его.
func shop_item(key: String, hero_level := 1) -> Dictionary:
	if key == "potion":
		return make_potion(1)
	if key != "rare_shield":
		return sale_item(key, 0, maxi(1, hero_level - 1))
	var shield := sale_item("shield", 2, maxi(1, hero_level - 1))
	shield.affixes = ["resolve", "harvest"]
	return shield


func _forge_of(base: String, value: Variant) -> String:
	var forge := preload("res://scripts/weapon_forge.gd")
	if BASES[base].slot == "weapon" and value in forge.OPTIONS.get(style_of({"base": base}), []):
		return value
	return ""


func slot_of(it: Dictionary) -> String:
	return BASES[it.base].slot


func is_jackpot(it: Dictionary) -> bool:
	return int(it.rarity) >= 4 or bool(it.shiny) or bool(it.get("golden", false)) or bool(BASES.get(it.get("base", ""), {}).get("find", false))


func color(it) -> Color:
	if not (it is Dictionary) or it.is_empty():
		return RARITY_COLORS[0]
	if BASES.has(it.get("base", "")) and BASES[it.base].has("glow"):
		return BASES[it.base].glow                      # у каждой реликвии свой цвет
	return SHINY_COLOR if it.shiny or it.get("golden", false) else RARITY_COLORS[int(it.rarity)]


func display_name(it: Dictionary) -> String:
	if it.base == "coins":
		return format_coins(int(it.get("count", 1)))
	var n: String = BASES[it.base].name
	if is_stack(it) and int(it.get("count", 1)) > 1:
		n += " ×%d" % int(it.count)
	if it.get("golden", false):
		n = "Золотой трофей: " + n
	if it.shiny:
		n = "★ " + n
	if it.get("awake", false):
		n = "✦ " + n
	if int(it.get("temper", 0)) > 0:
		n += " +%d" % int(it.temper)
	if int(it.serial) > 0:
		n += " #%d" % int(it.serial)
	return n


func tooltip(it: Dictionary) -> String:
	var b: Dictionary = BASES[it.base]
	var lines := PackedStringArray([display_name(it)])
	if b.has("food"):
		lines.append("Еда · лечит %d здоровья до бонусов" % b.food)
	if b.has("heal"):
		lines.append("Расходник · лечит %d здоровья" % b.heal)
		lines.append("Клик в сумке — выпить")
		lines.append("Цена у торговки: %s" % format_coins(value(it)))
		return "\n".join(lines)
	if it.get("forge", "") != "":
		lines.append("Ковка Горна · " + preload("res://scripts/weapon_forge.gd").NAMES[it.forge])
	if it.base == "golem_shard":
		lines.append("Рыбак у Пристани знает проход. Покажи осколок Горну для перековки оружия.")
	if b.slot == "material":
		var guide = load("res://scripts/item_guide.gd")
		lines.append("Ресурс ремёсел · хранится в мешке, места в сумке не занимает")
		lines.append("Где взять: " + guide.source(it.base))
		lines.append("Нужно для: " + guide.uses(it.base))
		lines.append("Цена у торговки: %s за штуку" % format_coins(int(VALUE.get(it.base, 1))))
		return "\n".join(lines)
	if b.has("teaches"):
		lines.append("Рецепт реликвии · клик в сумке — изучить навсегда")
		lines.append("Учит ковать: %s" % BASES[b.teaches].name)
		lines.append("Пока не прочитан, его можно продать или обменять")
		lines.append("Цена у торговки: %s" % format_coins(value(it)))
		return "\n".join(lines)
	if b.slot == "trophy":
		lines.append(("Суперредкая находка" if b.get("find", false) else ("Часть реликвии" if b.get("component", false) else "Трофей")) + " · мастерская Горна")
		lines.append("Хранится в мешке трофеев, места в сумке не занимает")
		lines.append("Где взять: " + load("res://scripts/item_guide.gd").source(it.base))
		lines.append("Нужно для: " + load("res://scripts/item_guide.gd").find_use(it.base))
		lines.append("Цена у торговки: %s" % format_coins(value(it)))
		return "\n".join(lines)
	if b.get("keepsake", false):                            # подарок: кто дал, что даёт сейчас и чего стоит этому герою
		var scene = get_tree().current_scene
		lines.append("Подарок · " + str(SLOT_NAMES[b.slot]))
		lines.append_array(load("res://scripts/charms.gd").lines(it.base, scene.me if scene != null and "me" in scene else {}))
		lines.append("Уровень предмета %d" % int(it.get("lvl", 1)))
		lines.append("Броня +%d" % int(it.armor))
		lines.append("Подарок: не продаётся")
		return "\n".join(lines)
	if b.get("relic", false):
		lines.append(("Пробуждённая реликвия · %s" if it.get("awake", false) else "Реликвия · %s") % (BASES[b.art].name if b.has("art") else SLOT_NAMES[b.slot]))
		var gifts := PackedStringArray()
		for g in b.grants:
			gifts.append(str(preload("res://scripts/gifts.gd").get_gift(g).get("name", g)))
		lines.append("★ Дары навсегда: " + ", ".join(gifts))
		var effect: String = preload("res://scripts/relic_skills.gd").TEXT.get(it.base, "")
		if effect != "":
			lines.append(effect)
		lines.append_array(load("res://scripts/relic_awake.gd").lines(it))
	if not b.get("relic", false):                           # у реликвии тип уже в заголовке
		lines.append("%s · %s%s" % [RARITY_NAMES[int(it.rarity)], SLOT_NAMES[b.slot],
			(" · " + KIND_NAMES[b.kind] + (" и " + KIND_NAMES[b.also] if b.has("also") else "")) if b.has("kind") else ""])
	if b.slot in SLOTS:
		lines.append("Уровень предмета %d" % int(it.get("lvl", 1)))
	var who: String = Rules.classes_for(it.base)
	if who != "":
		lines.append("Для класса: " + who)
	if it.shiny:
		lines.append("★ Сияющий вариант (шанс 1 из 1000)")
	if it.get("golden", false):
		lines.append("Золотой трофей: цена продажи ×3")
	if b.get("unique", false):
		lines.append("Уникальный трофей Каменного Голема")
	if int(it.dmg) > 0:
		lines.append("К базовому урону +%d" % int(it.dmg))
		if b.slot == "weapon":                          # тип оружия: сила одного удара и скорость
			var st: Array = attack_profile(style_of(it), it)
			lines.append("Один удар ×%.2f · %.1f удара/с без бонусов" % [float(st[1]), 1000.0 / float(st[0])])
			if not b.get("relic", false):
				lines.append("3 попадания ЛКМ · Умения [K] → Комбо")
			if not b.get("relic", false) and style_of(it) in ["slash", "stab", "chop"] and it.get("forge") != "cleave":
				lines.append("По группе · 2 цели по 63%, 3 по 45%, 5 по 29%")
	if int(it.armor) > 0:
		lines.append("Броня +%d" % int(it.armor))
	lines.append_array(Affixes.describe(it, b.slot, BASES))
	if str(it.finder) != "":
		lines.append("Найден: %s, %s" % [it.finder, it.found])
	if int(it.serial) > 0:
		lines.append("Серийный № %d в этом мире" % int(it.serial))
	if load("res://scripts/item_guard.gd").locked(it):
		lines.append("Под замком · правый клик в сумке — открыть")
	lines.append("Цена у торговки: %s" % format_coins(value(it)))
	return "\n".join(lines)


## Чей спрайт и стиль удара у предмета: реликвия выглядит и бьёт как своё базовое оружие.
func art_base(base: String) -> String:
	return str(BASES.get(base, {}).get("art", base))


func is_relic(it) -> bool:
	return it is Dictionary and not it.is_empty() and bool(BASES.get(it.base, {}).get("relic", false))


const TEMPO := {"slash":[340,1.0], "chop":[510,1.35], "stab":[250,0.67], "bolt":[420,1.17], "shot":[420,1.13]}


## Время и сила базовой атаки общие для хоста и интерфейса. Геометрию и крит задаёт Rules.
func attack_profile(style: String, weapon = null) -> Array:
	var st: Array = Rules.ATTACKS[style]
	var interval: int = 380 if style=="bolt" and weapon is Dictionary and weapon.get("base")=="wand" else TEMPO[style][0]
	return [interval, TEMPO[style][1], st[2], st[3], st[4]]


func style_of(it) -> String:
	if it is Dictionary and not it.is_empty():
		return WEAPON_STYLE.get(art_base(it.base), "slash")
	return "slash"


func kind_of(it: Dictionary) -> String:
	return str(BASES[it.base].get("kind", ""))


func total_dmg(equip: Dictionary) -> int:
	var s := 0
	for it in equip.values():
		if it is Dictionary:
			s += int(it.dmg)
	return s


func total_armor(equip: Dictionary) -> int:
	var s := 0
	for it in equip.values():
		if it is Dictionary:
			s += int(it.armor)
	return s


## Вместимость сумки и хранилища с учётом даров.
func bag_capacity(p: Dictionary) -> int:
	return MAX_INV + int(Gifts.mod(p, "bag"))


func is_trophy(it: Dictionary) -> bool:
	return BASES[it.base].slot == "trophy"


func trophies(inv: Array) -> int:
	return inv.reduce(func(n, it): return n + int(is_trophy(it)), 0)


## Сколько ячеек сумки занято. Части и трофеи лежат в своём мешке и сюда не входят.
func bag_used(inv: Array) -> int:
	var own := trophies(inv)
	return inv.size() - own + maxi(0, own - POUCH)


## Есть ли куда положить вещь новой стопкой.
func has_room(p: Dictionary, it: Dictionary) -> bool:
	return bag_used(p.inv) < bag_capacity(p) or (is_trophy(it) and trophies(p.inv) < POUCH)


func bank_capacity(p: Dictionary) -> int:
	return MAX_BANK + int(Gifts.mod(p, "bank"))


## Цена сделки для героя. Лавка продаёт по тройной базовой цене.
func shop_price(p: Dictionary, it: Dictionary, buying: bool) -> int:
	var adjusted: float = value(it) * (3.0 if buying else 1.0) * Gifts.factor(p, "buy_price" if buying else "sell_price") * load("res://scripts/deeds.gd").factor(p, "buy" if buying else "sell")
	return maxi(1, roundi(adjusted))
