extends RefCounted
## Ячейка 48 px. Координаты локтя, кулака и острия для малых листов.
## Разворот корпуса и опора остаются на расовых слоях.
const KEYS := [
	[[32,24,34,22,45,17],[32,21,34,18,39,6],[33,23,35,24,46,29],
	 [30,26,28,29,24,41],[27,26,23,28,11,33],[31,26,32,29,43,36]],
	[[32,23,34,20,41,9],[33,20,33,16,29,4],[33,19,35,16,42,5],
	 [33,20,36,21,46,17],[33,23,36,25,46,28],[32,24,34,24,44,18]],
	[[27,26,31,24,44,22],[28,23,31,19,32,6],[29,22,32,20,42,10],
	 [29,23,33,24,46,26],[28,25,32,28,41,37],[26,26,28,29,39,36]],
]

static func mask_layer(src:Image,layer:String)->Image:
	if layer not in ["weapon","weapon_back","arms_front","hands"]:return src
	var out:=src.duplicate()
	for row in 3:
		for col in range(18,24):
			var left:=0 if row==2 or layer.begins_with("weapon") else 23
			out.fill_rect(Rect2i(col*48+left,row*48,48-left,48),Color.TRANSPARENT)
	return out

static func line(dst:Image,a:Vector2,b:Vector2,c:Color,width:=1):
	var steps:=maxi(1,ceili(a.distance_to(b)*1.5))
	for i in steps+1:
		var p:=Vector2i(a.lerp(b,float(i)/steps).round())
		dst.fill_rect(Rect2i(p-Vector2i.ONE*(width/2),Vector2i(width,width)),c)

static func sample(layer:Image,level:float)->Color:
	var colors: Array[Color]=[]
	for y in 48:
		for x in range(18*48,19*48):
			var color:=layer.get_pixel(x,y)
			if color.a>0.6:colors.append(color)
	colors.sort_custom(func(a,b):return a.get_luminance()<b.get_luminance())
	return colors[roundi((colors.size()-1)*level)] if colors.size()>0 else Color("#999da1")

static func draw(out:Image,layers:Dictionary,dy:int,w:int):
	var skin:=sample(layers.hands,0.95)
	var cloth:=sample(layers.arms_front,0.6)
	var steel:=sample(layers.weapon,0.9)
	var dark:=Color("#242127")
	var light:=steel.lerp(Color("#fffcea"),0.62)
	for row in 3:
		for i in 6:
			var k:Array=KEYS[row][i]
			var base:=Vector2((18+i)*48,row*48+dy)
			var shoulder:=base+Vector2(24 if row==2 else 29+w/2,22)
			var elbow:=base+Vector2(k[0],k[1])
			var fist:=base+Vector2(k[2],k[3])
			var tip:=base+Vector2(k[4],k[5])
			var axis:=fist.direction_to(tip)
			var edge:=axis.orthogonal()
			var guard:=fist+axis*3
			for width in [5,3]:
				var shade:=dark if width==5 else cloth
				line(out,shoulder,elbow,shade,width)
				line(out,elbow,fist,shade,width)
			line(out,shoulder+Vector2.UP,elbow+Vector2.UP,cloth.lightened(0.28))
			line(out,guard,tip-axis,dark,3)
			line(out,guard,tip,light)
			line(out,guard-edge,tip-axis-edge,steel)
			line(out,guard-edge*2,guard+edge*2,Color("#ad8654"),2)
			line(out,fist-axis*3,fist+axis*2,dark,2)
			line(out,fist,fist,skin,3)
			line(out,fist-Vector2.ONE,fist+Vector2.UP,skin.lightened(0.25))
