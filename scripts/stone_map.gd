extends Control
## Карта путевых камней в окне камня: локации прямоугольниками, камни там, где стоят в мире.
## Проснувшийся камень светится и по нажатию переводит; у спящего при наведении написано, как его разбудить.

const Kit := preload("res://scripts/ui_kit.gd")
const Stones := preload("res://scripts/way_stones.gd")
const STONE := preload("res://assets/custom/props/way_stone.png")
const STONE_LIT := preload("res://assets/custom/props/way_stone_lit.png")
const FILL := {"town": Color("5a4a3a"), "meadow": Color("4d6b3a"), "forest": Color("2f4a2e"), "highlands": Color("5a6470"),
	"burnt": Color("4a3a36"), "arena": Color("55524a"), "cave": Color("2e2c36"), "mine": Color("2a3440")}
const PAD := 8.0
const DIR := "res://assets/custom/world/regions/"
const MINE_FLOOR := preload("res://assets/custom/world/mine_floor.png")
const ROAD := Color(0.86, 0.72, 0.48, 0.55)

var me: Dictionary
var here := ""                     # у какого камня стоит герой
var travel: Callable               # func(id)
var view := Rect2()                # какую часть мира показываем
var t := 0.0
var _tex := {}


func setup(player: Dictionary, at: String, on_travel: Callable) -> void:
	me = player
	here = at
	travel = on_travel
	custom_minimum_size = Vector2(340, 224)
	mouse_filter = Control.MOUSE_FILTER_PASS
	for id in World.regions:
		view = World.regions[id].rect if view.size == Vector2.ZERO else view.merge(World.regions[id].rect)
	for c in get_children():
		c.queue_free()
	var awake_here := Stones.awake(me, here)
	for id in Stones.STONES:
		var s: Dictionary = Stones.STONES[id]
		var ready := Stones.awake(me, id)
		var b := TextureButton.new()
		b.texture_normal = STONE_LIT if ready else STONE
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.size = Vector2(14, 20)
		b.position = to_map(s.pos) - Vector2(7, 18)
		b.focus_mode = Control.FOCUS_NONE
		b.modulate = Color.WHITE if ready else Color(0.75, 0.75, 0.8, 0.8)
		if id == here:
			b.tooltip_text = "%s\nТы здесь.%s" % [s.name, "" if ready else " Камень спит: " + str(s.how) + "."]
		elif ready:
			b.tooltip_text = "%s\nПерейти сюда: три секунды стоя, бесплатно.%s" % [s.name, "" if awake_here else " Сначала разбуди камень, у которого стоишь."]
			b.disabled = not awake_here
			b.pressed.connect(func(): travel.call(id))
		else:
			b.tooltip_text = "%s · спит\n%s." % [s.name, s.how]
		add_child(b)
		var l := Kit.label(str(s.short), 9, Kit.GOLD if ready else Color(0.62, 0.62, 0.68))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.position = to_map(s.pos) + Vector2(-20, 2)
		l.size = Vector2(40, 10)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))   # читается поверх дорог и травы
		l.add_theme_constant_override("outline_size", 3)
		add_child(l)


func _ground(id: String) -> Texture2D:
	if id == "mine":
		return MINE_FLOOR
	if not _tex.has(id):
		_tex[id] = load(DIR + id + ".png") if ResourceLoader.exists(DIR + id + ".png") else null
	return _tex[id]


func to_map(p: Vector2) -> Vector2:
	var k := minf((custom_minimum_size.x - PAD * 2.0) / view.size.x, (custom_minimum_size.y - PAD * 2.0) / view.size.y)
	var used := view.size * k
	var origin := (custom_minimum_size - used) * 0.5
	return (origin + (p - view.position) * k).round()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), Color(0.07, 0.07, 0.09))
	for id in World.regions:
		var r: Rect2 = World.regions[id].rect
		var a := to_map(r.position)
		var box := Rect2(a, to_map(r.end) - a)
		draw_rect(box, FILL.get(id, Color("444")))
		var tex := _ground(id)                     # тот же рисунок местности, что на миникарте
		if tex != null:
			draw_texture_rect(tex, box, false, Color(0.95, 0.95, 1.0))
		draw_rect(box.grow(1), Color(0, 0, 0, 0.75), false, 1.0)
	for road in World.zones.get("roads", []):
		for i in road.size() - 1:
			draw_line(to_map(Vector2(road[i][0], road[i][1])), to_map(Vector2(road[i + 1][0], road[i + 1][1])), ROAD, 1.0)
	for id in Stones.STONES:                       # проснувшийся камень светится
		if Stones.awake(me, id):
			var at := to_map(Stones.STONES[id].pos) - Vector2(0, 8)
			draw_circle(at, 9.0, Color(0.45, 0.95, 0.9, 0.22))
			draw_circle(at, 6.0, Color(0.45, 0.95, 0.9, 0.25))
	if here != "" and Stones.STONES.has(here):
		var at := to_map(Stones.STONES[here].pos) - Vector2(0, 8)
		draw_arc(at, 11.0 + sin(t * 4.0) * 1.5, 0, TAU, 24, Color(1, 0.85, 0.4, 0.9), 1.5)
