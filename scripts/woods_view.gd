extends Node2D
## Экран загадок Дальнего бора: брёвна со стрелкой, куда упадут, медведь у берлоги, мёд над головой,
## светлячок и круг его света. Правила — woods_host.gd.

const W := preload("res://scripts/woods.gd")
const POST := preload("res://assets/custom/props/woods_post.png")
const FALLEN := preload("res://assets/custom/props/woods_fall.png")
const WEDGE := preload("res://assets/custom/props/woods_wedge.png")
const CRATE := preload("res://assets/custom/props/woods_crate.png")
const DEN := preload("res://assets/custom/props/woods_den.png")
const HIVE := preload("res://assets/custom/props/woods_hive.png")
const LAMP := preload("res://assets/custom/props/woods_lamp.png")
const ROOT := preload("res://assets/custom/props/woods_root.png")
const POT := preload("res://assets/custom/props/woods_pot.png")
const STUMP := preload("res://assets/custom/props/stump.png")
const BEAR := preload("res://assets/custom/actors/bear.png")
const FIREFLY := preload("res://assets/custom/actors/firefly.png")
const FALL := 0.35                   # как FALL у хоста
const WALK := 2.6
const HONEY := 30.0
const NEAR := 460.0
const GOLD := Color(1, 0.85, 0.4)
const LIGHT := Color(1.0, 0.86, 0.45)

var game
var state := {}
var posts: Array = []
var logs: Array = []                 # лежащее бревно каждого столба
var falls := {}                      # номер -> [куда, сколько секунд падает]
var crates: Array = []
var bear: Sprite2D
var bear_t := 0.0                    # сколько медведь занят тем, что делает
var paw_t := 0.0
var pot: Sprite2D
var lamp: Sprite2D
var root: Sprite2D
var bug: Sprite2D
var bug_to := Vector2.ZERO
var honey_t := {}                    # у кого мёд -> сколько секунд
var over := Node2D.new()
var t := 0.0


func _ready() -> void:
	over.z_index = 4
	over.draw.connect(_over)
	add_child(over)
	for i in W.SIDE * W.SIDE:
		posts.append(_sprite(POST, 5, 1, W.post(i), Vector2(0, -13)))
		logs.append(_sprite(FALLEN, 12, 1, W.post(i), Vector2(0, -2)))
	_sprite(WEDGE, 1, 1, W.WEDGE, Vector2(0, -10))
	for row in W.SIDE:
		crates.append(_sprite(CRATE, 3, 1, W.crate(row), Vector2(0, -13)))
	_sprite(DEN, 1, 1, W.DEN, Vector2(0, -27))
	_sprite(HIVE, 1, 1, W.HIVE, Vector2(0, -37))
	_sprite(STUMP, 1, 1, W.STUMP, Vector2(0, -7))
	pot = _sprite(POT, 1, 1, W.STUMP + Vector2(0, 1), Vector2(0, -21))
	lamp = _sprite(LAMP, 2, 1, W.LAMP, Vector2(0, -20))
	root = _sprite(ROOT, 2, 1, W.ROOT, Vector2(0, -19))
	bear = _sprite(BEAR, 8, 3, W.BEAR, Vector2(0, -17))
	bug = _sprite(FIREFLY, 8, 6, W.LAMP, Vector2(0, -26))
	bug.z_index = 3
	_show()


