extends Node2D
## Экран Гнилых топей: огоньки и их отражение, сундуки, доски и настил, Лука, еда для Матки и удача героя.
## Правила — bog_host.gd.

const B := preload("res://scripts/bog.gd")
const Swamp := preload("res://scripts/swamp.gd")
const FolkView := preload("res://scripts/folk_view.gd")
const LIGHT := preload("res://assets/custom/props/bog_light.png")
const CHEST := preload("res://assets/custom/props/bog_chest.png")
const PLANK := preload("res://assets/custom/props/bog_plank.png")
const TALL := preload("res://assets/custom/props/bog_gat_tall.png")
const WIDE := preload("res://assets/custom/props/bog_gat_wide.png")
const FOOD := preload("res://assets/custom/props/bog_food.png")
const FONT := preload("res://assets/fonts/silver_ui.tres")
const STEP := 10.0                   # шаг между досками настила
const GLOW := Color(0.72, 1.0, 0.55)

var game
var state := {}
var chests: Array = []
var luka: Node2D
var home: Node2D
var over := Node2D.new()
var spite := false                   # следующий удар героя — «назло»
var spite_t := 0.0
var drink := {}                      # Матка пьёт удачу: id -> сколько секунд осталось
var t := 0.0


func _ready() -> void:
	over.z_index = 4
	over.draw.connect(_over)
	add_child(over)
	for at in B.CHESTS:
		var s := Sprite2D.new()
		s.texture = CHEST
		s.hframes = 6
		s.position = at
		s.offset = Vector2(0, -12)
		game.entities.add_child(s)
		chests.append(s)
	luka = _folk(B.LUKA)
	home = _folk(B.HOME)
	_show()


func _folk(at: Vector2) -> Node2D:
	var v := FolkView.new()
	v.folk = "luka"
	v.pname = "Лука"
	v.role = "дозорный"
	v.position = at
	v.flip = at == B.LUKA
	game.entities.add_child(v)
	return v


func c_state(data: Dictionary) -> void:
	if int(data.open) >= 0 and int(state.get("open", -1)) < 0 and _here():
		Sfx.play("hit_stone", -8.0, 1.2, false)
	state = data
	Swamp.laid = int(data.laid)
	Swamp.back = bool(data.back)
	_show()


func luck(on: bool) -> void:
	spite = on
	spite_t = t
	if on:
		game.client_combat.float_text(game.my_pos + Vector2(0, -52), "Слабый удар", Color(0.72, 0.78, 0.62))


func drinks(data: Array) -> void:
	drink[int(data[0])] = float(data[1])


func _here() -> bool:
	return Swamp.in_swamp(game.my_pos)


func _saved() -> bool:
	return Swamp.SAVED in game.me.get("firsts", [])


func _show() -> void:
	var order: Array = state.get("order", [0, 1, 2])
	for i in chests.size():
		chests[i].frame = int(order[i]) * 2 + int(i == int(state.get("open", -1)))
	luka.visible = not _saved()
	home.visible = _saved()


func spot_visible(id: String) -> bool:
	var i := int(id.get_slice(":", 2))
	match id.get_slice(":", 1):
		"wisp":
			return int(state.get("right", -1)) >= 0
		"bogchest":
			return int(state.get("open", -1)) < 0
		"plank":
			return state.get("lying", [])[i] and int(state.get("laid", 0)) < Swamp.PLANKS if i < state.get("lying", []).size() else false
		"bank":
			return int(state.get("laid", 0)) < Swamp.PLANKS
		"luka":
			return not _saved()
		"lukahome":
			return _saved()
		"food":
			return int(state.get("want", -1)) >= 0
	return true


func label(text: String, s: Dictionary) -> String:
	if str(s.id) == "riddle:bank" and game.my_id not in state.get("carry", []):
		return "Брошенная гать · %d из %d" % [int(state.get("laid", 0)), Swamp.PLANKS]
	return text


func _process(delta: float) -> void:
	t += delta
	for id in drink.keys():
		drink[id] -= delta
		if drink[id] <= 0.0:
			drink.erase(id)
	if not _here():
		return
	if int(t * 2.0) != int((t - delta) * 2.0):
		_show()
	queue_redraw()
	over.queue_redraw()


func _draw() -> void:
	if not _here():
		return
	_way(Swamp.GAT, int(state.get("laid", 0)) / float(Swamp.PLANKS))
	if state.get("back", false):
		_way(Swamp.GAT_BACK, 1.0)
	var lying: Array = state.get("lying", [])
	for i in lying.size():
		if lying[i] and int(state.get("laid", 0)) < Swamp.PLANKS:
			draw_texture(PLANK, B.PLANKS[i] - Vector2(15, 9))
	for i in B.FOODS.size():
		_cell(self, FOOD, 3, i, B.FOODS[i] - Vector2(10, 16))


