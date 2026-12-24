extends "res://scripts/sixth_fx.gd"
## Чужие приёмы, которые бьют сразу: камни Голема, кнут Атамана, порыв Буревестника.

const Paint := preload("res://scripts/skill_paint.gd")
const ROPE := [Color("e0b880"), Color("c0905a"), Color("8a5c3e")]
const DARK := Color("291824")


# ---------- Голем: земля трескается сразу, камни встают кольцом и запирают
func _start_golem() -> void:
	var r := maxf(20.0, to.x)
	life = float(sk.delay) + float(sk.hold) + 0.9
	var n := clampi(roundi(r / 4.4), 8, 16)
	for i in n:                                               # нулевой стоит впереди: это замковый камень
		var at := _on_ring(PI * 0.5 + i * TAU / n, r)
		var low := at.y > 0.0
		var s := _stand("stones", at, 40.0)
		stand.append({"s": s, "at": at, "look": 4 if i == 0 else ([1, 3][i % 2] if low else [0, 2, 3, 0, 2][i % 5]), "late": 0.0 if i == 0 else rng.randf() * 0.09})
		_dust(at, 1, 5.0, 0, i * 0.012)
	Paint.play(game, "crack", position, r * 0.95, float(sk.delay) + 1.1, "earth", {"hot": "fire"})
	ground.draw.connect(_draw_golem)
	_sound("hit_stone", position, 0.7)
	_shake(0.12)
	_clasps()


func _clasps() -> void:
	for id in ids:
		var s := _stand("stones", Vector2.ZERO, 38.0)
		stand.append({"s": s, "at": Vector2.ZERO, "look": int(id) % 2, "late": 0.05, "foe": id})


func _step_golem() -> void:
	var up := float(sk.delay)
	var down := up + float(sk.hold)
	if _once("rise", up):
		_sound("hit_stone", position, 0.85)
		_shake(0.32)
		for q in stand:
			if not q.has("foe"):
				_chips(q.at, 2, 1, 34.0)
				_dust(q.at, 1, 7.0)
	if _once("fall", down):
		_sound("hit_stone", position, 1.1)
		_shake(0.12)
		for q in stand:
			_chips(q.s.position, 3 if not q.has("foe") else 1, 0, 40.0)
			_dust(q.s.position, 1, 6.0, 1)
	for q in stand:
		var s: Sprite2D = q.s
		var k := t - up - float(q.late)
		if q.has("foe"):
			var foe := _foe(q.foe)
			s.visible = foe != null and k > 0.0 and t < down + 0.12
			if foe:
				s.position = (foe.position - position).round() + Vector2(0, 4)
			_cell(s, "stones", q.look, 3)
			continue
		s.visible = k > -0.12 and (t < down + 0.6 or int(t * 16.0) % 2 == 0)
		var sunk := 0.0                                     # сколько камня ещё под землёй: ниже земли не рисуем
		if k < 0.0:
			sunk = 34.0
		elif k < 0.16:
			sunk = [18.0, 6.0, -2.0, -2.0][int(k / 0.04)]
		var row := 0
		if t > down + 0.12 + q.late:
			row = 3
		elif t > down + q.late:
			row = 2
		elif t > down - 0.35:
			row = 1
			s.offset.x = -15.0 + (int(t * 24.0 + q.at.x) % 2)
		s.offset.y = -40.0 + sunk
		s.region_rect = Rect2(q.look * 30, row * 44, 30, 42.0 - maxf(0.0, sunk))
	ground.queue_redraw()


## Трещины бегут по кругу от камня к камню, у подножий вывернута земля.
func _draw_golem() -> void:
	var grow := clampf(t / 0.22, 0.0, 1.0)
	if t > life - 0.3 and int(t * 20.0) % 2:
		return
	for i in stand.size():
		var q: Dictionary = stand[i]
		if q.has("foe"):
			continue
		var next: Dictionary = stand[i + 1] if i + 1 < stand.size() and not stand[i + 1].has("foe") else stand[0]
		var a: Vector2 = q.at
		for j in 4:
			if (j + 1) / 4.0 > grow:
				break
			var b: Vector2 = q.at.lerp(next.at, (j + 1) / 4.0) + (Vector2(((i * 5 + j * 3) % 5) - 2, ((i * 3 + j * 7) % 5) - 2) if j < 3 else Vector2.ZERO)
			P.line(ground, a + Vector2(0, 1), b + Vector2(0, 1), Color("8a7258"), 2)
			P.line(ground, a, b, Color("1e1618"), 2)
			a = b
	if t > float(sk.delay) - 0.1:
		for q in stand:
			if not q.has("foe"):
				_put(ground, "stones", Vector2i(1 if t < float(sk.delay) else 2, 4), q.at + Vector2(0, 1), 40)


