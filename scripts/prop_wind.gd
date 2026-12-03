extends RefCounted
## Нарисованные фазы для ткани и цветов; слабый ветер сеткой для прочих растений.
const SHADER := preload("res://shaders/prop_wind.gdshader")
const PRESETS := {
	"pine":[0,1.2,0.86], "pine_big":[0,1.4,0.88], "pine_small":[0,1.0,0.84],
	"birch":[0,1.0,0.77], "old_pine":[0,1.2,0.86], "oak":[0,1.0,0.79],
	"bush":[0,0.85,0.88], "bush_berry":[0,0.85,0.88],
	"herb":[0,0.95,0.83], "flax":[0,1.1,0.84], "mushrooms":[0,0.6,0.8],
	}
static var materials := {}
static var meshes := {}
static var animations := {}
const DRAWN := ["laundry", "scarecrow", "planter", "planter2"]


static func for_kind(kind: String) -> ShaderMaterial:
	if not PRESETS.has(kind):
		return null
	if not materials.has(kind):
		var material := ShaderMaterial.new()
		material.shader = SHADER
		var p: Array = PRESETS[kind]
		material.set_shader_parameter("kind", p[0])
		material.set_shader_parameter("strength", p[1])
		material.set_shader_parameter("anchor", p[2])
		materials[kind] = material
	return materials[kind]


static func apply_to(sprite: Sprite2D, kind: String) -> void:
	var previous := sprite.get_node_or_null("WindMesh")
	if previous:
		previous.hide()
		sprite.remove_child(previous)
		previous.queue_free()
	sprite.self_modulate = Color.WHITE
	sprite.material = null
	if kind in DRAWN:
		_drawn_animation(sprite,kind)
		return
	var material := for_kind(kind)
	if material == null:
		return
	var original := sprite.texture
	sprite.self_modulate.a = 0.0
	var mesh := MeshInstance2D.new()
	mesh.name = "WindMesh"
	mesh.texture = original
	mesh.mesh = _grid(original.get_size(),sprite.offset)
	mesh.material = material
	mesh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.add_child(mesh)


static func _drawn_animation(sprite: Sprite2D, kind: String) -> bool:
	var path := "res://assets/custom/props/" + kind + "_wind.png"
	if not ResourceLoader.exists(path):
		return false
	if not animations.has(kind):
		var sheet: Texture2D = load(path)
		var frames := SpriteFrames.new()
		frames.set_animation_speed("default",6.0)
		var size := Vector2(sheet.get_width()/9.0,sheet.get_height())
		for i in 9:
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(Vector2(i*size.x,0),size)
			frames.add_frame("default",frame)
		animations[kind] = frames
	var animation := AnimatedSprite2D.new()
	animation.name = "WindMesh"
	animation.centered = false
	animation.offset = sprite.offset
	animation.sprite_frames = animations[kind]
	animation.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	animation.frame = posmod(int(sprite.position.x*0.19+sprite.position.y*0.13),9)
	sprite.self_modulate.a = 0.0
	sprite.add_child(animation)
	animation.play()
	return true


static func _grid(size: Vector2, offset: Vector2) -> ArrayMesh:
	var key := str(size) + ":" + str(offset)
	if meshes.has(key):
		return meshes[key]
	var columns := maxi(2,ceili(size.x / 2.0))
	var rows := maxi(2,ceili(size.y / 2.0))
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
