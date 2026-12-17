extends RefCounted
## Дополнительный клип собирается один раз вместе с внешностью. Все координаты
## заданы на сетке спрайта. Шаг, бег и другие виды оружия используют исходные листы.
const Flow=preload("res://scripts/sword_flow.gd")
const Finish = preload("res://scripts/sword_finish.gd")
const Keys = preload("res://scripts/sword_keys.gd")
const FABRICS := {
	"armor": ["34383d","4f565e","7c8389","9a9da0","c4c2ba","35454f","50616c"],
	"base": ["292d30","35434a","495e65","536a70","687b7d","2c363a","3e5056"],
	"jerkin": ["292d30","46352d","74553c","896845","b59a63","46352d","594434"],
	"robe": ["292d30","373746","535367","6c6b80","77768a","373746","49495c"],
}
const PALETTE := {
	"o":"29272a","p":"33363a","P":"515356","u":"272d32","v":"3c4448","q":"25272b",
	"t":"352a24","G":"ab9d78","F":"bf8e72","f":"e4b192","L":"f3c6a6",
	"r":"986d55","b":"bd9071","l":"d7aa85","y":"a98a58","z":"593d28",
}
const BOOTS := ["563d2d","7b573b","a37b53","3e322c","594633","796248"]
const Blade = preload("res://scripts/sword_sprite.gd")
var blade:Blade
# Конечная поза держится 62 мс (было 48): вес клинка читается в удержании, а не в возврате.
const TIMING := [12,18,18,47,17,17,62,20,16,13]
const BACK_TIMING := [12,17,17,17,17,32,17,35,19,19,18,20]
const ANGLES := [Keys.FRONT, Keys.BACK, Keys.SIDE]
const LEGS := [Keys.FACE_ON, Keys.REAR, Keys.PROFILE]
const FRONT := ["...oFfo...",".sHHHHHMs.","sHMMAAAMAs","sMAAAAAMAs","sAAAASAASs","sAASSSASSs",".sSSSSSSs.",".sCCCCCcs."]
const BACK := ["..ssSSss..",".sMMAAAMs.","sAAASSSAAs","sAASSSSSAs","sASSSSSSSs","sSSSSSSSss",".sSSSSSss.",".sCCCCccs."]
const SIDE := [".oFfo..",".sHHMs.","sMAAMAs","sAAAMAs","sSAAMAs","sSSSASs",".sSSSs.",".sCCcs."]
# Подготовка и окончание движения открывают разные грани нагрудника.
const PREP := [
	["....oFfo..","..sHHHHMs.",".sHMAAAMSs","sHMAAAASSs","sMAAASSSSs","sAASSSSss.",".sSSSSss..",".sCCCCcs.."],
	["...ssSSss.",".sAMAAASs.","sMASSSSAAs","sAASSSSSAs","sASSSSSASs","sSSSSSAASs",".sSSSSSss.",".sCCCCccs."],
	["..oFfo..",".sHHHMs.","sAMHMAAs","sSAMMAAs","sSSAAASs","sSSSASs.",".sSSSSs.",".sCCCcs."],
]
const TURN := [
	["..oFfo....",".sHHMMs...","sMMAAAMs..","sAAAASSAs.","sAAASSSASs","sASSSSSASs",".sSSSSSSs.",".sCCCCCcs."],
	[".ssSSss...", "sMMMAAAs..","sMAASSSAs.","sAASSSSSAs","sAASSSSSSs","sASSSSSSss",".sSSSSSss.",".sCCCCccs."],
	["....oFfo.",".sAMHHMs.","sAAMMMAAs","sSSAMMAMs","sSSSAAASs",".sSSSASs.",".sSSSSSs.",".sCCCCcs."],
]
# Plate, six rows below the collar. Only the underlayer fills the
# variable gap to the belt. Highlights turn with the plate.
const PLATE := [
	[
		["...oFfo...",".sHHHHMMs.","sHMMAAAMAs","sMAAAAAAAs","sAAAAAASSs",".sAASSSSs.",".ssSSSSss."],
		["...oFfo...",".sHHHMMMs.","sHMMMAAAAs","sMAAAAAASs","sAAAAASSSs",".sAASSSSs.",".ssSSSSss."],
		["...oFfo...",".sMMHHHMs.","sAAMMMAAHs","sAAAAAAAMs","sSSAAAAAAs",".sSSSAASs.",".ssSSSSss."],
	],
	[
		["..ssSSss..",".sMMAAAMs.","sAAASSSAAs","sAASSSSSAs","sASSSSSSSs",".sSSSSSSs.",".ssSSSSss."],
		["..ssSSss..",".sAMAAAMs.","sMASSSSAAs","sAASSSSSAs","sASSSSSSSs",".sASSSSSs.",".ssSSSSss."],
		["..ssSSss..",".sMMAAAAs.","sMAASSSSAs","sAASSSSSAs","sASSSSSSSs",".sSSSSSAs.",".ssSSSSss."],
	],
	[
		["..oFfo..",".sHMHMs.","sAAMAMAs","sSAAMMAs","sSSAAASs",".sSSSAs.",".ssSSss."],
		["..oFfo..",".sHHMMs.","sAMHMAMs","sSAMMAAs","sSSAAASs",".sSSSAs.",".ssSSss."],
		["...oFfo.",".sAMHHMs","sAAMMMAs","sSSAMMAs","sSSAAASs",".sSSSAs.",".ssSSss."],
	],
]
const HEM := ["..sCCCCCcs..",".sCAASASScs.",".sCASSSAScs.","sCSSSSSSSccs","ssccsccsccss"]
var ink := {}
var breastplate: Dictionary
var sleeve: Dictionary
var profile: Dictionary
var footing:=[]
var stepping:=false
var tile: Image
const Folk=preload("res://scripts/folk_art.gd")
const Shield=preload("res://scripts/shield_art.gd")
var shield:=-1
var tail_hair:=""
var species:="human"
var garment:="base"
var elf: bool
var plated: bool
var robe: bool
var slim: bool
var trail: Color


