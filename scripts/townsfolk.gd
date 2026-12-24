extends Node
## Жители на улицах: идут по делам, работают, вечером сидят у костра, ночью спят. Распорядок — town_day.gd.
## Дело и место берутся от общих часов, поэтому у всех игроков одинаковы; ходьбу каждый считает у себя.

const Day := preload("res://scripts/town_day.gd")
const Secrets := preload("res://scripts/secrets.gd")
const PlayerView := preload("res://scripts/player_view.gd")
const CharBaker := preload("res://scripts/char_baker.gd")
const Kin := preload("res://scripts/kin_baker.gd")
const Kit := preload("res://scripts/ui_kit.gd")
const WALK := 46.0
const RUN := 82.0                 # дети
const FAR := -9999.0
const HEAR := 230.0               # с какого расстояния слышно чужой разговор
const LINE := 3.4                 # секунд на реплику

static var phase := -1.0          # проверки ставят своё время
static var day := -1

var game
var people := []
var _g := Day.graph()
var _job := {}
var _task := -1
var _said := {}                   # встреча: сколько секунд говорят


## Жители выходят по одному: красит их рабочий поток, иначе каждый стоил бы кадра в четверть секунды.
func _ready() -> void:
	for who in Day.PEOPLE:
		_job = Kin.draft(_wear(who), CharBaker.sanitize_look(who.look))
		if _job.stacks.is_empty():                       # такой уже собран
			_arrive(who)
			continue
		_task = WorkerThreadPool.add_task(func(): _job.sheets = Kin.tint(_job))
		while not WorkerThreadPool.is_task_completed(_task):
			await get_tree().process_frame
			if _task < 0:                                   # игра закрылась, пока ждали
				return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		Kin.finish(_job, _job.sheets)
		_arrive(who)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _wear(who: Dictionary) -> Dictionary:
	var out := {}
	if who.wear != "":
		out.body = {"base": who.wear, "rarity": 0, "shiny": false}
	if who.has("arm"):
		out.weapon = {"base": who.arm, "rarity": 0, "shiny": false}
	return out


func _arrive(who: Dictionary) -> void:
	var v = PlayerView.new()
	v.npc = true
	v.pname = who.name
	v.role = who.role
	v.look = who.look
	v.equip = _wear(who)
	if who.has("small"):
		v.scale = Vector2(0.75, 0.75)
	var step := Day.now(who, _phase(), Secrets.DAY_LENGTH, _day())
	v.position = Day.PLACES[step[0]][0]
	v.target = v.position
	game.entities.add_child(v)
	var bubble := Label.new()
	bubble.add_theme_stylebox_override("normal", Kit.box("paper", 4))
	bubble.add_theme_color_override("font_color", Kit.INK)
	bubble.add_theme_font_override("font", load(Kit.FONT))
	bubble.add_theme_font_size_override("font_size", Kit.SMALL)
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bubble.scale = Vector2.ONE / v.scale
	bubble.hide()
	v.overlay.add_child(bubble)
	var spot := {"kind": "talk", "label": who.name, "x": FAR, "y": FAR, "h": 46, "lines": [], "folk": true}
	game.interact.spots.append(spot)
	people.append({"who": who, "view": v, "spot": spot, "place": step[0], "way": PackedVector2Array(), "doing": "", "next": 0.0, "bubble": bubble, "visit": -1})


func _phase() -> float:
	return phase if phase >= 0.0 else Secrets.phase()


func _day() -> int:
	return day if day >= 0 else int(Time.get_unix_time_from_system() / Secrets.DAY_LENGTH)


