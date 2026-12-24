extends Node2D
## Экран: светящиеся нити к коконам (одна не дрожит), вскрытые коконы и волчьи следы к дуплу.
## На перевале: огонь в жаровнях, сколько ему осталось, и снег, который показывает ветер.
## В пещере: над каждой трубой свой знак и цвет; когда труба звучит, знак вспыхивает.
## В Круге Голема: знаки литейщиков на столбах (тронутые верно горят), у входа доска «знак — год».

const R := preload("res://scripts/riddles.gd")
const COCOON := preload("res://assets/custom/props/cocoon.png")
const TORN := preload("res://assets/custom/props/cocoon_done.png")
const SEE := 120.0                   # следы видны только вблизи
const THREAD := Color(0.78, 0.95, 1.0)
const Art := preload("res://scripts/burnt_art.gd")
const SNOW_NEAR := 420.0             # снег у жаровен виден отсюда
const PITCH := [0.75, 0.9, 1.12, 1.34]
const CAVE_EXIT := Vector2(1060, 3065)   # world_points.gd: «Выход из пещеры» — свет сверху и верёвка
const SIGN_COLORS := [Color(0.45, 0.75, 1.0), Color(0.5, 0.95, 0.5), Color(1.0, 0.7, 0.3), Color(0.85, 0.55, 1.0)]
## Знаки труб 5×5: круг, треугольник, квадрат, волна. Различаются и формой, не только цветом.
const SIGNS := [
	[".###.", "#...#", "#...#", "#...#", ".###."],
	["..#..", ".#.#.", ".#.#.", "#...#", "#####"],
	["#####", "#...#", "#...#", "#...#", "#####"],
	[".....", ".#..#", "#.##.", ".....", "....."]]

var game
var state := {}
var cocoons: Array = []
var t := 0.0
var fire := {}                       # жаровни: lit, wind, left, open (секунды)
var fire_got := 0.0                  # когда пришло состояние, чтобы считать секунды на месте
var glow := [0.0, 0.0, 0.0, 0.0]     # как ярко горит знак трубы (гаснет сам)
var glow_bad := [false, false, false, false]
var over := Node2D.new()             # знаки на трубах и столбах рисуются поверх самих труб и столбов
var mine = preload("res://scripts/mine_riddles_view.gd").new()   # желоба, рычаги и колокольчики шахты
var peaks = preload("res://scripts/peaks_view.gd").new()         # туры, подъёмник и карниз Седых пиков
var woods = preload("res://scripts/woods_view.gd").new()         # брёвна, медведь и светлячок Дальнего бора
var bog = preload("res://scripts/bog_view.gd").new()             # огоньки, сундуки, гать и еда Гнилых топей
var cross = preload("res://scripts/cross_view.gd").new()         # стаканы, знаки и круг Перекрёстка
var road = preload("res://scripts/tract_view.gd").new()          # кусты, обоз и улики Западного тракта
var sands = preload("res://scripts/sands_view.gd").new()         # жар, отражения и стена Стеклянных песков
var sunken = preload("res://scripts/sunken_view.gd").new()       # вода, воздух и пузыри Утонувшего города
var sky = preload("res://scripts/sky_view.gd").new()             # ветер, полёты и пустота Парящих скал
var foundry = preload("res://scripts/foundry_view.gd").new()     # струя, заслонки, прессы и голосование Литейной
var ringer = preload("res://scripts/ringer_view.gd").new()       # семь колокольчиков гильдии и колодец
var eve = preload("res://scripts/eve_view.gd").new()            # Изнанка: дома, стол и часы до удара
var names := {}                      # Круг: marks (знак на столбе), years (год знака), step, cracked
## Знаки литейщиков 5×5: молот, наковальня, колокол, ключ, звезда, колесо.
const MARK_SIGNS := [
	["#####", "#####", "..#..", "..#..", "..#.."],
	["#####", ".###.", "..#..", ".###.", "#####"],
	["..#..", ".###.", ".###.", "#####", "..#.."],
	[".##..", "#..#.", ".##..", "..###", "..#.#"],
	["..#..", "#####", ".###.", ".#.#.", "#...#"],
	[".###.", "#.#.#", "#####", "#.#.#", ".###."]]
