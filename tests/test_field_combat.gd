extends SceneTree

var enemies:={}
var players:={}
var notice:=[]
var struck:=[]
func _hurt_player(id,_damage,_eid,_kind):struck.append(id)

var limit:=1000.0

func _step(e,d,_stats):
	e.pos.x=minf(limit,e.pos.x+d.x)
	e.pos.y+=d.y

func _all(event,args):
	if event=="c_enemy_windup":notice=args

func _initialize():
	call_deferred("run")

# Прицел: бег по прямой и по кругу упреждается, разворот и рывок сбивают старый прогноз.
func aiming(combat):
	var p={"pos":Vector2.ZERO}
	var step:=func(to:Vector2):
		p.pos=to
		p._vt=combat.now()-100
		combat.velocity(p)
	step.call(Vector2.ZERO)
	for i in 12:step.call(p.pos+Vector2(12,0))
	assert(combat.predict(p,0.5).distance_to(p.pos+Vector2(65,0))<6)
	var steady:Vector2=p._vel
	step.call(p.pos+Vector2(40,0))
	assert(p._vel==steady,"рывок не считается бегом")
	for i in 3:step.call(p.pos-Vector2(12,0))
	assert(combat.predict(p,0.5).x<p.pos.x-40,"разворот замечен")
	for i in 12:step.call(p.pos)
	assert(combat.predict(p,0.5).distance_to(p.pos)<2,"стоит — бьют в него")
	for i in 30:step.call(Vector2.from_angle(i*0.24)*50)
	assert(combat.predict(p,0.9).distance_to(Vector2.from_angle(29*0.24+2.26)*50)<9,"круг упреждается по кругу")
	assert(combat.predict(p,0.9).length()<72,"а не по прямой")

