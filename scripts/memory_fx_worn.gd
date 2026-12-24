extends Node2D
## Знак надетой реликвии, чья судьба решена (relic_memory.gd). Помнит: время от времени от вещи отлетает след прежнего хозяина
## и плывёт в сторону его места. Забыла: на снаряжении изредка холодный блик, и больше ничего. Не больше двух рисунков сразу.

const Memory := preload("res://scripts/relic_memory.gd")
const SHEET := preload("res://assets/custom/vfx/memory_motes.png")
## Порядок знаков на листе, как в draw.py.
const ORDER := ["acid_blade", "moon_bow", "tusk_axe", "weaver_cloak", "hive_amulet", "winter_plate", "silent_dagger", "storm_feather", "deep_shield", "dawn_scepter", "soul_lantern", "shadow_fang", "mountain_hammer", "bell_hammer", "backwater_charm", "master_apron", "choir_fork", "mirror_visor", "ataman_cloak", "bog_boots", "spare_minute"]
const KEEP_EVERY := 3.4
const CLEAN_EVERY := 5.2
const FLOAT := 2.0                     # сколько плывёт след
const COLD := [Color("f4fbff"), Color("a8c8dc")]
const SPOT := {"weapon": Vector2(9, -13), "body": Vector2(-3, -12), "head": Vector2(-4, -27), "feet": Vector2(3, -2), "offhand": Vector2(-8, -11)}

var it := {}
var t := 0.0
var idle := 0.0                        # сколько кадр героя не звал: вещь сняли


static func hold(view, item: Dictionary) -> void:
	var name := "Memory_" + str(item.get("base", ""))
	var n = view.get_node_or_null(name)
	if n == null:
		if Memory.way(item) == "" or not Memory.LIST.has(str(item.get("base", ""))) or view.has_meta(name):
			return
		n = load("res://scripts/memory_fx_worn.gd").new()
		n.name = name
		n.t = -fposmod(name.hash() * 0.01, 1.6)               # вещи не дышат в такт
		n.z_index = 1
		view.set_meta(name, true)
		n.tree_exited.connect(func():
			if is_instance_valid(view):
				view.remove_meta(name))
		view.add_child.call_deferred(n)
	n.it = item
	n.idle = 0.0


func _ready() -> void:
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED


func _process(delta: float) -> void:
	t += delta
	idle += delta
	if idle > 0.4 or Memory.way(it) == "":
		queue_free()
		return
	var span := KEEP_EVERY if Memory.way(it) == "keep" else CLEAN_EVERY
	if t >= span:
		t -= span
		queue_redraw()
	elif t >= 0.0 and t < FLOAT + 0.1:
		queue_redraw()


func _draw() -> void:
	if t < 0.0 or it.is_empty():
		return
	if Memory.way(it) == "keep":
		_track()
	else:
		_glint()


## След хозяина уплывает туда, где тот жил.
func _track() -> void:
	if t > FLOAT:
		return
	var id := str(it.base)
	var hero: Vector2 = get_parent().position
	var way: Vector2 = Memory.LIST[id].at - hero
	way = way.normalized() if way.length() > 30.0 else Vector2(0, -0.5)
	var u := t / FLOAT
	if u > 0.72 and int(t * 16.0) % 2:                           # тает миганием
		return
	var at := (Vector2(0, -15) + way * Vector2(1, 0.8) * (10.0 + 22.0 * u) + Vector2(way.y, -way.x) * sin(u * 5.0) * 3.0).round()
	var c: Color = load("res://scripts/memory_fx.gd").tones(id)["light" if u > 0.12 and u < 0.6 else "mid"]
	draw_texture_rect_region(SHEET, Rect2(at - Vector2(4, 4), Vector2(9, 9)), Rect2(ORDER.find(id) * 9, 0, 9, 9), c)


## Холодный блик: загорелся, крестом, погас.
func _glint() -> void:
	if t > 0.42:
		return
	var at: Vector2 = SPOT.get(str(Items.BASES[it.base].slot), SPOT.body)
	var f := int(t / 0.07)
	var arm: int = [0, 1, 3, 2, 1, 0][mini(f, 5)]
	draw_rect(Rect2(at - Vector2(arm, 0), Vector2(arm * 2 + 1, 1)), COLD[1])
	draw_rect(Rect2(at - Vector2(0, arm), Vector2(1, arm * 2 + 1)), COLD[1])
	if arm > 1:
		draw_rect(Rect2(at - Vector2(1, 0), Vector2(3, 1)), COLD[0])
		draw_rect(Rect2(at - Vector2(0, 1), Vector2(1, 3)), COLD[0])
	draw_rect(Rect2(at, Vector2.ONE), Color.WHITE)
