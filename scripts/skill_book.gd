extends RefCounted
## Книга умений: на каждый из 4 слотов класса — 4 варианта (основное + 3 замены). Герой выбирает,
## что стоит в слоте, в окне «Умения» (K). Умения качаются от использования: ранги 1–5.
## Формат умений — как в Rules.SKILLS (kind: strike / bolt / multi / heal / buff / blink).
## Дополнительно: fx — как выглядит удар по точке (fire, arrows, holy, frost).

# класс -> 4 слота -> варианты (первый — основной, он же по умолчанию)
const OPTIONS := {
	"warrior": [["smash", "cleave", "hamstring", "shield_bash"], ["whirl", "quake", "blood_whirl", "throwing_knives"], ["warcry", "berserk_rage", "war_horn", "aura_of_speed"],
		["bulwark", "execute", "charge", "self_heal"]],
	"mage": [["fireball", "ice_lance", "arcane_missiles", "holy_fire"], ["frost_nova", "fire_ring", "chain_lightning", "chastise"],
		["blink", "mana_shield", "haste", "swift_faith"], ["meteor", "blizzard", "fire_pillar", "wrath_of_heaven"]],
	"priest": [["holy_light", "flash_heal", "self_heal", "paladin_light"], ["smite", "holy_fire", "chastise", "ice_lance"],
		["barrier", "blessing", "swift_faith", "aura_of_guard"], ["renew", "heaven_light", "wrath_of_heaven", "blizzard"]],
	"ranger": [["power_shot", "snare_arrow", "double_shot", "throwing_knives"], ["volley", "fan_of_arrows", "piercing_shot", "bloodletting"],
		["hunter_pace", "camouflage", "battle_spirit", "shadow_step"], ["arrow_rain", "fire_volley", "ice_rain", "deadly_poison"]],
	"rogue": [["dirty_trick", "hamstring_cut", "bloodletting", "snare_arrow"], ["pounce", "shadow_step", "vanish", "haste"],
		["blade_fan", "throwing_knives", "blade_whirl", "camouflage"], ["assassinate", "backstab", "deadly_poison", "execute"]],
	"paladin": [["holy_strike", "shield_bash", "judgement", "hamstring"], ["lay_hands", "light_for_all", "paladin_light", "flash_heal"],
		["valor_aura", "aura_of_guard", "aura_of_speed", "war_horn"], ["divine_shield", "consecration", "wrath_of_gods", "quake"]],
}

# ранги: сколько применений нужно до ранга 2, 3, 4, 5. Каждый ранг: +10% силы, −5% перезарядки.
const RANK_USES := [15, 40, 80, 150]
const RANK_POWER := 0.10
const RANK_CD := 0.05

