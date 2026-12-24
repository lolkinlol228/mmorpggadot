extends RefCounted
## Справка для всплывающих подсказок: где взять вещь, на что она идёт, что даёт характеристика.
## «На что идёт» собирается из самих рецептов, поэтому не расходится с игрой.

const Professions := preload("res://scripts/host_professions.gd")
const Relics := preload("res://scripts/relics.gd")
const GatherTools := preload("res://scripts/gather_tools.gd")
const GearWork := preload("res://scripts/gear_work.gd")
const Tiers := preload("res://scripts/craft_tiers.gd")

const FROM := {
	"ore": "железные жилы, кирка", "coal": "угольные жилы, кирка",
	"rich_ore": "глубокие жилы, кирка рудокопа", "cobalt_ore": "Северный перевал, серебряная кирка",
	"star_iron": "звёздная жила на Северном перевале, кобальтовая кирка",
	"ingot": "плавильня: 2 железной руды и уголь", "silver": "плавильня: 2 серебряной руды и уголь", "cobalt": "плавильня: 2 кобальтовой руды и уголь", "linen": "ткацкий станок: 2 льняных волокна",
	"silk": "ткацкий станок: 2 тонкого шёлка", "moon_weave": "ткацкий станок: лунный шёлк и льняная ткань",
	"wood": "берёзы, топор", "rich_wood": "сосны в лесу, топор лесоруба", "oak": "дубы на Северном перевале, топор лесоруба",
	"ironwood": "Северный перевал, серебряный топор", "ancient_wood": "древнее дерево на Северном перевале, кобальтовый топор",
	"cloth": "лён, серп", "rich_cloth": "паучьи гнёзда, серп травника", "moon_silk": "лунный кокон на востоке леса, кобальтовый серп",
	"herb": "травы, серп", "rich_herb": "травы, серп (иногда вместо обычных)", "frostleaf": "Северный перевал, серебряный серп",
	"moonflower": "Северный перевал, кобальтовый серп",
	"bog_iron": "жилы Гнилых топей, серебряная кирка",
	"hide": "туши зверей, нож", "rich_hide": "туши медведей и элитных зверей, нож свежевальщика",
	"thick_hide": "туши медведей от 10 уровня, серебряный нож", "prime_hide": "туша Северного Шатуна, кобальтовый нож",
	"guild_bronze": "бракованные отливки в Литейной, кобальтовая кирка", "bog_oak": "затонувшие балки в Утонувшем городе, кобальтовый топор",
	"sailcloth": "старые паруса на Парящих скалах, кобальтовый серп", "griffin_hide": "туши грифонов на Парящих скалах, кобальтовый нож",
	"moon_trout": "ночью на западе Туманного острова, пока светит луч маяка. Нужна удочка рыбака",
	"keeper_soup": "мастерская Горна, одна лунная форель",
	"fish": "рыбалка, удочка", "rich_fish": "рыбалка у Пристани, удочка рыбака",
	"gem": "Каменный Голем (всегда один), глубокие жилы и жилы перевала (8%), рынок",
	"slime_gel": "слизни", "wolf_fang": "волки", "echo_dust": "нежить", "elite_mark": "элитные враги",
	"golem_shard": "Каменный Голем", "bell_tongue": "Страж в шахте", "recipe_scrap": "любые враги, чаще Каменный Голем",
}
const Finds := preload("res://scripts/finds.gd")
## Как сработает бонус и от чего он зависит.
const AFFIX := {
	"frost": "Работает, пока враг замедлен.",
	"venom": "Работает, пока на враге висит яд.",
	"blood": "Работает, пока у врага идёт кровь.",
	"break": "Работает, пока враг оглушён.",
	"finish": "Помогает быстрее добить раненого врага.",
	"opening": "Усиливает первые удары по свежему врагу.",
	"focus": "Обычные атаки не меняет, только умения.",
	"harvest": "Срабатывает за каждого убитого тобой врага.",
	"resolve": "Включается, когда ты ранен, и пропадает после лечения.",
	"hunter": "На обычных врагов не действует.",
	"cast": "Обычные атаки не меняет, только умения.",
	"edge": "Умения не меняет, только обычные атаки.",
	"echo": "Повтор бьёт туда же, куда и удар, чуть позже.",
	"patience": "Получил урон — жди 3 секунды, и сила вернётся.",
	"tailwind": "Нужно удачное парирование: нажми F в миг удара врага.",
	"spark": "Искра вспыхивает не чаще раза в 1,2 с.",
}


