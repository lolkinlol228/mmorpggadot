extends Node2D
## Экран: дома Изнанки темнеют или горят, вещи на столе и в руках, часы до удара, пожар, дверь в настоящем квартале.

const E := preload("res://scripts/eve.gd")
const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const Signs := preload("res://scripts/signs.gd")
const Fire := preload("res://scripts/burnt_art.gd")
const FolkView := preload("res://scripts/folk_view.gd")
const THINGS := preload("res://assets/custom/props/eve_things.png")
const DIM := Color(0.40, 0.38, 0.62, 0.78)
const WARM := Color(1.0, 0.78, 0.42)
const SOON := 10.0                   # за столько секунд до удара небо краснеет

var game
var data := {"lit": [false, false, false, false, false], "open": false, "left": -1.0, "carry": {}}
var houses: Array = []
var door: Sprite2D
var vera: Node2D
var over := Node2D.new()
var panel: PanelContainer
var clock: Label
var count: Label
var fire := 0.0                      # сколько ещё идёт пожар
var t := 0.0
var toll := 0.0


func _ready() -> void:
	over.z_index = 5
	over.draw.connect(_draw_over)
	add_child(over)
	for i in E.ART.size():
		houses.append(_stand(E.ART[i], E.house(i), Vector2(-43, 4)))
	_stand("well", E.WELL, Vector2(-21, 2))
	_stand("eve_table", E.TABLE, Vector2(-54, 12))
	_stand("eve_door", E.EXIT, Vector2(-22, 8))
	door = _stand("eve_door", E.DOOR, Vector2(-22, 8))
	vera = FolkView.new()
	vera.folk = "vera"
	vera.pname = "Вера"
	vera.position = E.porch(E.HOME) + Vector2(24, 0)
	game.entities.add_child(vera)
	_refresh()
	_hud.call_deferred()


## Постройка: at — середина порога, shift — сколько от неё до левого края и на сколько рисунок ниже.
func _stand(art: String, at: Vector2, shift: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/custom/props/%s.png" % art)
	s.centered = false
	s.offset = Vector2(shift.x, shift.y - s.texture.get_height())
	s.position = at
	game.entities.add_child(s)
	return s


func _hud() -> void:
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Kit.box("card", 4))
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.position.y = 8
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var home := AtlasTexture.new()                              # тот же домик, что и над дверями
	home.atlas = Signs.SHEET
	home.region = Rect2(Vector2(Signs.ORDER.find("home") * Signs.SIZE.x, 0), Signs.SIZE)
	var a := Icons.chip(home, "Дома вспомнили", "Отнеси каждую вещь со стола к её двери.\nЗнаки сгорели вместе с домами: посмотри на них в настоящем квартале.", Kit.GOLD, 16, 11)
	count = a.get_child(a.get_child_count() - 1)
	row.add_child(a)
	var b := Icons.chip(Items.icon_at(Vector2i(2, 4)), "До удара", "Когда ударит колокол, вечер начнётся заново.\nУ горящего окна удар можно переждать.", Kit.TEXT, 16, 11)
	clock = b.get_child(b.get_child_count() - 1)
	row.add_child(b)
	panel.hide()
	game.ui.root.add_child(panel)


func c_state(now: Dictionary) -> void:
	var before: Array = data.lit
	data = now
	for i in before.size():
		if now.lit[i] and not before[i] and here():
			Sfx.play("chest")
	_refresh()


func c_strike() -> void:
	if here():
		fire = 1.6
		Sfx.tone(0.5)
		Sfx.tone(0.75)


func here() -> bool:
	return World.region_at(game.my_pos) == "eve"


func _refresh() -> void:
	for i in houses.size():
		var on: bool = data.open if i == E.HOME else data.lit[i]
		if is_inside_tree():
			houses[i].create_tween().tween_property(houses[i], "modulate", Color.WHITE if on else DIM, 0.8)
		else:
			houses[i].modulate = Color.WHITE if on else DIM


func label(id: String, usual: String) -> String:
	if id.begins_with("riddle:evehome:"):
		var i := int(id.get_slice(":", 2))
		if i != E.HOME and not data.lit[i] and data.carry.has(game.my_id):
			return "Отдать: " + E.THINGS[data.carry[game.my_id]]
	return usual


