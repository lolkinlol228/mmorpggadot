extends Node
## Один косметический ветер на viewport. В штиль объекты не обновляются.
const GUST_SECONDS := 2.4
const TRAVEL_SECONDS := 0.65
const CALM_MIN := 14.0
const CALM_MAX := 28.0
const MAX_ACTIVE := 96
const FRAME_STEP := 1.0 / 12.0
const VISIBILITY_STEP := 0.25
var entries := {}
var active: Array[Dictionary] = []
var gust_age := -1.0
var calm_left := 0.0
var _frame_wait := 0.0
var _visibility_wait := 0.0
var _origin := Vector2.ZERO
var _width := 640.0
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	_rng.randomize()
	calm_left = _rng.randf_range(4.0,8.0)
	set_process(false)

func register(sprite: Sprite2D, build: Callable) -> void:
	unregister(sprite.get_instance_id())
	entries[sprite.get_instance_id()] = {"sprite":weakref(sprite), "build":build, "visual":null}
	set_process(true)

func unregister(id: int) -> void:
	if entries.has(id):
		_rest(entries[id])
	entries.erase(id)
	active = active.filter(func(entry: Dictionary):
		var sprite = entry.sprite.get_ref()
		return is_instance_valid(sprite) and sprite.get_instance_id() != id)
	if entries.is_empty():
		set_process(false)

func _process(delta: float) -> void:
	if gust_age < 0.0:
		calm_left -= delta
		if calm_left <= 0.0:
			begin_gust()
		return
	gust_age += delta
	if gust_age >= GUST_SECONDS + TRAVEL_SECONDS:
		_end_gust()
		return
	_visibility_wait -= delta
	if _visibility_wait <= 0.0:
		_refresh_visible()
		_visibility_wait = maxf(0.0,_visibility_wait+VISIBILITY_STEP)
	_frame_wait -= delta
	if _frame_wait <= 0.0:
		_animate_visible()
		_frame_wait = maxf(0.0,_frame_wait+FRAME_STEP)

func begin_gust() -> void:
	gust_age = 0.0
	var rect := _world_rect()
	_origin = rect.position
	_width = rect.size.x
	_frame_wait = 0.0
	_visibility_wait = 0.0

func _end_gust() -> void:
	for entry in active:
		_rest(entry)
	active.clear()
	gust_age = -1.0
	calm_left = _rng.randf_range(CALM_MIN,CALM_MAX)
	for id in entries.keys():
		if not is_instance_valid(entries[id].sprite.get_ref()):
			entries.erase(id)
	if entries.is_empty():
		set_process(false)

func _world_rect() -> Rect2:
	var viewport := get_viewport()
	var inv := viewport.get_canvas_transform().affine_inverse()
	return inv * viewport.get_visible_rect()

func _refresh_visible() -> void:
	var rect := _world_rect().grow(48.0)
	var candidates: Array[Dictionary] = []
	for id in entries.keys():
		var entry: Dictionary = entries[id]
		var sprite = entry.sprite.get_ref()
		if not is_instance_valid(sprite):
			entries.erase(id)
			continue
		if not sprite.is_visible_in_tree():
			continue
		var bounds: Rect2 = sprite.get_global_transform() * sprite.get_rect()
		if rect.intersects(bounds):
			candidates.append(entry)
	var center := rect.get_center()
	candidates.sort_custom(func(a: Dictionary,b: Dictionary):
		return a.sprite.get_ref().global_position.distance_squared_to(center) < b.sprite.get_ref().global_position.distance_squared_to(center))
	if candidates.size() > MAX_ACTIVE:
		candidates.resize(MAX_ACTIVE)
	for entry in active:
		if not candidates.has(entry):
			_rest(entry)
	active = candidates
	for entry in active:
		if not is_instance_valid(entry.visual):
			var sprite: Sprite2D = entry.sprite.get_ref()
			entry.visual = entry.build.call(sprite)

func _animate_visible() -> void:
	var updated := {}
	for entry in active:
		var sprite = entry.sprite.get_ref()
		if not is_instance_valid(sprite) or not is_instance_valid(entry.visual):
			continue
		var delay := clampf((sprite.global_position.x-_origin.x)/maxf(1.0,_width),0.0,1.0)*TRAVEL_SECONDS
		var phase := clampf((gust_age-delay)/GUST_SECONDS,0.0,1.0)
		if phase <= 0.0 or phase >= 1.0:
			_rest(entry)
			continue
		var visual: Node2D = entry.visual
		sprite.self_modulate.a = 0.0
		visual.show()
		if visual is Sprite2D:
			visual.frame = mini(visual.hframes-1,int(phase*visual.hframes))
		else:
			var material: ShaderMaterial = visual.material
			if not updated.has(material):
				material.set_shader_parameter("gust_age",gust_age)
				material.set_shader_parameter("gust_origin",_origin.x)
				material.set_shader_parameter("gust_width",_width)
			updated[material] = true

func _rest(entry: Dictionary) -> void:
	var sprite = entry.sprite.get_ref()
	if is_instance_valid(sprite):
		sprite.self_modulate.a = 1.0
	if is_instance_valid(entry.visual):
		entry.visual.hide()
