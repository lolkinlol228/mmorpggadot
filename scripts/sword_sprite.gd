extends RefCounted
## Рисунок берётся с листа надетой вещи уже после окрашивания. При сборке
## клипа меняется ракурс, а силуэт гарды, материал и навершие общие.
var source:Image
var origin:Vector2
var direction:Vector2
var length:float

var small:bool
var ramp:Array[Color]=[]
var trim:Color
var grip_color:Color

func _init(layer:Image,compact:=false):
	small=compact
	source=layer.get_region(layer.get_used_rect())
	origin=Vector2(4,3) if small else Vector2(3,4)
	var point:=Vector2(source.get_size()-Vector2i.ONE)
	direction=origin.direction_to(point)
	length=point.distance_to(origin)
	# Cross sections in the original idle cells, after rarity and relic tint.
	if compact:
		var long_blade:=source.get_width()>15
		var section:=[Vector2i(0,1),Vector2i(8,7),Vector2i(10,7),Vector2i(10,7),Vector2i(10,6),Vector2i(0,1)]
		if long_blade:
			section=[Vector2i(7,7),Vector2i(8,7),Vector2i(9,7),Vector2i(10,7),Vector2i(11,7),Vector2i(13,7)]
		for pixel in section:ramp.append(source.get_pixelv(pixel))
		trim=source.get_pixel(6,4)
		grip_color=source.get_pixel(3,2)
	else:
		for x in range(4,10):ramp.append(source.get_pixel(x,7))
		trim=source.get_pixel(5,4)
		grip_color=source.get_pixel(3,2)

# Блики на узкой грани не должны рассыпаться при повороте.
# Считываем поперечное сечение клинка с исходной пиксельной сетки.
func _edge(target:Image,grip:Vector2,axis:Vector2,reach:float):
	var horizontal:=absf(axis.x)>=absf(axis.y)
	var stride:=maxf(absf(axis.x),absf(axis.y))
	var step:=axis/stride
	var normal:=axis.orthogonal()
	var across:=Vector2i(0,signi(roundi(normal.y))) if horizontal else Vector2i(signi(roundi(normal.x)),0)
	var bands:=[0,1,3,5] if stride>0.90 else [0,1,2,3,5]
	if small:bands=[0,3,4,5] if stride>0.90 else [0,1,2,4,5]
	var end:=roundi(reach*stride)
	for i in range(roundi(3.5*stride),end+1):
		var center:=grip+step*i
		var start:=Vector2i((center-Vector2(across)*((bands.size()-1)*0.5)).round())
		for j in bands.size():
			if i==end and j!=int(bands.size()/2):continue
			if i==end-1 and j in [0,bands.size()-1]:continue
			var shade:int=3 if i==end else bands[j]
			var color:=ramp[shade]
			target.set_pixelv(start+across*j,color)


func draw(target:Image,grip:Vector2,tip:Vector2):
	var axis:=grip.direction_to(tip)
	var ratio:=length/tip.distance_to(grip)
	var normal:=axis.orthogonal()
	var size:=source.get_size()
	if axis.dot(direction)>0.999 and absf(ratio-1.0)<0.01:
		target.blend_rect(source,Rect2i(Vector2i.ZERO,size),Vector2i(grip-origin))
		return
	_edge(target,grip,axis,tip.distance_to(grip))
	# The guard follows the same axis, independently of the outfit or boots.
	var half_width:=3.0 if small else 3.85
	for y in range(-5,6):
		for x in range(-5,6):
			var offset:=Vector2(x,y)
			var d:=offset.dot(axis)
			var w:=absf(offset.dot(normal))
			var point:=Vector2i(grip+offset)
			if absf(d-2.6)<=1.18 and w<=half_width:
				target.set_pixelv(point,trim if d>2.0 and w<half_width-0.45 else ramp[0])
			elif d>=-4.45 and d<2.8 and w<=1.2:
				target.set_pixelv(point,ramp[0] if w>0.82 else (trim if d< -3.0 else grip_color))
