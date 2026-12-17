extends Node2D
## Экран: светящиеся нити к коконам (одна не дрожит), вскрытые коконы и волчьи следы к дуплу.

const R := preload("res://scripts/riddles.gd")
const COCOON := preload("res://assets/custom/props/cocoon.png")
const TORN := preload("res://assets/custom/props/cocoon_done.png")
const SEE := 120.0                   # следы видны только вблизи
const THREAD := Color(0.78, 0.95, 1.0)

var game
var state := {}
var cocoons: Array = []
var t := 0.0


func _ready() -> void:
	z_index = -1
	for at in R.COCOONS:
		var s := Sprite2D.new()
		s.texture = COCOON
		s.position = at
		s.offset = Vector2(0, -12)
		game.entities.add_child(s)
		cocoons.append(s)


func c_secret(data: Dictionary) -> void:
	state = data
	for i in cocoons.size():
		var open: bool = i in data.get("torn", []) or "secret:threads" in game.me.get("firsts", [])
		cocoons[i].texture = TORN if open else COCOON
		cocoons[i].offset = Vector2(0, -9 if open else -12)


func spot_visible(s: Dictionary) -> bool:
	match str(s.id):
		"riddle:hollow":
			return game.my_pos.distance_to(R.HOLLOW) < 70.0
	if str(s.id).begins_with("riddle:cocoon"):
		return "secret:threads" not in game.me.get("firsts", []) and int(str(s.id).get_slice(":", 2)) not in state.get("torn", [])
	return true


func _process(delta: float) -> void:
	t += delta
	if World.region_at(game.my_pos) == "forest":
		queue_redraw()


func _draw() -> void:
	var me: Vector2 = game.my_pos
	if World.region_at(me) != "forest":
		return
	if me.distance_to(R.WEB) < 460.0 and not state.is_empty() and "secret:threads" not in game.me.get("firsts", []):
		_threads()
	var track := R.track(World)
	for i in track.size() - 1:
		var seen := clampf((SEE - me.distance_to(track[i])) / 40.0, 0.0, 1.0)
		if seen > 0.0 and track[i].distance_to(track[i + 1]) < R.PRINT * 1.5:
			_paw(track[i] + track[i].direction_to(track[i + 1]).orthogonal() * (3.0 if i % 2 == 0 else -3.0), track[i].direction_to(track[i + 1]), seen)


## Нити тянутся от кроны к коконам. Та, что к добыче, висит неподвижно.
func _threads() -> void:
	var top: Vector2 = R.WEB + Vector2(0, -44)
	for i in R.COCOONS.size():
		if i in state.get("torn", []):
			continue
		var end: Vector2 = R.COCOONS[i] + Vector2(0, -20)
		var shake := 0.0 if i == int(state.get("still", -1)) else 2.2
		var prev := top
		for k in range(1, 9):
			var f := k / 8.0
			var sag := sin(f * PI) * 10.0
			var wave := sin(t * 11.0 + k * 1.7 + i) * shake * sin(f * PI)
			var p := top.lerp(end, f) + Vector2(wave, sag)
			draw_line(prev, p, Color(THREAD, 0.25), 3.0)
			draw_line(prev, p, Color(THREAD, 0.85), 1.0)
			prev = p


## Волчий след: подушечка и четыре пальца, носком по ходу.
func _paw(at: Vector2, dir: Vector2, a: float) -> void:
	var c := Color(0.07, 0.05, 0.04, 0.9 * a)
	var rim := Color(0.62, 0.6, 0.42, 0.35 * a)          # примятая трава по краю
	var side := dir.orthogonal()
	var base := at.round()
	draw_rect(Rect2(base - Vector2(2, 1), Vector2(5, 4)), rim)
	draw_rect(Rect2(base - Vector2(1, 0), Vector2(3, 3)), c)
	for o in [side * -2.4 + dir * 3.0, side * -0.8 + dir * 4.4, side * 0.8 + dir * 4.4, side * 2.4 + dir * 3.0]:
		draw_rect(Rect2((base + o).round() - Vector2(0, 1), Vector2(2, 2)), rim)
		draw_rect(Rect2((base + o).round(), Vector2(1, 1)), c)
