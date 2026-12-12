extends RefCounted
## Дополнительный клип собирается один раз вместе с внешностью. Все координаты
## заданы на сетке спрайта. Шаг, бег и другие виды оружия используют исходные листы.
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
const METALS := ["35383d","59666c","8b969b","b2b9b8","d0d3c9","eeeee0"]
const TIMING := [12,25,42,18,17,19,32,29,27,19]
const BACK_TIMING := [12,19,18,31,18,17,19,29,24,18,17,18]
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
var tile: Image
var elf: bool
var plated: bool
var robe: bool
var slim: bool
var trail: Color


func _colors(baker, look, equip, layout, outfit, weapon):
	elf = look.race == "elf"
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
		ink["sSAMHcC"[i]] = shade.lerp(baker.ACCENTS[grade],0.16) if grade else shade
	grade = baker.rarity(equip.weapon)
	var accent: Color = baker.ACCENTS[grade] if grade else Color("#9cced6")
	if weapon != "sword":
		accent = Color("#b398de" if weapon == "abyss_blade" else "#98ca76")
	for i in 6:
		var steel := Color(METALS[i])
		ink[i] = steel.lerp(accent,0.36 if weapon != "sword" else (0.2 if grade else 0.0))
	trail = accent.lerp(Color("#d0ecea"),0.35)


func _pixels(x:int,y:int,lines:Array):
	for i in lines.size():
		var line: String = lines[i]
		for j in line.length():
			if line[j] != ".":
				tile.set_pixel(x+j,y+i,ink[line[j]])


func _stroke(a:Vector2, b:Vector2, key, width:=1):
	var steps := maxi(1, ceili(maxf(absf(b.x-a.x),absf(b.y-a.y))))
	var pad := int(width/2)
	for j in steps+1:
		var pixel := Vector2i(a.lerp(b,float(j)/steps).round())
		if width == 1:
			tile.set_pixelv(pixel,ink[key])
		else:
			tile.fill_rect(Rect2i(pixel-Vector2i(pad,pad),Vector2i(width,width)),ink[key])


func _free_arm(s: Vector2, e: Vector2, g: Vector2):
	_stroke(s,e,"s",5)
	_stroke(e,g,"s",5)
	_stroke(s,e,"S",3)
	_stroke(e,g,"c",3)
	_stroke(e+Vector2.UP,g+Vector2.UP,"c")
	var cuff:=g.lerp(e,0.54)
	var normal:=e.direction_to(g).orthogonal()
	_stroke(cuff-normal,cuff+normal,"S")
	_pixels(s.x-2,s.y-2,[".sss.","sAASs","sASSs","sSSss",".ccs."])
	_pixels(g.x-2,g.y-1,[".ooo.","orllo",".rbo."])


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
			_pixels(x,neck.y+i,[line])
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
	_pixels(30,42,LEGS[row][k[11]])
	if robe:
		_pixels(belt.x-6,belt.y+1,HEM)


# Every pixel is measured against one line through the grip. Independent
# rounding of the bevel, tip and guard used to offset them on diagonals.
func _steel(grip:Vector2,tip:Vector2):
	var axis:=grip.direction_to(tip)
	var side:=axis.orthogonal()
	if side.y>0 or (side.y==0 and side.x>0):side=-side
	var length:=tip.distance_to(grip)
	var low:=Vector2i(grip.min(tip))-Vector2i(7,7)
	var high:=Vector2i(grip.max(tip))+Vector2i(7,7)
	for y in range(maxi(0,low.y),mini(80,high.y)):
		for x in range(maxi(0,low.x),mini(80,high.x)):
			var offset:=Vector2(x,y)-grip
			var along:=offset.dot(axis)
			var across:=offset.dot(side)
			var dist:=absf(across)
			var left:=length-along
			if absf(along-4.0)<=1.15 and dist<=3.6:
				tile.set_pixel(x,y,ink["y"] if along>3.7 and dist<3.2 else ink["t"])
			elif along>=4.0 and left>=-0.01 and dist<=minf(1.66,0.38+left*0.48):
				var shade:=5 if across>0.48 or left<1.25 else (1 if across< -0.65 else 3)
				tile.set_pixel(x,y,ink[shade])
			elif along>=-4.25 and along<4.0 and dist<=1.2:
				tile.set_pixel(x,y,ink["y"] if along< -3.1 else (ink["B"] if dist<0.65 else ink["t"]))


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


