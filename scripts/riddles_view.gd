extends Node2D
## Экран: светящиеся нити к коконам (одна не дрожит), вскрытые коконы и волчьи следы к дуплу.
## На перевале: огонь в жаровнях, сколько ему осталось, и снег, который показывает ветер.

const R := preload("res://scripts/riddles.gd")
const COCOON := preload("res://assets/custom/props/cocoon.png")
const TORN := preload("res://assets/custom/props/cocoon_done.png")
const SEE := 120.0                   # следы видны только вблизи
const THREAD := Color(0.78, 0.95, 1.0)
const Art := preload("res://scripts/burnt_art.gd")
const SNOW_NEAR := 420.0             # снег у жаровен виден отсюда

var game
var state := {}
var cocoons: Array = []
var t := 0.0
var fire := {}                       # жаровни: lit, wind, left, open (секунды)
var fire_got := 0.0                  # когда пришло состояние, чтобы считать секунды на месте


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


func c_fire(data: Dictionary) -> void:
	fire = data
	fire_got = t


## Сколько секунд ещё осталось: огню или открытому посту.
func fire_left(key: String) -> float:
	return maxf(0.0, float(fire.get(key, 0.0)) - (t - fire_got))


func spot_visible(s: Dictionary) -> bool:
	if str(s.id).begins_with("riddle:brazier"):
		return not fire.get("lit", [false, false, false])[int(str(s.id).get_slice(":", 2))]
	match str(s.id):
		"riddle:post":
			return game.my_pos.distance_to(R.POST) < 70.0
		"riddle:hollow":
			return game.my_pos.distance_to(R.HOLLOW) < 70.0
	if str(s.id).begins_with("riddle:cocoon"):
		return "secret:threads" not in game.me.get("firsts", []) and int(str(s.id).get_slice(":", 2)) not in state.get("torn", [])
	return true


func _process(delta: float) -> void:
	t += delta
	if World.region_at(game.my_pos) in ["forest", "highlands"]:
		queue_redraw()


func _draw() -> void:
	var me: Vector2 = game.my_pos
	if World.region_at(me) == "highlands" and me.distance_to(R.BRAZIERS[1]) < SNOW_NEAR + 200.0:
		_braziers(me)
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


## Жаровни: огонь в горящих, над ними секунды; поверх летит снег по ветру.
func _braziers(me: Vector2) -> void:
	var lit: Array = fire.get("lit", [false, false, false])
	var left := fire_left("open") if fire_left("open") > 0.0 else fire_left("left")
	var font := ThemeDB.fallback_font
	for i in R.BRAZIERS.size():
		if lit[i]:
			Art.flames(self, R.BRAZIERS[i] + Vector2(0, -16), 5.0 if left > 8.0 or fire_left("open") > 0.0 else 3.0, t + i)
			if left > 0.0:
				var s := str(ceili(left))
				draw_string_outline(font, R.BRAZIERS[i] + Vector2(-8, -34), s, HORIZONTAL_ALIGNMENT_CENTER, 16, 9, 3, Color(0, 0, 0, 0.8))
				draw_string(font, R.BRAZIERS[i] + Vector2(-8, -34), s, HORIZONTAL_ALIGNMENT_CENTER, 16, 9, Color(1, 0.8, 0.4) if left > 8.0 else Color(1, 0.4, 0.3))
	var wind := float(fire.get("wind", 1))
	var box := Rect2(R.BRAZIERS[1] - Vector2(SNOW_NEAR, 260), Vector2(SNOW_NEAR * 2.0, 520))
	for k in 110:                                         # снежинка с хвостом: видно, куда несёт
		var seed_x := fposmod(k * 97.31, 1.0)
		var seed_y := fposmod(k * 41.77, 1.0)
		var speed := 55.0 + fposmod(k * 13.1, 1.0) * 40.0
		var x := fposmod(seed_x * box.size.x + wind * t * speed, box.size.x)
		var y := fposmod(seed_y * box.size.y + t * speed * 0.35, box.size.y)
		var at := (box.position + Vector2(x, y)).floor()
		var a := clampf((SNOW_NEAR - at.distance_to(me)) / 120.0, 0.0, 0.85)
		if a > 0.0:
			var tail := Rect2(at + Vector2(-4.0 if wind > 0 else 2.0, 0), Vector2(4, 1))   # хвост позади хлопья
			draw_rect(tail, Color(0.42, 0.5, 0.62, a * 0.7))                  # тёмный хвост виден и на белом снегу
			draw_rect(Rect2(at - Vector2(0, 1), Vector2(2, 2)), Color(1, 1, 1, a))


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
