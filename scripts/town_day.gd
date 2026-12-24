extends RefCounted
## Распорядок жителей Пепельного Брода: кто где живёт, что делает днём и вечером, что при этом говорит.
## Время общее (secrets.phase): 0 — утро, 0.5 — вечереет, 0.65–0.9 — ночь. Ходит жителями townsfolk.gd.

# перекрёстки, по которым ходят
const NODES := {"gate_n": Vector2(880, 300), "cross": Vector2(880, 518), "wash": Vector2(880, 663), "smith": Vector2(880, 776), "north": Vector2(880, 880), "ne": Vector2(965, 935),
	"sw": Vector2(800, 1030), "se": Vector2(960, 1030), "south": Vector2(880, 1045), "path": Vector2(880, 1133), "tav": Vector2(728, 1133), "tav2": Vector2(646, 1133), "stab": Vector2(480, 1133), "stab2": Vector2(420, 1133),
	"b_path": Vector2(1160, 1133), "east2": Vector2(1048, 1108), "top_w": Vector2(532, 518), "top_ww": Vector2(415, 518), "top_moss": Vector2(480, 518), "alley1": Vector2(455, 518), "back1": Vector2(455, 386),
	"alley2": Vector2(708, 518), "back2": Vector2(706, 386), "bake": Vector2(780, 518), "top_e": Vector2(975, 518), "yard": Vector2(1105, 518), "yard2": Vector2(1105, 430), "yard3": Vector2(1160, 430), "yard4": Vector2(1160, 518),
	"plo1": Vector2(532, 690), "plo_y": Vector2(532, 718), "plo2": Vector2(532, 782), "plo3": Vector2(532, 873), "plo4": Vector2(532, 970), "west": Vector2(400, 970), "gate_w": Vector2(312, 970), "field": Vector2(210, 970),
	"forge": Vector2(722, 780), "loom": Vector2(722, 960), "plaza_w": Vector2(770, 960), "east": Vector2(1043, 1010), "gate_e": Vector2(1300, 1011), "road": Vector2(1354, 1016), "road2": Vector2(1354, 1236), "pond": Vector2(1040, 1238),
	"shop": Vector2(1060, 965), "house_c": Vector2(1043, 751), "wash2": Vector2(954, 663)}
const ROADS := [["gate_n", "cross"], ["cross", "wash"], ["wash", "smith"], ["smith", "north"], ["north", "plaza_w"], ["north", "ne"], ["ne", "se"], ["plaza_w", "sw"], ["sw", "south"], ["se", "south"], ["south", "path"],
	["path", "tav"], ["tav", "tav2"], ["tav2", "stab"], ["stab", "stab2"], ["path", "b_path"], ["east", "east2"], ["cross", "bake"], ["bake", "alley2"], ["alley2", "back2"], ["alley2", "top_w"], ["top_w", "top_moss"], ["top_moss", "alley1"], ["alley1", "top_ww"], ["alley1", "back1"],
	["cross", "top_e"], ["top_e", "yard"], ["yard", "yard4"], ["yard", "yard2"], ["yard2", "yard3"], ["yard3", "yard4"], ["top_w", "plo1"], ["plo1", "plo_y"], ["plo_y", "plo2"], ["plo2", "plo3"], ["plo3", "plo4"], ["plo4", "west"], ["west", "gate_w"], ["gate_w", "field"],
	["plo2", "forge"], ["forge", "smith"], ["forge", "loom"], ["loom", "plo4"], ["loom", "plaza_w"], ["se", "east"], ["east", "gate_e"], ["gate_e", "road"], ["road", "road2"], ["road2", "pond"], ["east", "shop"], ["shop", "house_c"], ["wash", "wash2"]]