const ALT := {
	# ---------- воин ----------
	"cleave": {"name": "Рассекающий удар", "icon": Vector2i(0, 3), "cd": 5.0, "cost": 15, "kind": "strike",
		"off": 22.0, "r": 36.0, "mult": 1.8, "crit": 0.05, "desc": "Широкий удар перед собой: 180% урона"},
	"hamstring": {"name": "Подсечка", "icon": Vector2i(13, 3), "cd": 6.0, "cost": 10, "kind": "strike",
		"off": 24.0, "r": 26.0, "mult": 1.2, "crit": 0.0, "slow": 2.5, "desc": "120% урона, враг замедлен на 2,5 с"},
	"quake": {"name": "Сотрясение земли", "icon": Vector2i(11, 3), "cd": 10.0, "cost": 25, "kind": "strike",
		"off": 0.0, "r": 56.0, "mult": 0.9, "crit": 0.0, "slow": 2.0, "desc": "Удар по земле вокруг: 90% урона и замедление"},
	"blood_whirl": {"name": "Кровавый вихрь", "icon": Vector2i(0, 3), "cd": 9.0, "cost": 25, "kind": "strike",
		"off": 0.0, "r": 42.0, "mult": 1.0, "crit": 0.0, "leech": 0.25, "desc": "Вихрь: 100% урона, 25% урона лечит"},
	"berserk_rage": {"name": "Ярость берсерка", "icon": Vector2i(6, 3), "cd": 30.0, "cost": 20, "kind": "buff",
		"buff": "warcry", "dur": 8.0, "allies": 0.0, "desc": "8 сек: урон +40% только тебе, но дешевле клича"},
	"war_horn": {"name": "Боевой рог", "icon": Vector2i(8, 3), "cd": 35.0, "cost": 30, "kind": "buff",
		"buff": "barrier", "dur": 5.0, "allies": 130.0, "desc": "5 сек: ты и союзники рядом получаете на 50% меньше урона"},
	"execute": {"name": "Казнь", "icon": Vector2i(3, 3), "cd": 14.0, "cost": 30, "kind": "strike",
		"off": 26.0, "r": 24.0, "mult": 3.0, "crit": 0.1, "execute": 0.3, "desc": "300% урона, вдвое больше по врагу ниже 30%"},
	"charge": {"name": "Натиск", "icon": Vector2i(13, 3), "cd": 12.0, "cost": 15, "kind": "blink",
		"desc": "Рывок на 90 шагов к цели — догнать убегающего"},
	# ---------- маг ----------
	"ice_lance": {"name": "Ледяное копьё", "icon": Vector2i(1, 3), "cd": 2.5, "cost": 12, "kind": "bolt",
		"range": 240.0, "mult": 1.6, "aoe": 0.0, "crit": 0.05, "slow": 2.0, "fx": "arcane", "desc": "160% урона, замедляет на 2 с"},
	"arcane_missiles": {"name": "Чародейские стрелы", "icon": Vector2i(14, 3), "cd": 3.0, "cost": 14, "kind": "multi",
		"count": 2, "spread": 0.12, "range": 220.0, "mult": 1.1, "fx": "arcane", "desc": "Две стрелы по 110% урона"},
	"fire_ring": {"name": "Огненное кольцо", "icon": Vector2i(9, 3), "cd": 9.0, "cost": 22, "kind": "strike",
		"off": 0.0, "r": 50.0, "mult": 1.4, "crit": 0.0, "desc": "Огонь вокруг тебя: 140% урона"},
	"chain_lightning": {"name": "Цепь молний", "icon": Vector2i(15, 3), "cd": 9.0, "cost": 24, "kind": "multi",
		"count": 4, "spread": 0.45, "range": 200.0, "mult": 0.8, "fx": "arcane", "desc": "Четыре молнии веером по 80%"},
	"mana_shield": {"name": "Мана-щит", "icon": Vector2i(8, 3), "cd": 22.0, "cost": 20, "kind": "buff",
		"buff": "barrier", "dur": 6.0, "allies": 0.0, "desc": "6 сек: получаемый урон −50%"},
	"haste": {"name": "Ускорение", "icon": Vector2i(12, 3), "cd": 20.0, "cost": 15, "kind": "buff",
		"buff": "pounce", "dur": 5.0, "allies": 0.0, "desc": "5 сек: скорость +40%, рывки без выносливости"},
	"blizzard": {"name": "Снежная буря", "icon": Vector2i(1, 3), "cd": 26.0, "cost": 40, "kind": "strike",
		"off": 70.0, "ground": 190.0, "r": 60.0, "mult": 2.5, "crit": 0.0, "slow": 3.0, "delay": 0.4, "fx": "frost",
		"desc": "Буря в точке прицела: 250% урона, замедление"},
	"fire_pillar": {"name": "Огненный столп", "icon": Vector2i(9, 3), "cd": 18.0, "cost": 35, "kind": "bolt",
		"range": 260.0, "mult": 3.5, "aoe": 30.0, "crit": 0.05, "fx": "fire", "desc": "Огромный шар: 350% урона и взрыв"},
	# ---------- жрец ----------
	"flash_heal": {"name": "Быстрое исцеление", "icon": Vector2i(5, 3), "cd": 2.0, "cost": 10, "kind": "heal",
		"target": "lowest", "base": 15, "spi": 2.0, "radius": 160.0, "desc": "Почти без перезарядки: 15 + Дух×2"},
	"self_heal": {"name": "Молитва", "icon": Vector2i(5, 3), "cd": 8.0, "cost": 14, "kind": "heal",
		"target": "self", "base": 35, "spi": 3.5, "radius": 0.0, "desc": "Лечит тебя: 35 + Дух×3,5"},
	"holy_fire": {"name": "Святой огонь", "icon": Vector2i(15, 3), "cd": 4.0, "cost": 12, "kind": "bolt",
		"range": 200.0, "mult": 1.3, "aoe": 24.0, "crit": 0.0, "fx": "holy", "desc": "Луч со вспышкой: 130% урона по площади"},
	"chastise": {"name": "Наказание", "icon": Vector2i(15, 3), "cd": 6.0, "cost": 10, "kind": "strike",
		"off": 24.0, "r": 26.0, "mult": 1.5, "crit": 0.0, "slow": 1.5, "desc": "Удар светом вблизи: 150%, замедление"},
	"blessing": {"name": "Благословение", "icon": Vector2i(6, 3), "cd": 30.0, "cost": 25, "kind": "buff",
		"buff": "warcry", "dur": 6.0, "allies": 140.0, "desc": "6 сек: урон +40% союзникам рядом"},
	"swift_faith": {"name": "Крылья веры", "icon": Vector2i(12, 3), "cd": 25.0, "cost": 20, "kind": "buff",
		"buff": "pounce", "dur": 4.0, "allies": 140.0, "desc": "4 сек: скорость +40% союзникам рядом"},
	"heaven_light": {"name": "Свет небес", "icon": Vector2i(12, 3), "cd": 45.0, "cost": 50, "kind": "heal",
		"target": "allies", "base": 60, "spi": 5.0, "radius": 180.0, "desc": "Сильное лечение всех рядом: 60 + Дух×5"},
	"wrath_of_heaven": {"name": "Кара небесная", "icon": Vector2i(15, 3), "cd": 24.0, "cost": 40, "kind": "strike",
		"off": 70.0, "ground": 180.0, "r": 50.0, "mult": 2.8, "crit": 0.05, "delay": 0.4, "fx": "holy",
		"desc": "Столп света в точке прицела: 280% урона"},
	# ---------- следопыт ----------
	"snare_arrow": {"name": "Стрела-ловушка", "icon": Vector2i(3, 3), "cd": 6.0, "cost": 20, "kind": "bolt",
		"range": 260.0, "mult": 1.4, "aoe": 0.0, "crit": 0.05, "slow": 3.0, "fx": "arrow", "desc": "140% урона, враг замедлен на 3 с"},
	"double_shot": {"name": "Двойной выстрел", "icon": Vector2i(2, 3), "cd": 4.0, "cost": 20, "kind": "multi",
		"count": 2, "spread": 0.06, "range": 260.0, "mult": 1.2, "fx": "arrow", "desc": "Две стрелы почти в одну точку по 120%"},
	"fan_of_arrows": {"name": "Веер стрел", "icon": Vector2i(2, 3), "cd": 9.0, "cost": 35, "kind": "multi",
		"count": 5, "spread": 0.25, "range": 220.0, "mult": 0.7, "fx": "arrow", "desc": "Пять стрел веером по 70%"},
	"piercing_shot": {"name": "Пронзающий выстрел", "icon": Vector2i(3, 3), "cd": 7.0, "cost": 30, "kind": "bolt",
		"range": 320.0, "mult": 2.0, "aoe": 0.0, "crit": 0.2, "fx": "arrow", "desc": "Самый дальний: 200% урона, +20% крит"},
	"camouflage": {"name": "Маскировка", "icon": Vector2i(10, 3), "cd": 15.0, "cost": 20, "kind": "buff",
		"buff": "dirty_trick", "dur": 6.0, "allies": 0.0, "desc": "Следующий выстрел за 6 с — крит ×3"},
	"battle_spirit": {"name": "Боевой дух", "icon": Vector2i(6, 3), "cd": 30.0, "cost": 25, "kind": "buff",
		"buff": "warcry", "dur": 6.0, "allies": 0.0, "desc": "6 сек: урон +40%"},
	"fire_volley": {"name": "Огненный залп", "icon": Vector2i(9, 3), "cd": 20.0, "cost": 45, "kind": "strike",
		"off": 110.0, "ground": 220.0, "r": 40.0, "mult": 2.6, "crit": 0.0, "delay": 0.35, "fx": "fire",
		"desc": "Горящие стрелы в точку прицела: 260%"},
	"ice_rain": {"name": "Ледяной дождь", "icon": Vector2i(1, 3), "cd": 22.0, "cost": 45, "kind": "strike",
		"off": 110.0, "ground": 220.0, "r": 56.0, "mult": 1.6, "crit": 0.0, "slow": 3.0, "delay": 0.35, "fx": "frost",
		"desc": "Ледяные стрелы по площади: 160% и замедление"},
	# ---------- разбойник ----------
	"hamstring_cut": {"name": "Подрез сухожилий", "icon": Vector2i(0, 3), "cd": 7.0, "cost": 20, "kind": "strike",
		"off": 22.0, "r": 22.0, "mult": 1.3, "crit": 0.1, "slow": 2.5, "desc": "130% урона, замедление 2,5 с"},
	"bloodletting": {"name": "Кровопускание", "icon": Vector2i(0, 3), "cd": 8.0, "cost": 25, "kind": "strike",
		"off": 22.0, "r": 22.0, "mult": 1.4, "crit": 0.1, "leech": 0.3, "desc": "140% урона, 30% урона лечит"},
	"shadow_step": {"name": "Теневой шаг", "icon": Vector2i(10, 3), "cd": 9.0, "cost": 15, "kind": "blink",
		"desc": "Мгновенный перенос на 90 шагов вперёд"},
	"vanish": {"name": "Уход в тень", "icon": Vector2i(10, 3), "cd": 25.0, "cost": 20, "kind": "buff",
		"buff": "stoneskin", "dur": 3.0, "allies": 0.0, "desc": "3 сек: получаемый урон −60%"},
	"throwing_knives": {"name": "Метательные ножи", "icon": Vector2i(4, 3), "cd": 6.0, "cost": 25, "kind": "multi",
		"count": 3, "spread": 0.2, "range": 180.0, "mult": 0.9, "fx": "arrow", "desc": "Три ножа веером по 90%"},
	"blade_whirl": {"name": "Вихрь клинков", "icon": Vector2i(4, 3), "cd": 10.0, "cost": 30, "kind": "strike",
		"off": 0.0, "r": 46.0, "mult": 1.2, "crit": 0.1, "leech": 0.1, "desc": "Клинки вокруг: 120% урона, немного лечит"},
	"backstab": {"name": "Удар в спину", "icon": Vector2i(3, 3), "cd": 12.0, "cost": 40, "kind": "strike",
		"off": 24.0, "r": 22.0, "mult": 3.0, "crit": 0.5, "desc": "300% урона, +50% шанс крита"},
	"deadly_poison": {"name": "Смертельный яд", "icon": Vector2i(3, 3), "cd": 14.0, "cost": 35, "kind": "strike",
		"off": 22.0, "r": 22.0, "mult": 2.0, "crit": 0.1, "execute": 0.4, "desc": "200%, вдвое больше по врагу ниже 40%"},
	# ---------- паладин ----------
	"shield_bash": {"name": "Удар щитом", "icon": Vector2i(7, 3), "cd": 6.0, "cost": 10, "kind": "strike",
		"off": 24.0, "r": 26.0, "mult": 1.3, "crit": 0.0, "slow": 2.0, "desc": "130% урона и замедление 2 с"},
	"judgement": {"name": "Карающий молот", "icon": Vector2i(11, 3), "cd": 7.0, "cost": 15, "kind": "strike",
		"off": 30.0, "r": 32.0, "mult": 2.2, "crit": 0.05, "desc": "Тяжёлый удар: 220% урона"},
	"light_for_all": {"name": "Свет для всех", "icon": Vector2i(5, 3), "cd": 20.0, "cost": 30, "kind": "heal",
		"target": "allies", "base": 25, "spi": 3.0, "radius": 150.0, "desc": "Лечит всех рядом: 25 + Дух×3"},
	"paladin_light": {"name": "Свет веры", "icon": Vector2i(5, 3), "cd": 6.0, "cost": 18, "kind": "heal",
		"target": "lowest", "base": 30, "spi": 3.0, "radius": 150.0, "desc": "Лечит союзника под курсором: 30 + Дух×3"},
	"aura_of_guard": {"name": "Аура защиты", "icon": Vector2i(8, 3), "cd": 35.0, "cost": 30, "kind": "buff",
		"buff": "barrier", "dur": 6.0, "allies": 140.0, "desc": "6 сек: союзники рядом получают на 50% меньше урона"},
	"aura_of_speed": {"name": "Аура скорости", "icon": Vector2i(12, 3), "cd": 30.0, "cost": 25, "kind": "buff",
		"buff": "pounce", "dur": 5.0, "allies": 140.0, "desc": "5 сек: союзникам скорость +40%"},
	"consecration": {"name": "Освящённая земля", "icon": Vector2i(15, 3), "cd": 30.0, "cost": 35, "kind": "strike",
		"off": 0.0, "r": 70.0, "mult": 1.6, "crit": 0.0, "leech": 0.2, "desc": "Свет вокруг: 160% урона, 20% урона лечит"},
	"wrath_of_gods": {"name": "Гнев небес", "icon": Vector2i(11, 3), "cd": 40.0, "cost": 45, "kind": "strike",
		"off": 70.0, "ground": 160.0, "r": 44.0, "mult": 3.2, "crit": 0.05, "delay": 0.5, "fx": "holy",
		"desc": "Молот с неба в точку прицела: 320% урона"},
}


## Ранг умения по числу применений (1–5).
static func rank(uses: int) -> int:
	var r := 1
	for need in RANK_USES:
		if uses >= need:
			r += 1
	return r


## Сколько применений до следующего ранга (0 — максимум).
static func next_need(uses: int) -> int:
	for need in RANK_USES:
		if uses < need:
			return need
	return 0
