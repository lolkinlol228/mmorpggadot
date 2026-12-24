extends "res://scripts/sixth_fx.gd"
## Чужие приёмы, которые остаются стоять: двойник Зеркального, свечи Хора, металл Северина.

const Kin := preload("res://scripts/kin_motion.gd")
const Pose := preload("res://scripts/native_pose.gd")
const Look := preload("res://scripts/view_direction.gd")


# ---------- Зеркальный: из рамы выходит стеклянный двойник героя
const GLASS := preload("res://shaders/glass_twin.gdshader")
var twin := {}                         # снимок героя: лист, стиль, сторона


func _start_mirror() -> void:
	life = 1.25
	to = to.normalized() if to.length() > 0.01 else Vector2.RIGHT
	var back := Vector2(-to.x * 13.0, -7.0).round()
	twin.back = back
	stand.append({"s": _stand("frame", back, 57.0)})
	_sound("shimmer", position)
	if is_instance_valid(hero) and hero.sheet != null:
		var row := Look.row(to, hero._swing_row)
		twin.merge({"sheet": hero.sheet, "style": hero.style_for(hero.equip), "row": row, "flip": row == 2 and to.x < 0.0})
		var body := Node2D.new()
		body.material = ShaderMaterial.new()
		body.material.shader = GLASS
		body.draw.connect(_draw_twin.bind(body))
		add_child(body)
		twin.body = body
		ground.draw.connect(_draw_twin_shadow)


func _step_mirror() -> void:
	var s: Sprite2D = stand[0].s
	var hit := float(sk.delay)
	var gone := hit + 0.24
	s.visible = t < 1.05 or int(t * 20.0) % 2 == 0
	_cell(s, "frame", 0 if t < 0.07 else (1 if t < 0.15 else (2 if t < gone else 3)), 0)
	if _once("open", 0.15):
		_sound("shimmer", position, 0.8)
		_chips(twin.back + Vector2(0, -14), 9, 2, 55.0, to * 0.6)
	if _once("hit", hit):
		_sound("swing", position, 1.2)
	if _once("shatter", gone):
		_sound("shimmer", position, 0.65)
		_shake(0.1)
		for i in 4:
			_chips(Vector2(rng.randf_range(-6, 6), -i * 7.0), 5, 2, 60.0)
		_chips(twin.back + Vector2(0, -20), 4, 2, 40.0)
	if twin.has("body"):
		var body: Node2D = twin.body
		body.visible = t > 0.15 and t < gone
		body.position = twin.back.lerp(Vector2.ZERO, clampf((t - 0.15) / 0.24, 0.0, 1.0)).round() + Vector2(0, 1)
		body.material.set_shader_parameter("cut", 1.0 if t > hit + 0.06 else 0.0)
		body.queue_redraw()
		ground.queue_redraw()


func _twin_col() -> int:
	var style: String = twin.style
	var ms: Array = Kin.MS.get(style, Kin.MS.stab)
	var total := 0.0
	for m in ms:
		total += m * 0.001
	var from := float(sk.delay) - float(Kin.CONTACT.get(style, 0.08))
	if t >= from:
		return Kin.column(style, 0, -1, clampf((t - from) / total, 0.0, 0.999))
	return 2 + int((t - 0.15) * 26.0) % 8 if t < 0.39 else 0


func _draw_twin(body: Node2D) -> void:
	var sheet: Texture2D = twin.sheet
	if sheet.has_meta("kin"):
		var kin = sheet.get_meta("kin")
		var keep: Vector2 = kin.shift                             # лист общий с живым героем, его прыжок не трогаем
		kin.shift = Vector2.ZERO
		kin.draw(body, _twin_col(), twin.row, twin.flip)
		kin.shift = keep
	else:
		var c := Pose.cell_size(sheet)
		body.draw_set_transform(Vector2.ZERO, 0, Vector2(-1 if twin.flip else 1, 1))
		body.draw_texture_rect_region(sheet, Pose.body_rect(c), Rect2(_twin_col() * c, twin.row * c, c, c))


