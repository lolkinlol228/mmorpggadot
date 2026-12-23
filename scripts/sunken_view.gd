extends Node2D
## Экран Утонувшего города: воздух над панелью, пузыри, ворота, водолазный колокол. Вода и всё, что над ней, — sunken_water.gd.
## Правила — sunken_host.gd.

const S := preload("res://scripts/sunken.gd")
const Water := preload("res://scripts/sunken_water.gd")
const FolkView := preload("res://scripts/folk_view.gd")
const Stones := preload("res://scripts/way_stones.gd")
const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const DIR := "res://assets/custom/props/"
const AIR := preload("res://assets/custom/props/sunken_air.png")
const CRANK := "secret:sunk_crank"
const PIN := "secret:sunk_pin"
const MASTER := "secret:second_master"

var game
var data := {"target": 2, "flow": 2.85, "wait": 0, "hall": 0.0, "loose": false, "stolen": false, "bubbles": []}
var flow := 2.85
var hall := 0.0
var wait := 0.0
var held := {}                       # pid -> сколько ещё висит в пузыре утопца
var wrong := []                      # хор, место сбившегося певца, сколько осталось
var candles := []                    # порядок, в котором гаснут, сколько прошло, сколько всего
var air := []                        # сколько, под водой, дышит из трубы, есть загубник
var water := Water.new()
var gate: Sprite2D
var store: Sprite2D
var bell: Sprite2D
var tim
var master
var weeds: Array = []
var chip: PanelContainer
var value: Label
var fill: ColorRect


func _ready() -> void:
	water.game = game
	water.view = self
	var ground: Node = game.entities.get_parent()
	ground.add_child.call_deferred(water)
	ground.move_child.call_deferred(water, game.entities.get_index() + 1)
	tree_exiting.connect(func():
		if is_instance_valid(water):
			water.queue_free())
	_put("basin", S.STONE + Vector2(0, -2), 21)                  # чаша за камнем, передний борт перед ним
	_put("basin_rim", S.STONE + Vector2(0, 17), 2)
	gate = _put("choir_gate", Vector2(S.GATE.get_center().x, S.GATE.end.y + 6), 3)
	gate.hframes = 2
	gate.offset.x = -gate.texture.get_width() / 4.0
	store = _put("guild_store_open", S.STORE + Vector2(0, 0.5), 3)
	bell = _put("dive_bell", S.BELL, 3)
	for d in S.DECOR:
		if d[0] == "kelp":
			var w := _put("kelp", S.O + Vector2(d[1], d[2]), 3)
			weeds.append(w)
	for at in S.VENTS:
		_put("vent_pipe", at + Vector2(0, 3), 2)
	tim = _folk("tim", "Тим", S.TIM)
	master = _folk("master2", "", S.O + Vector2(1214, 236))


func _put(name: String, at: Vector2, under: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(DIR + name + ".png")
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height() + under)
	s.position = at
	game.entities.add_child(s)
	return s


func _folk(id: String, title: String, at: Vector2):
	var v := FolkView.new()
	v.folk = id
	v.pname = title
	v.position = at
	v.visible = false
	game.entities.add_child(v)
	return v


## Значок, подпись и число; подробности при наведении.
func _build_chip() -> void:
	chip = PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Kit.box("chat", 4))
	chip.anchor_left = 0.5
	chip.anchor_right = 0.5
	chip.anchor_top = 1.0
	chip.anchor_bottom = 1.0
	chip.offset_left = -58
	chip.offset_right = 58
	chip.offset_top = -76
	chip.offset_bottom = -57
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 3)
	chip.add_child(row)
	row.add_child(Icons.picture(AIR, 14))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	value = Kit.label("", 9, Kit.TEXT)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(value)
	var back := ColorRect.new()
	back.color = Color(0.1, 0.08, 0.1, 0.9)
	back.custom_minimum_size = Vector2(90, 3)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(back)
	fill = ColorRect.new()
	fill.size = Vector2(0, 3)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	game.ui.hud.add_child(chip)


