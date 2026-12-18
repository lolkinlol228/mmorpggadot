extends Node2D
## Тихое озеро на экране: зеркала островов, ночной луч маяка, туман над Туманным островом,
## лодка и сундук на нём, когда остров виден. Правила — lake_host.gd, места — quiet_lake.gd.

const Q := preload("res://scripts/quiet_lake.gd")
const BOAT := preload("res://assets/custom/props/boat.png")
const MIRROR := preload("res://assets/custom/props/lake_mirror.png")
const CHEST := preload("res://assets/custom/props/chest.png")
const NIGHT := 0.5

var game
var aims: Array = [0, 0, 0, 0]
var seen := false
var t := 0.0


func _ready() -> void:
	z_index = 4                       # туман и луч поверх деревьев островов


func c_state(data: Dictionary) -> void:
	aims = data.get("aims", aims)
	seen = bool(data.get("seen", false))
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	if World.region_at(game.my_pos) == "lake":
		queue_redraw()


## Лодка подписана тем, куда она везёт.
func label(s: Dictionary) -> String:
	var id := str(s.id)
	if id.begins_with("lake:boat:"):
		var to: Dictionary = Q.pier(Q.next_stop(id.get_slice(":", 2), seen))
		return "Лодка → " + str(to.get("name", ""))
	return str(s.label)


func spot_visible(s: Dictionary) -> bool:
	var mist: Vector2 = Q.ISLANDS[Q.MIST].mid
	match str(s.id):
		"lake:boat:mist", "lake:chest":
			return game.my_pos.distance_to(mist) < 80.0
	return true


func _draw() -> void:
	if World.region_at(game.my_pos) != "lake":
		return
	var dark: float = clampf((World.night - NIGHT + 0.25) / 0.25, 0.0, 1.0)
	for i in 4:
		_mirror(i)
	if dark > 0.0:
		_beam(dark)
	for i in 4:
		_pointer(i)
	var m: Vector2 = Q.ISLANDS[Q.MIST].mid
	if seen or game.my_pos.distance_to(m) < 80.0:
		draw_texture(CHEST, (m + Vector2(14, 8) - Vector2(CHEST.get_width() / 2.0, CHEST.get_height() - 3)).floor())
		var b: Vector2 = Q.ISLANDS[Q.MIST].boat
		draw_texture(BOAT, (b - Vector2(BOAT.get_width() / 2.0, BOAT.get_height() - 3)).floor())
	else:
		_fog(m)


## Зеркало на столбике; светлая черта показывает, куда оно смотрит.
func _mirror(i: int) -> void:
	var at: Vector2 = Q.ISLANDS[i].mid
	draw_texture(MIRROR, at + Q.MIRROR_OFFSET - Vector2(10, 9))


func _pointer(i: int) -> void:
	var at: Vector2 = Q.ISLANDS[i].mid
	var to: int = Q.AIMS[i][int(aims[i]) % Q.AIMS[i].size()]
	var dir: Vector2 = at.direction_to(Q.ISLANDS[to].mid)
	var c := at + Q.MIRROR_OFFSET
	var tip := (c + dir * 14.0).round()
	var base := (c + dir * 7.0).round()
	draw_line(base, tip, Color("382630"), 4.0)
	draw_line(base, tip, Color("ffda79"), 2.0)
	var wing := dir.orthogonal() * 3.0
	var tail := tip - dir * 3.0
	for edge in [(tail + wing).round(), (tail - wing).round()]:
		draw_line(edge, tip, Color("fff5bd"), 2.0)


## Луч маяка от фонаря по зеркалам. Где кончился на воде — светлое пятно.
func _beam(dark: float) -> void:
	var pts: Array = Q.beam(aims)
	var flick := 0.85 + 0.15 * sin(t * 3.1)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		draw_line(a, b, Color(1.0, 0.85, 0.45, 0.2 * dark * flick), 13.0)
		draw_line(a, b, Color(1.0, 0.93, 0.65, 0.6 * dark * flick), 4.0)
		draw_line(a, b, Color(1.0, 1.0, 0.9, 0.9 * dark), 2.0)
	var last: Vector2 = pts[-1]
	if not seen and pts.size() > 1:
		var lead: Vector2 = pts[-2].direction_to(last)        # луч ушёл в туман или на воду
		var end := last + lead * 70.0
		draw_line(last, end, Color(1.0, 0.9, 0.6, 0.3 * dark * flick), 3.0)
		draw_circle(end, 9.0, Color(1.0, 0.9, 0.6, 0.12 * dark))
	draw_circle(pts[0], 6.0 + 1.5 * sin(t * 5.0), Color(1.0, 0.92, 0.6, 0.55 * dark))


## Туман над островом, которого не видно: клубы медленно ходят по кругу.
func _fog(m: Vector2) -> void:
	for k in 9:
		var a := TAU * k / 9.0 + t * 0.12
		var r := 22.0 + 9.0 * sin(t * 0.4 + k)
		var c := m + Vector2(cos(a) * r * 1.4, sin(a) * r * 0.8)
		draw_circle(c, 24.0, Color(0.82, 0.86, 0.88, 0.32))
	draw_circle(m, 40.0, Color(0.85, 0.88, 0.9, 0.55))
	draw_circle(m + Vector2(0, 14), 30.0, Color(0.85, 0.88, 0.9, 0.45))
