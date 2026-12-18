extends Node2D
## Экран загадок шахты: желоба с водой (мокрая полоса на стенке — сколько её было), рычаги со стрелкой,
## куда они гонят воду, и пять колокольчиков. Звонкий при ударе вспыхивает и качается, немой — нет.

const M := preload("res://scripts/mine_riddles.gd")
const WATER := Color(0.25, 0.5, 0.7, 0.85)
const STONE := Color(0.32, 0.3, 0.34)
const DARK := Color(0.12, 0.11, 0.13)
const WET := Color(0.2, 0.3, 0.38)

var game
var water := {}                     # от хоста: water (уровни), flows (рычаг -> из какого желоба в какой)
var swing := [0.0, 0.0, 0.0, 0.0, 0.0]
var dull := [false, false, false, false, false]
var t := 0.0


func ring(data: Dictionary) -> void:
	var i := int(data.get("i", -1))
	if i < 0 or i >= swing.size():
		return
	swing[i] = 1.0
	dull[i] = bool(data.get("mute", false))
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
	draw_rect(box.grow(2), STONE)
	draw_rect(box, DARK)
	draw_rect(Rect2(box.position, Vector2(box.size.x, 3)), WET)                 # мокрая полоса: вода тут бывала
	var depth := box.size.y * level / 2.0
	if level > 0:
		var top := box.end.y - depth
		draw_rect(Rect2(Vector2(box.position.x, top), Vector2(box.size.x, depth)), WATER)
		for k in 3:                                                           # блики, бегут по воде
			var x := box.position.x + fposmod(t * 9.0 + k * 9.0, box.size.x - 4.0)
			draw_rect(Rect2(Vector2(x, top + 2 + k * 5), Vector2(3, 1)), Color(0.7, 0.85, 1.0, 0.6))
	for k in 2:                                                               # риски уровней на стенке
		var y := box.end.y - box.size.y * (k + 1) / 2.0
		draw_rect(Rect2(Vector2(box.end.x + 2, y), Vector2(3, 1)), Color(0.85, 0.8, 0.6))
	if cash:
		draw_rect(Rect2(Vector2(box.position.x - 2, box.position.y - 6), Vector2(box.size.x + 4, 2)), Color(1, 0.85, 0.4, 0.7))


## Рычаг: столбик, ручка наклонена туда, куда он гонит воду, над ним стрелка «из желоба — в желоб».
func _lever(at: Vector2, flow: Array) -> void:
	var p := at.floor()
	draw_rect(Rect2(p + Vector2(-4, -2), Vector2(9, 4)), STONE)
	draw_rect(Rect2(p + Vector2(-1, -10), Vector2(3, 9)), Color(0.45, 0.33, 0.2))
	if flow.size() < 2:
		return
	var dir := signf(M.CHANNELS[flow[1]].x - M.CHANNELS[flow[0]].x)
	if absi(int(flow[1]) - int(flow[0])) > 1:                                  # с края на край стрелка идёт в обход
		dir = -dir
	for k in 5:
		draw_rect(Rect2(p + Vector2(dir * k, -10 - k), Vector2(2, 2)), Color(0.55, 0.55, 0.6))
	draw_rect(Rect2(p + Vector2(dir * 5 - 1, -17), Vector2(4, 3)), Color(0.8, 0.2, 0.15))
	var from: Vector2 = M.CHANNELS[flow[0]] + Vector2(0, M.CHANNEL.y / 2.0 + 6)
	var to: Vector2 = M.CHANNELS[flow[1]] + Vector2(0, M.CHANNEL.y / 2.0 + 6)
	var mid := Vector2(p.x, from.y + 4)
	draw_line(from, mid, Color(0.4, 0.65, 0.9, 0.55), 1.0)
	draw_line(mid, to, Color(0.4, 0.65, 0.9, 0.55), 1.0)
	draw_rect(Rect2(to - Vector2(1, 1), Vector2(3, 3)), Color(0.5, 0.8, 1.0, 0.8))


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
	var p := at.floor()
	draw_rect(Rect2(p + Vector2(-1, -22), Vector2(2, 22)), Color(0.4, 0.3, 0.2))
	draw_rect(Rect2(p + Vector2(-1, -22), Vector2(7, 2)), Color(0.4, 0.3, 0.2))
	var tilt: float = sin(t * 14.0) * 3.0 * float(swing[i])
	var b := (p + Vector2(5 + tilt, -19)).floor()
	var c := Color(0.75, 0.6, 0.3)
	if swing[i] > 0.0 and not dull[i]:
		c = c.lerp(Color(1, 0.95, 0.6), swing[i])
		draw_circle(b + Vector2(0, 4), 6.0 + swing[i] * 4.0, Color(1, 0.9, 0.5, 0.25 * swing[i]))
	draw_rect(Rect2(b + Vector2(-1, 0), Vector2(3, 2)), c)
	draw_rect(Rect2(b + Vector2(-2, 2), Vector2(5, 3)), c)
	draw_rect(Rect2(b + Vector2(-3, 5), Vector2(7, 1)), c.darkened(0.3))
	draw_rect(Rect2(b + Vector2(0, 6), Vector2(1, 1)), Color(0.3, 0.25, 0.2))