func _streak(row:int, key:int, tip:Vector2, grip:Vector2):
	# На спине дуга проходит за головой. Она достигает левого края
	# на ключ позже, когда клинок снова выходит из-за плеча.
	var index:=key-(4 if row==1 else 3)
	if index<0 or index>1:return
	var curves = [
		[[59,7,67,11,72,21, -8,0],[72,31,74,47,57,61, -3,-10]],
		[[62,8,56,4,43,3, 1,7],[44,5,30,4,15,15, 8,2]],
		[[47,8,52,7,57,8, -2,6],[60,11,70,16,76,30, -8,1]],
	]
	# Прозрачность следа не должна стирать силуэт под ним.
	var actor:=tile
	tile=Image.create(80,80,false,Image.FORMAT_RGBA8)
	var c:Array=curves[row][index]
	_sweep(Vector2(c[0],c[1]),Vector2(c[2],c[3]),Vector2(c[4],c[5]),tip,grip,Vector2(c[6],c[7]))
	actor.blend_rect(tile,Rect2i(0,0,80,80),Vector2i.ZERO)
	tile=actor


func _sword_arm(row:int,n:int,grip:Vector2,tip:Vector2,pose:Array):
	_streak(row,n,tip,grip)
	_steel(grip,tip)
	_pixels(grip.x-pose[0],grip.y-pose[1],pose[2])


func _frame(row:int, n:int, head:Array, k:Array):
	tile = Image.create(80,80,false,Image.FORMAT_RGBA8)
	var offset := Vector2i(k[2]-32,k[3]-23-int(elf))
	var grip := Vector2(k[5],k[6])
	var tip := Vector2(k[7],k[8])
	var other := Vector2(k[9],k[10])
	var free:Array=Keys.FREE[row][clampi(n,0,7)] if n>=0 else [35,33,32,36]
	var back:=Vector2(free[0],free[1]-int(elf))
	var joint:=Vector2(free[2],free[3])
	tile.blend_rect(head[1],Rect2i(0,0,64,64),offset)
	var hidden:=row==1 and n in [4,5,6,7]
	if hidden:
		_sword_arm(row,n,grip,tip,k[4])
	_free_arm(back,joint,other)
	_body(row,k)
	if not hidden:
		_sword_arm(row,n,grip,tip,k[4])
	tile.blend_rect(head[0],Rect2i(0,0,64,64),offset)


func build(baker, source:Image, layout:Dictionary, look:Dictionary, equip:Dictionary, outfit:String, weapon:String) -> Texture2D:
	_colors(baker,look,equip,layout,outfit,weapon)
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
			for col in [0,1,cols.front(),cols.back()]:
				var dy:=int(col==1)
				var ready:=[40,40+dy,40,31+dy,Keys.Arm.REST,52,34+dy,68,18+dy,33,40+dy,0]
				_frame(row,-1,head,ready)
				out.blit_rect(tile,Rect2i(0,0,80,80),Vector2i(col*80,row*80))
				motion.grips["%s:%d:%d"%[sex,row,col]]=[52,34+dy]
		var poses: Array = ANGLES[row].duplicate()
		if rear:
			poses.insert(1,[41,41,41,32,Keys.Arm.BEND,53,32,72,20,34,39,1])
			poses.append([40,40,40,31,Keys.Arm.DRAW,51,33,65,22,33,40,0])
		for i in poses.size():
			var k: Array = poses[i]
			var col: int = cols[i+1]
			_frame(row,i-1 if rear and i>0 else i,head,k)
			out.blit_rect(tile,Rect2i(0,0,80,80),Vector2i(col*80,row*80))
			motion.grips["%s:%d:%d"%[sex,row,col]] = [k[5],k[6]]
		motion.attacks["slash:%d"%row] = {"columns":cols,"frame_ms":BACK_TIMING if rear else TIMING,"embedded_sweep":true}
	return preload("res://scripts/native_pose.gd").bind_layout(ImageTexture.create_from_image(out),motion)