func _colors(baker, look, equip, layout, outfit, weapon):
	elf = look.race == "elf"
	shield=baker.rarity(equip.offhand) if equip.get("offhand") is Dictionary else -1
	species=look.race
	garment=outfit
	tail_hair=look.hair_color if look.race=="felin" else ""
	robe = outfit == "robe"
	plated = outfit == "armor"
	slim = look.sex == "f"
	for key in PALETTE:
		ink[key] = Color(PALETTE[key])
	for key in "FfLrbl":
		ink[key] = baker.skin_color(ink[key],look.skin)
	var boots = layout.boots[baker.rarity(equip.get("feet"))]
	var ramp = boots.near + boots.far if equip.get("feet") is Dictionary else BOOTS
	for i in 6:
		ink["TBKdDE"[i]] = Color(ramp[i])
	var grade = baker.rarity(equip.get("body"))
	for i in 7:
		var shade := Color(FABRICS[outfit][i])
		ink["sSAMHcC"[i]] = shade.lerp(baker.ACCENTS[grade],0.16 if grade<6 else 0.45) if grade else shade
	_sleeves(baker,outfit,grade)
	grade = baker.rarity(equip.weapon)
	var accent: Color = baker.ACCENTS[grade] if grade else Color("#9cced6")
	if weapon != "sword":
		accent = Color("#b398de" if weapon == "abyss_blade" else "#98ca76")
	trail = accent.lerp(Color("#d0ecea"),0.35)


