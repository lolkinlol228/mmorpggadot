extends Node2D
## Что видно от прозвища (paths.gd): деления над героем, капкан Ловчего и лёд Зимника. Хост присылает c_path.

const P := preload("res://scripts/pixel_paint.gd")
const Paths := preload("res://scripts/paths.gd")
const TONES := {"guard": "earth", "shot": "wind", "trap": "wind", "shade": "shadow", "duel": "blood", "ward": "holy", "hammer": "holy"}
const DARK := Color("1c161c")
const STEEL := [Color("d8d4c8"), Color("9a96a0"), Color("5c5866")]
const SNAP := 0.45

var kind := "pips"                   # pips, trap, ice
var path := ""
var n := 0
var t := 0.0
var left := -1.0                     # секунд до исчезновения; меньше нуля — стоит, пока не скажут


static func play(game, pid: int, what: String, value: int, at: Vector2) -> void:
	match what:
		"set", "snap":
			var name := "Trap%d" % value
			var trap = game.entities.get_node_or_null(name)
			if what == "set" and trap == null:
				trap = _put(game.entities, name, "trap", at)
			elif what == "snap" and trap != null and trap.left < 0.0:
				trap.left = SNAP
				Sfx.play_at("hit", at, game.my_pos)
		"frozen":
			_put(game.entities, "Ice", "ice", at + Vector2(0, 1)).left = value / 1000.0
		_:
			var hero = game.player_views.get(pid)
			if hero == null:
				return
			var pips = hero.get_node_or_null("Path")
			if pips == null:
				pips = _put(hero, "Path", "pips", Vector2.ZERO)
			if value > pips.n:
				pips.t = 0.0
			pips.path = what
			pips.n = value
			pips.queue_redraw()


static func _put(parent: Node, name: String, look: String, at: Vector2) -> Node2D:
	var v = load("res://scripts/path_view.gd").new()
	v.name = name
	v.kind = look
	v.position = at
	parent.add_child(v)
	return v


func _process(delta: float) -> void:
	t += delta
	if left >= 0.0:
		left -= delta
		if left <= 0.0:
			queue_free()
	if kind != "pips" or t < 0.4:
		queue_redraw()


func _draw() -> void:
	match kind:
		"pips": _pips()
		"trap": _trap()
		"ice": _ice()


## Ромбики в ряд под ногами: накопленные горят, свежий на миг вспыхивает белым.
func _pips() -> void:
	var all: int = Paths.PIPS.get(path, 0)
	if all == 0 or (all == 1 and n == 0):
		return
	var m := P.ramp(TONES[path])
	for i in all:
		var x := i * 6.0 - all * 3.0
		P.px(self, x + 1, 5, DARK, 4, 6)
		P.px(self, x, 6, DARK, 6, 4)
		if i < n:
			P.px(self, x + 1, 7, Color.WHITE if i == n - 1 and t < 0.15 else m[1], 4, 2)
			P.px(self, x + 2, 6, m[0], 2, 1)
			P.px(self, x + 2, 9, m[2], 2, 1)


## Железный капкан: лежит раскрытым, а когда кто-то наступил, дуги сходятся.
func _trap() -> void:
	var shut := left >= 0.0
	if shut and left < 0.12 and int(left * 40.0) % 2 == 0:
		return
	P.px(self, -11, 1, Color(0, 0, 0, 0.3), 23, 5)
	for i in 3:                                                     # цепь до колышка
		P.px(self, 11 + i * 3, 2 + i % 2, STEEL[2], 2, 1)
	P.px(self, 20, -2, Color("6b4a2f"), 2, 6)
	P.px(self, 20, -2, Color("9a7048"), 1, 2)
	if shut:
		for i in 9:
			var h := 8 + int(4.0 - absf(i - 4.0)) / 2
			P.px(self, -9 + i * 2, 2 - h, DARK, 2, h + 1)
			P.px(self, -9 + i * 2, 3 - h, STEEL[i % 2], 1, h - 1)
		P.px(self, -10, 1, DARK, 20, 3)
		P.px(self, -9, 1, STEEL[1], 18, 1)
		return
	for a in range(0, 360, 10):
		var at := Vector2.from_angle(deg_to_rad(a)) * Vector2(10, 5)
		P.px(self, at.x - 1, at.y, DARK, 3, 3)
	for a in range(0, 360, 10):
		var at := Vector2.from_angle(deg_to_rad(a)) * Vector2(10, 5)
		P.px(self, at.x, at.y, STEEL[1] if at.y > 0 else STEEL[2], 2, 1)
	for i in 5:                                                     # зубья торчат вверх с обеих дуг
		var x := -8 + i * 4
		var drop := 5.0 * sqrt(1.0 - pow(x / 10.0, 2))
		P.px(self, x, -drop - 3, STEEL[0], 1, 3)
		P.px(self, x, drop - 3, STEEL[0], 1, 3)
	P.px(self, -3, -1, DARK, 6, 4)
	P.px(self, -2, 0, Color("8a5a3a"), 4, 2)


## Лёд вокруг ног врага: растёт рывком и трескается под конец.
func _ice() -> void:
	var m := P.ramp("ice")
	var grow := minf(1.0, t * 8.0) * (1.0 if left > 0.2 else 0.6)
	for i in 6:
		var at := Vector2(-15 + i * 6, 3.0 + (i % 2) * 2.0)
		P.crystal(self, at, Vector2(signf(i - 2.5) * 0.35, -1).normalized(), (11.0 + (i * 5) % 7) * grow, 3.0, m)