func _sprite(tex: Texture2D, cols: int, rows: int, at: Vector2, offset: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = cols
	s.vframes = rows
	s.position = at
	s.offset = offset
	game.entities.add_child(s)
	return s


func c_state(data: Dictionary) -> void:
	if state.get("bear", "sleep") != data.bear:
		bear_t = 0.0
	if data.fly and not state.get("fly", false):
		bug_to = W.LAMP
		bug.position = W.LAMP
	if data.open and not state.get("open", false) and _near(W.crate(data.row)):
		Sfx.play("hit_stone", -4.0, 0.9, false)
	for pid in data.honey:
		if not honey_t.has(pid):
			honey_t[pid] = 0.0
	for pid in honey_t.keys():
		if pid not in data.honey:
			honey_t.erase(pid)
	for i in falls.keys():                                   # лебёдка подняла брёвна
		if i not in data.fallen and falls[i][1] >= FALL:
			falls.erase(i)
	for i in data.fallen:                                    # кто вошёл позже, видит их уже лежащими
		if not falls.has(i):
			falls[i] = [int(data.dirs[i]), FALL]
	state = data
	_show()


func fall(data: Array) -> void:
	falls[int(data[0])] = [int(data[1]), 0.0]
	if _near(W.post(int(data[0]))):
		Sfx.play("hit_stone", -8.0, 0.7, false)
	_show()


func fly_to(at: Vector2) -> void:
	bug_to = at


func paw() -> void:
	paw_t = 0.5


func _near(at: Vector2, r := NEAR) -> bool:
	return game.my_pos.distance_to(at) < r


func _show() -> void:
	var dirs: Array = state.get("dirs", [])
	for i in posts.size():
		posts[i].visible = not falls.has(i)
		posts[i].frame = 4 if i in state.get("rotten", []) else (int(dirs[i]) if i < dirs.size() else 3)
		logs[i].visible = falls.has(i)
		if falls.has(i):
			var d: int = falls[i][0]
			var front := 26.0 if d == 1 else 0.0             # упавшее вниз лежит перед соседом
			logs[i].position = W.post(i) + Vector2(0, front)
			logs[i].offset = Vector2(0, -2 - front)
			logs[i].frame = d * 3 + clampi(int(falls[i][1] / FALL * 3.0), 0, 2)
	for row in crates.size():
		crates[row].frame = 2 if row != int(state.get("row", 0)) else (1 if state.get("open", false) else 0)
	pot.visible = state.get("bear", "sleep") in ["go", "eat"]
	lamp.frame = 1 if state.get("fly", false) else 0         # светлячок улетел из фонаря
	bug.visible = state.get("fly", false)
	root.frame = 1 if W.PAGES[2] in game.me.get("firsts", []) else 0


func spot_visible(id: String) -> bool:
	return not id.begins_with("riddle:crate") or int(id.get_slice(":", 2)) == int(state.get("row", 0))


func label(text: String, s: Dictionary) -> String:
	var id := str(s.id)
	var mine: bool = honey_t.has(game.my_id)
	if id.begins_with("riddle:log"):
		var i := int(id.get_slice(":", 2))
		if i in state.get("rotten", []):
			return "Гнилое бревно"
		var dirs: Array = state.get("dirs", [])
		return "Повернуть · упадёт %s" % W.WORDS[int(dirs[i]) if i < dirs.size() else 3]
	if id.begins_with("riddle:crate"):
		return "Открыть сундук" if state.get("open", false) else "Сундук под засовом"
	if id == "riddle:stump" and not mine:
		return "Липкий пень"
	if id == "riddle:den" and state.get("bear", "sleep") == "sleep":
		return "Берлога · медведь спит"
	return text


func _process(delta: float) -> void:
	t += delta
	bear_t += delta
	paw_t = maxf(0.0, paw_t - delta)
	for pid in honey_t:
		honey_t[pid] += delta
	var moving := false
	for i in falls:
		if falls[i][1] < FALL:
			falls[i][1] += delta
			moving = true
	if World.region_at(game.my_pos) != "forest":
		return
	if moving or int(t * 2.0) != int((t - delta) * 2.0):
		_show()
	_bear()
	if bug.visible:
		bug.flip_h = bug_to.x > bug.position.x + 0.5 or (bug.flip_h and absf(bug_to.x - bug.position.x) <= 0.5)
		bug.position = bug.position.lerp(bug_to, minf(1.0, delta * 9.0))
		bug.frame = int(t * 10.0) % 8
		bug.offset.y = -26.0 + roundf(sin(t * 3.0) * 2.0)
	queue_redraw()
	over.queue_redraw()


## Медведь: спит лёжа, идёт к пню, ест, опустив морду, и возвращается.
func _bear() -> void:
	var mode: String = state.get("bear", "sleep")
	var k := clampf(bear_t / WALK, 0.0, 1.0)
	var side := W.STUMP + Vector2(-26, 4)
	match mode:
		"go", "back":
			bear.position = W.BEAR.lerp(side, k if mode == "go" else 1.0 - k)
			bear.flip_h = mode == "go"
			bear.frame = int(t * 8.0) % 8
		"eat":
			bear.position = side
			bear.flip_h = true
			bear.frame = 9 + int(t * 3.0) % 3
		_:
			bear.position = W.BEAR
			bear.flip_h = false
			bear.frame = 21 + int(t * 1.2) % 2
	if paw_t > 0.0:
		bear.flip_h = game.my_pos.x > bear.position.x
		bear.frame = 12 if paw_t > 0.35 else 13


func _draw() -> void:
	if World.region_at(game.my_pos) != "forest":
		return
	if bug.visible:
		_light(bug.position)


## Стрелка над каждым бревном: куда оно упадёт.
func _arrows() -> void:
	var dirs: Array = state.get("dirs", [])
	for i in dirs.size():
		if i in state.get("rotten", []) or falls.has(i):
			continue
		var d := Vector2(W.DIRS[int(dirs[i])])
		var side := Vector2(-d.y, d.x)
		var at: Vector2 = W.post(i) + Vector2(0, -35)
		for line in [true, false]:                           # сначала тёмный контур, потом сама стрелка
			for k in range(-5, 5):
				var half := 1 if k < 0 else 4 - k
				for j in range(-half, half + 1):
					var q := (at + d * k + side * j).round()
					over.draw_rect(Rect2(q, Vector2.ONE).grow(1.0 if line else 0.0), Color("1b1822") if line else Color("ffd98a"))


## Круг света: внутри светлее, по краю пунктир, чтобы было видно, где он кончается.
func _light(at: Vector2) -> void:
	for r in [W.LIGHT, W.LIGHT * 0.75, W.LIGHT * 0.45]:
		draw_circle(at.round(), r, Color(LIGHT, 0.09))
	for i in 48:
		if i % 3 != 2:
			draw_rect(Rect2((at + Vector2.from_angle(i * TAU / 48.0 + t * 0.15) * W.LIGHT).round() - Vector2.ONE, Vector2(2, 2)), Color(LIGHT, 0.8))


func _over() -> void:
	if World.region_at(game.my_pos) != "forest":
		return
	if _near(W.post(4)):
		_arrows()
	if state.get("bear", "sleep") == "sleep" and paw_t <= 0.0 and _near(W.BEAR):
		for i in 2:                                          # сон: две буквы Z плывут вверх
			var k := fmod(t * 0.45 + i * 0.5, 1.0)
			_zed((W.BEAR + Vector2(-20 - 8 * k, -22 - 20 * k)).round(), 3 + i, Color(1, 1, 1, 1.0 - k))
	for pid in honey_t:
		var at: Vector2 = _hero(pid)
		if at == Vector2.INF:
			continue
		at = (at + Vector2(0, -66)).round()
		over.draw_texture(POT, at + Vector2(-8, -12))
		over.draw_rect(Rect2(at + Vector2(-13, 5), Vector2(26, 5)), Color("1b1822"))
		over.draw_rect(Rect2(at + Vector2(-12, 6), Vector2(roundf(24.0 * clampf(1.0 - honey_t[pid] / HONEY, 0.0, 1.0)), 3)), Color("f0a83a"))


func _zed(at: Vector2, size: int, color: Color) -> void:
	over.draw_rect(Rect2(at, Vector2(size, 1)), color)
	over.draw_rect(Rect2(at + Vector2(0, size - 1), Vector2(size, 1)), color)
	for i in size:
		over.draw_rect(Rect2(at + Vector2(size - 1 - i, i), Vector2.ONE), color)


func _hero(pid: int) -> Vector2:
	if pid == game.my_id:
		return game.my_pos
	var v = game.player_views.get(pid)
	return v.position if v is Node2D else Vector2.INF
