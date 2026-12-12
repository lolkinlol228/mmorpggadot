extends RefCounted
## Оба края нажатия датирует хост. В памяти героя остаётся только текущая серия.
const HOLD := 260
const MAX_HOLD := 2500
const GAP := 1100
const BUFFER := 120
const FINISH := {
	"ККК":{"name":"Шквал","crit":0.12},
	"ККД":{"name":"Натиск","power":1.25},
	"КДК":{"name":"Подсечка","slow":0.65},
	"КДД":{"name":"Выпад","reach":10.0},
	"ДКК":{"name":"Вихрь","radius":7.0},
	"ДКД":{"name":"Раскол","power":1.18,"crit":0.06},
	"ДДК":{"name":"Оковы","slow":0.45,"power":1.1},
	"ДДД":{"name":"Гром","power":1.3},
}

static func weapon(p:Dictionary)->String:
	var w=p.get("equip",{}).get("weapon")
	if w is Dictionary and w.get("base") in ["sword","abyss_blade","acid_blade"]:
		return str(w.get("uid",""))
	return ""

static func clear(p:Dictionary):
	p.erase("_sword_press")
	p.erase("_sword_chain")
	p.erase("_sword_next")

static func press(p:Dictionary,now:int):
	var uid:=weapon(p)
	if uid!="":
		p._sword_press=[uid,now]

static func release(p:Dictionary,now:int)->String:
	var start:Array=p.get("_sword_press",[])
	p.erase("_sword_press")
	if start.is_empty() or start[0]!=weapon(p):
		return ""
	var ms:=now-int(start[1])
	if ms<0 or ms>MAX_HOLD:
		return ""
	return "Д" if ms>=HOLD else "К"

# Одно раннее отпускание допускается в последние 120 мс восстановления.
# Удар пройдёт через ту же проверку отката и состояния героя.
static func buffer(p:Dictionary,key:String,dir:Vector2,now:int,wait_ms:int):
	if key!="" and wait_ms<=BUFFER and not p.has("_sword_next"):
		p._sword_next={"uid":weapon(p),"at":now+wait_ms,"key":key,"dir":dir}

static func tick(host,now:int):
	for id in host.players:
		var p:Dictionary=host.players[id]
		if not p.has("_sword_next"):continue
		var queued:Dictionary=p._sword_next
		if not host.can_act(p) or queued.uid!=weapon(p) or now-queued.at>BUFFER:
			clear(p)
		elif now>=queued.at:
			p.erase("_sword_next")
			host.skills.basic_attack(id,queued.dir,queued.key)

static func caption(code:String)->String:
	var f:Dictionary=FINISH[code]
	var parts:=PackedStringArray([f.name])
	if f.has("power"):parts.append("+%d%% урона"%roundi((f.power-1.0)*100))
	if f.has("crit"):parts.append("+%d%% крит"%roundi(f.crit*100))
	if f.has("slow"):parts.append("замедление")
	if f.has("reach"):parts.append("+%d дальность"%f.reach)
	if f.has("radius"):parts.append("+%d радиус"%f.radius)
	return " · ".join(parts)

static func tune(st:Array,code:String)->Dictionary:
	var finish:Dictionary=FINISH.get(code,{})
	st[1] *= float(finish.get("power",1.0))
	st[2] += float(finish.get("radius",0.0))
	st[3] += float(finish.get("crit",0.0))
	st[4] += float(finish.get("reach",0.0))
	return {"slow":finish.slow} if finish.has("slow") else {}

static func next(p:Dictionary,key:String,now:int)->String:
	var chain:Dictionary=p.get("_sword_chain",{})
	if not chain.is_empty() and chain.uid==weapon(p) and now-chain.at<=GAP:
		return chain.keys_so_far+key
	return key

static func record(p:Dictionary,code:String,now:int,connected:bool):
	p.erase("_sword_chain")
	if connected and code.length() in [1,2]:
		p._sword_chain={"uid":weapon(p),"keys_so_far":code,"at":now}