# Цвет берём с исходного слоя одежды, пока его не перекрыли волосы и оружие.
# Положение блика и сгиб локтя нарисованы отдельно для каждого ключа.
func _sleeves(baker,outfit:String,grade:int):
	var sex:="female" if slim else "male"
	var idle:Image=baker.image(sex+"-"+outfit+"-armed")
	var accent:Color=baker.ACCENTS[grade]
	var tint:=0.16 if grade else 0.0
	sleeve=ink.duplicate()
	var points:=[Vector2i(33,31),Vector2i(33,32),Vector2i(33,33),Vector2i(33,34),
		Vector2i(44,33),Vector2i(33,36),Vector2i(34,36)]
	for i in points.size():
		sleeve["sHMASCc"[i]]=idle.get_pixelv(points[i]).lerp(accent,tint)
	profile=sleeve.duplicate()
	breastplate=ink.duplicate()
	if plated and not elf:
		# На листе человека боковая пластина имеет яркое ребро и синий наруч.
		var chest:=[Vector2i(38,34),Vector2i(39,35),Vector2i(40,36),Vector2i(39,37),Vector2i(38,32)]
		for i in chest.size():
			breastplate["HMASs"[i]]=idle.get_pixelv(chest[i]).lerp(accent,tint)
		var ridge:=39 if slim else 38
		var side:=[Vector2i(ridge,32),Vector2i(ridge,33),Vector2i(ridge,34),
			Vector2i(38,35),Vector2i(38,39),Vector2i(38,40),Vector2i(37,41)]
		for i in side.size():
			profile["HMASCco"[i]]=idle.get_pixelv(side[i]+Vector2i(0,160)).lerp(accent,tint)


func _pixels(x:int,y:int,lines:Array,palette:Dictionary=ink):
	for i in lines.size():
		var line: String = lines[i]
		for j in line.length():
			if line[j] != ".":
				tile.set_pixel(x+j,y+i,palette[line[j]])


func _stroke(a:Vector2, b:Vector2, key, width:=1):
	var steps := maxi(1, ceili(maxf(absf(b.x-a.x),absf(b.y-a.y))))
	var pad := int(width/2)
	for j in steps+1:
		var pixel := Vector2i(a.lerp(b,float(j)/steps).round())
		if width == 1:
			tile.set_pixelv(pixel,ink[key])
		else:
			tile.fill_rect(Rect2i(pixel-Vector2i(pad,pad),Vector2i(width,width)),ink[key])


func _body(row:int,k:Array):
	var belt := Vector2i(k[0],k[1])
	var neck := Vector2i(k[2],k[3]-int(elf))
	if plated:
		var turn:=1 if k[11]==1 else (2 if k[11]==3 else 0)
		var plate:Array=PLATE[row][turn]
		var width:int=plate[0].length()
		var x:=neck.x-int(width/2)
		# The waist can lean, while the chest overlaps it as a single shape.
		for y in range(neck.y+5,belt.y):
			var waist:=roundi(lerpf(neck.x,belt.x,float(y-neck.y)/(belt.y-neck.y)))
			_pixels(waist-4,y,["sccSSSccs" if not slim else ".scSSccs"])
		for i in plate.size():
			var line:String=plate[i]
			if slim and i>=2:
				line=line.left(width-2)+"s"
			_pixels(x,neck.y+i,[line],breastplate if row==0 and not breastplate.is_empty() else ink)
	else:
		var torso: Array = [FRONT,BACK,SIDE][row]
		if k[11]==1:torso=PREP[row]
		if k[11]==3:torso=TURN[row]
		var width:int=torso[0].length()
		var top := neck.y
		for y in range(top,belt.y-1):
			var t := float(y-top)/float(belt.y-1-top)
			var x := roundi(lerpf(neck.x,belt.x,t))-int(width/2)
			var line: String = torso[mini(7,int(t*8))]
			if slim and t>0.36:
				line = line.left(line.length()-2)+"s"
			_pixels(x,y,[line])
	var strap := ["oTBBGTTTo","oTBBBGTTo","oTBBGTTTo","oTBGTTTTo"][k[11]] as String
	if row==1:strap="oTTTBTTTo"
	_pixels(belt.x-4,belt.y-1,["oTTTTTTTo",strap,"opPPPpppo"])
	if not stepping:_pixels(30,42,LEGS[row][k[11]] if footing.is_empty() else footing)
	if robe:
		_pixels(belt.x-6,belt.y+1,HEM)


