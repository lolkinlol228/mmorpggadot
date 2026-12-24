extends Node
## Неподвижные предметы мира (десятки тысяч деревьев, домов и теней) разложены по квадратам,
## показаны только квадраты у экрана: иначе отрисовка каждый кадр перебирает весь мир.

const SIDE := 512.0
const REACH := 224.0            # насколько рисунок выступает за свою точку; кто крупнее, виден всегда

var chunks := {}                # квадрат -> [узлы с предметами]
var shown := {}                 # квадраты, видимые сейчас


## Забирает из слоя всё, что в нём уже стоит. Вызывать, пока там нет никого подвижного.
func take(layer: Node2D) -> void:
	var mine := {}
	for s in layer.get_children():
		if s is Sprite2D and not Rect2(-REACH, -REACH, REACH * 2, REACH * 2).encloses(s.transform.translated(-s.position) * s.get_rect()):
			continue
		var at := Vector2i((s.position / SIDE).floor())
		if not mine.has(at):
			var box := Node2D.new()
			box.y_sort_enabled = layer.y_sort_enabled
			box.visible = false
			mine[at] = box
			chunks.get_or_add(at, []).append(box)
		layer.remove_child(s)
		mine[at].add_child(s)
	for box in mine.values():
		layer.add_child(box)


func _process(_delta: float) -> void:
	var port := get_viewport()
	var view := (port.get_canvas_transform().affine_inverse() * port.get_visible_rect()).grow(REACH)
	var a := Vector2i((view.position / SIDE).floor())
	var b := Vector2i((view.end / SIDE).floor())
	var now := {}
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			now[Vector2i(x, y)] = true
	for at in shown:
		if not now.has(at):
			_show(at, false)
	for at in now:
		if not shown.has(at):
			_show(at, true)
	shown = now


func _show(at: Vector2i, on: bool) -> void:
	for box in chunks.get(at, []):
		box.visible = on