# место: где встать, перекрёсток рядом, куда смотреть
const PLACES := {
	"home_straw": [Vector2(415, 488), "top_ww"], "home_moss": [Vector2(527, 488), "top_w"], "home_red": [Vector2(619, 488), "alley2"], "bakery": [Vector2(749, 488), "bake"], "home_slate": [Vector2(975, 488), "top_e"],
	"barracks": [Vector2(1096, 410), "yard2"], "barracks2": [Vector2(1164, 410), "yard3"], "carpenter": [Vector2(385, 660), "plo1"], "home_red2": [Vector2(404, 868), "plo3"], "repair": [Vector2(448, 870), "plo3", Vector2(436, 850)], "wash": [Vector2(954, 658), "wash2"], "tavern": [Vector2(642, 1127), "tav2"],
	"counter": [Vector2(800, 494), "bake", Vector2(0, -1)], "log": [Vector2(446, 714), "plo_y", Vector2(466, 700)], "stump": [Vector2(412, 710), "plo_y", Vector2(396, 700)],
	"garden1": [Vector2(455, 366), "back1", Vector2(438, 350)], "garden1b": [Vector2(470, 376), "back1", Vector2(490, 350)], "garden2": [Vector2(690, 366), "back2", Vector2(674, 350)],
	"well_l": [Vector2(858, 984), "south", Vector2(880, 970)], "well_r": [Vector2(904, 1000), "south", Vector2(880, 970)], "bench_l": [Vector2(826, 984), "sw", Vector2(0, 1)],
	"board": [Vector2(960, 880), "north", Vector2(960, 860)], "mira": [Vector2(1122, 944), "shop", Vector2(1120, 920)], "market": [Vector2(1090, 1106), "east2", Vector2(1090, 1090)],
	"dummy1": [Vector2(1064, 464), "yard2", Vector2(1082, 462)], "dummy3": [Vector2(1160, 464), "yard3", Vector2(1178, 462)],
	"stall1": [Vector2(420, 1130), "stab2", Vector2(420, 1100)], "hay": [Vector2(504, 1126), "stab", Vector2(522, 1112)], "flax1": [Vector2(190, 936), "field", Vector2(182, 930)], "flax2": [Vector2(150, 936), "field", Vector2(146, 930)],
	"fish": [Vector2(1030, 1250), "pond", Vector2(1034, 1290)], "line": [Vector2(1036, 664), "wash2", Vector2(1040, 650)], "smithy": [Vector2(666, 772), "forge", Vector2(640, 740)], "coal": [Vector2(318, 972), "gate_w", Vector2(290, 960)],
	"loom": [Vector2(640, 944), "loom", Vector2(640, 920)], "fire5": [Vector2(812, 1070), "tav", Vector2(740, 1086)], "fire6": [Vector2(752, 1118), "tav", Vector2(740, 1086)], "fire1": [Vector2(708, 1094), "tav", Vector2(740, 1086)], "fire2": [Vector2(792, 1090), "tav", Vector2(740, 1086)], "fire3": [Vector2(726, 1112), "tav", Vector2(740, 1086)], "fire4": [Vector2(780, 1104), "tav", Vector2(740, 1086)],
	"gate_n": [Vector2(880, 310), "gate_n", Vector2(0, 1)], "gate_w": [Vector2(340, 970), "gate_w", Vector2(0, 1)], "gate_e": [Vector2(1220, 1012), "gate_e", Vector2(0, 1)], "south": [Vector2(880, 1060), "south", Vector2(0, 1)],
	"tag1": [Vector2(790, 1012), "sw"], "tag2": [Vector2(840, 890), "north"], "tag3": [Vector2(960, 950), "ne"], "tag4": [Vector2(880, 700), "wash"], "tag5": [Vector2(930, 1036), "south"], "alley": [Vector2(706, 400), "back2"],
	"lamp1": [Vector2(858, 424), "cross", Vector2(846, 420)], "lamp2": [Vector2(692, 506), "alley2", Vector2(692, 490)], "lamp3": [Vector2(566, 506), "top_w", Vector2(566, 490)], "lamp4": [Vector2(518, 762), "plo2", Vector2(506, 760)],
	"lamp5": [Vector2(600, 990), "plo4", Vector2(600, 1010)], "lamp6": [Vector2(754, 1056), "sw", Vector2(742, 1060)], "lamp7": [Vector2(1004, 1054), "south", Vector2(1018, 1060)], "lamp8": [Vector2(1204, 992), "gate_e", Vector2(1214, 980)], "lamp9": [Vector2(1038, 508), "top_e", Vector2(1038, 490)]}
