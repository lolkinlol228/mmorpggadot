extends Node2D
## Метки над всем, с чем можно взаимодействовать (хранилище, торговка, доска, жители):
## покачивающийся значок, кольцо на земле и подсказка «[E] …», когда подходишь или наводишь мышь.
## Всё без значка — декорация.

const FollowCamera := preload("res://scripts/follow_camera.gd")
const Sites := preload("res://scripts/adventure_sites.gd")
const Lake := preload("res://scripts/quiet_lake.gd")
const Swamp := preload("res://scripts/swamp.gd")
const Journey := preload("res://scripts/journey.gd")
const GatherTools := preload("res://scripts/gather_tools.gd")
const NODE_NAMES := {"vein_iron": "Железная жила", "vein_coal": "Угольная жила", "vein_rich": "Глубокая жила",
	"birch": "Берёза", "old_pine": "Старая сосна", "flax": "Лён", "herb": "Лечебные травы", "cocoon": "Кокон шёлка",
	"bronze_waste": "Бракованная отливка", "sunk_beam": "Затонувшие балки", "torn_sail": "Старый парус"}
const Kit := preload("res://scripts/ui_kit.gd")
const MINE_GATE := preload("res://assets/custom/world/mine_gate.png")
const EnemyView := preload("res://scripts/enemy_view.gd")
const Pose := preload("res://scripts/sheet_pose.gd")
const SKIN_RANGE := 60.0                                 # host_professions.field разделывает в 64 px
const RANGE := 40.0
const NEAR := 1000.0
const Questions := preload("res://scripts/town_questions.gd")
const Signs := preload("res://scripts/signs.gd")

var game
var spots: Array = []
var focused := -1
var prompt: Label
var t := 0.0
var gates: Array = []        # [выход, подпись]: пока путь закрыт для героя, подпись серая
var _near: Array[int] = []   # значки не дальше NEAR от героя: остальных на экране нет
var _near_at := 0
var _goal: Array = []
var _way := Vector2.INF
var _portal_at := 0          # не чаще раза в 1,5 с — после прибытия герой стоит у края
var _fade: ColorRect
var _nav                      # пути в обход: у хозяина мира те же, что у врагов
var _lead := Vector2.INF     # ближайший поворот дороги к цели
var _lead_at := 0


func _ready() -> void:
	z_index = 40
	spots = World.zones.get("interact", []).duplicate() + Sites.spots(World) + preload("res://scripts/terrain_view.gd").spots()
	for id in World.nodes:                                       # жилы, деревья, ростки — без значка, только кольцо и подсказка
		var n: Dictionary = World.nodes[id]
		spots.append({"kind": "node", "id": id, "label": n.get("label", NODE_NAMES.get(n.sprite, "Добыча")), "x": n.x, "y": n.y,
			"h": 30 if str(n.sprite).begins_with("vein_") else 10, "res": n.res, "tier": int(n.tier)})
	prompt = Kit.label("", 9, Color(1, 0.92, 0.6))
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.size = Vector2(140, 12)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.visible = false
	add_child(prompt)
	for e in World.exits:                                    # подпись над каждым выходом: куда он ведёт
		var l := Kit.label(_arrow(e.side) + " " + e.label, 9, Color(0.72, 0.7, 0.66) if e.locked else Color(1, 0.9, 0.62))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(200, 12)
		var inward: float = {"left": 90.0, "right": -90.0}.get(e.side, 0.0)   # у боковых краёв подпись не уезжает за экран
		l.position = _exit_mark(e) + Vector2(-100 + inward, -34)
		add_child(l)
		if e.need != "":
			gates.append([e, l])
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)


static func _arrow(side: String) -> String:
	return {"top": "↑", "bottom": "↓", "left": "←", "right": "→"}.get(side, "→")


## Точка метки выхода: середина полосы, чуть внутрь локации.
static func _exit_mark(e: Dictionary) -> Vector2:
	var r: Rect2 = e.rect
	match e.side:
		"top": return Vector2(r.get_center().x, r.end.y + 6)
		"bottom": return Vector2(r.get_center().x, r.position.y - 2)
		"left": return Vector2(r.end.x + 10, r.get_center().y)
	return Vector2(r.position.x - 10, r.get_center().y)