func _draw_twin_shadow() -> void:
	if twin.body.visible:
		P.ring(ground, twin.body.position, 9.0, 0.0, Color(0.05, 0.08, 0.1, 0.36), 1.0, 0.4)


# ---------- Хор: кольцо поющих свечей
func _start_choir() -> void:
	var r := maxf(20.0, to.x)
	life = to.y + 0.9
	var n := clampi(roundi(r / 3.5), 8, 30)
	for i in n:
		var at := _on_ring(PI * 0.5 + i * TAU / n, r)
		var s := _stand("candle", at, 25.0)
		stand.append({"s": s, "at": at, "look": [0, 1, 2, 1][i % 4], "late": absf(i - n * 0.5) * 0.015})
	ground.draw.connect(_draw_choir)
	over.material = _lit()
	_light(Vector2(0, -8), r * 1.1)
	_sound("bell", position, 1.35)


func _light(at: Vector2, r: float) -> void:
	var g = preload("res://scripts/glow.gd").new()
	g.radius = r
	g.flicker = true
	g.position = at
	add_child(g)
	twin.light = g


func _step_choir() -> void:
	var end := life - 0.9
	var beat := fmod(t, 1.0)
	var sings := t >= 1.0 and beat < 0.42 and t < end + 0.42
	if t < end + 0.05 and _once("beat%d" % int(t), 1.0):
		_sound("bell", position, [1.5, 1.33, 1.68, 1.5, 2.0][int(t) % 5])
		var n := stand.size()
		for i in range(int(t) % 3, n, 3):                      # поёт каждая третья свеча, дальше следующая
			_bit("voice", Vector2i(3 + i % 2, 0), stand[i].at, Vector2(stand[i].at.x * -0.12, 0), 30.0, 26.0, 8.0, 0.95, {"age": -rng.randf() * 0.15})
		for i in 3:
			var q: Dictionary = stand[(int(t) * 2 + i * n / 3) % n]
			_bit("voice", Vector2i(0, 0), q.at, q.at * -0.18, 32.0, 14.0, 0.0, 0.8, {"frames": 3})
	if _once("out", end):
		_sound("rustle", position, 0.8)
		if twin.has("light") and is_instance_valid(twin.light):
			twin.light.queue_free()
	for i in stand.size():
		var q: Dictionary = stand[i]
		var x := 1 + (int(t * 8.0) + i * 2) % 3
		if t < 0.08 + q.late:
			x = 0
		elif t >= end + q.late:
			x = mini(9, 7 + int((t - end - q.late) / 0.14)) if t < end + q.late + 0.5 else 0
		elif sings:
			x = [4, 5, 5, 6][clampi(int(beat / 0.11), 0, 3)]
		q.s.visible = t > q.late and (t < life - 0.25 or int(t * 20.0) % 2 == 0)
		_cell(q.s, "candle", x, q.look)
		q.s.material = _lit() if x in range(1, 7) else null
	if t < 0.4 or t > end:
		ground.queue_redraw()


## Между свечами натёк воск: край круга виден и без черты.
func _draw_choir() -> void:
	if t > life - 0.25 and int(t * 20.0) % 2:
		return
	var n := stand.size()
	for i in n:
		if t > float(stand[i].late) + 0.1:
			var a := PI * 0.5 + (i + 0.5) * TAU / n
			_put(ground, "drip", Vector2i(i % 3, 0), _on_ring(a, maxf(20.0, to.x)))


# ---------- Северин: ковш выплёскивает металл полосой
const METAL := preload("res://shaders/poured_metal.gdshader")
const POUR := 0.34


func _start_severin() -> void:
	tail = 0.5
	life = float(sk.dur) + tail
	to = (to - position).round()
	ground.material = ShaderMaterial.new()
	ground.material.shader = METAL
	ground.material.set_shader_parameter("line", to)
	ground.material.set_shader_parameter("wide", float(sk.wide) * 0.5 + 1.0)
	ground.material.set_shader_parameter("seed", float(rng.randi_range(1, 90)))
	ground.draw.connect(func():
		ground.draw_rect(Rect2(Vector2.ZERO, to).abs().grow(18.0), Color.WHITE))
	_in_hand(to, _draw_ladle)
	over.material = _lit()
	tool.material = _lit()
	_light(to * 0.5, maxf(34.0, to.length() * 0.6))
	_sound("splash", position, 0.7)


