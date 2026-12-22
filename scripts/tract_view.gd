extends Node2D
## Экран Западного тракта: кусты с засадой, обоз с лошадью, улики, трое в Броде и метки боя с Атаманом.
## Правила — tract_host.gd.

const C := preload("res://scripts/caravan.gd")
const Tract := preload("res://scripts/tract.gd")
const FolkView := preload("res://scripts/folk_view.gd")
const Danger := preload("res://scripts/danger.gd")
const BUSH := preload("res://assets/custom/props/bush.png")
const CLUES := preload("res://assets/custom/props/road_clues.png")
const HORSE := preload("res://assets/custom/props/cart_horse.png")
const WAGON := preload("res://assets/custom/props/wagon_left.png")
const RUSH := preload("res://assets/custom/props/wagon_open.png")
const SHADOW := preload("res://assets/custom/props/wagon_left_shadow.png")
const PURSE := preload("res://assets/custom/redesign/items/ataman_coin.png")
const FONT := preload("res://assets/fonts/silver_ui.tres")
const RED := Color(1.0, 0.45, 0.35)

var game
var state := {}
var bushes: Array = []
var folk: Array = []
var convoy := Node2D.new()
var horse := Sprite2D.new()
var over := Node2D.new()
var at := C.CONVOY[0]                # где обоз на экране: плавно догоняет хоста
var rush := {}                       # from, way, wait, t
var rusher := Sprite2D.new()
var mark := []                       # pid, сколько осталось
var duel := []                       # eid, pid, сколько осталось, сколько всего
var t := 0.0


func _ready() -> void:
	over.z_index = 4
	over.draw.connect(_over)
	add_child(over)
	for b in C.BUSHES:
		var s := Sprite2D.new()
		s.texture = BUSH
		s.offset = Vector2(0, -BUSH.get_height() * 0.5 + 3)
		s.position = b
		game.entities.add_child(s)
		bushes.append(s)
	for i in C.TOWN.size():
		var v := FolkView.new()
		v.folk = C.FOLK[i]
		v.pname = C.NAMES[i]
		v.role = C.ROLES[i]
		v.position = C.TOWN[i]
		game.entities.add_child(v)
		folk.append(v)
	var sh := Sprite2D.new()
	sh.texture = SHADOW
	sh.centered = false
	sh.offset = Vector2(-WAGON.get_width() / 2.0, -SHADOW.get_height() + 6)
	sh.show_behind_parent = true
	convoy.add_child(sh)
	horse.texture = HORSE
	horse.hframes = 9
	horse.position = Vector2(-66, -20)
	convoy.add_child(horse)
	var w := Sprite2D.new()
	w.texture = WAGON
	w.centered = false
	w.offset = Vector2(-WAGON.get_width() / 2.0, -WAGON.get_height() + 6)
	w.name = "Wagon"
	convoy.add_child(w)
	convoy.position = at
	game.entities.add_child(convoy)
	rusher.texture = RUSH
	rusher.offset = Vector2(0, -26)
	rusher.visible = false
	game.entities.add_child(rusher)


func c_state(data: Dictionary) -> void:
	state = data
	c_cart(data.cart)
	queue_redraw()


func c_cart(data: Dictionary) -> void:
	if data.is_empty() or state.get("cart", {}).is_empty():
		at = data.get("at", C.CONVOY[0])
		convoy.position = at
	state.cart = data


func c_rush(data: Array) -> void:
	rush = {"from": data[0], "way": float(data[1]), "wait": float(data[2]) - 0.2, "t": 0.0}


func c_mark(data: Array) -> void:
	mark = [int(data[0]), float(data[1])]


func c_duel(data: Array) -> void:
	duel = [int(data[0]), int(data[1]), float(data[2]), float(data[2])]


func _solved() -> bool:
	return "secret:wagon" in game.me.get("firsts", [])


func spot_visible(id: String) -> bool:
	match id.get_slice(":", 1):
		"convoy":
			return state.get("cart", {}).is_empty()
		"clue":
			return not _solved()
		"accuse":
			return not _solved() and state.get("found", []).size() >= C.CLUES.size()
	return true


