extends RefCounted
## Геометрия в координатах мира. Для паутины центр находится в точке прицела.
const Crypt=preload("res://scripts/crypt_roles.gd")
const MODES={"bear":"claw","slime":"burst","spider":"web","bat":"echo","wasp":"sting","golem":"slam"}
const REACH={"claw":65.0,"burst":43.0,"web":28.0,"echo":82.0,"sting":68.0,"slam":70.0,"quake":108.0,"cut":42.0}
const HALF={"claw":1.32,"echo":0.48,"cut":0.91}
const INSET=39.0
const WIDTH=8.0
const HOP_RANGE=60.0

static func flight(progress:float)->float:
	return clampf((progress-0.30)/0.70,0.0,1.0)

static func lift(progress:float)->float:
	var t:=flight(progress)
	return roundf(4.0*26.0*t*(1.0-t))
const TINT={"web":"ceb6e5","echo":"ad9df3","burst":"73daa1","claw":"ffac69","sting":"ffdb68","slam":"ff9060","quake":"ffce77","cut":"dedaca"}

static func mode(e:Dictionary,_distance:float)->String:
	if e.kind=="undead":return "projectile" if Crypt.ranged(e) else "cut"
	if e.kind=="golem" and e.get("outer",false):return "quake"
	if e.kind=="boar":return "charge"
	return MODES.get(e.kind,"melee")

static func trigger(id:String)->float:
	if id=="web":return 120.0
	if id=="burst":return HOP_RANGE+8.0
	return float(REACH[id])-6.0

static func hits(id:String,origin:Vector2,aim:Vector2,pos:Vector2)->bool:
	var v:=pos-(aim if id=="web" else origin)
	var dir:=origin.direction_to(aim)
	if id=="sting":
		return v.dot(dir)>=0 and v.dot(dir)<=REACH[id] and absf(v.cross(dir))<=WIDTH
	if v.length()>REACH[id]:return false
	if id=="quake":return v.length()>=INSET
	if id in HALF and not v.is_zero_approx():return dir.dot(v.normalized())>=cos(HALF[id])
	return true

static var band:=PackedVector2Array()
static var indices:=PackedInt32Array()

static func paint(canvas:Node2D,id:String,aim:Vector2,k:float,impact:bool):
	var r:float=REACH[id]
	var ink:=Color(TINT[id])
	var center:=aim if id in ["web","burst"] else Vector2.ZERO
	var angle:=aim.angle()
	var half:float=HALF.get(id,PI)
	var shade:=Color(ink,0.12+0.09*k)
	var hot:=Color(ink,1.0-k if impact else 0.88)
	var red:=Color(0.95,0.31,0.17,0.86)
	if id=="sting":
		var dir:=aim.normalized()
		var side:=dir.orthogonal()*WIDTH
		if impact:
			canvas.draw_line(Vector2.ZERO,dir*r,hot,2)
		else:
			canvas.draw_colored_polygon(PackedVector2Array([-side,side,dir*r+side,dir*r-side]),shade)
			for offset in [side,-side]:
				canvas.draw_line(offset,dir*r+offset,red,1)
				canvas.draw_line(offset,dir*r*k+offset,hot,2)
		return
	if impact:
		if id in ["cut","claw"]:
			for i in (3 if id=="claw" else 1):
				var end:=angle-half+2*half*minf(1,k*2.3)
				var slash:=PackedVector2Array()
				var begin:=maxf(angle-half,end-1.45)
				for j in 17:
					var t:=j/16.0
					var distance:=lerpf(16.0,r-4-i*6,sin(t*PI*0.5))
					slash.append(Vector2.from_angle(lerpf(begin,end,t))*distance)
				canvas.draw_polyline(slash,hot,2)
		else:
			var start:=INSET if id=="quake" else 2.0
			canvas.draw_arc(center,lerpf(start,r,sqrt(k)),angle-half,angle+half,40,hot,2)
		return
	if id=="quake":
		if band.is_empty():
			for i in 64:
				var a:=Vector2.from_angle(i*TAU/64.0)
				band.append(a*INSET)
				band.append(a*r)
				var j:=i*2
				var n:=(j+2)%128
				indices.append_array(PackedInt32Array([j,j+1,n,n,j+1,n+1]))
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,band,PackedColorArray([shade]))
		canvas.draw_arc(center,INSET,0,TAU,48,red,1)
	elif id in HALF:
		var points:=PackedVector2Array([center])
		for i in 25:points.append(Vector2.from_angle(angle+half*(i/12.0-1.0))*r)
		canvas.draw_colored_polygon(points,shade)
		canvas.draw_line(center,points[1],red,1)
		canvas.draw_line(center,points[-1],red,1)
	else:
		canvas.draw_circle(center,r,shade)
	if id=="web":
		for i in 8:canvas.draw_line(center,center+Vector2.from_angle(i*PI/4)*r,Color(ink,0.52),1)
		for ring in [0.33,0.65]:canvas.draw_arc(center,r*ring,0,TAU,9,hot,1)
	if id=="echo":
		for wave in [0.33,0.66]:canvas.draw_arc(center,r*wave,angle-half,angle+half,12,hot,1)
	canvas.draw_arc(center,r,angle-half,angle+half,48,red,1)
	canvas.draw_arc(center,r,angle-half,angle-half+2*half*maxf(0.001,k),48,hot,2)
