extends Node2D
## Один короткий эффект на подтверждённую серию. Все координаты в пикселях мира.
## Порядок приёмов фиксирован независимо от порядка кнопок в книге.
const CODES=["ККК","ККД","ККЗ","КДК","КДД","КДЗ","ДКК","ДКД","ДКЗ","ДДК","ДДД","ДДЗ"]
const FORMS={
	"sword":["flurry","drive","orbit","low","point","break","wind","split","drain","bind","thunder","verdict"],
	"dagger":["spark","point","low","drain","split","harvest","shadow","barbs","mark","fang","cross","focus"],
	"axe":["chips","break","timber","hook","wind","split","stun","chop","drain","drive","verdict","rocks"],
	"hammer":["echo","stun","bell","fissure","quake","fault","bind","break","chime","drive","crush","rocks"],
	"bow":["wing","point","drive","snare","mark","ice","rain","focus","moon","feather","bullseye","stars"],
	"staff":["flare","fire","nova","ice","mark","snow","flow","icicle","eclipse","bolt","comet","storm"],
	"wand":["ray","heal","mercy","bind","flow","halo","mark","dawn","bless","pillar","verdict","path"],
}
# Тень, основной тон и свет. Белая сердцевина видна только при контакте.
const COLORS={
	"sword":["476981","8ddbe4","eaffee"],"dagger":["634079","df88b9","ffe2c5"],
	"axe":["894833","ed9751","fff0a8"],"hammer":["7a5360","edb47b","fff6c8"],
	"bow":["33706a","82ddad","fcffbc"],"staff":["654798","bd95fb","fff0ff"],
	"wand":["a56446","ffcf69","fffbdb"],"frost":["40699c","75dafa","edfffe"],
	"ember":["923538","ff8442","fff5a3"],"blood":["672c4e","ed5365","ffd099"],
	"life":["378369","87ecad","ffffc9"],
}
const STEP=1.0/30.0
const FRAMES=12
var form:String
var family:String
var axis:Vector2
var age:=0.0
var frame:=-1
var shade:Color
var mid:Color
var hot:Color

static func play(parent:Node2D,kind:String,code:String,at:Vector2,dir:Vector2,delay:=0.0):
	var idx:=CODES.find(code)
	if idx<0 or not FORMS.has(kind):return null
	var fx=load("res://scripts/combo_fx.gd").new()
	fx.family=kind
	fx.form=FORMS[kind][idx]
	fx.position=(at+Vector2(0,-10)).round()
	fx.axis=dir.normalized() if dir.length_squared()>0.01 else Vector2.RIGHT
	# У выпада начало следа совпадает с проекцией острия. На виде
	# со спины оставляем просвет между головой и светлым краем.
	if kind=="sword" and fx.form in ["point","drive"]:
		if absf(fx.axis.y)<0.45:fx.position.y-=8
		elif fx.axis.y<0:fx.position.x+=7
	fx.z_index=4
	fx.age=-delay
	fx._palette()
	parent.add_child(fx)
	return fx

func _palette():
	var tint:=family
	match form:
		"ice","icicle","snow","moon","bolt","storm","thunder":tint="frost"
		"fire","flare","comet","nova":tint="ember"
		"drain","harvest":tint="blood"
		"heal","mercy","bless","halo":tint="life"
	shade=Color(COLORS[tint][0])
	mid=Color(COLORS[tint][1])
	hot=Color(COLORS[tint][2])

func _process(dt:float):
	age+=dt
	var next:=floori(age/STEP)
	if next>=FRAMES:
		queue_free()
	elif next>=0 and frame!=next:
		frame=next
		queue_redraw()

func _line(a:Vector2,b:Vector2,c:Color,w:=1):
	draw_line(a.round(),b.round(),c,w,false)

func _star(p:Vector2,r:float):
	if r<0.5:return
	var h:=roundi(r)
	var w:=maxi(1,roundi(r*0.63))
	_line(p-Vector2(0,h),p+Vector2(0,h),mid)
	_line(p-Vector2(w,0),p+Vector2(w,0),mid)
	draw_rect(Rect2(p.round()-Vector2.ONE,Vector2(3,3)),hot)

func _shard(p:Vector2,d:Vector2,size:float):
	if size<1:return
	var n:=d.orthogonal()*maxf(1.0,size*0.22)
	var root:=p-d*size
	var a:=(root+n).round()
	var b:=(root-n).round()
	if (a-p.round()).cross(b-p.round())!=0:
		draw_colored_polygon(PackedVector2Array([p.round(),a,b]),mid)
	_line(root,p,hot)

func _burst(count:int,offset:float=0.0,range_px:=20.0):
	for i in count:
		var d:=Vector2.from_angle(offset+TAU*i/count)
		var t:=clampf((frame-(i%3))/9.0,0.0,1.0)
		var p:=d*(3+(range_px-i%3*3)*t*(2-t))
		_shard(p,d,(1-t)*8.0)

