extends Node
## Панель, за которой оказался герой, враг, опасная зона или добыча, становится полупрозрачной.

const FollowCamera := preload("res://scripts/follow_camera.gd")
const GHOST := 0.22
const SIZE := Vector2(30, 44)        # место, которое занимает фигура на экране

var game
var panels: Array = []
var wait := 0.0
var hidden := {}


func _process(delta: float) -> void:
	if game == null or game.camera == null or game.me.is_empty():
		return
	wait -= delta
	if wait <= 0.0:
		wait = 0.1
		_check()
	for p: Control in panels:
		p.modulate.a = move_toward(p.modulate.a, GHOST if hidden.get(p, false) else 1.0, delta * 5.0)


func _check() -> void:
	var to_screen: Transform2D = game.get_viewport().get_canvas_transform()
	var boxes := []
	for at in _important():
		var p: Vector2 = to_screen * Vector2(at)
		boxes.append(Rect2(p - Vector2(SIZE.x * 0.5, SIZE.y - 6.0), SIZE))
	var mouse: Vector2 = game.get_viewport().get_mouse_position()
	for p: Control in panels:
		var r := p.get_global_rect()
		if p == game.ui.hud.chat and not p.panel.visible:
			hidden[p] = false                                # строки без рамки ничего не закрывают и гаснут сами
			continue
		# чат во время набора и панель под курсором остаются видны
		var busy: bool = r.has_point(mouse) or (p == game.ui.hud.chat and p.panel.visible)
		hidden[p] = not busy and boxes.any(func(b): return b.intersects(r))


func _important() -> Array:
	var out := [game.my_pos]
	for v in FollowCamera.fighters(game, game.my_pos):
		out.append(v.position)
	for v in game.client_combat.zone_views.values():
		if is_instance_valid(v) and not v.z.get("stone", false):
			out.append(v.position)
	for v in game.loot_views.values():
		if v.position.distance_to(game.my_pos) < 160.0:
			out.append(v.position)
	return out