func _process(delta: float) -> void:
	t += delta
	_rushing(delta)
	if not mark.is_empty():
		mark[1] -= delta
		if mark[1] <= 0.0:
			mark = []
	if not duel.is_empty():
		duel[2] -= delta
		if duel[2] <= 0.0 or not game.enemy_views.has(duel[0]):
			duel = []
	if not Tract.inside(game.my_pos):
		return
	var c: Dictionary = state.get("cart", {})
	var go: bool = c.get("go", false)
	at = at.move_toward(c.get("at", C.CONVOY[0]), 90.0 * delta)
	convoy.position = at.round()
	horse.frame = 1 + int(t * 9.0) % 8 if go else 0
	convoy.get_node("Wagon").position.y = -float(int(t * 6.0) % 2) if go else 0.0
	var ready: Array = state.get("bush", [])
	for i in bushes.size():                                  # сидят в кусте: он вздрагивает рывками, ветра для этого не нужно
		var near: float = game.my_pos.distance_to(C.BUSHES[i])
		var beat := fmod(t + i * 0.7, 1.7)
		var on: bool = i < ready.size() and ready[i] and near < 260.0 and beat < 0.42
		bushes[i].offset.x = roundf(sin(beat * 44.0) * 1.6) if on else 0.0
	queue_redraw()
	over.queue_redraw()


func _rushing(delta: float) -> void:
	if rush.is_empty():
		return
	rush.t += delta
	var k: float = (rush.t - rush.wait) / 0.55
	rusher.visible = k >= 0.0 and k <= 1.0
	rusher.flip_h = rush.way < 0.0
	rusher.position = (rush.from + Vector2(rush.way * Tract.PASS.size.x * k, 6.0 + float(int(t * 14.0) % 2))).round()
	if k > 1.0:
		rush = {}


func _draw() -> void:
	if not Tract.inside(game.my_pos) or _solved():
		return
	var size := Vector2(CLUES.get_width() / 5.0, CLUES.get_height())
	for i in C.CLUES.size():
		var seen: bool = i in state.get("found", [])
		draw_texture_rect_region(CLUES, Rect2((C.CLUES[i] - size * 0.5).round(), size), Rect2(i * size.x, 0, size.x, size.y), Color(1, 1, 1, 0.55) if seen else Color.WHITE)


func _over() -> void:
	if not Tract.inside(game.my_pos):
		return
	var ready: Array = state.get("bush", [])
	for i in ready.size():                                   # из куста торчит край красного платка и слетает лист
		if ready[i] and game.my_pos.distance_to(C.BUSHES[i]) < 260.0:
			var b: Vector2 = C.BUSHES[i] + Vector2(6, -11)
			over.draw_rect(Rect2(b, Vector2(4, 2)), Color("c23f41"))
			over.draw_rect(Rect2(b + Vector2(1, 2), Vector2(2, 1)), Color("7a2c34"))
			var beat := fmod(t + i * 0.7, 1.7)
			if beat < 0.8:
				over.draw_rect(Rect2((b + Vector2(-8 + beat * 14.0, -8 + beat * 16.0)).round(), Vector2(2, 1)), Color("8fae58"))
	var c: Dictionary = state.get("cart", {})
	if not c.is_empty():
		var top := (at + Vector2(-24, -78)).round()
		var k := clampf(float(c.cargo) / 100.0, 0.0, 1.0)
		over.draw_rect(Rect2(top, Vector2(48, 6)), Color("1b1822"))
		over.draw_rect(Rect2(top + Vector2(1, 1), Vector2(46.0 * k, 4)), Color("e0b050") if k > 0.4 else RED)
		_word("Груз %d%%" % ceili(k * 100.0), top + Vector2(6, -3), Color("ffe0a0"))
	if not mark.is_empty():
		var h := _hero(mark[0])
		if h != Vector2.INF:
			over.draw_texture_rect(PURSE, Rect2((h + Vector2(-10, -84 + sin(t * 6.0) * 2.0)).round(), Vector2(20, 20)), false)
			_word("Цель", h + Vector2(-11, -86), RED)
	if not duel.is_empty():
		var k: float = clampf(duel[2] / duel[3], 0.0, 1.0)
		var h := _hero(duel[1])
		if h != Vector2.INF:
			Danger.ticks(over, h + Vector2(0, -4), 24.0, Color(1.0, 0.82, 0.4, 0.9), -PI / 2.0, TAU * k)
			_word("Поединок", h + Vector2(-22, -80), Color("ffd98a"))
		var v = game.enemy_views.get(duel[0])
		if v != null:
			Danger.ticks(over, v.position + Vector2(0, -4), 40.0, Color(1.0, 0.82, 0.4, 0.9), -PI / 2.0, TAU * k)


func _word(text: String, where: Vector2, ink: Color) -> void:
	over.draw_string_outline(FONT, where.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color("1b1822"))
	over.draw_string(FONT, where.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)


func _hero(pid: int) -> Vector2:
	if pid == game.my_id:
		return game.my_pos
	var v = game.player_views.get(pid)
	return v.position if v is Node2D else Vector2.INF
