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

## Место удара для метки на земле: at - сдвиг от врага, остальное как у зон (zone_shape.gd).
static func area(id:String,aim:Vector2)->Dictionary:
	var out:={"shape":"circle","r":REACH[id],"dir":aim,"at":aim if id in ["web","burst"] else Vector2.ZERO}
	if id=="sting":out.merge({"shape":"line","width":WIDTH},true)
	elif id=="quake":out.merge({"shape":"ring","inner":INSET},true)
	elif id in HALF:out.merge({"shape":"cone","half":HALF[id]},true)
	return out
