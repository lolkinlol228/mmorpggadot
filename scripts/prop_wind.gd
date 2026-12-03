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
