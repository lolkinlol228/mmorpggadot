extends RefCounted
## Два независимых ритма. Ботинки продолжают цикл перемещения, корпус
## играет кадры атаки. Листы готовятся один раз при сборке внешности.
const Pose=preload("res://scripts/native_pose.gd")
const EXTRA=50
var cell:int
var stride:Image
var upper:Image
var legs:Texture2D
var attacks:Texture2D
var slots:={}
var hip:int
var height:int

func _init(size:int,capacity:int):
	cell=size
	hip=40 if size==80 else 23
	height=68 if size==80 else 48
	stride=Image.create(16*40,3*20,false,Image.FORMAT_RGBA8)
	upper=Image.create(capacity*cell,3*height,false,Image.FORMAT_RGBA8)

func add_top(frame:Image,row:int,col:int):
	var id:int=slots.get_or_add(col,slots.size())
	upper.blit_rect(frame,Rect2i(0,0,cell,height),Vector2i(id*cell,row*height))

func _add_legs(frame:Image,row:int,col:int):
	stride.blit_rect(frame,Rect2i(cell/2-20,hip,40,20),Vector2i((col-2)*40,row*20))

# Зелёная маска исходного тела отделяет брюки и обувь. Кисти, подол,
# кончик оружия и его след должны остаться поверх нового шага.
func native(frame:Image,body:Image,mask:Image,row:int,col:int):
	var walking:=col>=2 and col<18
	var part:=Image.create(80,80,false,Image.FORMAT_RGBA8) if walking else frame.duplicate() as Image
	for y in range(40,60):
		for x in range(20,60):
			if mask.get_pixel(x,y).g==0:continue
			var color:=body.get_pixel(x,y)
			if walking:part.set_pixel(x,y,color)
			elif frame.get_pixel(x,y)==color:part.set_pixel(x,y,Color.TRANSPARENT)
	if not walking:
		add_top(part,row,col)
		return
	# В исходном шаге бёдра частично закрыты опущенной рукой или подолом.
	# Восстанавливаем складки за поясом, видимые при поднятой руке.
	var fold:=["..ooooooo..",".opPPppuvq.",".opPPpquvq.",".opPPoquvq.",".oppPoquvq.","..opo..qq.."]
	var ink:={"o":"29272a","p":"33363a","P":"515356","q":"25272b","u":"272d32","v":"3c4448"}
	for y in fold.size():
		for x in fold[y].length():
			var ch:String=fold[y][x]
			if ch!="." and part.get_pixel(35+x,41+y).a==0:
				part.set_pixel(35+x,41+y,Color(ink[ch]))
	_add_legs(part,row,col)

func compact(texture:Texture2D,body:Image,lower:Image):
	for row in 3:
		for col in range(2,36):
			var rect:=Rect2i(col*48,row*48,48,48)
			var pants:=lower.get_region(rect)
			if col<18:
				_add_legs(pants,row,col)
				continue
			var part:=body.get_region(rect)
			var bounds:=pants.get_used_rect()
			for y in range(bounds.position.y,bounds.end.y):
				for x in range(bounds.position.x,bounds.end.x):
					if pants.get_pixel(x,y)==part.get_pixel(x,y):part.set_pixel(x,y,Color.TRANSPARENT)
			add_top(part,row,col)
	bind(texture)

func bind(texture:Texture2D):
	legs=ImageTexture.create_from_image(stride)
	attacks=ImageTexture.create_from_image(upper)
	stride=null
	upper=null
	texture.set_meta("attack_stride",self)

func draw(view:Node2D,col:int,row:int,flip:bool,step:int,travel:int,left:bool):
	# Отступая, герой перебирает ногами назад. Для поперечного движения
	# сохраняем ракурс шага независимо от направления атаки.
	var back:=(row==2 and travel==2 and flip!=left) or (row<2 and travel<2 and row!=travel)
	if back:
		travel=row
		left=flip
		var start:=10 if step>=10 else 2
		step=start+posmod(4-(step-start),8)
	view.draw_set_transform(Vector2.ZERO,0,Vector2(-1 if travel==2 and left else 1,1))
	view.draw_texture_rect_region(legs,Rect2(-20,hip-cell/2-14,40,20),Rect2((step-2)*40,travel*20,40,20))
	var bob:=Pose.bob(step) if cell==80 else 0
	view.draw_set_transform(Vector2(0,bob),0,Vector2(-1 if flip else 1,1))
	view.draw_texture_rect_region(attacks,Rect2(-cell/2,-cell/2-14,cell,height),Rect2(slots[col]*cell,row*height,cell,height))