# Outer edge and inner contour have independent control points. They meet at
# the trailing tip. The broad end terminates on the moving blade.
func _sweep(tail:Vector2, a:Vector2, b:Vector2, tip:Vector2, grip:Vector2, inset:Vector2):
	var inner := tip.lerp(grip,0.43)
	# Блик на стали ярче следа. Конец ленты гаснет до кромки клинка.
	var steps:=maxi(24,ceili((tail.distance_to(a)+a.distance_to(b)+b.distance_to(tip))*2))
	for j in steps:
		var t := float(j)/steps
		var fade:=smoothstep(0.0,0.42,t)*(1.0-smoothstep(0.83,1.0,t))
		ink["mist"]=Color(trail,0.33*fade)
		ink["edge"]=Color(trail,0.58*fade)
		ink["lit"]=Color(trail,0.90*fade)
		var p := tail.bezier_interpolate(a,b,tip,t)
		var q := tail.bezier_interpolate(a+inset*0.14,b+inset,inner,t)
		_stroke(p,q,"mist")
		_stroke(p,p.lerp(q,0.45),"edge")
		_stroke(p,p.lerp(q,0.16),"lit")


func _streak(row:int, key:int, tip:Vector2, grip:Vector2, curve:Array):
	# На спине дуга проходит за головой. Она достигает левого края
	# на ключ позже, когда клинок снова выходит из-за плеча.
	var index:=key-(4 if row!=0 else 3)   # профиль: на замахе следа нет, дуга с выноса
	if curve.is_empty() and (index<0 or index>1):return
	var curves = [
		[[57,10,66,13,72,20, -8,0],[72,30,74,47,59,61, -3,-10]],
		[[58,8,52,5,43,5, 1,7],[35,9,23,9,15,17, 8,2]],
		[[22,25,46,4,74,32, -8,0],[75,40,74,52,60,62, -3,-10]],
	]
	# Прозрачность следа не должна стирать силуэт под ним.
	var actor:=tile
	tile=Image.create(80,80,false,Image.FORMAT_RGBA8)
	var c:Array=curves[row][index] if curve.is_empty() else curve
	_sweep(Vector2(c[0],c[1]),Vector2(c[2],c[3]),Vector2(c[4],c[5]),tip,grip,Vector2(c[6],c[7]))
	actor.blend_rect(tile,Rect2i(0,0,80,80),Vector2i.ZERO)
	tile=actor


func _sword_arm(row:int,n:int,grip:Vector2,tip:Vector2,pose:Array,curve:Array):
	_streak(row,n,tip,grip,curve)
	blade.draw(tile,grip,tip)
	_pixels(grip.x-pose[0],grip.y-pose[1],pose[2],profile if row==2 else sleeve)


func _frame(row:int, n:int, head:Array, k:Array):
	tile = Image.create(80,80,false,Image.FORMAT_RGBA8)
	var offset := Vector2i(k[2]-32,k[3]-23-int(elf)+Folk.stature(species))
	var grip := Vector2(k[5],k[6])
	# Keys choose the direction. Shorten only while turning into the depth
	# of the frame, never as a side effect of moving the wrist.
	var reach:=blade.length
	if row==1 and n in [6,7]:reach=[16.0,12.0][n-6]
	if row==0 and n in [4,7]:reach=17.5
	if k.size()>12 and k[12]>0:reach=k[12]
	var curve:Array=k[13] if k.size()>13 else []
	var tip:=grip+grip.direction_to(Vector2(k[7],k[8]))*reach
	tile.blend_rect(head[1],Rect2i(0,0,64,64),offset)
	Folk.shoulders(tile,species,row,Vector2i(k[2],k[3]),garment)
	var hidden:=row==1 and n in [-3,4,5,6,7]
	if hidden:
		_sword_arm(row,n,grip,tip,k[4],curve)
	var origin:=Vector2i(k[10][0],k[10][1])
	if row!=2:
		_body(row,k)
	Shield.paint(tile,row,Vector2i(k[2],k[3]-int(elf)),shield)
	if tail_hair!="" and row==1:Folk.tail(tile,row,18,tail_hair)
	_pixels(origin.x,origin.y-int(elf),k[9],ink if row==1 else sleeve)
	if row==2:
		_body(row,k)
	if not hidden:
		_sword_arm(row,n,grip,tip,k[4],curve)
	tile.blend_rect(head[0],Rect2i(0,0,64,64),offset)
	if tail_hair!="" and row!=1:Folk.tail(tile,row,18,tail_hair)


