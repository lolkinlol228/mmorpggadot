extends SceneTree
const Combo=preload("res://scripts/sword_combo.gd")

func _initialize():
	assert(OS.get_cmdline_user_args().has("--autotest"))
	var p={"equip":{"weapon":{"uid":"abc","base":"sword"}}}
	for a in ["К","Д"]:
		for b in ["К","Д"]:
			for c in ["К","Д"]:
				var sequence=""
				var now=500
				for key in [a,b,c]:
					Combo.press(p,now-(260 if key=="Д" else 259))
					assert(Combo.release(p,now)==key)
					assert(Combo.release(p,now)=="")
					sequence+=key
					assert(Combo.next(p,key,now)==sequence)
					Combo.record(p,sequence,now,true)
					now+=400
				assert(Combo.FINISH.has(sequence) and not p.has("_sword_chain"))
	Combo.press(p,0)
	assert(Combo.release(p,619)=="Д")
	Combo.press(p,0)
	assert(Combo.release(p,620)=="З")
	assert(Combo.next(p,"З",100)=="Д")
	Combo.record(p,"К",200,true)
	assert(Combo.next(p,"Д",1301)=="Д")
	Combo.record(p,"КД",300,false)
	assert(Combo.next(p,"К",500)=="К")
	Combo.press(p,0)
	assert(Combo.release(p,2501)=="")
	Combo.buffer(p,"К",Vector2.RIGHT,100,121)
	assert(not p.has("_sword_next"))
	Combo.buffer(p,"Д",Vector2.LEFT,100,120)
	Combo.buffer(p,"К",Vector2.RIGHT,130,90)
	assert(p._sword_next.key=="Д" and p._sword_next.at==220)
	Combo.clear(p)
	assert(not p.has("_sword_next"))
	var profile=[340,1.0,25.0,0.0,15.0]
	assert(Combo.tune(profile,"КДК").slow>0.0)
	Combo.tune(profile,"ДКД")
	assert(profile[1]==1.18 and profile[3]==0.06)
	Combo.press(p,0)
	p.equip.weapon.uid="changed"
	assert(Combo.release(p,300)=="")
	p.equip.weapon.base="potion"
	Combo.press(p,0)
	assert(Combo.release(p,300)=="")
	print("OK 8 sword chains, hold boundary, replay, timeout, miss, changing weapon")
	quit()
