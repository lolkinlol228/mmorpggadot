extends RefCounted
## Ноги героя в шаге и беге, нарисованные заново из чистого кадра покоя (у исходных листов ноги в ходьбе
## кривые и налезают на корпус). Из покоя берутся брючины и сапоги ближней и дальней ноги, дальше —
## цикл по Slynyrd: спереди/сзади нога поднимается и укорачивается, сбоку ступни расходятся вперёд-назад,
## брючина идёт от бедра к сапогу наискось. Порядок: дальняя нога, ближняя, поверх — всё, что не нога
## (руки, подол, оружейная рука) из самого кадра; корпус над бедром — из кадра.

const NEAR := ["563d2d", "a37b53", "7b573b", "33363a", "515356", "29272a"]
const FAR := ["3e322c", "796248", "594633", "3c4448", "272d32", "25272b"]
const BOOT := ["563d2d", "a37b53", "7b573b", "3e322c", "796248", "594633"]
const LINE := ["29272a", "25272b"]
## Ход ступни по кадрам цикла: смещение вперёд (px, сбоку) и подъём (px). Ближняя нога — фаза p,
## дальняя — p+4. Шаг: касание, перекат, проход, толчок. Бег: короткая опора, длинный мах, полёт.
const WALK_DX := [3, 2, 0, -2, -3, -2, 0, 2]
const WALK_UP := [0, 0, 0, 0, 0, 1, 2, 1]
const RUN_DX := [3, 1, -1, -3, -2, 0, 2, 3]
const RUN_UP := [0, 0, 0, 1, 2, 3, 2, 1]
const DROP := [1, 0, 2]            # какие ряды брючины прячутся при подъёме (колено согнулось)

static var parts := {}


static func animated(col: int) -> bool:
	return col >= 2 and col < 18


## Фазы ног в кадре: [[dx, up] ближней, [dx, up] дальней].
static func phase(col: int) -> Array:
	if col < 10:
		var f := col - 2
		return [[WALK_DX[f], WALK_UP[f]], [WALK_DX[(f + 4) % 8], WALK_UP[(f + 4) % 8]]]
	var f := col - 10
	var a := (f + 1) % 8
	var b := (f + 5) % 8
	return [[RUN_DX[a], RUN_UP[a]], [RUN_DX[b], RUN_UP[b]]]


static func _key(c: Color) -> String:
	return c.to_html(false)


## Части ног из кадра покоя: ряд бедра, ряды брючины, ряды сапога — для ближней и дальней ноги.
static func _parts(template: Image, row: int) -> Dictionary:
	var id := "%d:%d" % [template.get_instance_id(), row]
	if parts.has(id):
		return parts[id]
	var cell := template.get_region(Rect2i(0, row * 80, 80, 80))
	var used := cell.get_used_rect()
	var bottom := used.end.y
	var hip := bottom - 11
	var out := {"hip": hip, "bottom": bottom}
	for side in ["near", "far"]:
		var palette: Array = NEAR if side == "near" else FAR
		var pix := {}            # y -> [[x, color]]
		var boot_top := bottom
		for y in range(hip, bottom):
			var line := []
			for x in 80:
				var c := cell.get_pixel(x, y)
				if c.a > 0 and _key(c) in palette:
					line.append([x, c])
					if _key(c) in BOOT and y < boot_top:
						boot_top = y
			pix[y] = line
		var pants := []
		for y in range(hip + 1, boot_top):
			pants.append(pix[y])
		var boot := []
		for y in range(boot_top, bottom):
			boot.append(pix[y])
		out[side] = {"top": pix[hip], "pants": pants, "boot": boot}
	parts[id] = out
	return out


static func _put(img: Image, flags: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or x >= img.get_width() or y < 0 or y >= img.get_height():
		return
	img.set_pixel(x, y, c)
	flags.set_pixel(x, y, Color(0, 1, 0, 1) if _key(c) in BOOT else Color(0, 0, 0, 0))


## Одна нога: бедро на месте, брючина наискось к сапогу, сапог сдвинут на dx и поднят на up.
static func _leg(img: Image, flags: Image, leg: Dictionary, hip: int, dx: int, up: int, oy: int) -> void:
	for p in leg.top:
		_put(img, flags, p[0], hip + oy, p[1])
	var kept := []
	for i in leg.pants.size():
		kept.append(i)
	for i in mini(up, leg.pants.size()):
		kept.erase(DROP[i] if DROP[i] < leg.pants.size() else kept.back())
	var y := hip + 1
	var n := kept.size()
	var prev := 0
	for k in n:
		var sx := roundi(float(dx) * float(k + 1) / float(n + 1))
		# наклонная брючина: ряд тянется от прошлого сдвига к новому — сплошная, без «лесенки-нитки»
		var s := prev
		while true:
			for p in leg.pants[kept[k]]:
				_put(img, flags, p[0] + s, y + oy, p[1])
			if s == sx:
				break
			s += signi(sx - s)
		prev = sx
		y += 1
	for r in leg.boot:
		for p in r:
			_put(img, flags, p[0] + dx, y + oy, p[1])
		y += 1


## Перерисовать ноги кадра (body/flags — ячейка 80×80 этого кадра, template — лист с кадром покоя
## в колонке 0). Возвращает ряд бедра (с него корпус пружинит, ниже — ноги на земле), -1 если не трогали.
static func rebuild(body: Image, flags: Image, template: Image, row: int, col: int) -> int:
	if not animated(col):
		return -1
	var legs := _parts(template, row)
	var hip: int = legs.hip
	var keep := Image.create(80, 80, false, Image.FORMAT_RGBA8)
	var keep_flags := Image.create(80, 80, false, Image.FORMAT_RGBA8)
	var src: Image = body.duplicate()
	# всё, что ниже бедра и не нога (руки, подол, оружие), — из кадра; контур — только у не-ног
	for y in range(hip, 80):
		for x in 80:
			var c := src.get_pixel(x, y)
			if c.a == 0:
				continue
			var k := _key(c)
			var leg := k in NEAR or k in FAR
			if leg and k in LINE:
				leg = not _touches_other(src, x, y)
			if not leg:
				keep.set_pixel(x, y, c)
				keep_flags.set_pixel(x, y, flags.get_pixel(x, y))
			body.set_pixel(x, y, Color(0, 0, 0, 0))
			flags.set_pixel(x, y, Color(0, 0, 0, 0))
	var ph := phase(col)
	var side := row == 2
	var far: Array = ph[1]
	var near: Array = ph[0]
	_leg(body, flags, legs.far, hip, far[0] if side else 0, far[1], 0)
	_leg(body, flags, legs.near, hip, near[0] if side else 0, near[1], 0)
	for y in range(hip, 80):
		for x in 80:
			var c := keep.get_pixel(x, y)
			if c.a > 0:
				body.set_pixel(x, y, c)
				flags.set_pixel(x, y, keep_flags.get_pixel(x, y))
	return hip + 1


## Контурный пиксель принадлежит не ноге, если рядом есть «не нога» и нет брючины/сапога.
static func _touches_other(img: Image, x: int, y: int) -> bool:
	var other := false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var q: Vector2i = Vector2i(x, y) + d
		if q.x < 0 or q.y < 0 or q.x >= 80 or q.y >= 80:
			continue
		var c: Color = img.get_pixelv(q)
		if c.a == 0:
			continue
		var k := _key(c)
		if k in LINE:
			continue
		if k in NEAR or k in FAR:
			return false
		other = true
	return other
