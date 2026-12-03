extends RefCounted
## Общие материалы для декораций и добываемых растений. Основания привязаны в шейдере.
const SHADER := preload("res://shaders/prop_wind.gdshader")
const PRESETS := {
	"pine":[0,1.2,0.86], "pine_big":[0,1.4,0.88], "pine_small":[0,1.0,0.84],
	"birch":[0,1.0,0.77], "old_pine":[0,1.2,0.86], "oak":[0,1.0,0.79],
	"bush":[0,0.85,0.88], "bush_berry":[0,0.85,0.88],
	"herb":[0,0.95,0.83], "flax":[0,1.1,0.84], "mushrooms":[0,0.6,0.8],
	"planter":[0,0.95,0.55], "planter2":[0,0.95,0.55],
	"scarecrow":[1,1.1,0.82], "laundry":[2,1.1,0.82]}
static var materials := {}
static var layers := {}
static var meshes := {}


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
	var material := for_kind(kind)
	if material == null:
		return
	var original := sprite.texture
	var moving := original
	var mode := int(PRESETS[kind][0])
	if mode > 0:
		var split := _split_garment(original,mode)
		sprite.texture = split[0]
		moving = split[1]
	else:
		sprite.self_modulate.a = 0.0
	var mesh := MeshInstance2D.new()
	mesh.name = "WindMesh"
	mesh.texture = moving
	mesh.mesh = _grid(original.get_size(),sprite.offset)
	mesh.material = material
	mesh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.add_child(mesh)


static func _split_garment(texture: Texture2D, mode: int) -> Array:
	var key := str(texture.get_rid()) + ":" + str(mode)
	if layers.has(key):
		return layers[key]
	var base := texture.get_image()
	if base.is_compressed():
		base.decompress()
	base.convert(Image.FORMAT_RGBA8)
	var size := base.get_size()
	var cloth := Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	var mask := PackedByteArray()
	mask.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			var uv := Vector2(x,y) / Vector2(size)
			var c := base.get_pixel(x,y)
			var selected: bool
			if mode == 1:
				selected = uv.y > 0.22 and uv.y < 0.79 and c.r > c.g * 1.13 and c.r > c.b * 1.15
			else:
				selected = uv.x > 0.23 and uv.x < 0.78 and uv.y > 0.30 and uv.y < 0.90 and c.r > c.b * 0.95 and c.g > c.r * 0.77
			if selected and c.a > 0.1:
				mask[y*size.x+x] = 1
	for y in size.y:
		for x in size.x:
			if mask[y*size.x+x] == 1:
				cloth.set_pixel(x,y,base.get_pixel(x,y))
				base.set_pixel(x,y,Color.TRANSPARENT)
	var result := [ImageTexture.create_from_image(base),ImageTexture.create_from_image(cloth)]
	layers[key] = result
	return result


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