## Переход между локациями: затемнение экрана (зовётся при дальнем телепорте).
func fade_in() -> void:
	_fade.color.a = 1.0
	var tw := _fade.create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.45)


func spot(i: int) -> Dictionary:
	return spots[i]


func _process(delta: float) -> void:
	t += delta
	for g in gates:
		g[1].modulate = Color.WHITE if Swamp.allowed(game.me, g[0]) else Color(0.62, 0.62, 0.68)
	var gate: Dictionary = World.exit_at(game.my_pos)        # дошёл до края по дороге — переход
	if not gate.is_empty() and Time.get_ticks_msec() >= _portal_at and int(game.me.get("hp", 0)) > 0:
		_portal_at = Time.get_ticks_msec() + 1500
		game.adventure("portal", gate.id)
	var best := -1
	var best_d := RANGE
	var mouse := get_global_mouse_position()
	if Time.get_ticks_msec() >= _near_at:
		_near_at = Time.get_ticks_msec() + 250
		_near.assign(range(spots.size()).filter(func(i): return Vector2(spots[i].x, spots[i].y).distance_to(game.my_pos) < NEAR))
	for i in _near:
		var p := Vector2(spots[i].x, spots[i].y)
		var d := p.distance_to(game.my_pos)
		if d >= maxf(RANGE, 140.0) or not spot_visible(spots[i]):
			continue
		var hover := mouse.distance_to(p - Vector2(0, float(spots[i].h) * 0.5)) < 14.0 and d < 140.0
		if hover:
			d = 0.0
		if d < best_d:
			best_d = d
			best = i
	focused = best
	var carcass := _near_carcass()
	var thrown: int = game.client_inventory.tossed_near()
	if thrown >= 0:
		prompt.text = "[E] Поднять: " + Items.display_name(game.loot_views[thrown].item)
		prompt.position = game.my_pos + Vector2(-70, 8)
		prompt.visible = true
	elif focused >= 0:
		var s: Dictionary = spots[focused]
		prompt.text = "[E] " + (game.burnt_view.label(s) if s.kind == "burnt" else (game.land_view.label(s) if s.kind == "land" else s.label))
		if Questions.fresh(Questions.who(s), game.me.get("firsts", [])):
			prompt.text += " · есть о чём спросить"
		if s.kind == "node":                                      # редкое без выкованного инструмента — сразу видно, что нужно
			var tool: String = GatherTools.FOR_KIND.get(s.res, "pick")
			if GatherTools.tier(game.me, tool) + int(Rules.Gifts.has_flag(game.me, "tool_tier_up")) < int(s.tier):
				prompt.text += " · нужно: " + GatherTools.name_of(tool, int(s.tier))
		prompt.position = Vector2(s.x - 70, s.y - float(s.h) - 38)
		if Vector2(s.x, s.y).distance_to(game.my_pos) < 40.0:
			prompt.position = game.my_pos + Vector2(-70, 8)          # стоишь у самой точки — подсказка под ногами, не на имени
		var me = game.player_views.get(game.my_id)
		prompt.visible = me == null or me.work_kind == ""            # во время работы подсказка не нужна
	elif carcass != Vector2.INF:                               # E без цели рядом — разделать тушу
		prompt.text = "[E] Снять шкуру"
		prompt.position = carcass + Vector2(-70, -30)
		prompt.visible = true
	else:
		prompt.visible = false
	queue_redraw()


## Ближайшая туша волка в досягаемости или Vector2.INF.
func _near_carcass() -> Vector2:
	var best := Vector2.INF
	for id in game.adventure_marks:
		var p: Vector2 = game.adventure_marks[id]
		if str(id).begins_with("hide_") and p.distance_to(game.my_pos) <= SKIN_RANGE and p.distance_to(game.my_pos) < best.distance_to(game.my_pos):
			best = p
	return best


