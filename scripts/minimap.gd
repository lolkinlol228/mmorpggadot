extends Control
## Мини-карта: уменьшенная земля, город, игроки (свой — золотой), враги (красные), босс.
## В шахте карта показывает только шахту; снаружи шахта отмечена значком у ворот.

const Sites := preload("res://scripts/adventure_sites.gd")
const GROUND := preload("res://assets/custom/world/ground.png")
const Kit := preload("res://scripts/ui_kit.gd")
const MINE_FLOOR := preload("res://assets/custom/world/mine_floor.png")

var game
var acc := 0.0
var _frame: StyleBox


func _ready() -> void:
	custom_minimum_size = Vector2(132, 90)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame = Kit.box("panel", 0)


func _process(delta: float) -> void:
	acc += delta
	if acc > 0.1:
		acc = 0.0
		queue_redraw()


## Карта шахты, пока герой внутри.
func in_mine() -> bool:
	return game != null and Sites.MINE.has_point(game.my_pos)


func _to_map(p: Vector2, inner: Rect2) -> Vector2:
	if in_mine():
		return inner.position + (p - Sites.MINE.position) / Sites.MINE.size * inner.size
	return inner.position + p / World.size * inner.size


## Точка видна на текущей карте: в шахте — только то, что в шахте, снаружи — только поверхность.
func _shown(p: Vector2) -> bool:
	return Sites.MINE.has_point(p) == in_mine()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(_frame, r)
	var inner := r.grow(-5)
	if in_mine():
		draw_texture_rect(MINE_FLOOR, inner, false, Color(1.2, 1.2, 1.3))
		_draw_units(inner)
		return
	draw_texture_rect(GROUND, inner, false, Color(0.85, 0.85, 0.9))
	var cave := Sites.CAVE
	draw_rect(Rect2(_to_map(cave.position, inner), cave.size / World.size * inner.size), Color(0.72, 0.49, 0.82), false, 1.0)
	var town := World.town
	draw_rect(Rect2(_to_map(town.position, inner), town.size / World.size * inner.size), Color(0.95, 0.78, 0.42, 0.8), false, 1.0)
	if game == null:
		return
	var caches := Rules.Gifts.has_flag(game.me, "see_caches")
	var ores := Rules.Gifts.has_flag(game.me, "see_ore")
	if caches or ores:
		for source in Sites.SOURCES:
			if (source[0] == "chest" and caches) or (source[0] == "ore" and ores):
				draw_circle(_to_map(source[2], inner), 2.3, Color.GOLD if source[0] == "chest" else Color.SKY_BLUE)
	if World.mine_open:                                          # вход в шахту — бирюзовый ромб у ворот
		var g := _to_map(Sites.MINE_GATE, inner)
		draw_colored_polygon(PackedVector2Array([g + Vector2(0, -4), g + Vector2(4, 0), g + Vector2(0, 4), g + Vector2(-4, 0)]), Color.BLACK)
		draw_colored_polygon(PackedVector2Array([g + Vector2(0, -3), g + Vector2(3, 0), g + Vector2(0, 3), g + Vector2(-3, 0)]), Color.AQUAMARINE)
	_draw_units(inner)


func _draw_units(inner: Rect2) -> void:
	for ev in game.enemy_views.values():
		if not _shown(ev.position):
			continue
		var p := _to_map(ev.position, inner)
		if ev.kind in ["golem", "warden"]:
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), Color(1, 0.3, 0.2))
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), Color.BLACK, false, 1.0)
		else:
			draw_rect(Rect2(p, Vector2(1, 1)), Color(0.95, 0.3, 0.3))
	for pid in game.player_views:
		if pid == game.my_id or not _shown(game.player_views[pid].position):
			continue
		draw_rect(Rect2(_to_map(game.player_views[pid].position, inner) - Vector2.ONE, Vector2(3, 3)), Color(0.4, 0.75, 1.0))
	var me := _to_map(game.my_pos, inner)
	draw_rect(Rect2(me - Vector2(2, 2), Vector2(5, 5)), Color.BLACK)
	draw_rect(Rect2(me - Vector2(1, 1), Vector2(3, 3)), Color(1, 0.85, 0.3))
