extends RefCounted
## Оба края нажатия датирует хост. В памяти героя остаётся только текущая серия.
const HOLD := 260
const MAX_HOLD := 2500
const GAP := 1100
const BUFFER := 120
const CHARGE := 620
const Book = preload("res://scripts/combo_book.gd")
const FINISH := Book.SETS.sword

static func family(p:Dictionary)->String:
	return Book.family(p.get("equip",{}).get("weapon"))

static func weapon(p:Dictionary)->String:
	var w=p.get("equip",{}).get("weapon")
	if Book.family(w)!="":
		return str(w.get("uid",""))
	return ""

static func clear(p:Dictionary):
	p.erase("_sword_press")
	p.erase("_combo_generation")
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
	return "З" if ms>=CHARGE else ("Д" if ms>=HOLD else "К")

# Одно раннее отпускание допускается в последние 120 мс восстановления.
# Удар пройдёт через ту же проверку отката и состояния героя.
static func buffer(p:Dictionary,key:String,dir:Vector2,now:int,wait_ms:int)->bool:
	if key!="" and wait_ms<=BUFFER and not p.has("_sword_next"):
		p._sword_next={"uid":weapon(p),"at":now+wait_ms,"key":key,"dir":dir}
		return true
	return false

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

static func caption(code:String,kind:="sword")->String:
	var f:Dictionary=Book.SETS[kind][code]
	return f.name+" · "+Book.effects(f)

static func tune(st:Array,code:String,kind:="sword")->Dictionary:
	var finish:Dictionary=Book.SETS[kind].get(code,{})
	st[1] *= float(finish.get("power",1.0))
	st[2] += float(finish.get("radius",0.0))
	st[3] += float(finish.get("crit",0.0))
	st[4] += float(finish.get("reach",0.0))
	var opts:={}
	for effect in ["slow","leech","sunder","stun"]:
		if finish.has(effect):opts[effect]=finish[effect]
	return opts

static func next(p:Dictionary,key:String,now:int)->String:
	var chain:Dictionary=p.get("_sword_chain",{})
	if not chain.is_empty() and chain.uid==weapon(p) and now-chain.at<=GAP:
		return chain.keys_so_far+("Д" if key=="З" and chain.keys_so_far.length()<2 else key)
	return "Д" if key=="З" else key

static func record(p:Dictionary,code:String,now:int,connected:bool):
	p.erase("_sword_chain")
	if connected and code.length() in [1,2]:
		p._sword_chain={"uid":weapon(p),"keys_so_far":code,"at":now}


# Сопровождение снаряда. После смены снаряжения и смерти старые
# снаряды не восстанавливают серию, даже если предмет снова надет.
static func tag(p:Dictionary,key:String)->Dictionary:
	if key=="":return {}
	if not p.has("_combo_generation"):p._combo_generation=RefCounted.new()
	return {"key":key,"uid":weapon(p),"generation":p._combo_generation}

static func valid(p:Dictionary,tagged:Dictionary)->bool:
	return not tagged.is_empty() and p.get("hp",0)>0 and p.get("_combo_generation")==tagged.generation and weapon(p)==tagged.uid

static func report(host,pid:int,code:String,connected:bool,point:=Vector2.INF):
	var p:Dictionary=host.players[pid]
	if p.hp<=0:return
	var kind:=family(p)
	if kind=="":return
	record(p,code,Time.get_ticks_msec(),connected)
	host._to(pid,"c_combo",[code if connected else ""])
	if not connected:return
	var f:Dictionary=Book.SETS[kind].get(code,{})
	if not f.is_empty() and point.is_finite():
		host._all("c_finisher",[pid,kind,code,point])
	if f.has("res"):host.skills.add_res(p,f.res)
	if f.has("mend"):
		var target:=-1
		var ratio:=1.0
		var world=Engine.get_main_loop().root.get_node("World")
		for id in host.players:
			var ally:Dictionary=host.players[id]
			if ally.hp<=0 or ally.pos.distance_to(p.pos)>140 or world.region_at(p.pos)!=world.region_at(ally.pos):continue
			var health:=float(ally.hp)/float(ally.max_hp)
			if health<ratio:
				target=id
				ratio=health
		if target>=0:
			host.skills._heal(target,maxi(1,roundi(f.mend*host.players[target].max_hp)),true,pid)

static func contact(host,pid:int,e:Dictionary,opts:Dictionary,now:int):
	if opts.has("finish_pos") and opts.finish_pos==Vector2.INF:
		opts.finish_pos=e.pos
	if opts.has("sunder"):
		var old:Array=e.get("sunder",[0,0])
		if now>=int(old[1]) or float(old[0])<float(opts.sunder) or (old[0]==opts.sunder and old[1]<now+2000):
			e.sunder=[opts.sunder,now+2000]
	if opts.has("stun") and e.kind not in preload("res://scripts/boss_kinds.gd").FULL and not e.get("elite",false):
		e.stun_until=maxi(int(e.get("stun_until",0)),now+roundi(1000*opts.stun))
		host.mine.interrupt(e,pid,now)
