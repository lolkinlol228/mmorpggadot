extends Node2D
## Свет освещает поверхности, не рисуя цветной диск поверх спрайтов и подписей.

var radius := 26.0
var flicker := false
var t := 0.0
var light: PointLight2D
static var falloff: GradientTexture2D


func _ready() -> void:
	if falloff == null:
		falloff=GradientTexture2D.new()
		falloff.width=128
		falloff.height=128
		falloff.fill=GradientTexture2D.FILL_RADIAL
		falloff.fill_from=Vector2(0.5,0.5)
		falloff.fill_to=Vector2(1.0,0.5)
		var gradient:=Gradient.new()
		gradient.offsets=PackedFloat32Array([0.0,0.18,0.5,0.78,1.0])
		gradient.colors=PackedColorArray([Color.WHITE,Color(0.82,0.82,0.82),Color(0.3,0.3,0.3),Color(0.06,0.06,0.06),Color(0,0,0)])
		falloff.gradient=gradient
	light=PointLight2D.new()
	light.texture=falloff
	light.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	light.color=Color(1.0,0.82,0.61)
	light.range_z_max=0                          # подписи (z=40/50) и HUD не освещаются
	light.blend_mode=Light2D.BLEND_MODE_ADD
	add_child(light)
	t=randf()*20.0
	_process(0.0)


func _process(delta: float) -> void:
	if light == null: return
	t += delta
	var world=Engine.get_main_loop().root.get_node_or_null("World")
	var night: float=float(world.night) if world != null else 0.0
	var pulse:=1.0+(sin(t*4.3)*0.025+sin(t*7.1)*0.015 if flicker else 0.0)
	light.energy=(0.13+night*0.5)*pulse
	light.texture_scale=radius*2.0/128.0*(1.0+night*0.12)