func run():
	var combat=load("res://scripts/enemy_combat.gd").new()
	combat.host=self
	var items=root.get_node("Items")
	var rules=root.get_node("Rules")
	for kind in combat.LEVELS:
		var spec=items.ENEMIES[kind]
		var shot=kind=="spider"
		var p={"pos":Vector2(90 if shot else 26,0),"hp":100}
		var e={"id":1,"kind":kind,"pos":Vector2.ZERO,"hp":100,"max_hp":100,"cd":0.0}
		enemies[1]=e
		players[1]=p
		assert(combat.tick(1,1,spec,0.016,p.pos.x,120,1))
		assert(notice[3]==combat.Patterns.mode(e,p.pos.x))
		assert(e.pos==Vector2.ZERO)
		e.windup.at=0
		if shot:p.pos=Vector2(10,0)
		combat.tick(1,1,spec,0.016,p.pos.x,120,1)
		if notice[3] in combat.Patterns.REACH:
			assert(e.pos==(notice[2] if kind=="slime" else Vector2.ZERO) and e.cd>0 and not e.has("strike_now"))
			assert(e.recover_until>combat.now())
			if kind=="golem":
				e.recover_until=0
				e.cd=0
				combat.tick(1,1,spec,0.016,p.pos.x,50,1)
				assert(notice[3]=="quake")
				e.windup.at=0
				combat.tick(1,1,spec,0.016,p.pos.x,50,1)
				assert(not e.outer)
			if kind=="wasp":
				e.recover_until=0
				combat.tick(1,1,spec,0.016,p.pos.x,26,1)
				assert(e.pos.x<0)
		elif shot:
			assert(e.strike_now.ranged and e.strike_now.point==Vector2(90,0))
		elif kind=="boar":
			assert(e.charge.dir==Vector2.RIGHT)
		else:
			assert(e.pos==notice[2] and not e.strike_now.ranged)
		e.windup={}
		combat.cancel(e)
		assert(notice[3]=="cancel" and not e.has("charge") and not e.has("windup"))
	var roles=load("res://scripts/crypt_roles.gd")
	var camp:={}
	for i in 5:
		var role=roles.missing(camp,4,false)
		camp[i]={"id":i,"kind":"undead","camp":4,"role":role,"pos":Vector2.ZERO,"hp":58,"max_hp":58}
		assert(roles.pack(camp[i])[7]==roles.ROSTER[i])
	assert(roles.missing(camp,9,true)=="necromancer")
	camp.erase(1)
	assert(roles.missing(camp,4,false)=="archer")
	for role in roles.NAMES:
		var e={"kind":"undead","role":role,"id":1,"pos":Vector2.ZERO,"cd":0.0,"hp":58,"max_hp":58}
		enemies[1]=e
		var ranged=roles.ranged(e)
		var spec=items.ENEMIES.undead
		players[1]={"pos":Vector2(90,0),"hp":100}
		assert(combat.tick(1,1,spec,0.016,90,120 if ranged else 31,1)==ranged)
		if ranged:
			assert(notice[3]=="projectile")
			e.windup.at=0
			players[1].pos=Vector2(20,0)
			combat.tick(1,1,spec,0.016,20,120,1)
			assert(e.strike_now.ranged and e.strike_now.point==Vector2(90,0))
		else:assert(not e.has("windup"))
	var patterns=combat.Patterns
	var origin:Vector2=root.get_node("World").regions.forest.rect.get_center()
	for sample in [["claw",Vector2(30,30),Vector2(-15,0)],["cut",Vector2(38,0),Vector2(41,14)],["sting",Vector2(62,7),Vector2(30,9)],["echo",Vector2(78,0),Vector2(30,21)],["burst",Vector2(-42,0),Vector2(44,0)],["web",Vector2(60,0),Vector2.ZERO],["slam",Vector2(38,0),Vector2(77,0)],["quake",Vector2(-80,0),Vector2(37,0)]]:
		var e={"id":1,"pos":origin}
		enemies[1]=e
		players={1:{"pos":origin+sample[1],"hp":100},2:{"pos":origin+sample[2],"hp":100},3:{"pos":origin+sample[1],"hp":100}}
		struck.clear()
		combat.resolve_area(e,{"dmg":10},{"mode":sample[0],"point":origin+Vector2(60,0)},1)
		assert(struck==[1,3],sample[0])
	assert(patterns.mode({"kind":"golem","outer":true},60)=="quake")
	assert(patterns.mode({"kind":"undead"},30)=="cut")
	var slime={"id":1,"pos":origin,"kind":"slime","hp":100,"max_hp":100,"cd":0.0}
	enemies[1]=slime
	players={1:{"pos":origin+Vector2(66,0),"hp":100},2:{"pos":origin,"hp":100}}
	struck.clear()
	var stats=items.ENEMIES.slime
	limit=10000
	combat.tick(1,1,stats,0.016,66,30,1)
	assert(notice[2]==origin+Vector2(60,0))
	slime.windup.at=combat.now()+230
	combat.tick(1,1,stats,0.016,66,30,1)
	assert(slime.pos.x>origin.x+25 and slime.pos.x<origin.x+38 and struck.is_empty())
	players[1].pos=origin+Vector2(60,55)
	players[3]={"pos":origin+Vector2(60,0),"hp":100}
	slime.windup.at=0
	combat.tick(1,1,stats,0.016,55,30,1)
	assert(slime.pos==notice[2] and struck==[3])
	assert(patterns.lift(0.65)==26 and patterns.lift(1.0)==0)
	limit=12
	assert(combat.hop_target({"pos":Vector2.ZERO},stats,Vector2(60,0))==Vector2(12,0))
	assert(combat.landing({"pos":Vector2.ZERO,"kind":"wolf"},items.ENEMIES.wolf,Vector2(130,0))==Vector2(12,0))
	aiming(combat)
	var view=load("res://scripts/enemy_view.gd").new()
	view.setup("wolf",Vector2.ZERO,100,100)
	root.add_child(view)
	view.set_process(false)
	for fps in [30,60,144]:
		view.position=Vector2.ZERO
		view.target=Vector2.LEFT*72
		view.windup(0.35,view.target,"melee")
		view.lunge()
		for frame in ceili(0.12*fps):
			view._process(1.0/fps)
		assert(view.position.distance_to(view.target)<1.1)
	view.windup(0.35,Vector2.RIGHT*24,"melee")
	view.windup(0.0,Vector2.ZERO,"cancel")
	assert(view.windup_t==0 and view.lunge_t==0)
	view.queue_free()
	var wolf={"kind":"wolf"}
	combat.setup(wolf,6)
	for cls in rules.CLASSES:
		for base in rules.CLASSES[cls].weapons:
			var item=items.make(base,2,"",false)
			item.dmg=roundi(items.BASES[base].dmg*items.RARITY_MULT[2])
			var hero={"cls":cls,"equip":{"weapon":item},"level":6}
			var st=items.attack_profile(items.style_of(item),item)
			if base in ["staff","wand"]:assert(st[0]==(380 if base=="wand" else 420))
			var crit=rules.crit_chance(hero)+st[3]
			var sum:=0.0
			for i in 1000:
				var hit=rules.base_damage(hero)*st[1]*(0.85+0.30*(i+0.5)/1000)
				sum+=int(hit)*(1-crit)+int(hit*rules.crit_mult(hero))*crit
			var dps=sum/int(st[0]/rules.attack_speed(hero))
			print("%s %s %.1f dps %.1fs" % [cls,base,dps,wolf.hp/dps])
	print("OK field combat")
	quit()