# ---------- Атаман: кнут вылетает волной, щёлкает на конце и возвращается
## Витки ложатся точно по силуэту пойманного: рисуем его же кадр, но оставляем только верёвку.
const LASSO := preload("res://shaders/whip_loop.gdshader")
const OUT := 0.12
const HOLD := 0.09
const BACK := 0.3

func _start_ataman() -> void:
	life = OUT + HOLD + BACK
	_in_hand(to - position, _draw_whip)
	_sound("swing", position, 0.8)
	for id in ids:
		var s := Node2D.new()
		s.visible = false
		s.material = ShaderMaterial.new()
		s.material.shader = LASSO
		s.draw.connect(_draw_lasso.bind(s, id))
		add_child(s)
		stand.append({"s": s, "foe": id})


func _whip_hand() -> Vector2:
	var from: Vector2 = (hero.position - position if is_instance_valid(hero) else Vector2.ZERO) + HAND
	return from + (to - position + HAND - from).limit_length(9.0)


func _step_ataman() -> void:
	_hand_step()
	var tip := to - position
	if _once("snap", OUT):
		_sound("crit", to, 1.25)
		_shake(0.16)
		_bit("snap", Vector2i.ZERO, tip + HAND, Vector2.ZERO, 0.0, 0.0, 0.0, 0.16, {"frames": 3})
		_dust(tip, 3, 12.0)
		_chips(tip, 4, 1, 40.0)
	for q in stand:
		var foe := _foe(q.foe)
		q.s.visible = foe != null and t > OUT * 0.8 and t < life
		if foe:
			q.s.position = foe.position - position + Vector2(0, 0.1)
			q.s.queue_redraw()
	if t > OUT + HOLD and int(t * 16.0) != int(done.get("drag", -1)):        # тащат по земле: пыль из-под ног
		done.drag = int(t * 16.0)
		for id in ids:
			if _foe(id):
				_dust(_foe(id).position - position, 1, 3.0)


func _draw_lasso(s: Node2D, id) -> void:
	var foe := _foe(id)
	if foe == null or foe.art_sheet == null or foe.last_source.size.x <= 0.0:
		return
	var d: Rect2 = foe.last_dest
	var big := 1.35 if foe.elite and foe.kind != "arsonist" else (0.7 if foe.mini and not foe.mirrored else 1.0)
	s.material.set_shader_parameter("mid", floorf(d.end.y - minf(d.size.y * 0.45, 24.0)))
	s.material.set_shader_parameter("side", d.size.x * 0.5)
	s.draw_set_transform(Vector2(0, (d.end.y - 3.0) * (1.0 - big)), 0, Vector2(-big if foe.last_flip else big, big))
	s.draw_texture_rect_region(foe.art_sheet, d, foe.last_source)


