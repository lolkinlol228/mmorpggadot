extends Node2D
## Экран загадок шахты: желоба с водой (мокрая полоса на стенке — сколько её было), рычаги со стрелкой,
## куда они гонят воду, и пять колокольчиков. Звонкий при ударе вспыхивает и качается, немой — нет.

const M := preload("res://scripts/mine_riddles.gd")
const TROUGH := preload("res://assets/custom/props/mine_trough.png")
const LEVERS := preload("res://assets/custom/props/mine_levers.png")
const POST := preload("res://assets/custom/props/bell_post.png")
const BELLS := preload("res://assets/custom/props/mine_bells.png")
var game
var water := {}                     # от хоста: water (уровни), flows (рычаг -> из какого желоба в какой)
var swing := [0.0, 0.0, 0.0, 0.0, 0.0]
var dull := [false, false, false, false, false]
var t := 0.0


func ring(data: Dictionary) -> void:
	var i := int(data.get("i", -1))
	if i < 0 or i >= swing.size():
		return
	dull[i] = bool(data.get("mute", false))
	swing[i] = 0.0 if dull[i] else 1.0
	if game.my_pos.distance_to(M.BELLS[i]) < 500.0:
		if dull[i]:
			Sfx.play("hit_stone", -8.0, 0.6, false)
		else:
			Sfx.tone(1.6)


func _process(delta: float) -> void:
	t += delta
	for i in swing.size():
		swing[i] = maxf(0.0, swing[i] - delta * 0.8)
	if World.region_at(game.my_pos) == "mine":
		queue_redraw()


func _draw() -> void:
	if World.region_at(game.my_pos) != "mine":
		return
	if game.my_pos.distance_to(M.Story.SEVERIN) < 360.0:
		_scratches(M.Story.SEVERIN)
	if game.my_pos.distance_to(M.CHANNELS[1]) > 520.0:
		return
	var levels: Array = water.get("water", M.START)
	for i in M.CHANNELS.size():
		_channel(M.CHANNELS[i], int(levels[i]), i == 1)
	var flows: Array = water.get("flows", [])
	for i in M.LEVERS.size():
		_lever(M.LEVERS[i], flows[i] if i < flows.size() else [])
	for i in M.BELLS.size():
		_bell(M.BELLS[i], i)


## Желоб: каменный край, дно, вода по уровню и мокрая полоса там, где вода стояла выше.
func _channel(c: Vector2, level: int, cash: bool) -> void:
	var box := Rect2(c - M.CHANNEL / 2.0, M.CHANNEL).abs()
	draw_texture(TROUGH, c - Vector2(17, 41))
	var depth := box.size.y * level / 2.0
	if level > 0:
		var top := box.end.y - depth
		var start := Vector2(box.position.x, top)
		draw_rect(Rect2(start, Vector2(22, depth)), Color("25435b"))
		draw_rect(Rect2(start + Vector2(2, 1), Vector2(19, depth - 2)), Color("30688b"))
		draw_rect(Rect2(start, Vector2(22, 1)), Color("85dbe2"))
		for k in level * 4:
			var x := floorf(fposmod(t * 7.0 + k * 9.0, 14.0))
			draw_rect(Rect2(start + Vector2(2 + x, 3 + k * 8), Vector2(3 + k % 3, 1)), Color("5198b1"))
	if cash:
		draw_rect(Rect2(c + Vector2(-6, -39), Vector2(12, 2)), Color("cf8e40"))
		draw_rect(Rect2(c + Vector2(-2, -40), Vector2(4, 3)), Color("ffe59a"))


## Рычаг: столбик, ручка наклонена туда, куда он гонит воду, над ним стрелка «из желоба — в желоб».
func _lever(at: Vector2, flow: Array) -> void:
	var p := at.floor()
	var dir := 0
	if flow.size() >= 2:
		dir = signi(int(M.CHANNELS[flow[1]].x - M.CHANNELS[flow[0]].x))
	draw_texture_rect_region(LEVERS, Rect2(p - Vector2(11, 21), Vector2(22, 24)), Rect2((dir + 1) * 22, 0, 22, 24))
	if dir == 0:
		return
	# У каждого рычага своя схема трёх желобов. Точка у истока, остриё у приёмника.
	var origin := p + Vector2(-10, -30)
	draw_rect(Rect2(origin - Vector2(6, 4), Vector2(33, 9)), Color("171720"), true)
	for slot in 3:
		var mark := origin + Vector2(slot * 10, 0)
		draw_rect(Rect2(mark - Vector2(2, 2), Vector2(5, 5)), Color("635f69"))
		draw_rect(Rect2(mark - Vector2(1, 1), Vector2(3, 3)), Color("2c2935"))
	var source := origin + Vector2(int(flow[0]) * 10, 0)
	var target := origin + Vector2(int(flow[1]) * 10, 0)
	draw_rect(Rect2(Vector2(minf(source.x, target.x), origin.y), Vector2(absf(target.x - source.x), 1)), Color("78c6e3"))
	draw_rect(Rect2(source - Vector2.ONE, Vector2(3, 3)), Color("78c6e3"))
	for k in 4:
		draw_rect(Rect2(target + Vector2(-k * dir, -k), Vector2(1, 1 + k * 2)), Color("ffe6a6"))


## Надпись Северина: три неровные процарапанные строки на стене и подпись крупной буквой.
func _scratches(at: Vector2) -> void:
	var base := (at + Vector2(-4, -30)).floor()
	var c := Color(0.9, 0.86, 0.74, 0.95)
	for row in 3:
		var x := 0
		var k := 0
		while x < 28 - row * 5:
			var w := 2 + (k * 7 + row * 3) % 4                  # «слова» разной длины
			var dy := 1 if (k + row) % 3 == 0 else 0
			draw_rect(Rect2(base + Vector2(x, row * 5 + dy), Vector2(w, 1)), c)
			x += w + 2
			k += 1
	var s := base + Vector2(24, 13)                             # «С» в подписи
	draw_rect(Rect2(s, Vector2(4, 1)), c)
	draw_rect(Rect2(s + Vector2(0, 1), Vector2(1, 3)), c)
	draw_rect(Rect2(s + Vector2(0, 4), Vector2(4, 1)), c)


## Колокольчик на столбике. После удара качается; звонкий вспыхивает золотом, немой остаётся тусклым.
func _bell(at: Vector2, i: int) -> void:
	var strength := float(swing[i])
	var elapsed := (1.0 - strength) / 0.8
	var tilt := roundi(sin(elapsed * 14.0) * 3.4 * strength)
	var flash := 16 if strength > 0.78 else 0
	draw_texture(POST, at - Vector2(9, 29))
	var dst := Rect2(at - Vector2(7, 19), Vector2(24, 16))
	draw_texture_rect_region(BELLS, dst, Rect2((3 + tilt) * 24, flash, 24, 16))
