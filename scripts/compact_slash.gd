extends RefCounted
## Плечо, локоть, кисть и кончик. На 48 px боковой разворот короче,
## на спине оружие уходит за силуэт и выходит у противоположного плеча.
const Blade=preload("res://scripts/sword_sprite.gd")
const Balance=preload("res://scripts/sword_balance.gd")
# Координаты на сетке 48 px, до поправки на ширину плеч и рост.
const FREE := [
	[[14,20,Balance.LOW],[15,20,Balance.FOLD],[13,20,Balance.RELEASE],
	 [10,21,Balance.OPEN],[8,21,Balance.TRAIL],[14,20,Balance.RESTORE]],
	[[14,20,Balance.BACK_LOW],[13,20,Balance.BACK_LIFT],[12,19,Balance.BACK_LIFT],
	 [11,19,Balance.BACK_TURN],[8,20,Balance.BACK_TRAIL],[14,20,Balance.BACK_LOW]],
	[[23,20,Balance.SIDE_LOW],[22,22,Balance.SIDE_UP],[22,20,Balance.SIDE_TUCK],
	 [13,20,Balance.SIDE_SWEEP],[11,21,Balance.SIDE_END],[18,20,Balance.SIDE_IN]],
]
# Вынос 92 мс, два быстрых кадра, удержание конца 76 мс (Slynyrd: держать follow-through),
# короткий возврат. Контакт 108 мс приходится на начало кадра удара — на нём и пауза попадания.
const TIMING := [30,62,16,22,76,34]
const BACK_TIMING := [32,24,42,20,62,60]
const KEYS := [
	[[28,22,30,26,33,25,45,28],[28,21,32,23,34,18,36,5],[28,22,31,25,33,24,46,20],
	 [27,23,29,26,28,29,24,41],[25,23,22,26,19,28,7,33],[28,22,29,26,29,29,35,39]],
	[[28,22,31,25,35,22,45,15],[28,21,32,22,35,18,43,7],[28,20,32,18,33,15,33,3],
	 [27,20,31,18,32,14,24,2],[25,21,21,21,17,21,5,19],[28,22,30,24,31,22,34,12]],
	[[23,22,24,26,28,25,41,23],[22,22,26,25,31,21,32,7],[25,22,28,24,32,21,41,10],
	 [27,22,30,25,33,24,46,28],[27,23,28,27,32,29,41,38],[25,22,26,26,28,29,38,37]],
]
const LEAN := [[0,1,0,-1,-2,0],[0,1,0,-1,-2,0],[0,-1,0,2,2,0]]

static func mask_layer(src:Image,layer:String,plate:=false)->Image:
	if layer in ["legs","feet","skirt","tail"]:return src
	var out:=src.duplicate()
	for row in 3:
		for col in range(18,24):
			var origin:=Vector2i(col*48,row*48)
			var offset:int=LEAN[row][col-18]
			var width:=48
			if layer.begins_with("weapon"):width=0
			if layer in ["arms_front","arms_back","hands","hands_back"]:width=0
			if width==48 and offset==0:continue
			out.fill_rect(Rect2i(origin,Vector2i(48,48)),Color.TRANSPARENT)
			if width==0:continue
			if layer=="torso":
				# Пояс остаётся над ногами, грудь поворачивается за плечом.
				for y in range(48):
					var dx:=roundi(offset*clampf((28-y)/6.0,0,1))
					if plate and y<=25:dx=offset
					out.blit_rect(src,Rect2i(origin.x,origin.y+y,width,1),origin+Vector2i(dx,y))
			else:
				out.blit_rect(src,Rect2i(origin,Vector2i(width,48)),origin+Vector2i(offset,0))
	return out

static func line(dst:Image,a:Vector2,b:Vector2,c:Color,width:=1):
	var steps:=maxi(1,ceili(a.distance_to(b)*1.5))
	for i in steps+1:
		var p:=Vector2i(a.lerp(b,float(i)/steps).round())
		dst.fill_rect(Rect2i(p-Vector2i.ONE*(width/2),Vector2i(width,width)),c)

static func sample(layer:Image,level:float,region:=Rect2i(18*48,0,48,48))->Color:
	var colors: Array[Color]=[]
	for y in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			var color:=layer.get_pixel(x,y)
			if color.a>0.6:colors.append(color)
	colors.sort_custom(func(a,b):return a.get_luminance()<b.get_luminance())
	return colors[roundi((colors.size()-1)*level)] if colors.size()>0 else Color("#999da1")

static func free_arm(out:Image,cell:Rect2i,row:int,i:int,dy:int,w:int,ink:Dictionary):
	var pose:Array=FREE[row][i]
	var offset:=Vector2i(pose[0]-(0 if row==2 and i<3 else w/2),pose[1]+dy)
	var lines:Array=pose[2]
	for y in lines.size():
		for x in lines[y].length():
			var key:String=lines[y][x]
			if key==".":
				continue
			var pos:=cell.position+offset+Vector2i(x,y)
			if row==0 or out.get_pixelv(pos).a==0:
				out.set_pixelv(pos,ink[key])

