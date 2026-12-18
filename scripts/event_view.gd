extends Node2D
## Событие на экране: звезда и её круг на земле, золотой слизень, строка с целью, стрелкой и полосой.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const Events := preload("res://scripts/world_events.gd")
const ICON := {"caravan": Vector2i(2, 4), "hunt": Vector2i(7, 7), "fog": Vector2i(5, 0), "packs": Vector2i(7, 7), "trader": Vector2i(10, 12), "gold": Vector2i(10, 12), "star": Vector2i(5, 0), "pier": Vector2i(7, 7), "fire": Vector2i(2, 4), "rift": Vector2i(14, 3)}
const FILL := {"caravan": Color.GOLD, "hunt": Color.CORAL, "fog": Color.LIGHT_BLUE, "packs": Color.ORANGE, "trader": Color.GOLD, "gold": Color(1.0, 0.8, 0.3), "star": Color(0.55, 0.85, 1.0), "pier": Color(0.45, 0.85, 0.5), "fire": Color(0.45, 0.75, 1.0), "rift": Color(0.72, 0.55, 1.0)}
const Rift := preload("res://scripts/rift_host.gd")
const WIDTH := 196.0

var game
var state := {}
var t := 0.0
var since := 0.0                 # секунд с последнего сообщения хоста
var row: HBoxContainer
var title: Label
var hint: Label
var fill: ColorRect
var arrow: Control
var icon: TextureRect


## Строка события живёт в HUD, сверху по центру; под полосой босса, если он рядом.
func build(hud: Control) -> void:
	row = HBoxContainer.new()
	row.anchor_left = 0.5
	row.anchor_right = 0.5
	row.offset_left = 37.0 - WIDTH * 0.5 - 24.0
	row.offset_top = 5.0
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(row)
	icon = Icons.picture(Items.icon_at(ICON.star), 22)
	row.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	title = _line(v, 11, Color(1.0, 0.85, 0.45))
	var back := ColorRect.new()
	back.color = Color(0.07, 0.05, 0.08, 0.95)
	back.custom_minimum_size = Vector2(WIDTH, 5)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(back)
	fill = ColorRect.new()
	fill.position = Vector2.ONE
	fill.size = Vector2(0, 3)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	hint = _line(v, 9, Color(1, 0.95, 0.8))
	arrow = Control.new()
	arrow.custom_minimum_size = Vector2(18, 18)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.draw.connect(_draw_arrow)
	row.add_child(arrow)
	row.hide()
	var ground := preload("res://scripts/rift_view.gd").new()
	ground.view = self
	add_child(ground)