func _moving(stride,row:int,col:int,n:int,head:Array,key:Array):
	stepping=true
	_frame(row,n,head,key)
	stride.add_top(tile,row,col)
	stepping=false

func build(baker, source:Image, layout:Dictionary, look:Dictionary, equip:Dictionary, outfit:String, weapon:String, idle_blade:Image,stride) -> Texture2D:
	# Keep the exact rarity and relic colours from the dressed idle weapon.
	blade=Blade.new(idle_blade)
	_colors(baker,look,equip,layout,outfit,weapon)
	# Отдельный лист сохраняет номера обычных кадров и ширину текстур до 4096.
	var extra:=Image.create(18*80,240,false,Image.FORMAT_RGBA8)
	var out := Image.create(4000,240,false,Image.FORMAT_RGBA8)
	out.blit_rect(source,Rect2i(Vector2i.ZERO,source.get_size()),Vector2i.ZERO)
	var motion := layout.duplicate(true)
	motion.frames = 50
	var sex := "female" if slim else "male"
	for row in 3:
		var head: Array = baker.head(look,equip,row)
		var rear := row==1 and not elf
		var cols := [18,19,20,21,22,23,42,43,44,45,46,47] if rear else [18,42,43,44,45,46,47,48,49,23]
		# Match both rear endpoints and the two breaths to the same hand,
		# not the old near-horizontal elf idle or the separate human weapon.
		if row==1:
			for col in [0,cols.front(),cols.back()]:_moving(stride,row,col,-1,head,Keys.ready())
			for col in [0,1,cols.front(),cols.back()]:
				var dy:=int(col==1)
				_frame(row,-1,head,Keys.ready(dy))
				out.blit_rect(tile,Rect2i(0,0,80,80),Vector2i(col*80,row*80))
				motion.grips["%s:%d:%d"%[sex,row,col]]=[52,34+dy]
		var poses: Array = Keys.rear_poses(elf) if row==1 else ANGLES[row]
		for i in poses.size():
			var k: Array = poses[i]
			var col: int = cols[i+1]
			_frame(row,i-1 if rear and i>0 else i,head,k)
			out.blit_rect(tile,Rect2i(0,0,80,80),Vector2i(col*80,row*80))
			motion.grips["%s:%d:%d"%[sex,row,col]] = [k[5],k[6]]
			_moving(stride,row,col,i-1 if rear and i>0 else i,head,k)
		motion.attacks["slash:%d"%row] = {"columns":cols,"frame_ms":BACK_TIMING if rear else TIMING,"embedded_sweep":true}
		for move in Finish.POSES.size():
			for i in 6:
				footing=Finish.footing(move,row,i)
				_frame(row,-2,head,Finish.POSES[move][row][i])
				footing=[]
				extra.blit_rect(tile,Rect2i(0,0,80,80),Vector2i((move*6+i)*80,row*80))
				_moving(stride,row,stride.EXTRA+move*6+i,-2,head,Flow.END[move][row][i])
		for i in 8:
			_moving(stride,row,Flow.START+i,-3 if i in [2,3,4,5,6] else -2,head,Flow.OPEN[row][i])
			_moving(stride,row,Flow.UP+i,-2,head,Flow.RETURN[row][i])
	var texture:=ImageTexture.create_from_image(out)
	texture.set_meta("sword_finish",ImageTexture.create_from_image(extra))
	return preload("res://scripts/native_pose.gd").bind_layout(texture,motion)
