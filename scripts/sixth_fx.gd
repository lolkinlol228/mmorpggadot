extends Node2D
## Картина чужих приёмов (sixth.gd): камни Голема, кнут Атамана, рама Зеркального, свечи Хора, перья Буревестника, металл Северина.
## Рисунки - assets/custom/vfx/sixth_*.png (art/native-production/sixth/draw.py). Урон считает хост.
## Сами приёмы: sixth_fx_hit.gd и sixth_fx_stay.gd, здесь общее для них.
## Узел стоит среди героев и сортируется по высоте вместе с ними; то, что лежит на земле, рисует дочерний слой ниже фигур.

const P := preload("res://scripts/pixel_paint.gd")
const Sixth := preload("res://scripts/sixth.gd")
const FLAT := 0.8                      # камни встают чуть сплюснутым кольцом; круг Хора настоящий: по нему решают, где стоять
const HAND := Vector2(0, -13)
const T := {"stones": preload("res://assets/custom/vfx/sixth_stones.png"), "chips": preload("res://assets/custom/vfx/sixth_chips.png"),
	"hook": preload("res://assets/custom/vfx/sixth_hook.png"), "snap": preload("res://assets/custom/vfx/sixth_snap.png"),
	"frame": preload("res://assets/custom/vfx/sixth_frame.png"), "candle": preload("res://assets/custom/vfx/sixth_candle.png"), "drip": preload("res://assets/custom/vfx/sixth_drip.png"),
	"voice": preload("res://assets/custom/vfx/sixth_voice.png"), "feather": preload("res://assets/custom/vfx/sixth_feather.png"), "gust": preload("res://assets/custom/vfx/sixth_gust.png"),
	"puff": preload("res://assets/custom/vfx/sixth_puff.png"), "ladle": preload("res://assets/custom/vfx/sixth_ladle.png"), "melt": preload("res://assets/custom/vfx/sixth_melt.png")}
const CELL := {"stones": Vector2(30, 44), "chips": Vector2(10, 10), "hook": Vector2(20, 20), "snap": Vector2(36, 36), "frame": Vector2(40, 60),
	"candle": Vector2(16, 28), "drip": Vector2(16, 10), "voice": Vector2(14, 14), "feather": Vector2(24, 24), "gust": Vector2(56, 56), "puff": Vector2(28, 22), "ladle": Vector2(34, 30), "melt": Vector2(12, 12)}

var game
var hero                               # вид того, кто применил; может исчезнуть в любой момент
var pid := -1
var kind := ""
var to := Vector2.ZERO
var ids: Array = []
var sk := {}
var t := 0.0
var life := 1.0
var tail := 0.9                       # сколько картина гаснет
var mine := false
var ground: Node2D                     # ниже всех фигур
var tool: Node2D                       # кнут и ковш в руке: при ударе вверх прячутся за героя
var low: Node2D                        # пыль: над землёй, но под фигурами, чтобы не прятать врагов
var over: Node2D                       # выше всех фигур: искры, осколки, перья
var bits: Array = []                   # летящие кусочки: {tex, x, y, pos, vel, h, vh, g, age, life}
var stand: Array = []                  # то, что стоит на земле
var done := {}                         # что уже случилось один раз
var rng := RandomNumberGenerator.new()


static var _self_lit: CanvasItemMaterial       # пламя и металл светятся сами, ночь их не гасит


static func play(game_, v, id: String, at: Vector2, to_: Vector2, ids_: Array) -> void:
	var what := id.trim_prefix("own_")
	var who = v if is_instance_valid(v) else null
	if what in ["choir", "severin"]:                            # круг и полоса гаснут раньше срока, если героя больше нет рядом
		var over_now := to_.y <= 0.0 if what == "choir" else not to_.is_finite()
		_hush(game_, who, "sixth_" + what, at, over_now)
		if over_now:
			return
	if not Sixth.LIST.has(what):
		return
	var n = load("res://scripts/sixth_fx_%s.gd" % ("hit" if what in ["golem", "ataman", "storm"] else "stay")).new()
	n.game = game_
	n.hero = who
	n.pid = int(who.pid) if who else -1
	n.mine = who != null and who.pid == game_.my_id
	n.kind = what
	n.sk = Sixth.SKILLS["own_" + what]
	n.position = at.round()
	n.to = to_
	n.ids = ids_
	n.y_sort_enabled = true
	game_.entities.add_child(n)


## Прежний круг или полоса этого героя гаснет: он ушёл, упал или начал заново.
static func _hush(game_, who, group: String, at: Vector2, any: bool) -> void:
	var best = null
	for n in game_.get_tree().get_nodes_in_group(group):
		if n.t < n.life - n.tail and (n.pid == who.pid if who else any and (best == null or n.position.distance_to(at) < best.position.distance_to(at))):
			best = n
	if best:
		best.life = best.t + best.tail


func _ready() -> void:
	rng.seed = int(position.x * 7.0 + position.y * 13.0) + kind.hash()
	ground = _layer(-1)
	low = _layer(-1)
	over = _layer(4)
	low.draw.connect(_draw_bits.bind(low))
	over.draw.connect(_draw_bits.bind(over))
	add_to_group("sixth_" + kind)
	call("_start_" + kind)
	_process(0.0)


func _lit() -> CanvasItemMaterial:
	if _self_lit == null:
		_self_lit = CanvasItemMaterial.new()
		_self_lit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _self_lit


