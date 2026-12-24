extends Control
## Карта локации. В углу четыре вида (N или щелчок): вся локация, рядом с героем, прозрачная, скрыта.
## M — большая карта поверх игры (big): подписи выходов и мест, с ней можно идти.
## Во всех видах одни и те же знаки: белая стрелка — герой, светлые воротца — выход, золотое кольцо или стрелка — цель, ромб — путевой камень.

const Sites := preload("res://scripts/adventure_sites.gd")
const Kit := preload("res://scripts/ui_kit.gd")
const Journey := preload("res://scripts/journey.gd")
const FollowCamera := preload("res://scripts/follow_camera.gd")
const Stones := preload("res://scripts/way_stones.gd")
const Memory := preload("res://scripts/relic_memory.gd")
const MINE_FLOOR := preload("res://assets/custom/world/mine_floor.png")
const DIR := "res://assets/custom/world/regions/"
const WHOLE := 0
const NEAR := 1
const CLEAR := 2
const HIDDEN := 3
const NEAR_K := 0.13             # точек карты на точку мира вблизи
const GOLD := Color(1.0, 0.85, 0.35)
const EXIT := Color(0.93, 0.86, 0.72)
const STONE_COLOR := Color(0.45, 0.95, 0.88)
const MEMORY := Color(0.78, 0.7, 1.0)
const FRIEND := Color(0.4, 0.75, 1.0)
const FOE := Color(1.0, 0.35, 0.3)
const LEGEND := 136.0            # место под условные знаки справа от большой карты
const PLACES := ["bank", "shop", "board", "market"]

var game
var big := false
var acc := 0.0
var _tex := {}
var _frame: StyleBox
var src := Rect2()               # видимый кусок мира
var dst := Rect2()               # куда он ложится на карте
var _used: Array = []            # занятые знаками и подписями места большой карты
var _asks: Array = []            # знаки, у которых есть слова под курсором: [точка карты, слова]
var _words: Array = []           # подписи рисуются последними, поверх знаков


func _ready() -> void:
	if not big:
		custom_minimum_size = Vector2(108, 74)
	mouse_filter = Control.MOUSE_FILTER_IGNORE if big else Control.MOUSE_FILTER_STOP
	_frame = Kit.box("panel", 0)


func mode() -> int:
	return WHOLE if big else clampi(int(Settings.data.map), WHOLE, HIDDEN)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		game.ui.hud.next_map()


func _process(delta: float) -> void:
	if not big:
		visible = mode() != HIDDEN
	elif visible:                                                # в бою большая карта бледнеет и не мешает
		var fight := not FollowCamera.fighters(game, game.my_pos).is_empty()
		modulate.a = move_toward(modulate.a, 0.35 if fight else 1.0, delta * 4.0)
	acc += delta
	if acc > 0.1 and visible:
		acc = 0.0
		queue_redraw()


func region() -> String:
	return World.region_at(game.my_pos) if game != null else "town"


## Что показать и куда. Пропорции локации не меняются.
func _fit(inner: Rect2) -> void:
	var rr: Rect2 = World.region_rect(game.my_pos)
	var k := minf(inner.size.x / rr.size.x, inner.size.y / rr.size.y)
	if mode() == NEAR and NEAR_K > k:
		k = NEAR_K
		var size := (inner.size / k).min(rr.size)
		src = Rect2((game.my_pos - size * 0.5).clamp(rr.position, rr.end - size), size)
	else:
		src = rr
	dst = Rect2(inner.get_center() - src.size * k * 0.5, src.size * k)


func _to_map(p: Vector2) -> Vector2:
	return dst.position + (p - src.position) / src.size * dst.size


## Точка видна на карте, если она в той же локации, что и герой, и попала в показанный кусок.
func _shown(p: Vector2) -> bool:
	return World.region_at(p) == region() and src.has_point(p)


func _ground(id: String) -> Texture2D:
	if id == "mine":
		return MINE_FLOOR
	if not _tex.has(id):
		_tex[id] = load(DIR + id + ".png") if id != "" else null
	return _tex[id]


