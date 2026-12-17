extends Control
## Мини-карта текущей локации: её земля, выходы (золотые стрелки), игроки (свой — золотой),
## враги (красные), босс. Вход в шахту — бирюзовый ромб у ворот на Пристани.

const Sites := preload("res://scripts/adventure_sites.gd")
const Kit := preload("res://scripts/ui_kit.gd")
const Journey := preload("res://scripts/journey.gd")
const MINE_FLOOR := preload("res://assets/custom/world/mine_floor.png")
const DIR := "res://assets/custom/world/regions/"
var _tex := {}

var game
var acc := 0.0
var _frame: StyleBox


func _ready() -> void:
	custom_minimum_size = Vector2(132, 90)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_frame = Kit.box("panel", 0)


func _process(delta: float) -> void:
	acc += delta
	if acc > 0.1:
		acc = 0.0
		queue_redraw()


func region() -> String:
	return World.region_at(game.my_pos) if game != null else "town"


func _to_map(p: Vector2, inner: Rect2) -> Vector2:
	var r: Rect2 = World.region_rect(game.my_pos) if game != null else World.regions.town.rect
	return inner.position + (p - r.position) / r.size * inner.size


## Точка видна на карте, если она в той же локации, что и герой.
func _shown(p: Vector2) -> bool:
	return World.region_at(p) == region()


func _ground(id: String) -> Texture2D:
	if id == "mine":
		return MINE_FLOOR
	if not _tex.has(id):
		_tex[id] = load(DIR + id + ".png") if id != "" else null
	return _tex[id]


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(_frame, r)
	var inner := r.grow(-5)
	if game == null:
		return
	var id := region()
	var rr: Rect2 = World.region_rect(game.my_pos)
	var k := minf(inner.size.x / rr.size.x, inner.size.y / rr.size.y)      # без растяжения: пропорции локации
	inner = Rect2(inner.get_center() - rr.size * k * 0.5, rr.size * k)
	draw_rect(r.grow(-5), Color(0.05, 0.06, 0.06))
	var tex := _ground(id)
	if tex:
		draw_texture_rect(tex, inner, false, Color(1.2, 1.2, 1.3) if id == "mine" else Color(0.9, 0.9, 0.95))
	for e in World.exits:                                        # выходы: золотой треугольник к краю
		if e.region != id:
			continue
		var c := _to_map(e.rect.get_center(), inner).clamp(inner.position + Vector2(3, 3), inner.end - Vector2(3, 3))
		var d: Vector2 = {"top": Vector2.UP, "bottom": Vector2.DOWN, "left": Vector2.LEFT}.get(e.side, Vector2.RIGHT)
		draw_colored_polygon(PackedVector2Array([c + d * 3, c - d * 2 + d.orthogonal() * 3, c - d * 2 - d.orthogonal() * 3]), Color(0.5, 0.5, 0.5) if e.locked else Color(1, 0.85, 0.35))
	var caches := Rules.Gifts.has_flag(game.me, "see_caches")
	var ores := Rules.Gifts.has_flag(game.me, "see_ore")
	if caches or ores:
		for source in Sites.SOURCES:
			if source[0] == "chest" and caches and _shown(source[2]):
				draw_circle(_to_map(source[2], inner), 2.3, Color.GOLD)
		if ores:
			for n in World.nodes.values():
				if n.res == "ore" and _shown(Vector2(n.x, n.y)):
					draw_circle(_to_map(Vector2(n.x, n.y), inner), 1.6, Color.SKY_BLUE)
	if World.mine_open and _shown(Sites.MINE_GATE):               # вход в шахту — бирюзовый ромб у ворот
		var g := _to_map(Sites.MINE_GATE, inner)
		draw_colored_polygon(PackedVector2Array([g + Vector2(0, -4), g + Vector2(4, 0), g + Vector2(0, 4), g + Vector2(-4, 0)]), Color.BLACK)
		draw_colored_polygon(PackedVector2Array([g + Vector2(0, -3), g + Vector2(3, 0), g + Vector2(0, 3), g + Vector2(-3, 0)]), Color.AQUAMARINE)
	var wp: Vector2 = Journey.waypoint(World, game.my_pos, Journey.target(World, game.me.get("quests", {})))
	if wp != Vector2.INF:                                        # цель «Пути героя»: пульсирующее кольцо
		var m := _to_map(wp, inner).clamp(inner.position + Vector2(3, 3), inner.end - Vector2(3, 3))
		draw_arc(m, 3.5 + sin(Time.get_ticks_msec() / 200.0), 0, TAU, 12, Color(1, 0.85, 0.35), 1.5)
	var known: bool = id in game.me.get("maps", [])
	if not known:
		tooltip_text = "Карту местности можно заказать у Лины."
		_draw_fog(id, rr, inner)
	else:
		for road in World.zones.get("roads", []):
			var path := PackedVector2Array()
			for xy in road:
				var at := Vector2(xy[0], xy[1])
				if rr.grow(1.0).has_point(at):
					path.append(_to_map(at, inner))
			if path.size() >= 2:
				draw_polyline(path, Color("#d3b081"), 1.0)
		_draw_camps(id, inner)
	_draw_units(inner)
	var ev: Dictionary = game.event_view.state if game.event_view != null else {}
	if not ev.is_empty() and _shown(ev.pos):                     # событие видно и сквозь туман
		var beat := 3.0 + 2.0 * absf(sin(Time.get_ticks_msec() / 250.0))
		draw_circle(_to_map(ev.pos, inner), beat + 1.0, Color.BLACK)
		draw_circle(_to_map(ev.pos, inner), beat, Color(1.0, 0.9, 0.45))


