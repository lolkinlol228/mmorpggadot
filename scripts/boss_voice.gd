extends PanelContainer
## Слова боссов и вожаков строкой внизу экрана, как субтитры: при встрече, при повторной встрече и когда бой меняется.
## Кавычки — говорит сам, без кавычек — то, что герой видит. Только экран, на бой не влияет.

const Kit := preload("res://scripts/ui_kit.gd")
const NEAR := 210.0
const WIDTH := 300.0
const BOTTOM := 74.0                 # над нижней панелью
const LINES := {                     # [впервые, снова, бой изменился, бой на исходе]
	"golem": ["Камень смотрит на тебя, потом на шахту. И встаёт между вами.", "Он снова собрал себя и снова встал на том же месте.", "«Не… открывать…»", "«Они… просили… не… пускать…»"],
	"warden": ["«Мастер велел не пускать. Мастер велел бить четвёртый».", "«Ты уже падал здесь. И я падал. Приказ остался».", "«Свет мешает слушать».", "«Колокол цел? Я не слышу. Скажи, что он цел»."],
	"boss_pike": ["Вода темнеет. На спине щуки ржавеют крючья всех, кто пробовал.", "Щука узнаёт тебя и заходит с другой стороны.", "В глотке у неё что-то звенит.", "Она всё чаще всплывает и смотрит на берег."],
	"boss_mushroom": ["Лощина вздыхает. Все шляпки разом повернулись к тебе.", "Грибы узнали твои шаги раньше, чем ты вошёл.", "Земля под ногами вздрагивает от боли.", "Свет под грибницей бьётся часто, как сердце."],
	"boss_bog_mother": ["Осколок светит у неё сквозь кожу. Кто-то в брюхе шепчет твоё имя.", "«Опять… еда… пришла…»", "«Дай… Не то… Дай другое…»", "«Не наедаюсь… вынь его… вынь…»"],
	"boss_ataman": ["«Проезд платный. Беру удачей, сдачи не даю».", "«Лицо знакомое. За что я тебя не люблю, уже не помню».", "«Думаешь, я держу перевал? Это он меня держит».", "«Сколько раз ты меня убивал? Я сбился на двадцатом»."],
	"boss_mirror": ["«Наконец-то я вошёл», — говорит он твоим голосом.", "«Я тебя запомнил. Теперь я лучше тебя».", "«Который из нас ты?»", "«Мастер тоже отвернулся. Не отворачивайся»."],
	"boss_choir": ["«Тише. Город спит».", "«Ты снова сбил нас. Начнём сначала».", "«Не слушай соседа. Кто собьётся, вспомнит, что утонул».", "«Держите свечи… ещё куплет… ещё…»"],
	"boss_stormbird": ["Птица рвётся с вышки, и медный обруч врезается ей в грудь.", "Обруч снова на месте. Птица кричит, увидев тебя.", "Она бьётся о край башни, лишь бы сорвать обруч.", "Ветер стихает на вдохе. Она смотрит не на тебя, а в небо."],
	"boss_severin": ["«Не кричи, я глух. Двенадцать лет слышу одно: как она молчит».", "«Меня он тоже возвращает. Всех, кроме неё».", "«Вы просили хлеба, удачи, победы. Я просил одного человека».", "«Ещё удар, Вера. Самый громкий. Ты услышишь»."],
	"arsonist": ["«Слышишь, гудит? Сейчас огонь его перекричит».", "«Опять тушить? Опять станет слышно!»", "«Громче! Гори громче!»", "«Всё равно звенит… всё равно…»"],
	"Король слизней": ["Внутри короля светится осколок. Слизни жмутся к нему, как к печке.", "Лужа собралась в короля. Свет внутри тот же."],
	"Вожак стаи": ["Вожак не идёт навстречу. Он встаёт над лёжкой и скалится.", "Вожак узнал твой запах и поднял стаю раньше."],
	"Паучиха-ткачиха": ["Ты тронул нить. Где-то наверху перестали ткать.", "Паутина цела, будто тебя здесь не было. Но ткачиха помнит."],
	"Старый Шатун": ["Из-под лопатки медведя торчит обломок рогатины. Рана светится.", "Рана та же. Он идёт на тебя, не разбирая дороги."],
	"Хозяин склепа": ["«Двадцать три… двадцать четыре… Опоздал. Встань в строй».", "«Ты уже отмечен. Почему ушёл со смены?»"],
	"Северный Шатун": ["От него идёт пар. Снег вокруг берлоги растаял до земли.", "Он так и не уснул."],
	"Седой клык": ["Волк обнюхивает твои руки издали. Пахнет не тем человеком.", "Он снова ждёт на тропе. Не тебя."],
}

var game
var label: Label
var who: Label
var over: int = -1                   # чьи это слова
var left := 0.0
var wait := 0.0
var met := {}                        # id врага -> ступень, о которой он уже сказал


func build() -> void:
	add_theme_stylebox_override("panel", Kit.box("tooltip", 5))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	add_child(v)
	who = Kit.label("", 9, Kit.GOLD)
	label = Kit.label("", 10, Color("#f3e6c8"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH
	for l in [who, label]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0


## Что он скажет: ступень 0 — встреча (впервые или снова), 1 и 2 — бой изменился.
static func line(kind: String, leader: String, stage: int, known: bool) -> String:
	var rows: Array = LINES.get(leader, LINES.get(kind, []))
	var i := (1 if known else 0) if stage == 0 else stage + 1
	return str(rows[i]) if i < rows.size() else ""


func _process(delta: float) -> void:
	wait -= delta
	if wait <= 0.0:
		wait = 0.2
		_look()
	left -= delta
	if not game.enemy_views.has(over):                     # замолчал вместе с последним ударом
		left = minf(left, 0.6)
	modulate.a = clampf(left / 0.6, 0.0, 1.0)
	if size.y > get_combined_minimum_size().y + 1.0:
		reset_size()
	offset_bottom = -BOTTOM
	offset_top = -BOTTOM - size.y


func _look() -> void:
	for id in met.keys():
		if not game.enemy_views.has(id):
			met.erase(id)
	for id in game.enemy_views:
		var v = game.enemy_views[id]
		var fight: Dictionary = game.boss_stage.fights.get(id, {})
		var leader: String = str(fight.get("name", "")) if LINES.has(fight.get("name", "")) else ""      # имя вожака известно с начала боя
		if not LINES.has(v.kind) and leader == "" or v.dying or v.position.distance_to(game.my_pos) > NEAR or World.region_at(v.position) != World.region_at(game.my_pos):
			continue
		var stage := int(fight.get("stage", 0))
		if stage <= int(met.get(id, -1)):
			continue
		met[id] = stage
		var known: bool = ("leader:" + leader if leader != "" else "kill:" + str(v.kind)) in game.me.get("firsts", [])
		say(id, leader if leader != "" else str(Items.ENEMIES[v.kind].name), line(str(v.kind), leader, stage, known))


func say(id: int, speaker: String, text: String) -> void:
	if text == "":
		return
	over = id
	left = 3.0 + text.length() * 0.05
	who.text = speaker
	label.text = text
