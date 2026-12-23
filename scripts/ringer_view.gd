extends Node2D
## Экран: колокольчики качаются и гудят, верёвка в пустом колодце, колокольчик на поясе у звонарей.

const R := preload("res://scripts/ringer.gd")
const BELL := preload("res://assets/custom/props/guild_bell.png")
const SHADOW := preload("res://assets/custom/props/guild_bell_shadow.png")
const GOLD := Color(1.0, 0.85, 0.4)
const INK := Color("#e9d3a0")
const NEAR := 460.0

var game
var data := {"order": [], "hum": [], "open": false, "ringers": []}
var posts: Array = []
var swing := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]     # сколько ещё качаться после удара
var clock := 0.0
var hum_at := 0.0
var over := Node2D.new()             # знаки на дощечках: поверх столбиков


func _ready() -> void:
	over.z_index = 3
	over.draw.connect(_signs)
	add_child(over)
	for at in R.BELLS:
		var s := Sprite2D.new()
		s.texture = BELL
		s.hframes = 3
		s.centered = false
		s.offset = Vector2(-17, -45)
		s.position = at
		game.entities.add_child(s)
		posts.append(s)


func c_state(now: Dictionary) -> void:
	data = now
	for pid in game.player_views:
		_belt(pid)


func c_ring(i: int) -> void:
	swing[i] = 2.4
	if game.my_pos.distance_to(R.BELLS[i]) < NEAR:
		Sfx.tone(R.PITCH[i])


func label(id: String, usual: String) -> String:
	return "Спуститься в колодец" if id == "riddle:well" and data.open else usual


## Колокольчик на поясе: знак тех, кто звонил сам. Силы не даёт.
func _belt(pid: int) -> void:
	var v = game.player_views[pid]
	var has: bool = pid in data.ringers
	var old: Node = v.get_node_or_null("RingerBell")
	if has and old == null:
		var b := Node2D.new()
		b.name = "RingerBell"
		b.draw.connect(func():
			b.draw_rect(Rect2(3, -13, 3, 1), Color("#5f4a30"))
			b.draw_rect(Rect2(2, -12, 5, 4), Color("#3b2c20"))
			b.draw_rect(Rect2(3, -12, 3, 3), Color("#e0b557"))
			b.draw_rect(Rect2(3, -12, 1, 2), Color("#fff0b4"))
			b.draw_rect(Rect2(4, -8, 1, 1), Color("#3b2c20")))
		v.add_child(b)
	elif not has and old != null:
		old.queue_free()


func _process(delta: float) -> void:
	clock += delta
	for i in posts.size():
		swing[i] = maxf(0.0, swing[i] - delta)
		var hums: bool = i in data.hum
		var beat := int(clock * (9.0 if swing[i] > 0.0 else 3.0)) % 4
		posts[i].frame = [0, 1, 0, 2][beat] if swing[i] > 0.0 or hums else 0
		if hums and game.my_pos.distance_to(R.BELLS[i]) < 260.0 and clock >= hum_at:
			hum_at = clock + 3.2
			Sfx.tone(R.PITCH[i] * 0.5)
	if int(clock * 2.0) != int((clock - delta) * 2.0):
		for pid in game.player_views:                          # герой мог войти позже
			_belt(pid)
	queue_redraw()
	over.queue_redraw()


func _draw() -> void:
	for i in R.BELLS.size():
		if game.my_pos.distance_to(R.BELLS[i]) > NEAR:
			continue
		draw_texture(SHADOW, R.BELLS[i] + Vector2(-17, -45))
		if i in data.hum:                                      # гул виден: пыль под колокольчиком дрожит кольцами
			for k in 2:
				var f := fposmod(clock * 0.6 + k * 0.5, 1.0)
				_ripple(R.BELLS[i] + Vector2(7, 1), 6.0 + f * 20.0, Color(GOLD, 0.55 * (1.0 - f)))


## Рваное кольцо из точек, сплюснутое по земле.
func _ripple(at: Vector2, r: float, c: Color) -> void:
	var n := int(r * 1.6)
	for k in n:
		if (k * 7 + int(r)) % 5 < 2:
			continue
		var a := TAU * k / n
		draw_rect(Rect2((at + Vector2(cos(a) * r, sin(a) * r * 0.5)).round(), Vector2(2, 1)), c)


func _signs() -> void:
	for i in R.BELLS.size():
		if game.my_pos.distance_to(R.BELLS[i]) < NEAR:
			stamp(over, i, R.BELLS[i] + Vector2(-9, -18), GOLD if i in data.hum else INK)
	if data.open and game.my_pos.distance_to(R.WELL) < NEAR:   # через край перекинута верёвка: можно спуститься
		for k in 7:
			over.draw_rect(Rect2(R.WELL + Vector2(-11 + (k % 2), -15 + k * 2), Vector2(2, 2)), Color("#c9a56a") if k % 2 else Color("#8a6a3e"))


## Знак места 5×5, левый верхний угол в at.
static func stamp(on: CanvasItem, i: int, at: Vector2, c: Color, k := 1.0) -> void:
	for y in 5:
		for x in 5:
			if R.SIGNS[i][y][x] == "#":
				on.draw_rect(Rect2(at + Vector2(x, y) * k, Vector2(k, k)), c)


## Оборот карты Лины: нить с семью узлами. На своём узле — знак этого места, остальные узлы пустые.
func back(on: CanvasItem, region: String, at: Vector2, width: float) -> bool:
	var i := R.ORDER.find(region)
	if i < 0 or data.order.is_empty():
		return false
	var mine: int = data.order.find(i)
	var gap := (width - 14.0) / 6.0
	on.draw_rect(Rect2(at, Vector2(width, 20)), Color("#c9b487"))
	on.draw_rect(Rect2(at, Vector2(width, 20)), Color("#6b5636"), false, 1.0)
	for k in 7:
		var x := at.x + 7.0 + k * gap
		if k < 6:
			for d in int(gap / 4.0):
				on.draw_rect(Rect2(x + d * 4.0 + 1.0, at.y + 10, 2, 1), Color("#7a6240"))
		if k == mine:
			on.draw_rect(Rect2(x - 7, at.y + 3, 14, 14), Color("#c9b487"))
			stamp(on, i, Vector2(x - 5, at.y + 5).round(), Color("#4a2f1c"), 2.0)
		else:
			on.draw_rect(Rect2(roundf(x) - 1, at.y + 9, 3, 3), Color("#6b5636"))
	return true