func c_state(now: Dictionary) -> void:
	data = now
	wait = float(now.wait) / 1000.0
	if absf(flow - float(now.flow)) > 0.25:                      # только что вошёл: сразу верный уровень
		flow = float(now.flow)


func c_hold(now: Array) -> void:
	held[int(now[0])] = float(now[1])


func c_wrong(now: Array) -> void:
	wrong = now.duplicate()
	Sfx.tone(1.06)


func c_candles(now: Array) -> void:
	candles = [now[0], 0.0, float(now[1])]


func c_air(now: Array) -> void:
	air = now
	if air.is_empty():
		if chip:
			chip.hide()
		return
	if chip == null:
		_build_chip()
	var k := float(air[0]) / 100.0
	chip.visible = air[1] or k < 1.0
	var left := ceili(k * (40.0 if air[3] else 20.0))
	value.text = "Воздух %d с · %s" % [left, "пузыри" if air[2] else "под водой" if air[1] else "суша"]
	fill.color = Color("#7fd6ee") if k > 0.35 else Color("#e0452f").lerp(Color("#f0b24a"), k / 0.35)
	fill.size.x = 90.0 * k
	chip.tooltip_text = "Воздух\nПод водой кончается, на суше и в пузырях у труб сразу возвращается.\nКончился: теряешь здоровье, но вода не добьёт.%s" % ("\nЗагубник Тима: воздуха вдвое больше." if air[3] else "")


func spot_visible(id: String) -> bool:
	var firsts: Array = game.me.get("firsts", [])
	match id.get_slice(":", 1):
		"balcony":
			return CRANK not in firsts
		"store":
			return PIN not in firsts
		"tim":
			return PIN in firsts
		"cargo":
			return "secret:sunk_cargo" not in firsts
		"chain":
			return not risen()
		"rise":
			return risen() and MASTER not in firsts
		"vent":
			return not Stones.awake(game.me, "sunken") and S.wet(S.VENTS[int(id.get_slice(":", 2))], flow) and not game.my_id in data.bubbles
	return true


func risen() -> bool:
	return data.loose and int(data.target) == 2 and flow >= S.LEVELS[2] - 0.01


func _process(delta: float) -> void:
	wait = maxf(0.0, wait - delta)
	for pid in held.keys():
		held[pid] -= delta
		if held[pid] <= 0.0:
			held.erase(pid)
	if not wrong.is_empty():
		wrong[2] -= delta
		if wrong[2] <= 0.0:
			wrong = []
	if not candles.is_empty():
		candles[1] += delta
		if candles[1] > candles[2] + 1.4:
			candles = []
	if wait <= 0.0:
		flow = move_toward(flow, S.LEVELS[int(data.target)], 0.17 * delta)
	hall = move_toward(hall, float(data.hall), 0.35 * delta)
	var shut: bool = int(data.target) > 0 or not is_equal_approx(flow, S.LEVELS[0])
	World.shut["choir"] = S.GATE if shut else Rect2()
	World.shut["dive_bell"] = Rect2() if risen() else Rect2(S.BELL + Vector2(-26, -30), Vector2(48, 22))
	water.visible = S.inside(game.my_pos)
	if not water.visible:
		return
	var firsts: Array = game.me.get("firsts", [])
	gate.frame = 0 if shut else 1
	store.visible = PIN in firsts
	tim.visible = PIN in firsts
	master.visible = MASTER in firsts
	bell.texture = load(DIR + ("dive_bell_open.png" if MASTER in firsts else "dive_bell.png"))
	bell.visible = not data.loose or not risen()
	for w in weeds:
		var under := S.wet(w.position + Vector2(0, -4), flow)
		w.scale.y = move_toward(w.scale.y, 1.0 if under else 0.3, delta)
		w.skew = 0.10 * sin(Time.get_ticks_msec() * 0.0014 + w.position.x) if under else 0.0