# что делает: вид работы из work_anim.gd или «drill» — рубит чучело, «sleep» — спит дома
# кто: имя, занятие, внешность, одежда, рост, шаг; day — с какой доли суток: [место, секунд, дело] по кругу и слова
const PEOPLE := [
	{"name": "Аксинья", "role": "пекарша", "look": {"race": "human", "sex": "f", "hair": "bun", "hair_color": "red"}, "wear": "", "day": [
		[0.9, [["counter", 60, ""], ["well_l", 40, ""], ["counter", 45, ""], ["mira", 35, ""]], ["Хлеб с утра разобрали, осталась одна горбушка. Раньше к хлебу звонил колокол, теперь я стучу скалкой по ставню."]],
		[0.52, [["fire1", 90, ""]], ["Тесто поставила, можно и посидеть. Ив опять скажет, что пироги пересолены, и съест четыре."]],
		[0.68, [["bakery", 90, "sleep"]], []]]},
	{"name": "Ждан", "role": "плотник", "look": {"race": "dwarf", "sex": "m", "hair_color": "brown"}, "wear": "jerkin", "day": [
		[0.95, [["log", 50, "wood"], ["stump", 30, "craft"], ["log", 40, "wood"], ["repair", 40, "craft"]], ["Держи доску вот тут. Да не ладонью, занозу посадишь! Пол-улицы на этих досках стоит, и ни одна не скрипит. Почти."]],
		[0.54, [["fire2", 90, ""]], ["Спина гудит. Зато у Улиты крыша больше не течёт, можешь сходить проверить."]],
		[0.66, [["carpenter", 90, "sleep"]], []]]},
	{"name": "Улита", "role": "огородница", "look": {"race": "goblin", "sex": "f", "hair_color": "black"}, "wear": "", "day": [
		[0.93, [["garden1", 40, "herb"], ["garden1b", 35, "herb"], ["well_r", 45, ""], ["garden1", 40, "herb"], ["market", 50, ""]], ["Капуста нынче крепкая. А на той неделе слизень через стену перелез и полгрядки сжевал, представляешь?"]],
		[0.5, [["well_r", 30, ""], ["fire3", 60, ""]], ["Воды натаскала, теперь ноги не идут. Посижу у костра, там Ив небылицы рассказывает."]],
		[0.65, [["home_straw", 90, "sleep"]], []]]},
	{"name": "Пахом", "role": "пахарь", "look": {"race": "orc", "sex": "m", "hair_color": "black"}, "wear": "", "day": [
		[0.92, [["flax1", 55, "cloth"], ["flax2", 55, "cloth"]], ["Лён бери под самый корень. Срежешь высоко, нитка выйдет короткая, и Дарья потом ворчать будет."]],
		[0.5, [["board", 30, ""], ["fire4", 60, ""]], ["Затемно за ворота не хожу. Волки у леса обнаглели, да и глаза уже не те."]],
		[0.66, [["home_moss", 90, "sleep"]], []]]},
	{"name": "Дарья", "role": "ткачиха", "look": {"race": "elf", "sex": "f", "hair_color": "blond"}, "wear": "robe", "day": [
		[0.94, [["loom", 80, "weave"], ["gate_w", 35, ""], ["loom", 60, "weave"], ["mira", 40, ""]], ["Нитка не любит спешки. Дёрнешь посильнее, она рвётся, а я потом узелки ищу."]],
		[0.54, [["bench_l", 70, ""]], ["Пальцы уже не слушаются. Завтра доплету, полотно никуда не убежит."]],
		[0.64, [["home_moss", 90, "sleep"]], []]]},
	{"name": "Тихон", "role": "рыбак", "look": {"race": "human", "sex": "m", "hair_color": "white", "beard": "full"}, "wear": "jerkin", "day": [
		[0.9, [["fish", 120, "fish"]], ["Тише ты, всю рыбу распугаешь. Тут карась живёт, мы с ним третий год знакомы."]],
		[0.46, [["market", 45, ""]], ["Два хвоста за день. Ладно, на уху хватит, а рассказывать буду, что шесть."]],
		[0.62, [["home_slate", 90, "sleep"]], []]]},
	{"name": "Глафира", "role": "прачка", "look": {"race": "human", "sex": "f", "hair": "braid", "hair_color": "black"}, "wear": "jerkin", "day": [
		[0.94, [["line", 45, ""], ["well_l", 45, ""], ["line", 50, ""], ["barracks", 40, ""]], ["Опять сажа с Квартала на бельё села. Двенадцать лет прошло, а ветер оттуда всё чёрный."]],
		[0.52, [["line", 60, ""]], ["Простыни сухие, руки мокрые. И так каждый день."]],
		[0.65, [["wash", 90, "sleep"]], []]]},
	{"name": "Кузьма", "role": "конюх", "look": {"race": "felin", "sex": "m", "hair_color": "brown"}, "wear": "jerkin", "day": [
		[0.92, [["stall1", 50, ""], ["hay", 40, "herb"], ["stall1", 40, ""], ["coal", 45, ""]], ["Лошади с караваном в дороге, а я пока стойла чищу. Вернутся голодные, только успевай сено подавать."]],
		[0.53, [["fire6", 90, ""]], ["Сено разложено, вода налита. Теперь бы и мне кто чего налил."]],
		[0.7, [["tavern", 90, "sleep"]], []]]},
	{"name": "Осип", "role": "подмастерье", "look": {"race": "goblin", "sex": "m", "hair_color": "red"}, "wear": "jerkin", "day": [
		[0.95, [["coal", 45, "coal"], ["smithy", 45, "craft"], ["well_r", 40, ""], ["smithy", 50, "craft"]], ["Горн послал за углём. Бери, говорит, на глаз. Я взял на глаз. Теперь иду за вторым мешком."]],
		[0.55, [["fire5", 80, ""]], ["Я сегодня первый гвоздь сам выковал! Горн сказал, что кривой, но в карман себе положил."]],
		[0.67, [["home_red2", 90, "sleep"]], []]]},
	{"name": "Рада", "role": "дозорная", "look": {"race": "orc", "sex": "f", "hair_color": "black"}, "wear": "armor", "arm": "sword", "day": [
		[0.95, [["barracks2", 100, "sleep"]], []],
		[0.3, [["dummy3", 60, "drill"], ["board", 45, ""], ["dummy3", 60, "drill"]], ["Бей не туда, где враг, а туда, куда он шагнёт. Чучело, правда, не шагает, но привычка остаётся."]],
		[0.6, [["gate_n", 40, ""], ["south", 40, ""], ["gate_w", 40, ""], ["gate_e", 45, ""]], ["Ночью весь город слышно. Вон у Аксиньи тесто шлёпает, значит, скоро утро."]]]},
	{"name": "Стоян", "role": "стражник", "look": {"race": "human", "sex": "m", "hair_color": "blond"}, "wear": "armor", "arm": "axe", "day": [
		[0.93, [["dummy1", 70, "drill"], ["gate_n", 45, ""], ["dummy1", 60, "drill"], ["gate_e", 50, ""]], ["Сто ударов до обеда, такой уговор. Девяносто уже есть... Ну, семьдесят."]],
		[0.56, [["fire4", 60, ""]], ["Рада ушла в обход, а я своё отстоял. Спи спокойно, за стеной тихо."]],
		[0.67, [["barracks", 90, "sleep"]], []]]},
	{"name": "Лавр", "role": "фонарщик", "look": {"race": "undead", "sex": "m", "hair_color": "white"}, "wear": "robe", "day": [
		[0.98, [["tavern", 100, "sleep"]], []],
		[0.36, [["mira", 30, ""], ["bench_l", 60, ""]], ["Масло залил, фитили подрезал. Осталось дождаться вечера, а это самая долгая работа."]],
		[0.48, [["lamp8", 16, ""], ["lamp7", 14, ""], ["lamp6", 14, ""], ["lamp5", 14, ""], ["lamp4", 14, ""], ["lamp3", 14, ""], ["lamp2", 12, ""], ["lamp1", 14, ""], ["lamp9", 14, ""]], ["Каждый фонарь со своим характером. Тот, что у лавки, без уговоров вообще не горит."]]]},
	{"name": "Федька", "role": "", "look": {"race": "human", "sex": "m", "hair_color": "brown"}, "wear": "", "small": true, "day": [
		[0.97, [["tag1", 9, ""], ["tag2", 8, ""], ["tag3", 8, ""], ["tag5", 7, ""], ["tag4", 12, ""], ["counter", 14, ""]], ["А ты правда в шахту ходишь? Нюрка говорит, там темно, а я говорю, не страшно. Там ведь не страшно?"]],
		[0.52, [["tag1", 9, ""], ["tag3", 9, ""]], ["Ещё один круг вокруг колодца, и домой. Только маме не говори, что я без шапки!"]],
		[0.6, [["home_red", 90, "sleep"]], []]]},
	{"name": "Нюра", "role": "", "look": {"race": "human", "sex": "f", "hair_color": "red"}, "wear": "", "small": true, "day": [
		[0.97, [["tag2", 9, ""], ["tag3", 8, ""], ["tag5", 8, ""], ["tag4", 13, ""], ["alley", 20, ""]], ["Федька водит, а я прячусь. Если спросит, скажи, что здесь никого нет!"]],
		[0.52, [["tag3", 9, ""], ["tag1", 9, ""]], ["Лавр обещал, что один фонарь я зажгу сама. Один, зато самый высокий!"]],
		[0.6, [["home_red", 90, "sleep"]], []]]}]


## Что житель делает сейчас: [место, дело, слова].
static func now(who: Dictionary, phase: float, length: float) -> Array:
	var part: Array = who.day[-1]
	var since := 1.0
	for row in who.day:
		var gone := fposmod(phase - float(row[0]), 1.0)
		if gone < since:
			since = gone
			part = row
	var t := since * length
	var total := 0.0
	for step in part[1]:
		total += float(step[1])
	t = fmod(t, total)
	for step in part[1]:
		t -= float(step[1])
		if t < 0.0:
			return [step[0], step[2], part[2]]
	return [part[1][0][0], part[1][0][2], part[2]]


static func graph() -> AStar2D:
	var g := AStar2D.new()
	var ids := NODES.keys()
	for i in ids.size():
		g.add_point(i, NODES[ids[i]])
	for r in ROADS:
		g.connect_points(ids.find(r[0]), ids.find(r[1]))
	return g


static func route(g: AStar2D, from: Vector2, near: String, place: String) -> PackedVector2Array:
	var ids := NODES.keys()
	var out := g.get_point_path(ids.find(near) if near != "" else g.get_closest_point(from), ids.find(PLACES[place][1]))
	out.append(PLACES[place][0])
	return out