const STONE_MARK := Color(0.82, 0.78, 0.7)


func _ready() -> void:
	z_index = -1
	over.z_index = 3
	over.draw.connect(_pipes)
	add_child(over)
	mine.game = game
	add_child(mine)
	peaks.game = game
	add_child(peaks)
	woods.game = game
	add_child(woods)
	bog.game = game
	add_child(bog)
	road.game = game
	add_child(road)
	cross.game = game
	add_child(cross)
	sands.game = game
	add_child(sands)
	sunken.game = game
	add_child(sunken)
	sky.game = game
	add_child(sky)
	foundry.game = game
	add_child(foundry)
	ringer.game = game
	add_child(ringer)
	eve.game = game
	add_child(eve)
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


## Пещера играет мелодию или кто-то ударил в трубу.
func c_echo(data: Dictionary) -> void:
	if data.has("play"):
		var notes: Array = data.play
		for k in notes.size():
			get_tree().create_timer(k * R.NOTE).timeout.connect(_sound.bind(int(notes[k]), false))
	elif data.has("hit"):
		_sound(int(data.hit), not data.get("ok", true))


func _sound(i: int, bad: bool) -> void:
	if i < 0 or i >= glow.size():
		return
	glow[i] = 1.0
	glow_bad[i] = bad
	if game.my_pos.distance_to(R.PIPES[i]) < 500.0:
		Sfx.tone(PITCH[i] * (0.7 if bad else 1.0))


func c_fire(data: Dictionary) -> void:
	fire = data
	fire_got = t


## Сколько секунд ещё осталось: огню или открытому посту.
func fire_left(key: String) -> float:
	return maxf(0.0, float(fire.get(key, 0.0)) - (t - fire_got))


func label(s: Dictionary) -> String:
	return eve.label(str(s.id), ringer.label(str(s.id), foundry.label(str(s.id), sky.label(str(s.id), sands.label(str(s.id), cross.label(str(s.id), bog.label(woods.label(peaks.label(s), s), s)))))))


func spot_visible(s: Dictionary) -> bool:
	if not woods.spot_visible(str(s.id)) or not bog.spot_visible(str(s.id)) or not road.spot_visible(str(s.id)) or not cross.spot_visible(str(s.id)) or not sands.spot_visible(str(s.id)) or not sunken.spot_visible(str(s.id)) or not sky.spot_visible(str(s.id)) or not foundry.spot_visible(str(s.id)) or not eve.spot_visible(str(s.id)):
		return false
	if str(s.id).begins_with("riddle:pillar"):
		return not names.get("cracked", false)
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
	for i in glow.size():
		glow[i] = maxf(0.0, glow[i] - delta * 2.2)
	if World.region_at(game.my_pos) in ["cave", "arena"]:
		over.queue_redraw()
	if World.region_at(game.my_pos) in ["forest", "highlands", "cave"]:
		queue_redraw()


func _draw() -> void:
	var me: Vector2 = game.my_pos
	if World.region_at(me) == "highlands" and me.distance_to(R.BRAZIERS[1]) < SNOW_NEAR + 200.0:
		_braziers(me)
	if World.region_at(me) == "cave" and me.distance_to(CAVE_EXIT) < 420.0:
		_exit_rope()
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


## Знаки, выбитые на трубах: всегда видны тускло, вспыхивают, когда труба звучит. Ошибка — красная.
func _pipes() -> void:
	if World.region_at(game.my_pos) == "arena":
		_ring()
		return
	if World.region_at(game.my_pos) != "cave" or game.my_pos.distance_to(R.PIPES[1]) > 400.0:
		return
	for i in R.PIPES.size():
		var c: Color = Color(1, 0.3, 0.25) if glow_bad[i] and glow[i] > 0.0 else SIGN_COLORS[i]
		var a: float = 0.55 + glow[i] * 0.45
		var top: Vector2 = (R.PIPES[i] + Vector2(-2.0, -13.0)).floor()
		if glow[i] > 0.0:
			over.draw_circle(top + Vector2(2.5, 2.5), 6.0 + glow[i] * 4.0, Color(c, 0.3 * glow[i]))
		for y in 5:
			for x in 5:
				if SIGNS[i][y][x] == "#":
					over.draw_rect(Rect2(top + Vector2(x, y), Vector2(1, 1)), Color(c, a))


