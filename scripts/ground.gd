extends Node2D
## Земля локаций (картинки из tools/art/regions.py, каждая на своём месте мира) и названия мест.

const Sites := preload("res://scripts/adventure_sites.gd")
const MINE_FLOOR := preload("res://assets/custom/world/mine_floor.png")   # tools/art/mine.py
const DIR := "res://assets/custom/world/regions/"

var _grounds: Array = []    # [Texture2D, Vector2]


func _ready() -> void:
	z_index = -10
	for id in World.regions:
		if id != "mine":
			_grounds.append([load(DIR + id + ".png"), World.regions[id].rect.position])
	for l in World.zones.get("labels", []):
		var lab := Label.new()
		lab.z_index = 45                   # названия мест не прячутся за домами
		lab.z_as_relative = false
		lab.text = l[0]
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.size = Vector2(200, 14)
		lab.position = Vector2(l[1] - 100, l[2] - 7)
		lab.add_theme_font_size_override("font_size", 18)
		lab.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7, 0.55))
		lab.add_theme_constant_override("outline_size", 4)
		lab.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
		add_child(lab)


	for l in World.mine_lights:                       # фонари шахты: тёплое пятно поверх всего
		var g := Node2D.new()
		g.position = Vector2(l[0], l[1] + 3)
		g.z_index = 5
		g.z_as_relative = false
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = mat
		g.set_script(load("res://scripts/glow.gd"))
		g.set("radius", float(l[2]) * 0.5)
		g.set("flicker", true)
		add_child(g)


func _draw() -> void:
	draw_rect(Rect2(Vector2(-400, -400), World.size + Vector2(800, 800)), Color(0.05, 0.06, 0.06))   # пустота между локациями
	for g in _grounds:
		draw_texture(g[0], g[1])
	draw_texture(MINE_FLOOR, Sites.MINE.position)
