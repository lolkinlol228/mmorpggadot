extends RefCounted
## «Путь героя» — сквозная цепочка целей через все локации: куда идти и зачем.
## Прогресс лежит в герое (quests.journey / quests.jcount), считает его только хост.
## Цель на экране — строка под мини-картой и стрелка у героя (точка или выход в нужную локацию).

const Sites := preload("res://scripts/adventure_sites.gd")
const Swamp := preload("res://scripts/swamp.gd")

## event — что засчитывается; goal — сколько раз; at — куда вести (регион или точка);
## coins/xp — награда за шаг, to — слово у стрелки. Шаг "level" засчитывается, когда герой достиг goal-го уровня.
const STEPS := [
	{"text": "Выйди на Тихие луга через северные ворота. Иди за золотой стрелкой: WASD", "event": "enter_meadow", "goal": 1, "at": "meadow", "to": "Тихие луга", "coins": 10, "xp": 30},
	{"text": "Победи слизней. Бей левой кнопкой мыши, умение на клавише 1", "event": "slime", "goal": 5, "at": "slime", "to": "слизни", "coins": 20, "xp": 90},
	{"text": "Добудь руду: подойди к жиле у скал и нажми E", "event": "ore", "goal": 1, "at": "ore", "to": "жила", "coins": 20, "xp": 90},
	{"text": "Окрепни до 5-го уровня. Очки за уровень раздай в окне героя: C", "event": "level", "goal": 5, "at": "slime", "to": "слизни", "coins": 30, "xp": 0},
	{"text": "Найди Пристань в Волчьем лесу, она сразу за мостом", "event": "camp", "goal": 1, "at": "camp", "to": "Пристань", "coins": 30, "xp": 250},
	{"text": "Победи волков в Волчьем лесу", "event": "wolf", "goal": 5, "at": "den", "to": "логово волков", "coins": 50, "xp": 500},
	{"text": "Голем силён. Окрепни до 10-го уровня", "event": "level", "goal": 10, "at": "den", "to": "логово волков", "coins": 30, "xp": 400},
	{"text": "Победи Каменного Голема, лучше с друзьями. Если в круге пусто, подожди: он встаёт за две минуты", "event": "golem", "goal": 1, "at": "golem", "to": "Голем", "coins": 100, "xp": 2500},
]


static func step(q: Dictionary) -> int:
	return clampi(int(q.get("journey", 0)), 0, STEPS.size())


static func done(q: Dictionary) -> bool:
	return step(q) >= STEPS.size()


## Строка цели для HUD.
static func objective(q: Dictionary) -> String:
	if done(q):
		return ""
	var s: Dictionary = STEPS[step(q)]
	var count := " (%d/%d)" % [int(q.get("jcount", 0)), s.goal] if int(s.goal) > 1 and s.event != "level" else ""
	return "%d/%d · %s%s" % [step(q) + 1, STEPS.size(), s.text, count]


## Хост: засчитывает событие. Возвращает награду шага [монеты, опыт] или [] — если шаг не закрыт.
static func progress(p: Dictionary, event: String) -> Array:
	var q: Dictionary = p.quests
	if done(q):
		return []
	var s: Dictionary = STEPS[step(q)]
	if s.event == "level":
		if int(p.get("level", 1)) < int(s.goal):
			return []
	elif s.event == "camp" and p.get("visited", {}).has("east"):
		pass                                                   # уже бывал на Пристани — шаг закрыт сразу
	elif s.event != event:
		return []
	else:
		q.jcount = int(q.get("jcount", 0)) + 1
		if int(q.jcount) < int(s.goal):
			return [0, 0]
	q.journey = step(q) + 1
	q.jcount = 0
	return [int(s.coins), int(s.xp)]


## Куда вести после Голема, по шагам шахты (mine_quest.gd): Рыбак, Горн, панцирники, звонарь, Страж.
const MINE_GOALS := [Vector2(2150, 2360), Vector2(691, 771), Vector2(2760, 785), Vector2(2955, 678), Vector2(3400, 300)]


const MINE_WORDS := ["Рыбак", "Горн", "панцирники", "звонарь", "Страж"]