static func affix(key: String) -> String:
	var tier: int = GearWork.Affixes.TIER[key]
	return "%s\nРедкость: %s\n%s\n%s" % [str(GearWork.Affixes.DETAILS[key]).replace(" · ", "\n"), GearWork.Affixes.TIER_NAMES[tier], AFFIX[key],
		"Уникальное: две вещи с ним работают как одна. Перековать нельзя." if tier == 2 else "Такие же бонусы на других вещах складываются."]


static func stat(key: String, me: Dictionary) -> String:
	if key == "dmg":
		return "Урон\nСила обычного удара до брони врага и крита.\nСейчас у героя: %.0f\nРастёт от оружия, усиления у Горна и Силы." % Rules.damage(me)
	var all := Rules.armor(me)
	return "Броня\nСнижает получаемый урон.\nСейчас у героя: %d, это −%d%% урона\nРастёт от вещей, усиления у Горна и Стойкости." % [all, roundi(100.0 * all / (all + 60.0))]


## Находка: реликвия, которой она нужна. Чего в игре ещё нет, про то так и сказано.
static func find_use(base: String) -> String:
	if base == Finds.DUST:
		return "%d порций меняются у Горна на любую находку" % Finds.PRICE
	if base == "severin_seal":
		return "пробуждение любой реликвии у Горна"
	if Finds.wearable(base):
		return "тебя самого: раз за бой спасает от смерти"
	return Relics.used_in(base)


static func source(base: String) -> String:
	if base == Finds.DUST:
		return "лишние находки, мастерская Горна"
	if Finds.OF.find_key(base) != null:
		var who := PackedStringArray()
		for kind in Finds.OF:
			if Finds.OF[kind] == base:
				who.append(str(Items.ENEMIES[kind].name))
		return "%s, %s. Счёт — в книге врагов [B]" % [", ".join(who), "событие «Разлом»: точно на пятнадцатой победе" if base == "spare_minute" else "раз на сотни побед"]
	if Relics.COMPONENTS.has(base):
		return "мастерская Горна, вкладка «Реликвии»"
	if Items.BASES.get(base, {}).get("keepsake", false):
		return "свёртки от соседей у Горна, с 35 уровня"
	return FROM.get(base, "враги и рынок")


static func uses(base: String) -> String:
	var out := PackedStringArray()
	for item in Professions.RECIPES:
		if Professions.RECIPES[item][1] == base:
			out.append(str(Items.BASES[item].name))
	for key in Tiers.BETTER:
		if base in Tiers.BETTER[key]:
			out.append("оружие и броня от %d уровня" % Tiers.level_of(base, key))
	if Professions.SMELT.has(base):
		out.append("Железный слиток")
	if Professions.SMELT_SILVER.has(base):
		out.append("Серебряный слиток")
	for key in GearWork.TIERS:
		if base in GearWork.TIERS[key]:
			out.append("усиление вещей")
	if base == "coal":
		out.append("усиление вещей")
	if base == "gem":
		out.append_array(["вставка в оружие", "замена бонуса вещи"])
	var tools := {"silver": "серебряные инструменты", "oak": "серебряные инструменты", "rich_wood": "серебряные инструменты",
		"cobalt": "кобальтовые инструменты", "ironwood": "кобальтовые инструменты",
		"guild_bronze": "бронзовые инструменты", "star_iron": "бронзовые инструменты", "ancient_wood": "бронзовые инструменты", "sailcloth": "бронзовая удочка"}
	if tools.has(base):
		out.append(tools[base])
	for tool in GatherTools.TOOLS:
		if GatherTools.TOOLS[tool].cost.has(base):
			out.append("инструменты")
			break
	for table in [Relics.COMPONENTS, Relics.RELICS]:
		for key in table:
			if table[key].mats.has(base):
				out.append(str(Items.BASES[key].name))
	if Relics.SCRAP_RECIPE.mats.has(base):
		out.append("рецепт реликвии")
	return ", ".join(out) if not out.is_empty() else "продажи и обмена"
