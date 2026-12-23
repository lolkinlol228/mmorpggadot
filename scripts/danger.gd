extends Node2D
## Опасное место, проступившее на земле. Геометрию даёт тот, кто бьёт; здесь только вид - shaders/danger.gdshader.
const LOOK := preload("res://shaders/danger.gdshader")
const FORMS := {"circle": 0, "ring": 1, "cone": 2, "line": 3}
const WEAVES := {"goo": 1, "blood": 1, "water": 1, "burst": 1, "web": 2, "frost": 2, "sound": 3, "echo": 3, "shade": 3, "spark": 3, "wind": 3, "melt": 1, "steam": 3, "chalk": 4, "mold": 4, "claw": 4, "cut": 4, "wolf": 4, "ember": 5, "storm": 6}
enum {SWING, HIT, LIE, SHIELD}

var paint := ShaderMaterial.new()
var reach := 0.0


func _init() -> void:
	paint.shader = LOOK
	material = paint
	visible = false


## Слой земли: выше травы, ниже всех фигур. Живёт столько же, сколько хозяин.
static func under(owner_view: Node2D) -> Node2D:
	var mark: Node2D = load("res://scripts/danger.gd").new()
	var layer := owner_view.get_parent()
	var ground := layer.get_parent() if layer else null
	if ground is Node2D and not layer is Window:
		ground.add_child(mark)
		ground.move_child(mark, layer.get_index())
		owner_view.tree_exited.connect(mark.queue_free)
	else:
		mark.show_behind_parent = true
		mark.top_level = true
		owner_view.add_child(mark)
	return mark


## area: {shape, r, inner, half, width, dir}; look - чем бьют, от него узор.
func lay(area: Dictionary, ink: Color, look: String, phase: int, k: float, clock: float, fade := 1.0) -> void:
	visible = true
	var r := float(area.r)
	if not is_equal_approx(reach, r):
		reach = r
		queue_redraw()
	paint.set_shader_parameter("form", FORMS.get(str(area.shape), 0))
	paint.set_shader_parameter("phase", phase)
	paint.set_shader_parameter("weave", WEAVES.get(look, 0))
	paint.set_shader_parameter("r", r)
	paint.set_shader_parameter("inner", float(area.get("inner", 0.0)))
	paint.set_shader_parameter("half_angle", float(area.get("half", PI)))
	paint.set_shader_parameter("width", float(area.get("width", 8.0)))
	paint.set_shader_parameter("dir", Vector2(area.get("dir", Vector2.RIGHT)).normalized())
	paint.set_shader_parameter("k", clampf(k, 0.0, 1.0))
	paint.set_shader_parameter("fade", fade)
	paint.set_shader_parameter("clock", clock)
	paint.set_shader_parameter("refuge", bool(area.get("pulse", false)))
	paint.set_shader_parameter("ink", ink)


func _draw() -> void:
	var side := ceilf(reach) + 5.0
	draw_rect(Rect2(-side, -side, side * 2.0, side * 2.0), Color.WHITE)


## Кольцо из отдельных точек: щит, водоворот, остаток времени. Рисует прямо на canvas.
static func ticks(canvas: CanvasItem, at: Vector2, r: float, ink: Color, from := -PI / 2.0, turn := TAU) -> void:
	var n := maxi(1, roundi(absf(turn) * r / 6.0))
	for i in n:
		var spot := (at + Vector2.from_angle(from + turn * (i + 0.5) / n) * r).round()
		canvas.draw_rect(Rect2(spot - Vector2(2, 1), Vector2(4, 4)), Color(0.08, 0.07, 0.1, ink.a * 0.6))
		canvas.draw_rect(Rect2(spot - Vector2(1, 1), Vector2(3, 2)), ink)