func _draw() -> void:
	var gate := Rect2(Sites.MINE_GATE - Vector2(22, 26), Vector2(44, 34))   # tools/art/mine.py: затоплен | открыт
	draw_texture_rect_region(MINE_GATE, gate, Rect2(44 if World.mine_open else 0, 0, 44, 34))
	for e in World.exits:                                      # выход: светлая полоса и бегущие стрелки
		if e.locked or e.rect.get_center().distance_to(game.my_pos) > NEAR or not Swamp.allowed(game.me, e):
			continue
		var m := _exit_mark(e)
		var dir: Vector2 = {"top": Vector2.UP, "bottom": Vector2.DOWN, "left": Vector2.LEFT}.get(e.side, Vector2.RIGHT)
		var side := dir.orthogonal()
		for k in 3:
			var p: Vector2 = m + dir * (fmod(t * 14.0 + k * 9.0, 27.0) - 4.0)
			var a := 0.75 - k * 0.2
			draw_polyline(PackedVector2Array([p - dir * 5 + side * 6, p, p - dir * 5 - side * 6]), Color(1, 0.88, 0.5, a), 2.0)
	for id in game.adventure_marks:
		var p: Vector2 = game.adventure_marks[id]
		var pet := str(id).begins_with("pet_")
		if pet:
			draw_circle(p, 7.0, Color.AQUAMARINE)
			draw_circle(p, 3.0, Color.BISQUE)
			continue
		# туша волка: тёмное пятно под ней и сам волк кверху лапами, приглушённый
		draw_set_transform(p + Vector2(0, 2), 0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 15.0, Color(0.32, 0.08, 0.08, 0.45))
		draw_set_transform(p + Vector2(0, -6), 0, Vector2(1, -1))
		var beast: String = str(id).get_slice("_", 1)          # hide_<вид>_<id>: туша нужного зверя
		var sp: Dictionary = EnemyView.SPRITES.get(beast, EnemyView.SPRITES.wolf)
		var rows: int = Pose.rows_of(sp.tex, int(sp.h))
		if Pose.known(rows):                                  # в листе есть свой кадр «лежит» — рисуем его, не переворачивая
			var down := Pose.pose({"rows": rows, "dying": true, "death": 9.0, "kind": beast})
			draw_set_transform(p, 0, Vector2.ONE)
			draw_texture_rect_region(sp.tex, Rect2(-sp.w / 2.0, 6.0 - sp.h, sp.w, sp.h), Rect2(down.x * sp.w, down.y * sp.h, sp.w, sp.h), Color(0.72, 0.65, 0.65))
		else:
			draw_texture_rect_region(sp.tex, Rect2(-sp.w / 2.0, -sp.h / 2.0, sp.w, sp.h), Rect2(0, 0, sp.w, sp.h), Color(0.62, 0.55, 0.55))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_draw_waypoint()
	if Rules.Gifts.has_flag(game.me, "see_traps"):
		for hazard in Sites.HAZARDS:
			if hazard[0] == "trap":
				preload("res://scripts/danger.gd").ticks(self, hazard[1], 38.0, Color.TOMATO)
	for i in _near:
		var s: Dictionary = spots[i]
		var base := Vector2(s.x, s.y)
		if not spot_visible(s):
			continue
		if base.distance_to(game.my_pos) < 24.0:
			continue                                              # стоишь на точке — значок не закрывает героя
		var top := base - Vector2(0, float(s.h) + 3 + sin(t * 3.0 + i) * 2.0)
		var on := i == focused
		if on:                                                    # кольцо на земле под целью
			draw_set_transform(base + Vector2(0, 1), 0, Vector2(1, 0.4))
			draw_arc(Vector2.ZERO, 13.0 + sin(t * 5.0), 0, TAU, 24, Color(1, 0.9, 0.5, 0.8), 1.5)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		if s.has("folk") and not on:
			continue                                              # прохожие без значков: имя и подсказка рядом
		if s.kind == "node" and (not str(World.nodes[s.id].sprite).begins_with("vein_") or base.distance_to(game.my_pos) > 110.0):
			continue                                              # дерево и траву видно и так, над жилой вблизи — кирка
		if (s.get("action", "") == "ore" or s.get("res", "") == "ore") and Rules.Gifts.has_flag(game.me, "see_ore"):
			draw_circle(base, 16.0, Color(0.38, 0.78, 1.0, 0.30))
		if not on and prompt.visible and Rect2(prompt.position, prompt.size).intersects(Rect2(top - Signs.SIZE * Vector2(0.5, 1.0), Signs.SIZE)):
			continue                                              # соседний значок не закрывает слова подсказки
		Signs.draw(self, s, top, on)