## Настил: доски поперёк хода, ровно до того места, докуда их хватило.
func _way(line: Array, part: float) -> void:
	var a: Vector2 = line[0]
	var b: Vector2 = line[1]
	var tall := absf(b.x - a.x) > absf(b.y - a.y)
	for k in int(a.distance_to(b) * part / STEP) + int(part > 0.0):
		var at := a.move_toward(b, k * STEP).round()
		_cell(self, TALL if tall else WIDE, 3, k % 3, at - (Vector2(6, 15) if tall else Vector2(15, 6)))


func _cell(on: CanvasItem, tex: Texture2D, cols: int, i: int, at: Vector2, tint := Color.WHITE) -> void:
	var size := Vector2(tex.get_width() / cols, tex.get_height())
	on.draw_texture_rect_region(tex, Rect2(at.round(), size), Rect2(Vector2(i * size.x, 0), size), tint)


func _over() -> void:
	if not _here():
		return
	if int(state.get("right", -1)) >= 0:
		for i in B.ANGLES.size():
			_light(i)
	for pid in state.get("carry", []):
		var at := _hero(int(pid))
		if at != Vector2.INF:
			over.draw_texture(PLANK, (at + Vector2(-15, -72)).round())
	_asks()
	if spite:
		_spite()
	for id in drink:
		var v = game.enemy_views.get(id)
		if v != null:                                        # кольцо вокруг Матки: сейчас она пьёт удачу
			var k: float = clampf(drink[id] / 6.0, 0.0, 1.0)
			preload("res://scripts/danger.gd").ticks(over, v.position + Vector2(0, -18), 58.0, Color(0.55, 0.95, 0.4, 0.85), -PI / 2.0, TAU * k)


## Огонёк над водой. Под верным видно его же отражение, под ложными вода чёрная.
func _light(i: int) -> void:
	var at: Vector2 = B.light(i) + Vector2(roundf(sin(t * 0.9 + i * 2.1) * 3.0), roundf(sin(t * 1.7 + i) * 2.0))
	over.draw_circle(at + Vector2(0, -12), 15.0, Color(GLOW, 0.10))
	over.draw_circle(at + Vector2(0, -12), 9.0, Color(GLOW, 0.14))
	_cell(over, LIGHT, 8, int(t * 8.0 + i * 3) % 8, at + Vector2(-8, -24))
	if i == int(state.right):
		over.draw_set_transform(at + Vector2(0, 14), 0.0, Vector2(1, -0.8))
		_cell(over, LIGHT, 8, int(t * 8.0 + i * 3) % 8, Vector2(-8, -20), Color(0.8, 1.0, 0.8, 0.42 + 0.10 * sin(t * 3.0)))
		over.draw_set_transform(Vector2.ZERO)


## Пузырь над Маткой: какую еду она просит.
func _asks() -> void:
	var want := int(state.get("want", -1))
	var v = game.enemy_views.get(int(state.get("boss", -1)))
	if want < 0 or v == null:
		return
	var at: Vector2 = (v.position + Vector2(-13, -112 + sin(t * 3.0) * 2.0)).round()
	over.draw_rect(Rect2(at, Vector2(26, 26)), Color("1b1822"))
	over.draw_rect(Rect2(at + Vector2(1, 1), Vector2(24, 24)), Color("e6d3a8"))
	over.draw_colored_polygon(PackedVector2Array([at + Vector2(9, 25), at + Vector2(17, 25), at + Vector2(13, 31)]), Color("e6d3a8"))
	_cell(over, FOOD, 3, want, at + Vector2(3, 3))


## Над героем: следующий удар выйдет сильным. Значок и подпись держатся до удара.
func _spite() -> void:
	var at: Vector2 = (game.my_pos + Vector2(0, -80 + sin(t * 4.0))).round()
	var rim := Color("1b1822")
	for grow in [1.0, 0.0]:                                  # молния: контур, потом сама
		for r in [Rect2(-22, -8, 4, 5), Rect2(-24, -4, 7, 3), Rect2(-22, -2, 3, 6)]:
			over.draw_rect(Rect2(at + r.position, r.size).grow(grow), rim if grow > 0.0 else Color("ffd98a"))
	var font: Font = FONT
	over.draw_string_outline(font, at + Vector2(-13, 4), "Назло", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, rim)
	over.draw_string(font, at + Vector2(-13, 4), "Назло", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ffd98a"))


func _hero(pid: int) -> Vector2:
	if pid == game.my_id:
		return game.my_pos
	var v = game.player_views.get(pid)
	return v.position if v is Node2D else Vector2.INF