func _draw() -> void:
	if game == null or game.me.is_empty():
		return
	var id := region()
	var clear := mode() == CLEAR
	var r := Rect2(Vector2.ZERO, size)
	_used = []
	_words = []
	_fit(r.grow(-7) if not big else Rect2(4, 4, r.size.x - LEGEND - 12, r.size.y - 8))
	if big:
		draw_rect(dst.grow(3), Color(0.03, 0.03, 0.05, 0.6))
		draw_rect(dst.grow(3), Color(Kit.GOLD, 0.6), false, 1.0)
	elif not clear:
		draw_style_box(_frame, r)
		draw_rect(r.grow(-6), Color(0.05, 0.06, 0.06))
	var known: bool = id in preload("res://scripts/exploration.gd").TOWNS or not World.regions.has(id) or id in game.me.get("maps", [])
	_draw_ground(id, known, 0.42 if clear else (0.75 if big else 1.0))
	if clear:
		draw_rect(dst, Color(0, 0, 0, 0.55), false, 1.0)
	if known:
		_draw_roads(clear)
		_draw_camps(id)
	elif not big:
		_hint("")
	_asks = []                                                   # до этого места подсказка берёт знаки прошлого кадра
	_draw_places(id)
	_draw_exits(id)
	_draw_units()
	_draw_goal()
	_draw_memory()
	_draw_event()
	_draw_hero()
	if big:
		_used.append(Rect2(_to_map(game.my_pos) - Vector2(6, 6), Vector2(12, 12)))
		for w in _words:
			_write(w[0], w[1], w[2])
		_draw_legend(known)


## Подсказка карты: вид, клавиши и то, что под курсором.
func _hint(what: String) -> void:
	for a in _asks:
		if a[0].distance_to(get_local_mouse_position()) < 8.0:
			what = a[1]
	var text := (what + "\n" if what != "" else "") + "Карта: %s\nN или щелчок — другой вид · M — большая" % Settings.MAPS[mode()]
	if region() not in game.me.get("maps", []) and region() not in preload("res://scripts/exploration.gd").TOWNS:
		text += "\nКарту местности с лагерями рисует Лина."
	if tooltip_text != text:
		tooltip_text = text


## Земля: вся сразу или только клетки, где герой уже был.
func _draw_ground(id: String, known: bool, alpha: float) -> void:
	var tex := _ground(id)
	if tex == null:
		return
	var rr: Rect2 = World.region_rect(game.my_pos)
	var tint := Color(1.2, 1.2, 1.3, alpha) if id == "mine" else Color(0.95, 0.95, 1.0, alpha)
	var scale_px := tex.get_size() / rr.size
	if known:
		draw_texture_rect_region(tex, dst, Rect2((src.position - rr.position) * scale_px, src.size * scale_px), tint)
		return
	var cell: float = game.explore.CELL
	var c: int = game.explore.cols(id)
	for y in int(ceil(rr.size.y / cell)):
		var x := 0
		while x < c:                                             # соседние открытые клетки одной полосой, без швов
			if not game.explore.is_seen(id, x, y):
				x += 1
				continue
			var from := x
			while x < c and game.explore.is_seen(id, x, y):
				x += 1
			var part := Rect2(rr.position + Vector2(from, y) * cell, Vector2(x - from, 1) * cell).intersection(src)
			if part.has_area():
				var at := _to_map(part.position)
				draw_texture_rect_region(tex, Rect2(at, _to_map(part.end) - at), Rect2((part.position - rr.position) * scale_px, part.size * scale_px), tint)


