extends RefCounted
## К и Д открывают серию. На третьем попадании доступен также заряд З.
## Названия, подсказки и расчёт хоста используют один набор данных.
const NAMES := {"sword":"Меч","dagger":"Кинжал","axe":"Топор","hammer":"Молот","bow":"Лук","staff":"Посох","wand":"Жезл"}
const SETS := {
	"sword":{
		"ККК":{"name":"Шквал","crit":0.12},
		"ККД":{"name":"Натиск","power":1.25},
		"ККЗ":{"name":"Стальной круг","radius":12,"power":1.12},
		"КДК":{"name":"Подсечка","slow":0.65},
		"КДД":{"name":"Выпад","reach":10},
		"КДЗ":{"name":"Брешь","sunder":0.10},
		"ДКК":{"name":"Вихрь","radius":7},
		"ДКД":{"name":"Раскол","power":1.18,"crit":0.06},
		"ДКЗ":{"name":"Реванш","leech":0.16,"power":1.2},
		"ДДК":{"name":"Оковы","slow":0.45,"power":1.1},
		"ДДД":{"name":"Гром","power":1.3},
		"ДДЗ":{"name":"Приговор","power":1.5},
	},
	"dagger":{
		"ККК":{"name":"Искра","crit":0.15},
		"ККД":{"name":"Прокол","sunder":0.06},
		"ККЗ":{"name":"Ахиллесова пята","slow":1.1,"crit":0.15},
		"КДК":{"name":"Укус","leech":0.13},
		"КДД":{"name":"Острая кромка","power":1.24},
		"КДЗ":{"name":"Кровавая жатва","power":1.28,"leech":0.18},
		"ДКК":{"name":"Шаг тени","reach":9},
		"ДКД":{"name":"Жало","slow":0.7,"crit":0.08},
		"ДКЗ":{"name":"Метка тени","sunder":0.12},
		"ДДК":{"name":"Клык","crit":0.2},
		"ДДД":{"name":"Засада","power":1.3},
		"ДДЗ":{"name":"Смертельная точка","power":1.3,"crit":0.18},
	},
	"axe":{
		"ККК":{"name":"Скол","power":1.12},
		"ККД":{"name":"Зазубрина","sunder":0.08},
		"ККЗ":{"name":"Бурелом","radius":15,"slow":0.7},
		"КДК":{"name":"Зацеп","slow":0.85},
		"КДД":{"name":"Сеча","radius":9},
		"КДЗ":{"name":"Разлом","power":1.2,"sunder":0.1},
		"ДКК":{"name":"Обух","stun":0.3},
		"ДКД":{"name":"Дровосек","power":1.22},
		"ДКЗ":{"name":"Кровопийца","leech":0.14,"radius":8},
		"ДДК":{"name":"Просека","reach":8,"crit":0.09},
		"ДДД":{"name":"Гильотина","power":1.32},
		"ДДЗ":{"name":"Оползень","power":1.35,"radius":10},
	},
	"hammer":{
		"ККК":{"name":"Отзвук","radius":6},
		"ККД":{"name":"Наковальня","stun":0.35},
		"ККЗ":{"name":"Колокол","radius":12,"stun":0.4},
		"КДК":{"name":"Трещина","sunder":0.07},
		"КДД":{"name":"Грохот","power":1.2},
		"КДЗ":{"name":"Землетрясение","radius":16,"slow":1.0},
		"ДКК":{"name":"Кандалы","slow":0.95},
		"ДКД":{"name":"Осада","power":1.15,"sunder":0.05},
		"ДКЗ":{"name":"Оглушающий звон","stun":0.65},
		"ДДК":{"name":"Таран","reach":10,"power":1.08},
		"ДДД":{"name":"Крушение","power":1.3},
		"ДДЗ":{"name":"Камнепад","power":1.4,"slow":0.6},
	},
	"bow":{
		"ККК":{"name":"Ястреб","crit":0.13},
		"ККД":{"name":"Сквозняк","pierce":1},
		"ККЗ":{"name":"Навылет","pierce":2},
		"КДК":{"name":"Силки","slow":0.9},
		"КДД":{"name":"Метка охоты","sunder":0.08},
		"КДЗ":{"name":"Ледяной осколок","blast":36,"slow":0.75},
		"ДКК":{"name":"Осыпь","blast":30},
		"ДКД":{"name":"Соколиный глаз","crit":0.21},
		"ДКЗ":{"name":"Лунный луч","pierce":1,"power":1.18},
		"ДДК":{"name":"Оперение","power":1.18,"slow":0.5},
		"ДДД":{"name":"В яблочко","power":1.32},
		"ДДЗ":{"name":"Звездопад","blast":48,"power":1.18},
	},
	"staff":{
		"ККК":{"name":"Всполох","crit":0.12},
		"ККД":{"name":"Огненный шар","blast":35},
		"ККЗ":{"name":"Сверхновая","blast":54,"power":1.18},
		"КДК":{"name":"Иней","slow":1.0},
		"КДД":{"name":"Печать пепла","sunder":0.09},
		"КДЗ":{"name":"Вьюга","blast":46,"slow":1.2},
		"ДКК":{"name":"Поток","res":5},
		"ДКД":{"name":"Копьё льда","pierce":1,"slow":0.45},
		"ДКЗ":{"name":"Затмение","blast":35,"sunder":0.08},
		"ДДК":{"name":"Молния","stun":0.35},
		"ДДД":{"name":"Комета","power":1.33},
		"ДДЗ":{"name":"Грозовой узел","blast":32,"stun":0.45},
	},
	"wand":{
		"ККК":{"name":"Луч","crit":0.12},
		"ККД":{"name":"Искра жизни","mend":0.035},
		"ККЗ":{"name":"Милосердие","mend":0.07},
		"КДК":{"name":"Световые путы","slow":0.8},
		"КДД":{"name":"Озарение","res":6},
		"КДЗ":{"name":"Сияние","blast":36,"mend":0.04},
		"ДКК":{"name":"Клеймо","sunder":0.07},
		"ДКД":{"name":"Рассвет","blast":31},
		"ДКЗ":{"name":"Благословение","mend":0.05,"res":4},
		"ДДК":{"name":"Кара","power":1.18},
		"ДДД":{"name":"Суд","power":1.28},
		"ДДЗ":{"name":"Путь света","pierce":1,"mend":0.04},
	},
}

