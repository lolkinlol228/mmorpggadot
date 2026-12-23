extends CenterContainer
## Окно голосования: судьбы колокола рядом, у каждой рисунок, выгода, цена и голоса. Третья видна, только если кто-то нашёл язык колокола. Выбор нужно подтвердить.

const Kit := preload("res://scripts/ui_kit.gd")
const Card := preload("res://scripts/choice_card.gd")
const CARDS := [
	["Перелить", "town_belfry", "Осколки снова станут колоколом. Он встанет на площади Брода и будет звонить для всех.", "Редкие вещи попадаются чаще всем в этом мире.", "Город собирает деньги на звон: за вещи в лавках дают на 10% меньше."],
	["Разбить", "town_shards", "Удача разлетится по земле и станет ничьей. Осколки останутся на площади, чтобы помнили.", "С вожаков падает добыча лучше.", "Вожаки крепче на четверть: им тоже везёт."],
	["Позвонить", "town_tongue", "Повесить язык и ударить, каждый по разу. Колокол не выдержит, а звон останется в вас.", "Тем, кто звонил, редкие вещи попадаются ещё чаще.", "Смерть отнимает у них вдвое больше опыта. Лавки дороже на 10% для всех."]]

var game
var cards: Array = []
var counts: Array = []
var ok: Button
var clock: Label
var pick := -1
var left := 0.0
var data := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	var w := Kit.window("Судьба колокола", hide)
	add_child(w[0])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	w[1].add_child(row)
	for i in CARDS.size():
		var made: Array = Card.make(CARDS[i][0], CARDS[i][1], CARDS[i][2], CARDS[i][3], CARDS[i][4], _choose.bind(i))
		var b: Button = made[0]
		var v: VBoxContainer = made[1]
		row.add_child(b)
		var n := Kit.label("", 9, Kit.DIM)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		cards.append(b)
		counts.append(n)
	clock = Kit.label("", 9, Kit.DIM)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w[1].add_child(clock)
	ok = Kit.primary(Kit.button("Подтвердить", _send))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	w[1].add_child(ok)


func show_vote(now: Dictionary) -> void:
	data = now
	if now.is_empty() or int(game.my_id) not in now.who:
		hide()
		return
	if not visible and not now.picked.has(int(game.my_id)):
		pick = -1
	left = float(now.left)
	cards[2].visible = now.get("ring", false)
	show()
	_refresh()


func _choose(i: int) -> void:
	if not data.picked.has(int(game.my_id)):
		pick = i
		_refresh()


func _send() -> void:
	if pick >= 0:
		game.adventure("land", "riddle:vote:%d" % pick)


func _refresh() -> void:
	var done: bool = data.picked.has(int(game.my_id))
	for i in cards.size():
		cards[i].modulate = Color.WHITE if pick < 0 or pick == i else Color(0.62, 0.6, 0.62)
		counts[i].text = "Голосов: %d" % data.picked.values().count(i)
	ok.disabled = pick < 0 or done
	ok.text = "Голос отдан" if done else ("Сначала выбери" if pick < 0 else "Подтвердить: %s" % str(CARDS[pick][0]).to_lower())


func _process(delta: float) -> void:
	if not visible:
		return
	left = maxf(0.0, left - delta)
	clock.text = "Проголосовали %d из %d · ещё %d с · поровну решит монета" % [data.picked.size(), data.who.size(), ceili(left)]
	if not preload("res://scripts/foundry.gd").inside(game.my_pos):
		hide()