func _line(parent: Control, px: int, color: Color) -> Label:
	var l := Kit.label("", px, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	parent.add_child(l)
	return l


func apply(next: Dictionary) -> void:
	var fresh: bool = state.is_empty() and not next.is_empty()
	var landed: bool = not next.is_empty() and state.get("kind", "") == "star" and int(state.get("phase", 0)) == 0 and int(next.phase) == 1
	state = next
	since = 0.0
	if fresh:
		Sfx.play("bell" if next.kind == "pier" else "shimmer")
	if landed and here():
		game.fx.shake = maxf(game.fx.shake, 0.8)
		Sfx.play_at("hit_stone", state.pos, game.my_pos)
	queue_redraw()


func here() -> bool:
	return not state.is_empty() and World.region_at(game.my_pos) == state.region


func _process(delta: float) -> void:
	t += delta
	since += delta
	if since > 5.0:                                      # связь с хостом пропала
		state = {}
	if state.is_empty():
		row.hide()
		return
	row.visible = int(game.me.get("hp", 0)) > 0
	row.offset_top = 44.0 if game.ui.hud.boss_bar.visible else 5.0
	if state.kind == "gold":
		var v = game.enemy_views.get(int(state.eid))
		if v != null:
			v.gold = true
			state.pos = v.position
	elif state.kind == "fire":
		state.pos = _water_or_fire()
	var left := maxf(0.0, float(state.left) - since)
	icon.texture = Items.icon_at(ICON[state.kind])
	title.text = "%s · %d:%02d" % [Events.NAMES[state.kind], int(left) / 60, int(left) % 60]
	hint.text = _hint()
	fill.size.x = (WIDTH - 2.0) * clampf(float(state.progress), 0.0, 1.0)
	fill.color = FILL[state.kind]
	arrow.queue_redraw()
	if state.kind == "rift":
		_rift()
	if state.kind == "star":
		queue_redraw()


func _hint() -> String:
	if not here():
		return "Где: %s" % World.regions[state.region].name
	if state.kind in Events.Road.KINDS:
		return Events.Road.hint(state)
	var far: float = game.my_pos.distance_to(state.pos)
	if state.kind == "gold":
		return "Догони: сыплет монетами и скоро уйдёт"
	if state.kind == "star":
		if int(state.phase) == 0:
			return "Беги к месту падения: %d шагов" % ceili(far / 16.0) if far > Events.STAR_R else "Сейчас упадёт!"
		return "Остывает. Не выходи из круга" if far <= Events.STAR_R else "Встань в круг, чтобы она остывала"
	if state.kind == "rift":
		if int(state.phase) == 0:
			return "Войди в трещину, и она откроется" if far > Rift.DOOR else "Открывается!"
		if far > Rift.R:
			return "Вернись в круг: без тебя Тень лечится"
		var law: Dictionary = Rift.RULES[rule_now()]
		var beat := ceili(float(state.beat) - since)
		return "%s: %s%s" % [law.name, str(law.text)[0].to_lower() + str(law.text).substr(1), " · %d" % maxi(0, beat) if law.has("beat") else ""]
	if state.kind == "fire":
		var water := int(game.me.get("quarter", {}).get("bucket", 0))
		return "Очагов %d · воды %d. %s" % [state.fires.size(), water, "Залей огонь (E)" if water > 0 else "Набери в колодце (E)"]
	return "Не пускай врагов к причалу · волна %d из %d" % [maxi(1, int(state.phase)), Events.PIER_WAVES.size()]


func rule_now() -> String:
	return str(state.rules[int(state.phase) - 1]) if state.get("kind", "") == "rift" and int(state.phase) > 0 else ""


## Разлом: значок и номер правила в строке, звери Разлома подкрашены, чтобы не путать с обычными.
func _rift() -> void:
	if int(state.phase) > 0:
		icon.texture = Items.icon_at(Rift.RULES[rule_now()].icon)
		title.text = title.text.replace(" · ", " · правило %d из 3 · " % int(state.phase))
	else:
		fill.size.x = WIDTH - 2.0
	for id in state.get("beasts", []):
		var v = game.enemy_views.get(int(id))
		if v != null:
			v.modulate = Color(0.82, 0.68, 1.15)


## Куда показывает стрелка: пустые вёдра — к колодцу, полные — к ближнему очагу.
func _water_or_fire() -> Vector2:
	var Quarter := preload("res://scripts/burnt_quarter.gd")
	if int(game.me.get("quarter", {}).get("bucket", 0)) <= 0 or state.fires.is_empty():
		return Quarter.WELL + Vector2(0, 10)
	var best: Vector2 = Quarter.FIRES[state.fires[0]]
	for i in state.fires:
		if Quarter.FIRES[i].distance_to(game.my_pos) < best.distance_to(game.my_pos):
			best = Quarter.FIRES[i]
	return best


func _draw_arrow() -> void:
	if not here() or game.my_pos.distance_to(state.pos) < 40.0:
		return
	var d: Vector2 = game.my_pos.direction_to(state.pos)
	var c := Vector2(9, 11)
	for look in [[8.0, Color(0, 0, 0, 0.85)], [6.0, Color(1.0, 0.85, 0.45)]]:
		var r: float = look[0]
		var side: Vector2 = d.orthogonal() * r * 0.75
		arrow.draw_colored_polygon(PackedVector2Array([c + d * r, c - d * r * 0.7 + side, c - d * r * 0.25, c - d * r * 0.7 - side]), look[1])


# ---------- звезда на земле ----------

func _draw() -> void:
	if here() and state.kind in Events.Road.KINDS:
		var at: Vector2 = state.pos
		if state.kind in ["caravan", "trader"]:
			draw_texture(preload("res://assets/custom/props/cart.png"), at - Vector2(23, 31))
		elif state.kind == "hunt" and state.phase < 2:
			for i in 4:
				var foot := at + Vector2(i * 6 - 10, 4 * (i % 2))
				draw_circle(foot, 2.5, Color.SANDY_BROWN)
				for j in 3:
					draw_circle(foot + Vector2(3, (j - 1) * 2), 0.9, Color.WHEAT)
		elif state.kind == "fog":
			for k in 9:
				draw_circle(at + Vector2.from_angle(k * 2.4 + t * 0.08) * 65, 50, Color(0.7, 0.8, 0.9, 0.13))
		return
	if state.is_empty() or state.kind != "star":
		return
	var p: Vector2 = state.pos
	var pulse := 0.5 + 0.5 * sin(t * 4.0)
	var cold := Color(0.6, 0.88, 1.0)
	if int(state.phase) == 0:
		_draw_falling(p, cold, pulse)
		return
	draw_circle(p, Events.STAR_R, Color(cold, 0.05))
	for i in 24:                                         # штрихи круга, в котором надо стоять
		draw_arc(p, Events.STAR_R, TAU * i / 24.0, TAU * (i + 0.6) / 24.0, 4, Color(cold, 0.6), 1.0)
	draw_arc(p, Events.STAR_R, -PI * 0.5, -PI * 0.5 + TAU * float(state.progress), 64, Color(1.0, 0.95, 0.7), 2.0)
	draw_set_transform(p + Vector2(0, 3), 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 27.0, Color("2a1f26"))
	draw_circle(Vector2(0, 3), 22.0, Color("17121b"))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for i in 9:                                          # комья земли по краю воронки
		var a := TAU * i / 9.0 + 0.3
		var at := (p + Vector2(cos(a) * 27.0, 3.0 + sin(a) * 13.0)).round()
		draw_rect(Rect2(at - Vector2(2, 2), Vector2(4 + i % 3, 3)), Color("5a4438") if i % 2 else Color("43322f"))
	for w in [[16.0, 0.05], [9.0, 0.09], [4.0, 0.16]]:   # столб света
		draw_rect(Rect2(p.x - w[0] * 0.5, p.y - 150.0, w[0], 150.0), Color(cold, float(w[1]) * (0.6 + 0.4 * pulse)))
	var core := Color("ff9a3c").lerp(Color("8fd4ff"), float(state.progress))
	draw_colored_polygon(_gem(p, 13.0), Color("1b1d33"))
	draw_colored_polygon(_gem(p, 11.0), core.darkened(0.35))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -3), p + Vector2(-3, -15), p + Vector2(2, -6), p + Vector2(-2, 3)]), core)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-3, -15), p + Vector2(4, -13), p + Vector2(2, -6)]), core.lightened(0.55))
	for i in 6:                                          # искры
		var k := fmod(t * 0.6 + i / 6.0, 1.0)
		draw_rect(Rect2((p + Vector2(sin(i * 2.1 + t) * 12.0, -6.0 - k * 46.0)).round(), Vector2(2, 2)), Color(core.lightened(0.5), 1.0 - k))


func _draw_falling(p: Vector2, cold: Color, pulse: float) -> void:
	var left := maxf(0.0, float(state.left) - since)
	draw_arc(p, Events.STAR_R, 0, TAU, 48, Color(cold, 0.35 + 0.4 * pulse), 1.0)
	draw_circle(p, 10.0 + 22.0 * float(state.progress), Color(0, 0, 0, 0.28))
	if left >= 1.4:
		return
	var way := Vector2(0.62, -1.0)                       # последний миг: видно, как летит
	for i in 9:
		var s := 10.0 - i
		var at := (p + way * (left * 420.0 + i * 11.0) - Vector2.ONE * s * 0.5).round()
		draw_rect(Rect2(at, Vector2.ONE * s), Color(1.0, 0.95, 0.75).lerp(Color(0.4, 0.7, 1.0, 0.4), i / 9.0))


func _gem(p: Vector2, r: float) -> PackedVector2Array:
	var k := r / 11.0
	return PackedVector2Array([p + Vector2(-10, -2) * k, p + Vector2(-3, -15) * k, p + Vector2(5, -13) * k,
		p + Vector2(10, -3) * k, p + Vector2(5, 5) * k, p + Vector2(-5, 5) * k])