## Туман: клетки, где герой ещё не был, закрыты. Прочитанная карта местности снимает его целиком.
func _draw_fog(id: String, rr: Rect2, inner: Rect2) -> void:
	if id == "town" or not World.regions.has(id):
		return
	var cell: float = game.explore.CELL
	var c: int = game.explore.cols(id)
	var rows := int(ceil(rr.size.y / cell))
	var k := inner.size.x / rr.size.x
	for y in rows:
		for x in c:
			if not game.explore.is_seen(id, x, y):
				draw_rect(Rect2(inner.position + Vector2(x, y) * cell * k, Vector2.ONE * cell * k + Vector2(0.6, 0.6)), Color(0.04, 0.04, 0.06))


## Карта местности: лагеря зверей — кружок и первая буква вида.
func _draw_camps(id: String, inner: Rect2) -> void:
	var camps: Array = World.zones.camps
	if id == "mine":
		camps = []
		for post in preload("res://scripts/host_mine.gd").POSTS:
			camps.append({"kind":post[0],"x":post[1].x,"y":post[1].y})
	elif id == "arena":
		camps = [{"kind":"golem","x":World.zones.golem[0],"y":World.zones.golem[1]}]
	var hint := ""
	var nearest := 10.0
	for camp in camps:
		var at := Vector2(camp.x, camp.y)
		if World.region_at(at) != id:
			continue
		var m := _to_map(at, inner)
		draw_arc(m, 4.0, 0, TAU, 12, Color(1.0, 0.45, 0.35, 0.9), 1.0)
		var name: String = str(Items.ENEMIES.get(camp.kind, {}).get("name", camp.kind))
		var distance := m.distance_to(get_local_mouse_position())
		if distance < nearest:
			nearest = distance
			hint = name + (" · ур. %d" % camp.level if camp.has("level") else "") + (" · " + str(camp.leader) if camp.get("leader","") != "" else "")
		draw_string(get_theme_default_font(), m + Vector2(-3, 3), name.left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.8, 0.7))

	if tooltip_text != hint:
		tooltip_text = hint


func _draw_units(inner: Rect2) -> void:
	for ev in game.enemy_views.values():
		if not _shown(ev.position) or ev.position.distance_to(game.my_pos) > game.explore.ENEMY_SIGHT:
			continue                                         # враги на карте — только те, что рядом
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