static func family(w)->String:
	if not w is Dictionary:return ""
	var base:=str(w.get("base",""))
	if base=="abyss_blade":return "sword"
	if NAMES.has(base):return base
	var items=Engine.get_main_loop().root.get_node_or_null("Items")
	var art:=str(items.art_base(base)) if items else ""
	return art if NAMES.has(art) else ""

static func effects(f:Dictionary)->String:
	var parts:=PackedStringArray()
	if f.has("power"):parts.append("+%d%% урона"%roundi((f.power-1.0)*100))
	if f.has("crit"):parts.append("+%d%% крит"%roundi(f.crit*100))
	if f.has("slow"):parts.append("замедление %s с"%str(f.slow))
	if f.has("reach"):parts.append("+%d дальность"%f.reach)
	if f.has("radius"):parts.append("+%d радиус"%f.radius)
	if f.has("pierce"):parts.append("пробой +%d"%f.pierce)
	if f.has("blast"):parts.append("взрыв · радиус %d"%f.blast)
	if f.has("stun"):parts.append("оглушение %s с"%str(f.stun))
	if f.has("leech"):parts.append("вампиризм %d%%"%roundi(f.leech*100))
	if f.has("sunder"):parts.append("+%d%% урона по цели на 2 с"%roundi(f.sunder*100))
	if f.has("mend"):parts.append("лечение %s%%"%str(snappedf(f.mend*100,0.1)))
	if f.has("res"):parts.append("+%d ресурса"%f.res)
	return " · ".join(parts)