## Слой для того, что в руке. dir - куда бьёт герой.
func _in_hand(dir: Vector2, draw_it: Callable) -> void:
	tool = _layer(0 if dir.y < -absf(dir.x) * 0.6 else 4)
	tool.draw.connect(draw_it)


func _hand_step() -> void:
	tool.position.y = -1.0 if tool.z_index == 0 else 0.0
	if tool.z_index == 0 and is_instance_valid(hero):
		tool.position.y += hero.position.y - position.y
	tool.queue_redraw()


func _layer(z: int) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	add_child(n)
	return n


func _process(delta: float) -> void:
	t += delta
	if t >= life and bits.is_empty() or t >= life + 1.5:
		queue_free()
		return
	call("_step_" + kind)
	for b in bits:
		b.age += delta
		if b.age > 0.0:
			b.pos += b.vel * delta
			b.vel *= exp(-delta * b.drag)
			b.h += b.vh * delta
			b.vh -= b.g * delta
			if b.h < 0.0 and b.g > 0.0:                         # лёг на землю
				b.h = 0.0
				b.vh = 0.0
				b.vel *= 0.4
	bits = bits.filter(func(b): return b.age < b.life)
	low.queue_redraw()
	over.queue_redraw()


## Случилось один раз, как только пришло время.
func _once(name: String, when: float) -> bool:
	if t < when or done.has(name):
		return false
	done[name] = true
	return true


func _bit(tex: String, cell: Vector2i, pos: Vector2, vel: Vector2, h: float, vh: float, g: float, long: float, more := {}) -> Dictionary:
	var b := {"tex": tex, "cell": cell, "pos": pos, "vel": vel, "h": h, "vh": vh, "g": g, "life": long, "age": 0.0, "drag": 2.0, "frames": 1, "turn": 0.0}
	b.merge(more, true)
	bits.append(b)
	return b


func _draw_bits(ci: Node2D) -> void:
	for b in bits:
		if (b.tex == "puff") != (ci == low) or b.age < 0.0 or b.age > b.life - 0.15 and b.frames == 1 and int(b.age * 30.0) % 2:       # перед концом мигает, а не бледнеет
			continue
		if b.tex == "spark":
			P.px(ci, b.pos.x, b.pos.y - b.h, Color("ffe9a0") if b.age < 0.35 else Color("e0602c"), 1, 2)
			continue
		var c: Vector2i = b.cell
		if b.frames > 1:
			c.x += mini(b.frames - 1, int(b.age / b.life * b.frames))
		elif b.turn != 0.0:
			c.x = posmod(c.x + roundi(sin(b.age * 5.0 + b.turn * 9.0) * b.turn), 16)
		_put(ci, b.tex, c, b.pos - Vector2(0, b.h))


## Клетка листа серединой в точке at; bottom - нижней строкой foot.
func _put(ci: Node2D, tex: String, c: Vector2i, at: Vector2, foot := -1) -> void:
	var size: Vector2 = CELL[tex]
	ci.draw_texture_rect_region(T[tex], Rect2((at - Vector2(size.x * 0.5, size.y * 0.5 if foot < 0 else foot)).floor(), size), Rect2(Vector2(c) * size, size))


func _stand(tex: String, at: Vector2, foot: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = T[tex]
	s.centered = false
	s.region_enabled = true
	s.position = at.round()
	s.offset = Vector2(-CELL[tex].x * 0.5, -foot)
	s.visible = false
	add_child(s)
	return s


func _cell(s: Sprite2D, tex: String, x: int, y: int) -> void:
	s.region_rect = Rect2(Vector2(x, y) * CELL[tex], CELL[tex])


func _dust(at: Vector2, n: int, spread: float, tone := 0, wait := 0.0) -> void:
	for i in n:
		var a := rng.randf() * TAU
		_bit("puff", Vector2i(0, tone), at + Vector2(cos(a), sin(a) * 0.5) * spread * 0.4, Vector2(cos(a), sin(a) * 0.5) * spread * 2.0, 2.0, 10.0, 0.0, rng.randf_range(0.35, 0.55),
			{"frames": 5, "age": -wait - rng.randf() * 0.06, "drag": 4.0})


func _chips(at: Vector2, n: int, row: int, power: float, toward := Vector2.ZERO) -> void:
	for i in n:
		var d := (Vector2.from_angle(rng.randf() * TAU) + toward).limit_length(1.0)
		_bit("chips", Vector2i(rng.randi_range(0, 5), row), at + Vector2(rng.randf_range(-8, 8), rng.randf_range(-3, 3)), d * Vector2(1, FLAT) * power * rng.randf_range(0.5, 1.2), rng.randf_range(4.0, 16.0), rng.randf_range(40.0, 110.0), 330.0,
			rng.randf_range(0.5, 0.85), {"drag": 1.5})


func _shake(amount: float) -> void:
	if mine:
		game.fx.shake = maxf(game.fx.shake, amount)


func _sound(group: String, at: Vector2, pitch := 1.0) -> void:
	Sfx.play_at(group, at, game.my_pos, pitch)


func _foe(id) -> Node2D:
	var v = game.enemy_views.get(int(id))
	return v if is_instance_valid(v) and not v.dying else null


func _on_ring(a: float, r: float) -> Vector2:
	return Vector2(cos(a), sin(a) * (1.0 if kind == "choir" else FLAT)) * r