func _process(delta: float) -> void:
	if people.is_empty():
		return
	var here: bool = World.region_at(game.my_pos) == "town"
	var near = game.interact.spots[game.interact.focused] if game.interact.focused >= 0 else null
	for m in people:
		var v = m.view
		var step := Day.now(m.who, _phase(), Secrets.DAY_LENGTH, _day())
		m.visit = step[3]
		if not here:                                       # города не видно: считать шаги незачем
			v.visible = false
			v.set_process(false)
			m.spot.x = FAR
			m.place = ""
			_stop(m)
			continue
		if m.place == "":
			m.place = step[0]
			m.way = PackedVector2Array()
			v.position = Day.PLACES[step[0]][0]
			v._last_pos = v.position
		v.set_process(true)
		if step[0] != m.place:                             # ближняя точка пути от места видна всегда: так расставлены PLACES
			m.way = Day.route(_g, v.position, step[0])
			m.place = step[0]
			_stop(m)
		m.spot.lines = step[2]
		var busy: bool = game.open_spot >= 0 and game.interact.spots[game.open_spot] == m.spot      # разговаривает — стоит
		if not m.way.is_empty() and not busy:
			v.visible = true
			_walk(m, delta)
		elif m.way.is_empty():
			_act(m, step[1], delta)
		v.target = v.position
		v.label.visible = near == m.spot              # подпись у одного, иначе у костра имена ложатся друг на друга
		m.spot.x = v.position.x if v.visible and not m.spot.lines.is_empty() else FAR
		m.spot.y = v.position.y
	_chat(delta, near)


## Двое встретились и говорят о своём; слышно, если герой рядом. Подойдёшь к одному — отвлекутся на тебя.
func _chat(delta: float, near) -> void:
	for m in people:
		m.bubble.hide()
	for i in Day.VISITS.size():
		var two := people.filter(func(m): return m.visit == i)
		if two.size() < 2:
			_said.erase(i)
			continue
		if two.any(func(m): return not m.way.is_empty() or m.spot == near or not m.view.visible) or game.my_pos.distance_to(two[0].view.position) > HEAR:
			continue
		var talk: Array = Day.VISITS[i][4][_day() % Day.VISITS[i][4].size()]
		_said[i] = float(_said.get(i, -0.8)) + delta
		var line := floori(_said[i] / LINE)
		if line < 0 or line >= talk.size():
			continue
		var m: Dictionary = two.filter(func(p): return p.who.name == Day.VISITS[i][2][talk[line][0]])[0]
		if m.bubble.text != talk[line][1]:
			m.bubble.text = talk[line][1]
			var one: float = m.bubble.get_theme_font("font").get_string_size(m.bubble.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.SMALL).x + 12.0
			m.bubble.custom_minimum_size.x = minf(one, 150.0)
		m.bubble.size = Vector2.ZERO                       # высоту надпись находит сама, когда ширина уже известна
		m.bubble.position = Vector2(-m.bubble.size.x / 2.0, -46.0 - m.bubble.size.y) * m.bubble.scale
		m.bubble.show()


func _walk(m: Dictionary, delta: float) -> void:
	var left := (RUN if m.who.has("small") else WALK) * minf(delta, 0.1)
	while left > 0.0 and not m.way.is_empty():
		var d: float = m.view.position.distance_to(m.way[0])
		m.view.position = m.view.position.move_toward(m.way[0], left)
		if d <= left:
			m.way.remove_at(0)
		left -= d


func _stop(m: Dictionary) -> void:
	if m.doing != "":
		m.view.work("", 0.0, Vector2.ZERO)
	m.doing = ""


func _act(m: Dictionary, what: String, delta: float) -> void:
	var v = m.view
	v.visible = what != "sleep"
	var place: Array = Day.PLACES[m.place]
	var look: Vector2 = Vector2.DOWN
	if place.size() > 1:
		look = place[1] if place[1].length() < 2.0 else v.position.direction_to(place[1])
	v.facing = look
	v.move_dir = look
	if what == "drill":
		m.next -= delta
		if m.next <= 0.0:
			m.next = randf_range(0.9, 1.6)
			v.swing(look)
	elif what not in ["", "sleep"] and m.doing != what:
		m.doing = what
		v.work(what, 0.0, place[1])
