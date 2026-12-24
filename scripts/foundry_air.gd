extends Node2D
## Поверх фигур в Литейной: круг звона, чертёж над Северином, створки формы, пар из машины и знаки мелом.

const F := preload("res://scripts/foundry.gd")
const Moves := preload("res://scripts/foundry_moves.gd")
const CHALK := Color("#f2eee0")
const GOLD := Color("#ffdc82")
const PAPER := Color("#5f83b4")
const DARK := Color("#1a1720")

var game
var view
var clock := 0.0
var toll := []                             # отмеченный герой, осталось, всего
var draft := []                            # враг, какой чертёж, осталось
var mold := []                             # где, осталось до створок, до сжатия
var steam := {}                            # машина -> сколько ещё стоит открытой


func c_toll(now: Array) -> void:
	toll = [int(now[0]), float(now[1]), float(now[1])]
	Sfx.tone(0.5)


func c_draft(now: Array) -> void:
	draft = [int(now[0]), int(now[1]), float(now[2])]


func c_mold(now: Array) -> void:
	mold = [now[0], float(now[1]), float(now[2])]


func c_hot(now: Array) -> void:
	steam[int(now[0])] = float(now[1])


func _process(delta: float) -> void:
	clock += delta
	if not toll.is_empty():
		toll[1] -= delta
		if toll[1] < -0.2:
			toll = []
	if not draft.is_empty():
		draft[2] -= delta
		if draft[2] <= 0.0:
			draft = []
	if not mold.is_empty():
		mold[1] -= delta
		mold[2] -= delta
		if mold[2] < -0.3:
			mold = []
	for id in steam.keys():
		steam[id] -= delta
		if steam[id] <= 0.0:
			steam.erase(id)
	if visible:
		queue_redraw()


func _draw() -> void:
	if not mold.is_empty():
		_mold()
	if not toll.is_empty():
		_toll()
	if not draft.is_empty():
		_draft()
	for id in steam:
		var v = game.enemy_views.get(id)
		if v != null and is_instance_valid(v):
			for i in 9:
				var k := fposmod(clock * 1.4 + i * 0.37, 1.0)
				var at: Vector2 = (v.position + Vector2(sin(i * 2.4 + clock * 2.0) * (5.0 + 12.0 * k), -34.0 - 34.0 * k)).round()
				draw_rect(Rect2(at, Vector2(4, 3) if k < 0.6 else Vector2(2, 2)), Color(0.9, 0.93, 0.96, 0.8 * (1.0 - k)))


## Круг звона: зелёный, пока вдвоём или у наковальни, иначе золотой. Встань внутрь, чтобы разделить удар.
func _toll() -> void:
	var v = game.player_views.get(toll[0])
	if v == null or not is_instance_valid(v):
		return
	var n := 0
	for o in game.player_views.values():
		n += int(is_instance_valid(o) and o.position.distance_to(v.position) <= Moves.TOLL)
	var alone: bool = game.player_views.size() == 1
	var safe: bool = n > 1 or v.position.distance_to(F.ANVIL) <= Moves.TOLL
	var ink := Color("#8ce08a") if safe else GOLD
	var part := clampf(1.0 - toll[1] / toll[2], 0.0, 1.0)
	for row in range(-32, 32):                                          # тёплый свет колокола на полу, к удару он сгущается от края к середине
		var y := row * 2.0 + 1.0
		var half := sqrt(maxf(0.0, Moves.TOLL * Moves.TOLL - y * y))
		var hole := sqrt(maxf(0.0, pow(Moves.TOLL * (1.0 - part), 2.0) - y * y))
		draw_rect(Rect2(v.position + Vector2(-half, y - 1.0), Vector2(half * 2.0, 2)), Color(ink, 0.10))
		if half > hole:
			for side in [-1.0, 1.0]:
				draw_rect(Rect2(v.position + Vector2(minf(side * half, side * hole), y - 1.0), Vector2(half - hole, 2)), Color(ink, 0.16))
	for i in 3:                                                         # звон расходится волнами
		var k := fposmod(clock * 0.9 + i / 3.0, 1.0)
		draw_arc(v.position, 10.0 + (Moves.TOLL - 12.0) * k, 0.0, TAU, 40, Color(ink, 0.55 * (1.0 - k)), 2.0)
	draw_arc(v.position, Moves.TOLL + 1.0, 0.0, TAU, 48, Color(DARK, 0.7), 4.0)
	draw_arc(v.position, Moves.TOLL, 0.0, TAU, 48, ink, 2.0)
	_say(v.position + Vector2(0, -66), "К наковальне!" if alone else "Встаньте вместе!", ink)
	if alone and not safe:
		var d: Vector2 = v.position.direction_to(F.ANVIL)
		var at: Vector2 = v.position + d * 30.0
		draw_colored_polygon(PackedVector2Array([at + d * 9.0, at + d.orthogonal() * 6.0, at - d.orthogonal() * 6.0]), DARK)
		draw_colored_polygon(PackedVector2Array([at + d * 6.0, at + d.orthogonal() * 4.0 + d, at - d.orthogonal() * 4.0 + d]), ink)