func _step_severin() -> void:
	_hand_step()
	var end := life - tail
	var cold := 1.0 if t >= end else clampf((t - 0.9) / (float(sk.dur) - 0.9), 0.0, 1.0)
	var front := clampf(t / POUR, 0.0, 1.0)
	var m: ShaderMaterial = ground.material
	m.set_shader_parameter("front", front)
	m.set_shader_parameter("cold", cold)
	m.set_shader_parameter("clock", t * (1.0 - cold * 0.7))
	m.set_shader_parameter("gone", clampf((t - end) / 0.45, 0.0, 1.0))
	if front < 1.0 and int(t * 40.0) != int(done.get("gob", -1)):         # капли летят впереди струи
		done.gob = int(t * 40.0)
		_bit("melt", Vector2i(rng.randi_range(0, 3), 0), to * front, to.normalized() * 60.0 + Vector2(rng.randf_range(-30, 30), rng.randf_range(-20, 20)), 8.0, rng.randf_range(20.0, 80.0), 300.0, 0.35)
	if _once("land", POUR):
		_sound("splash", position + to, 0.6)
		_shake(0.14)
		for i in 7:
			_bit("melt", Vector2i(rng.randi_range(0, 3), 0), to, Vector2.from_angle(rng.randf() * TAU) * Vector2(50, 35), 4.0, rng.randf_range(50.0, 100.0), 300.0, 0.45)
	var pace := 9.0 - cold * 5.0
	if t > 0.2 and t < end - 0.4 and int(t * pace) != int(done.get("boil", -1)):
		done.boil = int(t * pace)
		var at := to * rng.randf() * front + Vector2(rng.randf_range(-7, 7), rng.randf_range(-6, 6))
		_bit("melt", Vector2i(0, 1), at, Vector2.ZERO, 0.0, 0.0, 0.0, 0.5, {"frames": 5})
		if rng.randf() < 0.6:                                    # искра
			_bit("spark", Vector2i.ZERO, at, Vector2(rng.randf_range(-16, 16), 0), 2.0, rng.randf_range(50.0, 90.0), 120.0, 0.7)
	if twin.has("light") and is_instance_valid(twin.light) and cold > 0.92:
		twin.light.queue_free()


## Ковш у руки героя: наклоняется и опрокидывается, из носика бьёт струя.
func _draw_ladle() -> void:
	if t > POUR + 0.14:
		return
	var from: Vector2 = hero.position - position if is_instance_valid(hero) else Vector2.ZERO
	var here := Vector2(0, -tool.position.y)
	from += here
	var side := 1.0 if to.x >= 0.0 else -1.0
	var tilt := 0 if t < 0.05 else (1 if t < 0.14 else 2)
	var at := (from + Vector2(side * 14.0, -20.0) + to.normalized() * 4.0).floor()
	if t < POUR:                                               # струя дугой к переднему краю
		var lip := at + Vector2(side * 9.0, 4.0)
		var land := here + to * clampf(t / POUR, 0.0, 1.0)
		var n := maxi(6, ceili(lip.distance_to(land)))
		for part in [[1.0, Color("e0602c")], [0.0, Color("ffc45a")]]:
			for i in n:
				var u := float(i) / n
				var fat := (3.0 if u < 0.35 else (2.0 if u < 0.8 else 1.0)) + (1.0 if (i + int(t * 160.0)) % 17 < 6 else 0.0)      # сгустки бегут по струе
				var p := (lip.lerp(land, u) - Vector2(0, sin(u * PI) * lip.distance_to(land) * 0.16)).floor()
				P.px(tool, p.x - part[0], p.y - part[0], part[1] if part[0] > 0.0 or i % 7 else Color("fff4c8"), fat + part[0] * 2.0, fat + part[0] * 2.0)
	tool.draw_set_transform(at, 0, Vector2(side, 1))
	_put(tool, "ladle", Vector2i(tilt, 0), Vector2.ZERO)
	tool.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