func _draw_roads(clear: bool) -> void:
	var box := PackedVector2Array([src.position, Vector2(src.end.x, src.position.y), src.end, Vector2(src.position.x, src.end.y)])
	for road in World.zones.get("roads", []):
		var path := PackedVector2Array()
		for xy in road:
			path.append(Vector2(xy[0], xy[1]))
		for part in Geometry2D.intersect_polyline_with_polygon(path, box):
			var line := PackedVector2Array()
			for p in part:
				line.append(_to_map(p))
			if line.size() >= 2:
				if clear:
					draw_polyline(line, Color(0, 0, 0, 0.6), 3.0)
				draw_polyline(line, Color("#e0bd8b"), 2.0 if big else 1.0)


## Знак места. Если оно за краем показанного куска, у края видна стрелка к нему. Возвращает точку на карте.
func _mark(p: Vector2, shape: String, color: Color) -> Vector2:
	var m := _to_map(p)
	var edge := dst.grow(-4)
	var at := m.clamp(edge.position, edge.end)
	if not src.has_point(p):
		_arrow(at, (m - at).normalized(), color, 3.5)
		return at
	var s := 1.5 if big else 1.0
	match shape:
		"diamond":
			for d in [[4.0, Color.BLACK], [3.0, color]]:
				var q: float = d[0] * s
				draw_colored_polygon(PackedVector2Array([m + Vector2(0, -q), m + Vector2(q, 0), m + Vector2(0, q), m + Vector2(-q, 0)]), d[1])
		"ring":
			var beat := 3.5 * s + sin(Time.get_ticks_msec() / 200.0)
			draw_arc(m, beat, 0, TAU, 14, Color.BLACK, 3.0)
			draw_arc(m, beat, 0, TAU, 14, color, 1.5)
		"dot":
			draw_circle(m, 3.0 * s, Color.BLACK)
			draw_circle(m, 2.0 * s, color)
	return m


func _arrow(at: Vector2, dir: Vector2, color: Color, s: float) -> void:
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([at + dir * (s + 1.8), at - dir * s + side * (s + 1.2), at - dir * s - side * (s + 1.2)]), Color.BLACK)
	draw_colored_polygon(PackedVector2Array([at + dir * s, at - dir * (s - 1.0) + side * s, at - dir * (s - 1.0) - side * s]), color)


## Подпись большой карты: не выходит за край и не ложится на другую подпись.
func _label(at: Vector2, text: String, color: Color) -> void:
	if big:
		_used.append(Rect2(at - Vector2(4, 4), Vector2(8, 8)))
		_words.append([at, text, color])


func _write(at: Vector2, text: String, color: Color) -> void:
	var font := get_theme_default_font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	for shift in [Vector2(-w * 0.5, 15), Vector2(-w * 0.5, -7), Vector2(8, 4), Vector2(-w - 8, 4), Vector2(-w * 0.5, 26), Vector2(-w * 0.5, -18), Vector2(8, 15), Vector2(-w - 8, 15)]:
		var pos: Vector2 = at + shift
		pos.x = clampf(pos.x, dst.position.x + 2, maxf(dst.position.x + 2, dst.end.x - w - 2))
		pos.y = clampf(pos.y, dst.position.y + 10, dst.end.y - 3)
		var box := Rect2(pos + Vector2(0, -9), Vector2(w, 11))
		if _used.any(func(u): return u.intersects(box)):
			continue
		_used.append(box)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0, 0, 0, 0.95))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
		return


func _draw_exits(id: String) -> void:
	for e in World.exits:
		if e.region != id:
			continue
		var d: Vector2 = {"top": Vector2.UP, "bottom": Vector2.DOWN, "left": Vector2.LEFT}.get(e.side, Vector2.RIGHT)
		var color := Color(0.6, 0.6, 0.6) if e.locked or not preload("res://scripts/swamp.gd").allowed(game.me, e) else EXIT
		var p: Vector2 = e.rect.get_center()
		var at := _to_map(p).clamp(dst.position + Vector2(5, 5), dst.end - Vector2(5, 5))
		if not src.has_point(p):
			continue                                             # выход за краем карты: туда зовёт только цель
		var side := d.orthogonal() * (4.0 if big else 3.0)
		for k in [-1.0, 1.0]:                                    # два столба по бокам дороги
			draw_rect(Rect2(at + side * k - Vector2(2, 2), Vector2(4, 4)), Color.BLACK)
			draw_rect(Rect2(at + side * k - Vector2(1, 1), Vector2(2, 2)), color)
		_asks.append([at, ("Выход: " if color == EXIT else "Закрыто: ") + str(e.label)])
		_label(at, str(e.label), color)