## Чего от героя ждут прямо сейчас: [заголовок, что делать, куда, слово у стрелки]. Одно и то же видят строка цели, стрелка и карта.
## Сначала короткие дела (решение, вещь, которую надо отнести), потом путь героя и шахта. Пустой список — дел нет.
static func now(world, me: Dictionary) -> Array:
	var firsts: Array = me.get("firsts", [])
	var feats = load("res://scripts/feats.gd")                # не preload: вехи сами тянут за собой полмира
	var talk := {"habit": "Поговори в Броде со Стражницей и выбери привычку", "wake": "Поговори в Броде со Старым Ивом о новом даре",
		"path": "Поговори в Броде с Линой и выбери прозвище", "charm": "Поговори в Броде с Горном и выбери подарок",
		"sixth": "Поговори в Броде со Стражником и выбери чужой удар"}
	var giver: String = feats.Charms.asks(firsts)
	for who in feats.WHO.values() + ([feats.Charms.LIST[giver].who] if giver != "" else []):
		var what: String = feats.due(who, firsts)
		if what != "":
			return ["Тебя ждут", talk.get(what, "Просят о помощи: %s" % who), load("res://scripts/town_questions.gd").places(who)[0], who]
	var pull: Dictionary = feats.Memory.errand(me)
	if not pull.is_empty():
		return ["Память вещи", pull.text, pull.at if pull.at != Vector2.INF else Sites.SOURCES.filter(func(s): return s[0] == "workshop")[0][2]]
	var q: Dictionary = me.get("quests", {})
	var goal := objective(q)
	var kind := "Путь героя"
	if goal == "" and me.get("mine_open", false) and int(q.get("step", 0)) < MINE_GOALS.size():
		goal = preload("res://scripts/mine_quest.gd").objective(q)
		kind = "Затопленная шахта"
	if goal == "":
		var next := next_land(me)                                # дел нет: зовём в самое дальнее место по силам, где героя ещё не было
		if next.is_empty():
			var boss := next_boss(world, me)
			return [] if boss.is_empty() else ["Незаконченное дело", "Остался непобеждённый: %s, ур. %d" % [boss.name, boss.level], boss.pos, boss.name]
		var shut := barrier(world, me, next.pos)
		if not shut.is_empty():
			return ["Путь закрыт · " + next.name, shut.why, shut.pos, shut.word]
		return ["Новые места · " + next.name, next.how, next.pos, next.short]
	var text := goal.substr(goal.find(" · ") + 3)
	var at := target(world, q)
	var word: String = MINE_WORDS[int(q.get("step", 0))] if done(q) else str(STEPS[step(q)].to)
	if not done(q) and STEPS[step(q)].event == "level":          # расти лучше там, где ещё не был
		var land := next_land(me)
		if int(land.get("lv", 0)) >= 3:
			text += ". Загляни в новое место: " + land.name
			at = land.pos
			word = land.short
	return ["%s · %s" % [kind, goal.get_slice(" · ", 0).replace("/", " из ")], text, at, word]


## Самый сильный из ещё не побеждённых боссов, который герою по плечу.
static func next_boss(world, me: Dictionary) -> Dictionary:
	var best := {}
	for c in world.zones.camps:
		if str(c.kind).begins_with("boss_") and int(c.level) <= int(me.get("level", 1)) and int(c.level) > int(best.get("level", 0)) and "kill:" + str(c.kind) not in me.get("firsts", []):
			best = {"name": world.get_node("/root/Items").ENEMIES[c.kind].name, "level": int(c.level), "pos": Vector2(c.x, c.y)}
	return best


static func next_land(me: Dictionary) -> Dictionary:
	var stones = load("res://scripts/way_stones.gd")
	var best := {}
	for id in stones.STONES:
		var s: Dictionary = stones.STONES[id]
		if int(s.get("lv", 0)) > 0 and int(s.lv) <= int(me.get("level", 1)) and int(s.lv) > int(best.get("lv", 0)) and not stones.awake(me, id):
			best = s
	return best


## Точка, куда вести героя по пути и шахте (Vector2.INF — некуда).
static func target(world, q: Dictionary) -> Vector2:
	if done(q):
		var k := int(q.get("step", 0))
		return MINE_GOALS[k] if world.mine_open and k < MINE_GOALS.size() else Vector2.INF
	match str(STEPS[step(q)].at):
		"meadow": return world.regions.meadow.rect.get_center()
		"arena": return world.regions.arena.rect.get_center()
		"slime": return Vector2(world.zones.slime[0], world.zones.slime[1])
		"ore":                                                 # ближайшая к входу на луга железная жила
			var best := Vector2.INF
			var gate: Vector2 = world.regions.meadow.rect.get_center() + Vector2(0, world.regions.meadow.rect.size.y * 0.5)
			for n in world.nodes.values():
				var at := Vector2(n.x, n.y)
				if n.sprite == "vein_iron" and world.region_at(at) == "meadow" and at.distance_to(gate) < best.distance_to(gate):
					best = at
			return best
		"camp": return Sites.CAMPS.east
		"den":
			var w: Array = world.zones.wolf
			return Vector2((w[0] + w[2]) / 2.0, (w[1] + w[3]) / 2.0)
		"golem": return Vector2(world.zones.golem[0], world.zones.golem[1])
	return Vector2.INF


