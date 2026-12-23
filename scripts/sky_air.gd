extends Node2D
## Всё, что над головами в Парящих скалах: канаты, струи ветродуев, флажки на мачтах, порыв, метки молний, паруса и падения.

const S := preload("res://scripts/sky.gd")
const Moves := preload("res://scripts/sky_moves.gd")
const AIR := preload("res://assets/custom/props/sky_air.png")         # 6 клеток по 24: парус, ремень, силуэт, перо, гнездо молний (2)
const DARK := Color("#1d2438")
const PALE := Color("#dff4ff")
const BOLT := Color("#8fdcff")
const FAR := 560.0

var game
var view


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _cell(i: int, at: Vector2, tint := Color.WHITE, k := 1.0) -> void:
	draw_texture_rect_region(AIR, Rect2((at - Vector2(12, 12) * k).round(), Vector2(24, 24) * k), Rect2(i * 24, 0, 24, 24), tint)


func _near(at: Vector2) -> bool:
	return at.distance_to(game.my_pos) < FAR


## Точка каната: провис посередине.
static func rope_at(a: Vector2, b: Vector2, k: float) -> Vector2:
	return a.lerp(b, k) + Vector2(0, sin(PI * k) * 16.0)


func _dash(at: Vector2, dir: Vector2, length: float, tint: Color) -> void:
	for j in int(length / 2.0):
		draw_rect(Rect2((at + dir * j * 2.0).round(), Vector2(2, 1)), Color(tint, tint.a * (0.4 + 0.6 * j * 2.0 / length)))