## Путевые камни, службы города, вход в шахту и то, что видят дары.
func _draw_places(id: String) -> void:
	for key in Stones.STONES:
		var stone: Dictionary = Stones.STONES[key]
		if World.region_at(stone.pos) == id:
			var awake: bool = Stones.awake(game.me, key)
			_label(_mark(stone.pos, "diamond", STONE_COLOR if awake else Color(0.55, 0.58, 0.62)), "Путевой камень" + ("" if awake else " · спит"), STONE_COLOR)
	if World.mine_open and World.region_at(Sites.MINE_GATE) == id:
		_label(_mark(Sites.MINE_GATE, "dot", Color.AQUAMARINE), "Затопленная шахта", Color.AQUAMARINE)
	if big:
		for s in World.zones.interact:
			var at := Vector2(s.x, s.y)
			if (s.kind in PLACES or (s.kind == "talk" and "Горн" in str(s.label))) and _shown(at):
				_label(_mark(at, "dot", Color(0.95, 0.8, 0.6)), str(s.label), Color(0.98, 0.9, 0.75))
	var ores := Rules.Gifts.has_flag(game.me, "see_ore")
	if ores or Rules.Gifts.has_flag(game.me, "see_caches"):
		for source in Sites.SOURCES:
			if source[0] == "chest" and Rules.Gifts.has_flag(game.me, "see_caches") and _shown(source[2]):
				draw_circle(_to_map(source[2]), 2.3, Color.GOLD)
		for n in World.nodes.values() if ores else []:
			if n.res == "ore" and _shown(Vector2(n.x, n.y)):
				draw_circle(_to_map(Vector2(n.x, n.y)), 1.6, Color.SKY_BLUE)


## Цель «Пути героя»: пульсирующее кольцо или стрелка к нему у края.
func _draw_goal() -> void:
	var goal: Array = Journey.now(World, game.me)
	var wp: Vector2 = Journey.waypoint(World, game.my_pos, goal[2]) if not goal.is_empty() else Vector2.INF
	if wp != Vector2.INF and not Memory.wants(game.me).any(func(id): return Memory.LIST[id].at == goal[2]):   # у места вещи свой знак
		var at := _mark(wp, "ring", GOLD)
		_asks.append([at, "Цель: " + str(goal[1])])
		_label(at, "Цель", GOLD)


## Надетая вещь просится на своё место: знак там или у выхода, через который туда идти.
func _draw_memory() -> void:
	for id in Memory.wants(game.me):
		var goal: Vector2 = Memory.LIST[id].at
		var wp: Vector2 = Journey.waypoint(World, game.my_pos, goal)
		if wp == Vector2.INF:
			continue
		var sign := Memory.mark("seen")
		var at := _mark(wp, "dot" if sign == null else "", MEMORY)
		if wp != goal:
			at += at.direction_to(dst.get_center()) * 10.0       # не закрывает стрелку выхода
		if _asks.any(func(a): return a[0].distance_to(at) < 4.0):
			continue                                             # двум вещам в одну сторону: хватит одного знака
		if sign != null and src.has_point(wp):
			draw_texture(sign, (at - sign.get_size() * 0.5).round())
		_asks.append([at, "%s: отнеси на место. %s" % [Items.BASES[id].name, Memory.LIST[id].where]])
		_label(at, "Память вещи", MEMORY)


## Событие видно и сквозь туман.
func _draw_event() -> void:
	var ev: Dictionary = game.event_view.state if game.event_view != null else {}
	if ev.is_empty() or World.region_at(ev.pos) != region():
		return
	var color := Color(1.0, 0.95, 0.6)
	_label(_mark(ev.pos, "dot" if int(Time.get_ticks_msec() / 300.0) % 2 == 0 else "ring", color), "Событие", color)