# Обратный удар из низкой позиции. Новые ключи локтя и кисти
# сохраняют общий поворот кирасы на малых листах.
const COUNTER=[
	[[27,22,30,26,29,29,35,39],[27,22,29,25,24,28,15,39],[26,22,30,26,30,29,38,40],
	 [27,22,32,25,34,24,46,20],[27,22,31,24,33,19,40,7],[28,21,30,25,33,22,43,12]],
	[[28,22,30,24,31,22,40,15],[28,22,31,26,34,25,46,29],[28,22,32,24,35,22,46,17],
	 [27,21,32,22,34,18,40,6],[27,20,31,21,32,16,33,3],[28,22,31,24,35,21,44,11]],
	[[25,22,26,26,28,29,38,37],[24,22,25,26,27,29,31,42],[25,22,28,26,32,28,43,36],
	 [26,21,30,24,34,23,46,19],[26,21,30,24,33,20,39,8],[25,22,27,26,31,23,42,14]],
]
const SWEEP=[
	[Vector2(45,9),Vector2(46,40)],[Vector2(28,1),Vector2(7,3)],[Vector2(36,6),Vector2(46,15)],
]
const RISE=[
	[Vector2(25,45),Vector2(46,32)],[Vector2(46,23),Vector2(46,10)],[Vector2(39,42),Vector2(46,31)],
]

static func draw(out:Image,layers:Dictionary,dy:int,w:int,counter:=false):
	# В стойке верх рукава и манжета могут быть из разных материалов.
	var skin:=sample(layers.hands,0.8,Rect2i(0,0,48,48))
	var shoulder_band:=Rect2i(0,21,48,2)
	var sleeve_band:=Rect2i(0,23,48,3)
	var cloth:=sample(layers.arms_front,0.72,shoulder_band)
	var seam:=sample(layers.arms_front,0.3,shoulder_band)
	var arm:=sample(layers.arms_front,0.75,sleeve_band)
	var fold:=sample(layers.arms_front,0.48,sleeve_band)
	var trim:=sample(layers.arms_front,0.92,Rect2i(0,25,48,1))
	var steel:=sample(layers.weapon,0.9)
	var dark:=Color("#242127")
	var ink:={"o":dark,"s":dark,"A":cloth,"H":cloth.lightened(0.14),"M":cloth,"S":seam,
		"C":arm,"c":fold,"r":skin.darkened(0.32),
		"b":skin.darkened(0.14),"l":skin,
		"F":skin.darkened(0.22),"f":skin,"L":skin.lightened(0.18)}
	var blade:=Blade.new(layers.weapon.get_region(Rect2i(0,96,48,48)),true)
	for row in 3:
		var previous_tip:=Vector2.ZERO
		for i in 6:
			var k:Array=COUNTER[row][i] if counter else KEYS[row][i]
			var base:=Vector2((18+i)*48,row*48+dy)
			var shoulder:=base+Vector2(k[0]+(0 if row==2 else w/2),k[1])
			var elbow:=base+Vector2(k[2],k[3])
			var fist:=base+Vector2(k[4],k[5])
			var axis:=fist.direction_to(base+Vector2(k[6],k[7]))
			var reach:=blade.length
			if axis.x>0.0:reach=minf(reach,(46-k[4])/axis.x)
			if axis.y<0.0:reach=minf(reach,(k[5]+dy-2)/-axis.y)
			if axis.y>0.0:reach=minf(reach,(46-k[5]-dy)/axis.y)
			if row==1 and i==(0 if counter else 5):reach=8.5
			var tip:=fist+axis*reach
			var cell:=Rect2i((18+i)*48,row*48,48,48)
			free_arm(out,cell,row,i,dy,w,ink)
			var behind:=row==1 and (i==0 if counter else i in [3,4,5])
			var surface:=out.get_region(cell) if behind else null
			for width in [5,3]:
				var shade:=dark if width==5 else fold
				line(out,shoulder,elbow,shade,width)
				var cuff:=elbow.lerp(fist,0.65)
				line(out,elbow,cuff,dark if width==5 else arm,width)
			var band:=elbow.lerp(fist,0.56)
			line(out,band,band+elbow.direction_to(fist).orthogonal(),trim)
			var cap:=[".sss.","sHMAs","sAAAs",".sSSs","..s.."]
			for y in 5:
				for x in 5:
					var key:String=cap[y][x]
					if key!=".":out.set_pixelv(Vector2i(shoulder)+Vector2i(x-2,y-2),ink[key])
			var phase:=i-(3 if row==1 and not counter else 2)
			if phase in [0,1]:
				var tail:=base+previous_tip
				var control:Vector2=base+(RISE if counter else SWEEP)[row][phase]
				var ribbon:=Image.create(48,48,false,Image.FORMAT_RGBA8)
				var tint:=steel.lerp(Color("#99cbd3"),0.62)
				for j in 48:
					var t:=float(j)/48
					var path:=tail.lerp(control,t).lerp(control.lerp(tip,t),t)
					path-=Vector2(cell.position)
					var fade:=smoothstep(0.0,0.5,t)*(1.0-smoothstep(0.8,1.0,t))
					line(ribbon,path,path.lerp(fist-Vector2(cell.position),t*0.42),Color(tint,0.42*fade))
					line(ribbon,path,path,Color(tint,0.88*fade))
				out.blend_rect(ribbon,Rect2i(0,0,48,48),cell.position)
			previous_tip=tip-base
			blade.draw(out,fist,tip)
			line(out,fist,fist,skin.darkened(0.22),3)
			line(out,fist-Vector2.ONE,fist+Vector2.UP,skin.lightened(0.18))
			line(out,fist+Vector2.LEFT,fist,skin)
			out.set_pixelv(Vector2i(fist+Vector2(1,1)),dark)
			if behind:out.blend_rect(surface,Rect2i(0,0,48,48),cell.position)