## Золотая стрелка у героя — куда идти к текущей цели или к выходу, ведущему к ней: в обход скал и воды.
func _draw_waypoint() -> void:
	var me: Vector2 = game.my_pos
	if _nav == null:
		_nav = game.host.nav if game.host != null else preload("res://scripts/host_nav.gd").new()
	if game.host == null:                                      # гостю сетку местности никто не строит
		_nav.warm([{"pos": me}])
	if Time.get_ticks_msec() >= _lead_at:
		_lead_at = Time.get_ticks_msec() + 250
		_goal = Journey.now(World, game.me)
		_way = Journey.waypoint(World, me, _goal[2]) if not _goal.is_empty() else Vector2.INF
		_lead = Journey.lead(World, _nav, me, _way) if _way != Vector2.INF else _way
	var goal := _goal
	var wp := _way
	if wp == Vector2.INF or wp.distance_to(me) < 90.0:
		return
	var dir: Vector2 = me.direction_to(_lead)
	var tip: Vector2 = me + Vector2(0, -12) + dir * (34.0 + 26.0 * maxf(0.0, -dir.y) + sin(t * 4.0) * 3.0)     # вверх дальше: там имя героя
	var here: bool = wp == goal[2]                                 # цель в этой же местности или дорога ведёт к выходу
	var word: String = "сюда: " + ((goal[3] if goal.size() > 3 else str(goal[0]).get_slice(" · ", 0)) if here else str(World.regions.get(World.region_at(goal[2]), {}).get("name", "к выходу")))
	var font: Font = prompt.get_theme_font("font")
	var at := (tip + dir * 12.0 + Vector2(-font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x * 0.5, 16.0 if dir.y > -0.3 else -6.0)).round()
	if FollowCamera.fighters(game, me).is_empty():             # в бою не до подписей
		draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0, 0, 0, 0.85))
		draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.9, 0.55))
	var side: Vector2 = dir.orthogonal()
	var pts := PackedVector2Array([tip + dir * 7, tip - dir * 3 + side * 6, tip - dir * 3 - side * 6])
	draw_colored_polygon(pts, Color(0, 0, 0, 0.55))
	draw_colored_polygon(PackedVector2Array([pts[0] - dir, pts[1] * 0.8 + pts[0] * 0.2, pts[2] * 0.8 + pts[0] * 0.2]), Color(1, 0.85, 0.35, 0.95))


## Жила переехала: точка взаимодействия — следом.
func move_node(id: String, p: Vector2) -> void:
	for s in spots:
		if s.kind == "node" and s.id == id:
			s.x = p.x
			s.y = p.y
			return


## Скрывает подсказку тайника до подхода вплотную; выработанная точка добычи недоступна, пока не вырастет.
func spot_visible(s: Dictionary) -> bool:
	if s.get("action", "") == "fish" and Vector2(s.x, s.y).distance_to(Lake.ISLANDS[Lake.MIST].mid) <= 44.0:
		return game.my_pos.distance_to(Lake.ISLANDS[Lake.MIST].mid) < 80.0
	if s.kind == "burnt":
		return game.burnt_view != null and game.burnt_view.spot_visible(s)
	if s.kind == "land":
		return game.land_view.spot_visible(s)
	if s.kind == "node":
		return game.nodes_layer == null or game.nodes_layer.is_ready(s.id)
	return s.get("action", "") != "chest" or game.my_pos.distance_to(Vector2(s.x, s.y)) <= 36.0