## Карта местности: лагеря зверей — кружок и первая буква вида, на большой карте имя и уровень.
func _draw_camps(id: String) -> void:
	var camps: Array = World.zones.camps
	if id == "mine":
		camps = []
		for post in preload("res://scripts/host_mine.gd").POSTS:
			camps.append({"kind": post[0], "x": post[1].x, "y": post[1].y})
	elif id == "arena":
		camps = [{"kind": "golem", "x": World.zones.golem[0], "y": World.zones.golem[1]}]
	var hint := ""
	var nearest := 10.0
	for camp in camps:
		var at := Vector2(camp.x, camp.y)
		if not _shown(at):
			continue
		var m := _to_map(at)
		draw_arc(m, 4.0, 0, TAU, 12, Color(1.0, 0.45, 0.35, 0.9), 1.0)
		var leader := str(camp.get("leader", ""))
		var title: String = str(Items.ENEMIES.get(camp.kind, {}).get("name", camp.kind)) if leader == "" else leader
		var level := " · ур. %d" % (int(camp.level) + (2 if leader != "" else 0)) if camp.has("level") else ""
		if big:
			_label(m, title + level, Color(1, 0.72, 0.62))
			continue
		var distance := m.distance_to(get_local_mouse_position())
		if distance < nearest:
			nearest = distance
			hint = title + level
		draw_string(get_theme_default_font(), m + Vector2(-3, 3), title.left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.8, 0.7))
	if not big:
		_hint(hint)


func _draw_units() -> void:
	for ev in game.enemy_views.values():
		if not _shown(ev.position) or ev.position.distance_to(game.my_pos) > game.explore.ENEMY_SIGHT:
			continue                                             # враги на карте — только те, что рядом
		var p := _to_map(ev.position)
		if ev.kind in FollowCamera.BOSSES:
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(7, 7)), Color.BLACK)
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), FOE)
		else:
			draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2) if not big else Vector2(3, 3)), FOE)
	for pid in game.player_views:
		var v = game.player_views[pid]
		if pid != game.my_id and World.region_at(v.position) == region():
			_label(_mark(v.position, "dot", FRIEND), str(v.pname), FRIEND)


## Герой — стрелка туда, куда он смотрит.
func _draw_hero() -> void:
	_arrow(_to_map(game.my_pos), game.my_facing.normalized() if game.my_facing != Vector2.ZERO else Vector2.DOWN, Color.WHITE, 5.0 if big else 3.5)


func _draw_legend(known: bool) -> void:
	var font := get_theme_default_font()
	var x := size.x - LEGEND
	var y := 16.0
	draw_string(font, Vector2(x, y), str(World.regions.get(region(), {}).get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, LEGEND, 18, Kit.GOLD)
	y += 20.0
	for row in [["Ты", Color.WHITE], ["Друзья", FRIEND], ["Враги рядом", FOE], ["Выход", EXIT], ["Цель", GOLD], ["Путевой камень", STONE_COLOR]]:
		draw_rect(Rect2(x, y - 7, 8, 8), Color.BLACK)
		draw_rect(Rect2(x + 1, y - 6, 6, 6), row[1])
		draw_string(font, Vector2(x + 13, y), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Kit.TEXT)
		y += 14.0
	y += 8.0
	if known and game.land_view.riddles.ringer.back(self, region(), Vector2(x, y - 6.0), LEGEND - 14.0):      # оборот карты
		y += 26.0
	var notes := ["N — вид карты в углу", "Можно идти, не закрывая карту"]
	if not known:
		notes.push_front("Лагеря зверей покажет карта местности. Её рисует Лина в городе.")
	for text in notes:
		draw_multiline_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, LEGEND, 9, -1, Kit.DIM)
		y += font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, LEGEND, 9).y + 5.0