func _arc(p:Vector2,r:float,squash:float,start:float,span:float,width:int=1):
	if r<1 or span<0.05:return
	var steps:=maxi(3,ceili(r*span/2.0))
	var prev:=p+Vector2.from_angle(start)*Vector2(r,r*squash)
	for i in range(1,steps+1):
		var f:=float(i)/steps
		var q:=p+Vector2.from_angle(start+span*f)*Vector2(r,r*squash)
		_line(prev,q,shade if f<0.15 else (mid if f<0.75 else hot),1 if f<0.25 else width)
		prev=q

func _slice(center:Vector2,d:Vector2,t:int,length:float):
	if t<0 or t>=7:return
	var lead:float=[-0.25,0.55,1.0,1.1,1.15,1.2,1.2][t]
	var tail:float=[-1.0,-0.96,-0.85,-0.4,0.18,0.67,1.05][t]
	var a:=center+d*length*tail
	var b:=center+d*length*lead
	var side:=d.orthogonal()
	var ridge:=a.lerp(b,0.66)
	if t in [1,2,3,4]:
		var width:=1.8 if t<4 else 1.0
		draw_colored_polygon(PackedVector2Array([a,ridge+side*width,b,ridge-side*width]),mid)
		_line(a,ridge+side*width,shade)
	_line(a,b,hot if t<5 else mid)

func _cut():
	var tilt:=Vector2(0.8*signf(axis.x if absf(axis.x)>0.1 else 1.0),-0.6)
	match form:
		"flurry","cross","split","fang","shadow":
			_slice(Vector2.ZERO,tilt,frame,19)
			_slice(Vector2.ZERO,Vector2(-tilt.x,tilt.y),frame-2,15)
			if form=="flurry":_slice(Vector2.ZERO,axis,frame-4,22)
			if form=="split":_slice(Vector2.ZERO,Vector2.DOWN,frame-3,26)
			if form=="shadow":_arc(Vector2.ZERO,18,0.45,age*13,PI,2)
			if form=="fang":_burst(5,0.3,14)
		"low","hook":
			var p:=Vector2(0,7)
			_slice(p,Vector2.RIGHT,frame,20)
			_arc(p,12+frame,0.29,PI*0.8+frame*0.32,PI*1.15,2)
			if form=="hook":_slice(Vector2(10,4),Vector2.UP,frame-3,10)
		"point","drive":
			var reach:=14.0 if axis.y< -0.45 else 22.0
			_slice(Vector2.ZERO,axis,frame,reach)
			for side in [-1,1]:
				var n:Vector2=axis.orthogonal()*side
				var dir:Vector2=(axis+n*(0.85 if form=="drive" else 0.42)).normalized()
				_shard(dir*(4+frame*2)+n*3,dir,9-frame)
			if form=="drive":_burst(5,0.22,17)
		"path","icicle":
			_slice(Vector2.ZERO,axis,frame,26)
			for side in [-1,1]:
				var n:Vector2=axis.orthogonal()*side
				_slice(n*4,axis,frame-2,14)
				if form=="icicle":_shard(axis*frame+n*frame*2,(axis+n).normalized(),14-frame)
				if form=="path":_star(n*frame,6-frame*0.45)
		"wind","orbit","harvest":
			for j in (3 if form=="orbit" else 2):
				var spin:=frame*0.6+j*(TAU/3 if form=="orbit" else PI)
				var r:=12+frame*1.35
				_arc(Vector2.ZERO,r,0.58,spin,2.5-frame*0.1,2)
			if form=="harvest":_burst(7,0.5)
		"chop","verdict","break","barbs":
			_slice(Vector2.ZERO,Vector2.DOWN,frame,24)
			if form=="verdict":_slice(Vector2(0,-4),Vector2.RIGHT,frame-2,13)
			if form=="barbs":_slice(Vector2.ZERO,tilt,frame-2,11)
			_burst(8 if form=="break" else 5,0.2)

func _ground():
	var foot:=Vector2(0,9)
	var t:=frame/11.0
	var r:=7+21*t*(2-t)
	match form:
		"echo","bell","chime","stun":
			for i in (2 if form=="echo" else 3):
				_arc(Vector2(0,-6-i*4),r-i*5,0.38,age*9+i,TAU-0.3,2 if i==0 else 1)
			if form in ["chime","stun"]:
				for i in 3:_star(Vector2(14,5)*Vector2.from_angle(i*TAU/3+age*11)+Vector2(0,-14),3)
			if form=="bell":_slice(Vector2.ZERO,Vector2.DOWN,frame,15)
		"fissure","quake","fault","crush":
			if form!="fissure":_arc(foot,r,0.36,0.0,TAU,2)
			if form=="quake":_arc(foot,r*0.6,0.36,PI,TAU)
			for i in (7 if form=="fault" else 4):
				var a:=Vector2.from_angle(i*2.4+0.35)
				var end:=foot+a*Vector2(r,r*0.52)
				var elbow:=foot.lerp(end,0.62)+a.orthogonal()*3
				_line(foot,elbow,shade,3)
				_line(elbow,end,mid,2)
				_line(foot,elbow,hot)
			if form=="crush":_slice(Vector2.ZERO,Vector2.DOWN,frame,26)
		"chips","rocks","timber":
			for i in 9:
				var a:=Vector2.from_angle(i*2.4)
				var p:=foot+a*Vector2(r,r*0.4)-Vector2(0,(13+i%3*5)*4*t*(1-t))
				var size:=3 if form=="rocks" else 2
				draw_rect(Rect2(p.round(),Vector2.ONE*size),shade)
				_line(p,p+Vector2(size,0),mid)
			if form=="timber":_slice(Vector2.ZERO,Vector2(0.8,0.6),frame,23)
			if form=="rocks":_arc(foot,r,0.42,frame*0.3,5)

