extends CenterContainer
## Окно голосования: две судьбы колокола рядом, у каждой рисунок, последствия и голоса. Выбор нужно подтвердить.

const Kit := preload("res://scripts/ui_kit.gd")
const CARDS := [
	["Перелить", "town_belfry", "Осколки снова станут колоколом. Он встанет на площади Брода и будет звонить для всех.", "Редкие вещи попадаются\nчаще всем в этом мире"],
	["Разбить", "town_shards", "Удача разлетится по земле и станет ничьей. Осколки останутся на площади, чтобы помнили.", "Вожаки крепче на четверть,\nно добыча с них лучше"]]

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
		var b := Kit.card(Kit.button("", _choose.bind(i)))
		b.custom_minimum_size = Vector2(176, 172)
		b.tooltip_text = "Выбрать. Голос уйдёт только после подтверждения."
		row.add_child(b)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var title := Kit.label(CARDS[i][0], 18, Kit.GOLD)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(title)
		var pic := TextureRect.new()
		pic.texture = load("res://assets/custom/props/%s.png" % CARDS[i][1])
		pic.custom_minimum_size = Vector2(0, 74)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(pic)
		for t in [[CARDS[i][2], Kit.TEXT], [CARDS[i][3], Color("#9fdc8c")]]:
			var l := Kit.label(t[0], 9, t[1])
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 158
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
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