func spot_visible(id: String) -> bool:
	if not id.begins_with("riddle:eve"):
		return true
	var i := int(id.get_slice(":", 2))
	match id.get_slice(":", 1):
		"evedoor": return known()
		"evetake": return not data.lit[i] and i not in data.carry.values()
		"evehome": return not (i == E.HOME and data.open)
		"evevera": return data.open
	return true


func known() -> bool:
	return "secret:bell_fate" in game.me.get("firsts", [])


func _process(delta: float) -> void:
	t += delta
	fire = maxf(0.0, fire - delta)
	door.visible = known()
	vera.visible = data.open and "deed:eve:shut" not in game.me.get("firsts", [])
	var dark: bool = "deed:eve:shut" in game.me.get("firsts", [])
	door.texture = preload("res://assets/custom/props/eve_door_dark.png") if dark else preload("res://assets/custom/props/eve_door.png")
	var inside := here()
	if panel != null:
		panel.visible = inside and float(data.left) >= 0.0
	if not inside:
		if door.visible and game.my_pos.distance_to(E.DOOR) < 400.0:
			queue_redraw()
		return
	if float(data.left) >= 0.0:
		data.left = maxf(0.0, float(data.left) - delta)
		clock.text = "До удара: %d с" % ceili(data.left)
		clock.add_theme_color_override("font_color", Color.TOMATO if data.left < SOON else Kit.TEXT)
		count.text = "Дома вспомнили: %d из 5" % data.lit.count(true)
		toll -= delta
		if data.left < SOON and toll <= 0.0:
			toll = 2.0
			Sfx.tone(0.6)
	queue_redraw()
	over.queue_redraw()


## Свет: под дверью в квартале и на земле у домов, где кто-то есть.
func _draw() -> void:
	if door.visible and "deed:eve:shut" not in game.me.get("firsts", []):
		_glow(E.DOOR + Vector2(0, 2), 15.0, 20.0)
	if not here():
		return
	_glow(E.EXIT + Vector2(0, 2), 15.0, 20.0)
	for i in houses.size():
		if data.open if i == E.HOME else data.lit[i]:
			_glow(E.house(i) + Vector2(14, 0), 12.0, 30.0)


## Пятно света из окна: расширяется от стены, три ступени.
func _glow(at: Vector2, half: float, far: float) -> void:
	for k in 3:
		var f := 1.0 - k * 0.28
		draw_colored_polygon(PackedVector2Array([at + Vector2(-half * f, 0), at + Vector2(half * f, 0), at + Vector2(half * 1.7 * f + 4, far * f), at + Vector2(-half * 1.3 * f + 4, far * f)]), Color(WARM, 0.10 + 0.02 * sin(t * 3.0)))


func _draw_over() -> void:
	if not here():
		return
	for i in E.THINGS.size():
		if data.lit[i]:                                        # знак снова над дверью
			_thing(i, E.house(i) + Vector2(-9, -42))
		elif i not in data.carry.values():
			_thing(i, E.thing(i) + Vector2(4, -26))
	for pid in data.carry:
		var v = game.player_views.get(pid)
		if v != null:
			_thing(data.carry[pid], v.position + Vector2(0, -60 + sin(t * 4.0)))
	if fire > 0.0:                                             # пожар проходит по улице от площади к краям
		var reach := (1.6 - fire) * 620.0
		for line in E.ROADS:
			for k in line.size() - 1:
				for f in [0.0, 0.33, 0.66]:
					var at: Vector2 = E.O + line[k].lerp(line[k + 1], f)
					var gap := absf(at.distance_to(E.WELL) - reach)
					if gap < 150.0:
						Fire.flames(over, at, 26.0, t + at.x, 1.0 - gap / 150.0)
	var red := maxf(fire / 1.6, clampf(1.0 - float(data.left) / SOON, 0.0, 1.0) * 0.6) if float(data.left) >= 0.0 else fire / 1.6
	if red > 0.0:
		over.draw_rect(E.RECT, Color(0.9, 0.25, 0.1, 0.32 * red))


func _thing(i: int, at: Vector2) -> void:
	over.draw_texture_rect_region(THINGS, Rect2((at - Vector2(9, 9)).round(), Vector2(18, 18)), Rect2(i * 18, 0, 18, 18))