func _magic():
	var t:=frame/11.0
	match form:
		"bolt","storm","thunder":
			for i in (3 if form=="storm" else 1):
				var p:=Vector2((i-1)*12 if i>0 else 0,-38)
				for j in 5:
					var q:=Vector2((1 if j%2 else -1)*(3+((j+frame/2+i)%3)*2)+i*3,-32+j*7)
					_line(p,q,mid,3)
					_line(p,q,hot)
					p=q
			if form=="thunder":_arc(Vector2(0,7),9+frame*2,0.3,0,TAU,2)
			_burst(6,0.36,16)
		"flare","fire","nova","comet","ice","snow":
			if form=="comet":_slice(Vector2(0,-8),Vector2(-0.55,0.83),frame,26)
			if form in ["snow","nova"]:_arc(Vector2.ZERO,10+frame*1.5,0.75,frame*0.5,5,2)
			_burst(12 if form=="nova" else 8,-0.4,25 if form in ["fire","snow","nova"] else 17)
			if form in ["fire","comet","flare"]:
				for i in 5:_shard(Vector2((i-2)*5,-frame*2+i%2*6),Vector2.UP,10-frame*0.7)
		"drain","flow","mercy","heal","bless","halo":
			for i in (3 if form=="heal" else 5):
				var p:=Vector2(13-i%2*5,6)*Vector2.from_angle(i*2.4+frame*0.28)
				p.y+=7-24*t
				if form=="drain":p-=axis*20*t
				_star(p,1+sin(PI*t)*3)
			if form in ["halo","bless","mercy"]:_arc(Vector2(0,8-frame*2),14,0.38,frame*0.4,TAU,2)
			if form in ["mercy","bless"]:_slice(Vector2.ZERO,Vector2.UP,frame,17)
			if form=="bless":_slice(Vector2(0,-4),Vector2.RIGHT,frame,10)
		"ray","pillar","dawn","eclipse","moon":
			if form in ["eclipse","moon"]:
				_arc(Vector2.ZERO,15,1,frame*0.4,4.8,3)
				_arc(Vector2.ZERO,19,1,PI+frame*0.4,2.1)
				if form=="moon":_slice(Vector2.ZERO,axis,frame,26)
			else:
				for i in range(-1,2):
					_slice(Vector2(i*6,-8),axis if form=="ray" else Vector2.UP,frame-abs(i)*2,24-abs(i)*7)
				if form=="dawn":_burst(9,0.2)
		"stars","rain","wing","feather":
			for i in 5:
				if form in ["wing","feather"]:
					for side in [-1,1]:
						var d:=Vector2(side*(0.5+0.12*i),-1.0+i*0.24).normalized()
						_shard(d*(7+frame+i*2),d,10-t*8)
					if form=="wing":_star(Vector2(0,-6),5)
				else:
					var p:=Vector2(i*9-18,-6+i%2*8)
					_slice(p,Vector2(-0.32,0.95),frame-i,17)
					if form=="stars" and frame>=i+2:_star(p+Vector2(-3,8),4)
		"mark","focus","bullseye","snare","bind":
			var r:=19-11*minf(1,t*2)
			for i in 4:
				var a:=i*PI/2
				_arc(Vector2.ZERO,r,1.0,a-0.52,1.04,2)
				if form in ["mark","focus"]:_line(Vector2.from_angle(a)*(r-3),Vector2.from_angle(a)*(r+4),hot)
			if form=="bullseye":_arc(Vector2.ZERO,r+4,1,0,TAU)
			if form=="focus":_star(Vector2.ZERO,5)
			if form in ["snare","bind"]:
				_arc(Vector2(0,7),r+6,0.36,t*4,TAU,2)
				if form=="bind":_arc(Vector2(0,-6),r+3,0.36,-t*4,TAU)
		"spark":_burst(7,0.1)

func _draw():
	if frame<0:return
	modulate.a=clampf((12-frame)*0.23,0,1)
	if frame<4:_star(Vector2.ZERO,7-frame)
	_cut()
	_ground()
	_magic()
