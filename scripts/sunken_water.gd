extends Node2D
## Вода Утонувшего города поверх фигур, а над ней верх домов, пузыри и всплывший колокол.

const S := preload("res://scripts/sunken.gd")
const Stones := preload("res://scripts/way_stones.gd")
const DIR := "res://assets/custom/props/"
const BUBBLE := preload("res://assets/custom/props/bubbles.png")     # четыре размера по 8 точек
const BIG := preload("res://assets/custom/props/bubble_big.png")
const SIGNS := preload("res://assets/custom/props/choir_signs.png")   # красная нота, свеча (2 кадра), погасшая
const Moves := preload("res://scripts/sunken_moves.gd")
const FLOATING := preload("res://assets/custom/props/dive_bell.png")
const OPENED := preload("res://assets/custom/props/dive_bell_open.png")
# постройка: сколько точек от низа рисунка до её подножия
const TALL := {"guild_house": 12, "guild_ruin": 14, "guild_store": 18, "guild_tower": 20, "port_crane": 14, "drowned_stall": 14, "sunk_barge": 22, "cast_bells": 12}
const FAR := 520.0

var game
var view
var sheet := ColorRect.new()
var paint := ShaderMaterial.new()
var tops: Array = []                 # [спрайт, уступ, строка подножия]
var trail := {}                      # pid -> [[место, время рождения], …]
var over := Node2D.new()


func _ready() -> void:
	paint.shader = preload("res://shaders/sunken_water.gdshader")
	paint.set_shader_parameter("ground", S.HEIGHT)
	paint.set_shader_parameter("area", S.RECT.size)
	paint.set_shader_parameter("hall_rect", Vector4(S.HALL.position.x - S.O.x, S.HALL.position.y - S.O.y, S.HALL.size.x, S.HALL.size.y))
	sheet.position = S.O
	sheet.size = S.RECT.size
	sheet.material = paint
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	var decor := S.DECOR.filter(func(d): return TALL.has(d[0]) and d[2] > 300)
	decor.sort_custom(func(a, b): return a[2] < b[2])
	for d in decor:
		var s := Sprite2D.new()
		s.texture = load(DIR + d[0] + ".png")
		s.centered = false
		s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height() + 3)
		s.position = S.O + Vector2(d[1], d[2])
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/sunken_above.gdshader")
		s.material = m
		add_child(s)
		tops.append([s, 2 if d[2] < 600 else 1 if d[2] < 1000 else 0, s.texture.get_height() - TALL[d[0]]])
	add_child(over)
	over.draw.connect(_draw_over)


func _process(delta: float) -> void:
	if not visible:
		return
	paint.set_shader_parameter("flow", view.flow)
	paint.set_shader_parameter("hall", view.hall)
	paint.set_shader_parameter("night", World.night)
	for row in tops:
		var d: float = view.flow - float(row[1])
		row[0].visible = d > 0.0 and row[0].position.distance_to(game.my_pos) < FAR
		row[0].material.set_shader_parameter("cut", float(row[2]) - d * S.FACE)
	_breath()
	over.queue_redraw()


## От каждого, кто под водой, раз в полсекунды отходит пузырёк.
func _breath() -> void:
	var t := Time.get_ticks_msec()
	for pid in game.player_views:
		var v = game.player_views[pid]
		var list: Array = trail.get_or_add(pid, [])
		if v.hp > 0 and S.wet(v.position, view.flow, view.hall) and (list.is_empty() or t - int(list[-1][1]) > 420):
			list.append([v.position + Vector2(v.facing.x * 4.0, -30), t])
		while not list.is_empty() and t - int(list[0][1]) > 1300:
			list.pop_front()
	for pid in trail.keys():
		if not game.player_views.has(pid):
			trail.erase(pid)


func _bubble(at: Vector2, size: int, alpha := 1.0) -> void:
	over.draw_texture_rect_region(BUBBLE, Rect2((at - Vector2(4, 4)).round(), Vector2(8, 8)), Rect2(size * 8, 0, 8, 8), Color(1, 1, 1, alpha))


func _draw_over() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in S.VENTS.size():
		var at: Vector2 = S.VENTS[i]
		if at.distance_to(game.my_pos) > FAR or (view.data.stolen and i in S.HALL_VENTS):
			continue
		var under := S.wet(at, view.flow, view.hall)
		for k in (9 if under else 3):
			var p := fposmod(t * (0.55 if under else 1.3) + k / (9.0 if under else 3.0) + i * 0.37, 1.0)
			var side := sin(t * 2.1 + k * 2.4 + i) * (3.0 + 7.0 * p) if under else (k - 1) * 4.0 * p
			_bubble(at + Vector2(side, -8 - p * (46.0 if under else 14.0)), (k * 7 + i) % 4 if under else 0, (1.0 - p * p) if under else 0.5 * (1.0 - p))
	for list in trail.values():
		for b in list:
			var p := (t * 1000.0 - float(b[1])) / 1300.0
			_bubble(b[0] + Vector2(sin(p * 9.0) * 2.0, -p * 24.0), int(b[1]) % 3, 1.0 - p * p)
	for pid in view.data.bubbles:
		if game.player_views.has(pid):
			over.draw_texture(BIG, (game.player_views[pid].position + Vector2(-16, -66 + sin(t * 3.0) * 2.0)).round())
	for pid in view.held:
		if game.player_views.has(pid):
			over.draw_texture_rect(BIG, Rect2((game.player_views[pid].position + Vector2(-24, -48 + sin(t * 4.0) * 2.0)).round(), Vector2(48, 48)), false)
	_draw_choir(t)
	if view.risen():
		var at: Vector2 = S.FLOAT + Vector2(sin(t * 0.7) * 3.0, sin(t * 1.4) * 2.0)
		over.draw_texture(OPENED if "secret:second_master" in game.me.get("firsts", []) else FLOATING, (at + Vector2(-33, -71)).round())


## Сбившийся певец: над ним дрожит красная нота. Свечи на полу: гаснут по одной, у последней тихо.
func _draw_choir(t: float) -> void:
	if not view.wrong.is_empty():
		var v = game.enemy_views.get(int(view.wrong[0]))
		if v != null and is_instance_valid(v):
			over.draw_texture_rect_region(SIGNS, Rect2((v.position + Vector2(float(view.wrong[1]) - 8.0 + sin(t * 23.0), -66 + sin(t * 9.0) * 2.0)).round(), Vector2(16, 16)), Rect2(0, 0, 16, 16))
	if not view.candles.is_empty():
		var order: Array = view.candles[0]
		var out := int(float(view.candles[1]) / float(view.candles[2]) * (order.size() - 1) + 0.001)      # сколько уже погасло
		for k in order.size():
			var at: Vector2 = S.BOSS + Moves.SPOTS[int(order[k])]
			var lit: bool = k >= out or k == order.size() - 1
			if lit:
				over.draw_circle(at, Moves.SAFE, Color(1.0, 0.82, 0.45, 0.10 + 0.03 * sin(t * 7.0 + k)))
			over.draw_texture_rect_region(SIGNS, Rect2((at + Vector2(-8, -15)).round(), Vector2(16, 16)), Rect2(16 + 16 * (int(t * 8.0 + k) % 2 if lit else 2), 0, 16, 16))
