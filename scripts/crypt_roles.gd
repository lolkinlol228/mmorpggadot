extends RefCounted

const ROSTER=["warrior","archer","necromancer","warrior","archer"]
const NAMES={"warrior":"Воин","archer":"Лучник","necromancer":"Некромант"}
const SHOTS={"archer":"arrow","necromancer":"arcane"}
const WINDUP={"warrior":0.52,"archer":0.68,"necromancer":0.90}

static func missing(enemies:Dictionary,camp:int,leader:bool)->String:
	if leader:return "necromancer"
	var slots:=ROSTER.duplicate()
	for e in enemies.values():
		if e.get("camp",-1)==camp:slots.erase(e.get("role","warrior"))
	return slots[0] if slots.size()>0 else "warrior"

static func ranged(e:Dictionary)->bool:
	return e.kind=="undead" and e.get("role","warrior") in SHOTS

static func pack(e:Dictionary)->Array:
	var data:=[e.id,e.kind,e.pos,e.hp,e.max_hp,e.get("elite",false),int(e.get("level",1))]
	if e.kind=="undead" or e.get("mini",false):data.append(e.get("role","warrior"))
	if e.get("mini",false):data.append(true)
	return data