## Лист чертежа разворачивается над головой: видно, кого он повторит.
func _draft() -> void:
	var v = game.enemy_views.get(draft[0])
	if v == null or not is_instance_valid(v):
		return
	var at: Vector2 = (v.position + Vector2(0, -124)).round()
	at.y = maxf(at.y, game.my_pos.y - 138.0)                            # Северин высокий: лист не уезжает за край экрана
	draw_rect(Rect2(at - Vector2(41, 14), Vector2(82, 27)), DARK)
	draw_rect(Rect2(at - Vector2(39, 12), Vector2(78, 23)), PAPER)
	for i in range(1, 8):
		draw_rect(Rect2(at + Vector2(-39 + i * 10, -12), Vector2(1, 23)), Color(1, 1, 1, 0.13))
	for i in range(1, 3):
		draw_rect(Rect2(at + Vector2(-39, -12 + i * 8), Vector2(78, 1)), Color(1, 1, 1, 0.13))
	for x in [-43, 39]:
		draw_rect(Rect2(at + Vector2(x, -15), Vector2(4, 29)), Color("#c9a469"))
	_say(at + Vector2(0, 4), Moves.DRAFTS[draft[1]], CHALK, false)


## Две половины формы сходятся на герое, потом сжимаются.
func _mold() -> void:
	var gap: float = 34.0 if mold[1] > 0.0 else 26.0
	var shut := clampf(1.0 - mold[1] / 0.9, 0.0, 1.0)
	if mold[1] <= 0.0:
		gap = 26.0 + sin(clock * 34.0) if mold[2] > 0.1 else 12.0
	for side in [-1, 1]:
		var x: float = mold[0].x + side * (gap + 40.0 * (1.0 - shut))
		var y: float = mold[0].y - 4.0
		for r in [[Vector2(-9, -34), Vector2(18, 46), DARK], [Vector2(-7, -32), Vector2(14, 42), Color("#7a5444")], [Vector2(-7, -32), Vector2(14, 5), Color("#b58a68")], [Vector2(-7, -14), Vector2(14, 3), Color("#6f7a86")], [Vector2(-7, 2), Vector2(14, 3), Color("#6f7a86")],
				[Vector2(-7 if side > 0 else 4, -26), Vector2(3, 34), Color("#40282a")]]:
			draw_rect(Rect2((Vector2(x, y) + r[0]).round(), r[1]), r[2])


func _say(at: Vector2, text: String, ink: Color, back := true) -> void:
	var font := ThemeDB.fallback_font
	if view.vote.is_inside_tree():
		font = view.vote.get_theme_font("font", "Label")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	at = (at - Vector2(wide * 0.5, 0)).round()
	if back:
		draw_rect(Rect2(at + Vector2(-3, -9), Vector2(wide + 6, 12)), Color(0.08, 0.07, 0.1, 0.72))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink)
