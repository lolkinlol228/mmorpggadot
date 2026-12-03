extends RefCounted
## Регистрация без кадровых callback у отдельных объектов. Ресурсы создаются по видимости.
const SHADER := preload("res://shaders/prop_wind.gdshader")
const Controller := preload("res://scripts/wind_controller.gd")
const PRESETS := {
	"pine":[1.2,0.86], "pine_big":[1.4,0.88], "pine_small":[1.0,0.84],
	"birch":[1.0,0.77], "old_pine":[1.2,0.86], "oak":[1.0,0.79],
	"bush":[0.85,0.88], "bush_berry":[0.85,0.88],
	"herb":[0.95,0.83], "flax":[1.1,0.84]}
const DRAWN := ["laundry", "scarecrow", "planter", "planter2"]
const FRAME_COUNT := 24
static var materials := {}
static var meshes := {}
static var sheets := {}
static var controllers := {}

static func apply_to(sprite: Sprite2D, kind: String) -> void:
	if not sprite.is_inside_tree():
		sprite.tree_entered.connect(func(): apply_to(sprite,kind),CONNECT_ONE_SHOT)
		return
	var viewport := sprite.get_viewport()
	var id := viewport.get_instance_id()
	var controller = controllers.get(id)
	if is_instance_valid(controller):
		controller.unregister(sprite.get_instance_id())
	var previous := sprite.get_node_or_null("WindVisual")
	if previous:
		sprite.remove_child(previous)
		previous.queue_free()
	sprite.self_modulate = Color.WHITE
	sprite.material = null
	if not PRESETS.has(kind) and not kind in DRAWN:
		return
	if not is_instance_valid(controller):
		controller = Controller.new()
		controller.name = "AmbientWind"
		controllers[id] = controller
		viewport.call_deferred("add_child",controller)
	controller.register(sprite,func(target: Sprite2D): return _build(target,kind))

static func _build(sprite: Sprite2D, kind: String) -> Node2D:
	var visual: Node2D
	if kind in DRAWN:
		if not sheets.has(kind):
			sheets[kind] = load("res://assets/custom/props/" + kind + "_wind.png")
		var frame := Sprite2D.new()
		frame.texture = sheets[kind]
		frame.hframes = FRAME_COUNT
		frame.centered = false
		frame.offset = sprite.offset
		visual = frame
	else:
		if not materials.has(kind):
			var material := ShaderMaterial.new()
			material.shader = SHADER
			material.set_shader_parameter("strength",PRESETS[kind][0])
			material.set_shader_parameter("anchor",PRESETS[kind][1])
			materials[kind] = material
		var mesh := MeshInstance2D.new()
		mesh.texture = sprite.texture
		mesh.mesh = _grid(sprite.texture.get_size(),sprite.offset)
		mesh.material = materials[kind]
		visual = mesh
	visual.name = "WindVisual"
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.hide()
	sprite.add_child(visual)
	return visual

static func _grid(size: Vector2, offset: Vector2) -> ArrayMesh:
	var key := str(size) + ":" + str(offset)
	if meshes.has(key):
		return meshes[key]
	var columns := maxi(2,ceili(size.x / 4.0))
	var rows := maxi(2,ceili(size.y / 4.0))
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for y in rows+1:
		for x in columns+1:
			var point := Vector2(float(x)/columns,float(y)/rows)
			vertices.append(offset + point * size)
			uv.append(point)
	for y in rows:
		for x in columns:
			var i := y*(columns+1)+x
			indices.append_array(PackedInt32Array([i,i+1,i+columns+1,i+1,i+columns+2,i+columns+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	meshes[key] = mesh
	return mesh