## Столбы Круга со знаками и доска у входа. Тронутые по порядку знаки горят золотом.
func _ring() -> void:
	if names.is_empty():
		return
	var order := range(R.PILLARS.size())
	order.sort_custom(func(a, b): return int(names.years[names.marks[a]]) < int(names.years[names.marks[b]]))
	var done: Array = order.slice(0, int(names.get("step", 0)))
	for i in R.PILLARS.size():
		var hot: bool = names.get("cracked", false) or i in done
		var top: Vector2 = (R.PILLARS[i] + Vector2(-2, -22)).floor()
		if hot:
			over.draw_circle(top + Vector2(2.5, 2.5), 7.0 + sin(t * 4.0 + i) * 1.0, Color(1, 0.8, 0.35, 0.25))
		_sign(MARK_SIGNS[int(names.marks[i])], top, Color(1, 0.85, 0.4) if hot else STONE_MARK)
	if game.my_pos.distance_to(R.BOARD) < 90.0:
		_plaque()


## Доска литейщиков: знак и год, шесть строк, на тёмной подложке над доской.
func _plaque() -> void:
	var font := ThemeDB.fallback_font
	var box := Rect2(R.BOARD + Vector2(-62, -66), Vector2(44, 62))   # слева от доски: не закрывает столбы
	over.draw_rect(box, Color(0.08, 0.07, 0.06, 0.88))
	over.draw_rect(box, Color(0.75, 0.6, 0.35, 0.9), false, 1.0)
	for k in R.MARKS.size():
		var at := box.position + Vector2(4, 5 + k * 9)
		_sign(MARK_SIGNS[k], at, STONE_MARK)
		over.draw_string(font, at + Vector2(9, 6), str(names.years[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.88, 0.6))


func _sign(rows: Array, top: Vector2, c: Color) -> void:
	for y in 5:
		for x in 5:
			if rows[y][x] == "#":
				over.draw_rect(Rect2(top + Vector2(x, y), Vector2(1, 1)), c)


## Выход из пещеры: дыра в своде, на пол падает свет, сверху свисает верёвка с узлами.
func _exit_rope() -> void:
	var at := CAVE_EXIT.floor()
	for k in 4:                                             # пятно света: от широкого бледного к яркому
		var r := 20.0 - k * 4.0
		draw_set_transform(at, 0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, r, Color(1, 0.93, 0.7, 0.08 + k * 0.05))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for k in 6:                                             # столб света сверху, к полу гуще
		draw_rect(Rect2(at + Vector2(-9 + k, -70 + k * 10), Vector2(18 - k * 2, 10)), Color(1, 0.95, 0.75, 0.03 + k * 0.012))
	var sway := sin(t * 1.3) * 1.5
	for y in range(-70, -2):
		var x := roundf(sway * (y + 70) / 68.0)
		draw_rect(Rect2(at + Vector2(x, y), Vector2(1, 1)), Color(0.55, 0.42, 0.25))
		if (y + 70) % 9 == 8:
			draw_rect(Rect2(at + Vector2(x - 1, y), Vector2(3, 2)), Color(0.42, 0.3, 0.17))
	draw_rect(Rect2(at + Vector2(roundf(sway) - 2, -3), Vector2(5, 2)), Color(0.42, 0.3, 0.17))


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
				draw_string_outline(font, R.BRAZIERS[i] + Vector2(-8, -34), s, HORIZONTAL_ALIGNMENT_CENTER, 16, 10, 3, Color(0, 0, 0, 0.8))
				draw_string(font, R.BRAZIERS[i] + Vector2(-8, -34), s, HORIZONTAL_ALIGNMENT_CENTER, 16, 10, Color(1, 0.8, 0.4) if left > 8.0 else Color(1, 0.4, 0.3))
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