## Куда шагать прямо сейчас, чтобы прийти к to по проходимой земле: самый дальний видимый поворот пути.
## nav — host_nav.gd; пока сетка местности не готова, ведёт напрямую.
static func lead(world, nav, from: Vector2, to: Vector2) -> Vector2:
	if not nav.grids.has(world.region_at(from)) or nav.clear(from, to, 7.0):
		return to
	var turn := to
	for p in nav.path(from, to):
		if from.distance_to(p) > 14.0:
			if turn != to and not nav.clear(from, p, 7.0):
				break
			turn = p
	return turn


## Куда идти из точки from к цели: сама цель, если она в этой же локации, иначе — выход,
## с которого начинается кратчайший путь по переходам между локациями.
static func waypoint(world, from: Vector2, goal: Vector2) -> Vector2:
	if goal == Vector2.INF:
		return goal
	var here: String = world.region_at(from)
	var there: String = world.region_at(goal)
	if here == there or here == "" or there == "":
		return goal
	if there == "mine":                                        # в шахту ведёт не край локации, а ворота у Пристани
		return waypoint(world, from, Sites.MINE_GATE)
	if there == "cave":                                        # в пещеру спускаются через вход в лесу
		return waypoint(world, from, _source("cave"))
	var way := route(world, here, there)
	if not way.is_empty():
		return way[0].rect.get_center()
	match here:                                                # из пещеры и шахты выходят через точку, а не край
		"cave":
			return _source("exit")
		"mine": return Sites.MINE_EXIT
	return Vector2.INF


static func _source(action: String) -> Vector2:
	for s in Sites.SOURCES:
		if s[0] == action:
			return s[2]
	return Vector2.INF


## Выходы по порядку на кратчайшем пути между местностями; пусто — краем туда не пройти.
static func route(world, here: String, there: String) -> Array:
	var ways := {here: []}
	var queue := [here]
	while not queue.is_empty():
		var r: String = queue.pop_front()
		if r == there:
			return ways[r]
		for e in world.exits:
			if e.locked or e.region != r or e.get("need", "") == "secret:brother":    # короткая тропа открыта не каждому
				continue
			var nxt: String = world.region_at(e.to)
			if not ways.has(nxt):
				ways[nxt] = ways[r] + [e]
				queue.append(nxt)
	return []


## Что мешает дойти до goal: первая запертая для героя дорога, а если и к её ключу путь закрыт, то та, что раньше.
## {"why": что сделать, "pos": где, "word": слово у стрелки} или пустой словарь.
static func barrier(world, me: Dictionary, goal: Vector2) -> Dictionary:
	var out := {}
	for i in 8:
		var there: String = world.region_at(goal)
		var shut: Array = route(world, "town", "forest" if there in ["mine", "cave"] else there).filter(func(e): return not Swamp.allowed(me, e))
		if shut.is_empty():
			break
		var key := _key(world, shut[0].need)
		if key.is_empty():
			break
		out = {"why": shut[0].why, "pos": key[0], "word": key[1]}
		goal = key[0]
	return out


## Где добывают право пройти: [место, слово у стрелки].
static func _key(world, need: String) -> Array:
	match need:
		"kill:warden": return [MINE_GOALS[4], "Страж"] if world.mine_open else [Vector2(world.zones.golem[0], world.zones.golem[1]), "Голем"]
		"secret:masters": return [load("res://scripts/crossroads.gd").SIGNS[0], "знаки мастеров"]
		"secret:first_master": return [load("res://scripts/sands.gd").STONE, "первый мастер"]
		"secret:second_master": return [load("res://scripts/sunken.gd").BELL, "второй мастер"]
		"secret:third_master": return [load("res://scripts/sky.gd").MASTER, "третий мастер"]
	for c in world.zones.camps:
		if need == "kill:" + str(c.kind):
			return [Vector2(c.x, c.y), {"boss_bog_mother": "Болотная Матка", "boss_ataman": "Атаман"}.get(c.kind, "босс")]
	return []