func _draw_whip() -> void:
	if t >= life:
		return
	var here := Vector2(0, -tool.position.y)                      # слой сдвинут ради порядка по высоте
	var hand := _whip_hand() + here
	var far := to - position + HAND + here
	var back := clampf((t - OUT - HOLD) / BACK, 0.0, 1.0)
	var reach := 1.0
	var wave := 0.0
	if t < OUT:
		reach = 0.25 + 0.75 * pow(t / OUT, 0.8)
		wave = lerpf(20.0, 7.0, t / OUT)
	elif back <= 0.0:
		wave = 7.0 * (1.0 - (t - OUT) / HOLD)
	elif not ids.is_empty():
		reach = 1.0 - pow(back, 1.5) * 0.92
		wave = sin(back * PI) * 15.0
	var tip := hand.lerp(far, reach)
	var side := (tip - hand).orthogonal().normalized() * (1.0 if to.x >= position.x else -1.0)
	var n := maxi(8, ceili(hand.distance_to(tip) * 1.15))
	var pts: Array[Vector2] = []
	for i in n + 1:
		var u := float(i) / n
		var bend := sin(u * 7.0 - t * 26.0) * wave * sin(u * PI) * (0.5 + u * 0.7)
		pts.append((hand.lerp(tip, u) + side * bend + Vector2(0, sin(u * PI) * wave * -0.35)).floor())
	for i in n:                                                  # тёмный край целиком, потом плетение
		var w := 3.0 if i < n * 0.3 else (2.0 if i < n * 0.75 else 1.0)
		P.px(tool, pts[i].x - 1, pts[i].y - 1, DARK, w + 2, w + 2)
	for i in n:
		var w := 3.0 if i < n * 0.3 else (2.0 if i < n * 0.75 else 1.0)
		P.px(tool, pts[i].x, pts[i].y, ROPE[2 if i % 5 == 0 else 1], w, w)
		if i % 5 in [2, 3]:
			P.px(tool, pts[i].x, pts[i].y, ROPE[0], maxf(1.0, w - 1), 1)
	var grip := (pts[mini(6, n)] - hand).normalized()                # рукоять в оплётке
	for i in 8:
		var p := (hand - grip * (i - 1)).floor()
		P.px(tool, p.x - 1, p.y - 1, DARK, 5, 5)
	for i in 8:
		var p := (hand - grip * (i - 1)).floor()
		P.px(tool, p.x, p.y, Color("d9a254") if i in [0, 7] else Color("a05a52" if i % 3 else "78393f"), 3, 3)
	var last := pts[n] - pts[maxi(0, n - 5)]
	_put(tool, "hook", Vector2i(posmod(roundi(last.angle() / TAU * 16.0), 16), 0), pts[n] + last.normalized() * 5.0)


# ---------- Буревестник: порыв с перьями и пылью
func _start_storm() -> void:
	life = 0.75
	var far := maxf(30.0, to.length())
	var dir := to.normalized() if to.length() > 0.01 else Vector2.RIGHT
	var half := float(sk.half)
	for i in 9:                                                # рваные пряди ветра, ближние раньше
		var a := dir.angle() + (((i * 2) % 9) / 8.0 - 0.5) * 2.0 * half * 0.9
		var speed := far * rng.randf_range(2.6, 3.3)
		_bit("gust", Vector2i(posmod(roundi(a / TAU * 16.0), 16), 0), HAND * 0.6 + Vector2.from_angle(a) * 20.0, Vector2.from_angle(a) * speed, 0.0, 0.0, 0.0, 0.46,
			{"drag": 3.2, "age": -(i % 3) * 0.07, "rows": 3})
	for i in 15:
		var a := dir.angle() + rng.randf_range(-half, half)
		_bit("feather", Vector2i(posmod(roundi(a / TAU * 16.0), 16), rng.randi_range(0, 2)), Vector2.from_angle(a) * rng.randf_range(8.0, 20.0), Vector2.from_angle(a) * far * rng.randf_range(1.6, 3.4),
			rng.randf_range(6.0, 20.0), rng.randf_range(0.0, 34.0), 60.0, rng.randf_range(0.65, 1.15), {"drag": 3.2, "turn": rng.randf_range(1.0, 2.4), "age": -rng.randf() * 0.14})
	for i in 7:
		var a := dir.angle() + ((i + 0.5) / 7.0 - 0.5) * 2.0 * half
		_bit("puff", Vector2i(0, 0), Vector2.from_angle(a) * 16.0, Vector2.from_angle(a) * far * rng.randf_range(1.8, 3.0), 1.0, 8.0, 0.0, rng.randf_range(0.45, 0.65), {"frames": 5, "drag": 3.0, "age": -rng.randf() * 0.12})
	_dust(-dir * 6.0, 3, 9.0)
	_sound("rustle", position, 0.6)
	_sound("swing", position, 0.6)
	_shake(0.16)


func _step_storm() -> void:
	for b in bits:
		if b.has("rows"):                                       # прядь рвётся по пути
			b.cell.y = clampi(int(b.age / b.life * 3.0), 0, 2)
	if _once("wall", 0.2):
		for id in ids:
			var foe := _foe(id)
			if foe == null:
				continue
			var at := foe.position - position
			var away := at.normalized()
			_bit("snap", Vector2i.ZERO, at + away * 9.0 + HAND, Vector2.ZERO, 0.0, 0.0, 0.0, 0.15, {"frames": 3})
			_dust(at + away * 8.0, 5, 16.0, 1)
			_chips(at + away * 8.0, 7, 0, 75.0, -away * 0.5)
			_sound("hit_stone", foe.position)
			_shake(0.22)