func _bolt(a: Vector2, b: Vector2, salt: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt + int(view.clock * 14.0) * 97
	var n := maxi(2, int(a.distance_to(b) / 9.0))
	var side := a.direction_to(b).orthogonal()
	var was := a
	for i in range(1, n + 1):
		var to := (a.lerp(b, float(i) / n) + side * (rng.randf_range(-6.0, 6.0) if i < n else 0.0)).round()
		draw_line(was, to, BOLT, 3.0)
		draw_line(was, to, Color.WHITE, 1.0)
		was = to


func _draw() -> void:
	_ropes()
	_jets()
	_flags()
	_gust()
	_marks()
	_fliers()


func _ropes() -> void:
	for i in 3:
		var a: Vector2 = S.POSTS[i] + Vector2(0, -50)
		var b: Vector2 = S.FLIGHTS[3 + i][1] + S.END + Vector2(0, -47)
		if not _near(a) and not _near(b):
			continue
		var was := a
		for k in range(1, 25):
			var to := rope_at(a, b, k / 24.0).round()
			draw_line(was, to, Color("#54432f"), 2.0)
			draw_line(was, to, Color("#c8a874"), 1.0)
			was = to


## Струя: короткие полосы воздуха летят от ветродуя к острову.
func _jets() -> void:
	var firsts: Array = game.me.get("firsts", [])
	for i in 3:
		if view.DRIVE[i] not in firsts:
			continue
		var a: Vector2 = S.FANS[i] + Vector2(0, -38)
		var b: Vector2 = S.FLIGHTS[i][1] + Vector2(0, -10)
		if not _near(a) and not _near(b):
			continue
		var dir := a.direction_to(b)
		for k in 26:
			var p := fposmod(view.clock * 0.75 + k * 0.382, 1.0)
			var at := a.lerp(b, p) + dir.orthogonal() * (sin(k * 2.4) * 15.0 + sin(p * 9.0 + k) * 3.0) - Vector2(0, sin(PI * p) * 40.0)
			_dash(at, dir, 16.0, Color(PALE, 0.65 * sin(PI * p)))


## Флажок на каждой мачте показывает, куда подует. Перед порывом он рвётся сильнее.
func _flags() -> void:
	var w: Dictionary = view.wind
	var dir: Vector2 = view.gust[0] if not view.gust.is_empty() else w.dir
	var hard: float = 1.0 if not view.gust.is_empty() or w.warn > 0.0 or w.blow > 0.0 else 0.35
	for i in S.MASTS.size():
		var at: Vector2 = S.MASTS[i]
		if not _near(at):
			continue
		var top := at + Vector2(0, -78)
		var gone: bool = i in view.data.spent
		for k in 26:                                               # сначала весь контур, потом ткань
			var j := k % 13
			var wave := sin(view.clock * (11.0 if hard == 1.0 else 5.0) - j * 0.7) * (0.6 + j * 0.12)
			var q := top + dir * j * 1.5 * (0.45 + 0.55 * hard) + Vector2(0, j * (1.0 - hard) * 0.9 + wave)
			var tall := 7 - j / 3
			if k < 13:
				draw_rect(Rect2(q.round() - Vector2(1, 1), Vector2(4, tall + 2)), DARK)
				continue
			draw_rect(Rect2(q.round(), Vector2(2, tall)), Color("#6c6670") if gone else Color("#e8604a") if j % 6 < 3 else Color("#f4ead0"))
		if i == int(view.data.charged):
			var k: float = clampf(view.left / 5.0, 0.0, 1.0)
			_cell(4 + int(view.clock * 9.0) % 2, at + Vector2(0, -72), Color.WHITE, 1.5)
			_bolt(at + Vector2(0, -60), at + Vector2(sin(view.clock * 13.0) * 9.0, 0), i)
			draw_rect(Rect2(at + Vector2(-13, 6), Vector2(26, 4)), DARK)
			draw_rect(Rect2(at + Vector2(-12, 7), Vector2(24.0 * k, 2)), BOLT if k > 0.35 else Color("#ff8a5c"))
		elif view.held(game.my_pos) and game.my_pos.distance_to(at) <= S.HOLD and hard == 1.0:
			draw_line((game.my_pos + Vector2(0, -20)).round(), at + Vector2(0, -22), Color("#d8bf88"), 1.0)


## Порыв и общий ветер: полосы через весь экран, до порыва редкие, в порыв сплошные.
func _gust() -> void:
	var w: Dictionary = view.wind
	var dir: Vector2 = w.dir
	var power := 0.0
	if w.warn > 0.0:
		power = 0.25
	elif w.blow > 0.0:
		power = 0.6
	if not view.gust.is_empty():
		dir = view.gust[0]
		power = 1.4 if view.gust[1] <= 0.25 else 0.45 + 0.3 * (1.0 - view.gust[1] / view.gust[2])
	if power <= 0.0:
		return
	var speed := 260.0 + 420.0 * power
	for k in int(70 * power):
		var base := Vector2(fposmod(k * 137.5, 720.0) - 360.0, fposmod(k * 91.7, 460.0) - 230.0)
		var run := fposmod(view.clock * speed + k * 53.0, 720.0) - 360.0
		var v := base - dir * base.dot(dir) + dir * run
		var tint := Color(PALE, minf(0.9, 0.75 * power) * (1.0 - absf(run) / 380.0))
		_dash(game.my_pos + v, dir, 14.0 + 26.0 * power, tint)
		if power >= 0.6 and k % 3 == 0:                            # толстая струя с загнутым хвостом
			_dash(game.my_pos + v + dir.orthogonal() * 2.0, dir, 24.0 + 26.0 * power, tint)
			for c in 5:
				var turn := dir.rotated(PI - c * 0.55) * 5.0 + dir.orthogonal() * 5.0
				draw_rect(Rect2((game.my_pos + v + dir * (24.0 + 26.0 * power) + turn).round(), Vector2(2, 1)), tint)
	if (w.warn > 0.0 if view.gust.is_empty() else view.gust[1] > 0.0):   # большая стрела у ног: туда понесёт
		for k in 3:
			var at: Vector2 = game.my_pos + dir * (30.0 + 13.0 * k + 5.0 * sin(view.clock * 9.0))
			for side in [-1, 1]:
				var arm: Vector2 = at - dir * 7.0 + dir.orthogonal() * 7.0 * side
				draw_line(arm.round(), at.round(), DARK, 4.0)
				draw_line(arm.round(), at.round(), PALE, 2.0)


func _marks() -> void:
	if not view.chain.is_empty():
		var hot: bool = view.chain[1] <= 0.0
		var here: Array = view.chain[0].filter(func(pid): return game.player_views.has(pid))
		for pid in here:
			var at: Vector2 = game.player_views[pid].position
			if hot:
				if not (here.size() == 1 and view.held(at)):
					_bolt(at + Vector2(-20, -190), at, pid)
			else:
				for k in 20:                                       # круг, в который не должен войти сосед
					var a: float = k * TAU / 20.0 + view.clock * 0.8
					draw_rect(Rect2((at + Vector2(cos(a), sin(a) * 0.62) * Moves.NEAR * 0.5).round(), Vector2(3, 2)), BOLT)
				_cell(4 + int(view.clock * 9.0) % 2, at + Vector2(0, -58))
			for other in here:
				if other != pid and other > pid and game.player_views[other].position.distance_to(at) <= Moves.NEAR:
					_bolt(at + Vector2(0, -16), game.player_views[other].position + Vector2(0, -16), pid + other)
	for v in game.client_combat.zone_views.values():               # перья торчат из земли, пока не взорвались
		if is_instance_valid(v) and v.z.get("feather", false) and v.t < float(v.z.warn):
			_cell(3, v.position + Vector2(0, -9 - maxf(0.0, 0.25 - v.t) * 500.0))


func _fliers() -> void:
	for pid in view.flights:
		var v = game.player_views.get(pid)
		if v == null or not is_instance_valid(v):
			continue
		var f: Array = view.flights[pid]
		var at: Vector2 = v.position
		if f[4] < 3:
			_cell(0, at + Vector2(0, -56), Color.WHITE, 2.0)
		else:
			_cell(1, at + Vector2(0, -47))
	for f in view.falls:
		var p: float = f[2] / 0.8
		var low: Vector2 = Vector2(f[0]) + Vector2(0, 70.0 * p * p)
		if p > 0.55:                                                # канат натянулся и тянет назад
			low = low.lerp(f[1], (p - 0.55) / 0.45)
		draw_line(Vector2(f[1]).round(), low.round(), Color("#54432f"), 3.0)
		draw_line(Vector2(f[1]).round(), low.round(), Color("#d8bf88"), 1.0)
		_cell(2, low, Color(1, 1, 1, 0.9), 1.0 - 0.35 * sin(PI * p))
