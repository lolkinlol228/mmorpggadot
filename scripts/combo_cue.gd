extends Control
## Ободок показывает зажатие ЛКМ, камень загорается после ответа хоста.
## Та же графика используется в книге приёмов.
const Combo=preload("res://scripts/sword_combo.gd")
const DARK=Color("#161520")
const RIM=Color("#857463")
const GOLD=Color("#ffcd67")
const LIGHT=Color("#fff3cd")
const RED=Color("#ff786a")
const COLORS={"К":Color("#6ee4de"),"Д":GOLD,"З":Color("#dc9bff")}
const SHAPES={
	"К":[".###.","#####","#####","#####",".###."],
	"Д":["...#...","..###..",".#####.","#######",".#####.","..###..","...#..."],
	"З":["....#....","....#....","...###...","..#####..","#########","..#####..","...###...","....#....","....#...."],
}
var code:=""
var preview:=""
var elapsed:=0.0
var pulse:=0.0
var broken:=0.0
var blocked:=0.0
var remaining:=0.0
var charge:=0.0
var book:=false
var actor:Node2D

func _init():
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()

func follow(target:Node2D):
	# Временно занимаем место собственного имени над полоской здоровья.
	# Под ногами и вокруг цели остаются видны границы атак.
	if is_instance_valid(actor) and actor!=target:actor.label.show()
	actor=target
	if not is_instance_valid(actor):return
	position=(get_parent().get_global_transform_with_canvas().affine_inverse()*actor.get_global_transform_with_canvas().origin).round()+Vector2(0,-55)
	actor.label.visible=not visible

func recipe(sequence:String):
	book=true
	code=sequence
	custom_minimum_size=Vector2(37,13)
	show()

func confirm(sequence:String):
	if sequence.is_empty():
		broken=0.38
		if code.length()==3:code=""
	else:
		broken=0
		code=sequence
	pulse=0.24
	elapsed=0
	preview=""
	blocked=0
	show()

func clear():
	if is_instance_valid(actor):actor.label.show()
	code=""
	preview=""
	broken=0
	blocked=0
	pulse=0
	hide()

func early():
	blocked=0.25
	show()

func update_cue(delta:float,held:int,gap:int):
	elapsed+=delta
	pulse=maxf(0,pulse-delta)
	blocked=maxf(0,blocked-delta)
	if broken>0 and broken<=delta:code=""
	broken=maxf(0,broken-delta)
	remaining=clampf(float(gap)/Combo.GAP,0,1)
	if code.length()==3 and (held>=0 or elapsed>=0.65):code=""
	if gap<=0 and broken==0:code=""
	preview=""
	if held>=0:
		preview="К" if held<Combo.HOLD else "Д"
		if code.length()==2 and held>=Combo.CHARGE:preview="З"
		charge=clampf(float(held)/Combo.HOLD,0,1)
		if held>=Combo.HOLD and code.length()==2:
			charge=clampf(float(held-Combo.HOLD)/(Combo.CHARGE-Combo.HOLD),0,1)
	visible=not code.is_empty() or not preview.is_empty() or broken>0 or blocked>0
	if visible:queue_redraw()

func _bar(x:int,y:int,w:int,h:int,c:Color):
	if w>0 and h>0:draw_rect(Rect2(x,y,w,h),c)

func _socket(x:int,y:int,rim:Color):
	for i in 13:
		var w:=mini(6,8-absi(i-6))
		_bar(x-w,y+i-6,w*2+1,1,DARK)
	for i in 11:
		var w:=mini(5,6-absi(i-5))
		_bar(x-w,y+i-5,w*2+1,1,rim)
		if i>0 and i<10:_bar(x-w+1,y+i-5,w*2-1,1,DARK)

func _stone(x:int,y:int,key:String,ghost:bool):
	var rows:Array=SHAPES[key]
	var half:=rows.size()/2
	var color:Color=COLORS[key]
	for i in rows.size():
		var left:int=rows[i].find("#")
		var tone:=color if i<=half else color.darkened(0.36)
		var w:=rows.size()-left*2
		if ghost and i>0 and i<rows.size()-1 and w>2:
			_bar(x-half+left,y-half+i,1,1,tone)
			_bar(x+half-left,y-half+i,1,1,tone)
		else:_bar(x-half+left,y-half+i,w,1,tone)
	if not ghost:_bar(x-1,y-1,2,2,LIGHT)

func _spark(x:int,y:int,r:int):
	if r<=0:return
	_bar(x-r,y,r*2+1,1,GOLD)
	_bar(x,y-r,1,r*2+1,LIGHT)

func _draw():
	var cx:=roundi(size.x/2) if book else 0
	var cy:=roundi(size.y/2) if book else 0
	var won:=code.length()==3
	var lit:=pulse/0.24
	if not book:
		modulate.a=clampf(broken*6 if broken>0 else ((0.65-elapsed)*6 if won else 1.0),0,1)
		_bar(-16,-1,33,3,DARK)
		_bar(-16,0,33,1,GOLD if won else RIM)
	for i in 3:
		var x:=cx+(i-1)*(11 if book else 16)
		var y:=cy
		var filled:=i<code.length()
		var active:=i==code.length() and preview!=""
		if not book:
			if broken>0:
				y+=roundi((0.38-broken)*12*abs(i-1))
				x+=roundi((0.38-broken)*12*(i-1))
			elif filled and i==code.length()-1:y-=roundi(sin(lit*PI)*2)
			_socket(x,y,RED if broken>0 else (GOLD if won else (LIGHT if active else RIM)))
		if filled:_stone(x,y,code[i],false)
		elif active:_stone(x,y,preview,true)
		elif not book:_bar(x-1,y-1,3,3,RIM)
		if active:_bar(x-4,y+5,roundi(9*charge),1,COLORS[preview])
		if not book and filled and lit>0 and broken==0 and (won or i==code.length()-1):
			_spark(x+3,y-5-roundi((1-lit)*5),ceili(2*lit))
	if book:return
	if broken>0 or blocked>0:
		var x:=0 if broken>0 else mini(code.length(),2)*16-16
		_socket(x,0,RED if broken>0 else GOLD)
		if broken>0:
			for j in range(-3,4):
				_bar(x+j,j,2,1,RED)
				_bar(x-j,j,2,1,RED)
		else:
			_bar(x-2,-3,2,7,GOLD)
			_bar(x+1,-3,2,7,GOLD)
	elif won:
		for side in [-1,1]:
			for j in 3:
				var length:=roundi((8-j*2)*minf(1,elapsed*14))
				_bar(side*24-(length if side<0 else 0),-2+j*2,length,1,GOLD)
			_spark(side*(25+roundi(elapsed*25)),-3,roundi(3-elapsed*6))
	elif code!="":
		_bar(-16,8,33,3,DARK)
		_bar(-15,9,roundi(31*remaining),1,RED if remaining<0.2 else GOLD)
