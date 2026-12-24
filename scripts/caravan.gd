extends RefCounted
## Дела Западного тракта: где что стоит. Правила — tract_host.gd, рисунок — tract_view.gd.
## Засады: в кустах у дороги сидят разбойники. Обоз: проводи его от заставы до путевого камня.
## Пропавшая повозка: пять улик на месте засады, трое подозреваемых в Броде.

const Tract := preload("res://scripts/tract.gd")
const O := Tract.ORIGIN
const BUSHES := [O + Vector2(1985, 596), O + Vector2(1690, 628), O + Vector2(1590, 520), O + Vector2(1330, 562), O + Vector2(980, 468), O + Vector2(800, 582), O + Vector2(596, 446)]
const CONVOY := [O + Vector2(2010, 546), O + Vector2(1880, 568), O + Vector2(1660, 572), O + Vector2(1530, 548), O + Vector2(1384, 530), O + Vector2(1290, 500), O + Vector2(1080, 508), O + Vector2(900, 528), O + Vector2(800, 508)]
const RAIDS := [300.0, 690.0, 1010.0]                    # на каком пути обоз останавливают
const CLUES := [O + Vector2(1002, 640), O + Vector2(1040, 598), O + Vector2(1126, 588), O + Vector2(966, 700), O + Vector2(908, 744)]
const CLUE_NAMES := ["Колея", "Сломанная стрела", "Доска с клеймом", "Монета", "Сапог"]
const CLUE_TEXT := [["широкая колея гружёной повозки", "узкая колея лёгкой двуколки"], ["стрела перетянута сапожной дратвой", "стрела перетянута простой бечёвкой"],
	["на доске клеймо: весы", "на доске клеймо: колесо"], ["монета свежей чеканки, целая", "монета старая, край спилен"], ["сапог подбит гвоздями", "сапог на мягкой подошве"]]
# у кого какая примета: 0 — первый вариант улики, 1 — второй
const TRAITS := [[0, 1, 1, 1, 0], [1, 1, 0, 0, 1], [1, 0, 1, 1, 1]]
const FOLK := ["prokhor", "frol", "erema"]
const NAMES := ["Прохор", "Фрол", "Ерёма"]
const WHOM := ["Прохора", "Фрола", "Ерёму"]
const ROLES := ["возчик", "меняла", "сапожник"]
const SAYS := ["«Воз у меня широкий, в ворота еле лезет, сапоги с гвоздями, а то скользко. Стрелы бечёвкой мотаю, на досках клеймо, колесо, как у всех. А платят одним старьём, монеты все спиленные».",
	"«Монету беру только новую, целую, и на досках у меня весы, чтоб видели, с кем дело имеют. Езжу в двуколке, сапоги мягкие, нога болит. Лук? Так на уток, бечёвкой замотан, стыдно показать».",
	"«Дратва у меня на всё: и сапог зашить, и стрелу примотать. Сам в мягком хожу, двуколка узкая, клеймо с колесом. А монеты мне несут спиленные, других у людей нет, я и не ругаюсь»."]
const TOWN := [Vector2(170, 970), Vector2(230, 1008), Vector2(278, 970)]             # на обочине у ворот, не на грядках


static func spots() -> Array:
	var out := [_spot("convoy", "Проводить обоз", CONVOY[0] + Vector2(0, 14), 60)]
	for i in CLUES.size():
		out.append(_spot("clue:%d" % i, "Осмотреть: " + CLUE_NAMES[i].to_lower(), CLUES[i] + Vector2(0, 6), 18))
	for i in TOWN.size():
		out.append(_spot("suspect:%d" % i, "Расспросить %s" % WHOM[i], TOWN[i] + Vector2(-12, 10), 46))
		out.append(_spot("accuse:%d" % i, "Обвинить %s" % WHOM[i], TOWN[i] + Vector2(18, 24), 46))
	return out


static func _spot(id: String, label: String, at: Vector2, h: int) -> Dictionary:
	return {"kind": "land", "action": "riddle", "id": "riddle:" + id, "label": label, "x": at.x, "y": at.y, "h": h}


static func clue(i: int, guilty: int) -> String:
	return CLUE_TEXT[i][TRAITS[guilty][i]]


## Точка дороги на таком расстоянии от заставы.
static func along(walked: float) -> Vector2:
	var left := walked
	for i in CONVOY.size() - 1:
		var d: float = CONVOY[i].distance_to(CONVOY[i + 1])
		if left <= d:
			return CONVOY[i].lerp(CONVOY[i + 1], left / d)
		left -= d
	return CONVOY[-1]


static func length() -> float:
	var out := 0.0
	for i in CONVOY.size() - 1:
		out += CONVOY[i].distance_to(CONVOY[i + 1])
	return out
