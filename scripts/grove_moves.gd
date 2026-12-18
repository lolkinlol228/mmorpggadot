extends RefCounted
const Sites := preload("res://scripts/adventure_sites.gd")
const MOVES := {
	"spore_cloud": {"who":"mushroomer", "range":[0,160], "cast":0.80, "rec":0.38, "cd":7, "mult":1.45, "row":1, "hp":1},
	"spore_seed": {"who":"mushroomer", "range":[0,145], "cast":1.00, "rec":0.3, "cd":14, "mult":0, "row":2, "hp":1},
	"fly_spark": {"who":"firefly", "range":[0,165], "cast":0.55, "rec":0.22, "cd":4, "mult":1.35, "row":0, "hp":1},
	"fly_flash": {"who":"firefly", "range":[0,118], "cast":1.10, "rec":0.35, "cd":10, "mult":1, "row":1, "hp":1},
	"fly_thread": {"who":"firefly", "range":[0,160], "cast":0.80, "rec":0.38, "cd":7, "mult":1.45, "row":2, "hp":1},
	"pike_bite": {"who":"boss_pike", "range":[0,85], "cast":0.58, "rec":0.45, "cd":4, "mult":1.6, "row":0, "hp":1},
	"pike_jump": {"who":"boss_pike", "range":[0,218], "cast":1.05, "rec":0.38, "cd":7, "mult":1.45, "row":6, "hp":1},
	"pike_wave": {"who":"boss_pike", "range":[0,218], "cast":1.05, "rec":0.38, "cd":7, "mult":1.45, "row":2, "hp":1},
	"pike_draw": {"who":"boss_pike", "range":[0,170], "cast":0.86, "rec":0.25, "cd":9, "mult":0, "row":3, "hp":1},
	"pike_shell": {"who":"boss_pike", "range":[0,218], "cast":1.05, "rec":0.38, "cd":7, "mult":1.45, "row":0, "hp":0.72},
	"pike_boat": {"who":"boss_pike", "range":[0,218], "cast":1.05, "rec":0.38, "cd":7, "mult":1.45, "row":1, "hp":0.72},
	"pike_fin": {"who":"boss_pike", "range":[0,218], "cast":1.05, "rec":0.38, "cd":15, "mult":1.45, "row":2, "hp":0.72},
	"pike_fry": {"who":"boss_pike", "range":[0,218], "cast":1.05, "rec":0.38, "cd":15, "mult":1.45, "row":3, "hp":0.72},
	"pike_dive": {"who":"boss_pike", "range":[0,218], "cast":1.05, "rec":0.38, "cd":15, "mult":1.45, "row":5, "hp":0.38},
	"pike_bank": {"who":"boss_pike", "range":[0,210], "cast":1.20, "rec":2.5, "cd":15, "mult":2.4, "row":1, "hp":0.38},
	"cap_slam": {"who":"boss_mushroom", "range":[0,92], "cast":0.72, "rec":0.58, "cd":4, "mult":1.7, "row":0, "hp":1},
	"cap_line": {"who":"boss_mushroom", "range":[0,218], "cast":1.05, "rec":0.38, "cd":7, "mult":1.45, "row":1, "hp":1},
	"cap_cloud": {"who":"boss_mushroom", "range":[0,218], "cast":1.05, "rec":0.38, "cd":7, "mult":1.45, "row":2, "hp":1},
	"cap_wave": {"who":"boss_mushroom", "range":[0,218], "cast":1.05, "rec":0.38, "cd":7, "mult":1.45, "row":3, "hp":1},
	"cap_four": {"who":"boss_mushroom", "range":[0,218], "cast":1.05, "rec":0.38, "cd":7, "mult":1.45, "row":0, "hp":0.72},
	"cap_light": {"who":"boss_mushroom", "range":[0,218], "cast":1.05, "rec":0.38, "cd":7, "mult":1.45, "row":1, "hp":0.72},
	"cap_call": {"who":"boss_mushroom", "range":[0,218], "cast":1.05, "rec":0.38, "cd":15, "mult":1.45, "row":2, "hp":0.72},
	"cap_sleep": {"who":"boss_mushroom", "range":[0,240], "cast":4.00, "rec":1, "cd":30, "mult":0, "row":3, "hp":0.72},
	"cap_rain": {"who":"boss_mushroom", "range":[0,218], "cast":1.05, "rec":0.38, "cd":15, "mult":1.45, "row":0, "hp":0.38},
	"cap_invert": {"who":"boss_mushroom", "range":[0,218], "cast":1.05, "rec":0.38, "cd":15, "mult":1.45, "row":1, "hp":0.38},
}


static func can(m, id: String, e: Dictionary) -> bool:
	if id == "fly_thread":
		return not _partner(m.host, e).is_empty()
	if id in ["pike_fry", "cap_call"]:
		return not m.host.enemies.values().any(func(a): return a.get("parent_boss", -1) == e.id)
	return true


static func _partner(host, e: Dictionary) -> Dictionary:
	for other in host.enemies.values():
		if other.kind == "firefly" and other.id != e.id and e.pos.distance_to(other.pos) < 200:
			return other
	return {}


static func build(m, id: String, e: Dictionary, aim: Vector2, dir: Vector2, hero: Vector2) -> void:
	var o: Vector2 = e.pos
	var cast := float(MOVES[id].cast)
	match id:
		"fly_flash":
			m._zone(e, "circle", o, cast, {"r":118, "look":"hit", "flash":true, "fx":{"blind":1.6}})
		"fly_thread":
			var at: Vector2 = _partner(m.host,e).get("pos",aim)
			m._zone(e,"line",o,cast,{"dir":o.direction_to(at),"r":o.distance_to(at),"width":10,"stay":1.4,"look":"web","pulse":true})
		"fly_spark", "cap_line":
			m._zone(e,"line",o,cast,{"dir":dir,"r":220,"width":10 if id == "fly_spark" else 21,"look":"hit"})
		"spore_cloud", "cap_cloud":
			m._zone(e,"circle",aim,cast,{"r":50, "stay":3.0,"look":"goo","fx":{"slow":1.3}})
		"spore_seed":
			m._zone(e,"circle",o,cast,{"r":45,"stay":4.0,"look":"goo","dmg":0})
			e.move.seed = o
		"cap_slam","pike_bite":
			m._zone(e,"cone",o,cast,{"dir":dir,"r":98,"half":0.93,"melee":true,"look":"hit"})
		"cap_wave","pike_wave":
			for i in 3:
				m._zone(e,"ring",o,cast+i*0.24,{"r":68+i*45,"inner":23+i*45,"look":"water","fx":{"push":32}})
		"pike_draw":
			m._zone(e,"circle",o,cast,{"r":175,"look":"water","fx":{"pull":93}})
		"pike_shell":
			for i in range(-2,3):
				m._zone(e,"line",o,cast,{"r":210,"width":9,"dir":dir.rotated(i*0.37),"look":"water"})
		"pike_jump","pike_bank","pike_dive":
			var to: Vector2 = m.path(e,aim if id == "pike_dive" else aim+dir*34)
			if id == "pike_bank":
				m._zone(e,"line",o,cast,{"dir":dir,"r":o.distance_to(to),"width":23,"look":"water"})
			m._dash(e,to,0.55 if id == "pike_dive" else 0.28,cast-(0.62 if id == "pike_dive" else 0.3))
			m._zone(e,"circle",to,cast,{"r":48,"look":"water","melee":true})
		"pike_boat":
			var boat: Vector2 = preload("res://scripts/quiet_lake.gd").PIER_N.boat
			m._zone(e,"circle",boat,cast,{"r":88,"look":"water","fx":{"push":68}})
			if hero.distance_to(boat) > 88:
				m._zone(e,"circle",hero,cast+0.32,{"r":44,"look":"water","fx":{"push":45}})
		"pike_fin","cap_four","cap_rain":
			var count := 8 if id == "pike_fin" else 4 if id == "cap_four" else 6
			for i in count:
				var at := hero+dir.rotated(i*TAU/count)*(58 if id != "cap_rain" else i*13)
				m._zone(e,"circle",at,cast+i*0.23,{"r":34,"look":"water" if id=="pike_fin" else "goo","bud":id=="cap_four","fin":id=="pike_fin"})
		"cap_light","cap_invert":
			m._zone(e,"ring",hero,cast,{"r":245,"inner":55,"look":"goo","stay":1.0,"pulse":true})
			if id == "cap_invert":
				m._zone(e,"circle",hero,cast+1.8,{"r":55,"look":"goo","stay":1.0,"pulse":true})
		"cap_sleep":
			m.host._all("c_announce", ["Мать-Гриб засыпает. Ударь в золотой гриб у центра лощины!",Color.GOLD])
		"cap_call","pike_fry":
			m._zone(e,"circle",o,cast,{"r":38,"look":"water" if id == "pike_fry" else "goo"})


static func finish(m, id: String, e: Dictionary, mv: Dictionary) -> void:
	match id:
		"spore_seed":
			e.seed = {"pos":mv.seed,"until":m.now()+4000,"next":m.now()}
		"cap_sleep":
			_heal(m.host,e,0.15)
		"cap_call","pike_fry":
			for side in [-1,1]:
				var at: Vector2 = Sites.open_point(World,e.pos+Vector2(32*side,12))
				var mini: Dictionary = m.spawn_mini("mushroomer" if id == "cap_call" else "water_snake",at,e,"fry" if id == "pike_fry" else "warrior",mv.pid)
				mini.parent_boss = e.id


static func died(m, e: Dictionary) -> void:
	if not e.kind in ["boss_pike","boss_mushroom"]:
		return
	for a in m.host.enemies.values():
		if a.get("parent_boss",-1) == e.id:
			m.host.host_enemies.despawn(a.id)


static func _heal(host,e: Dictionary,part: float) -> void:
	e.hp = mini(e.max_hp,e.hp+ceili(e.max_hp*part))
	host._all("c_enemy_hit",[e.id,e.hp,0,false])


static func tick(host, e: Dictionary) -> void:
	if not e.has("seed"):
		return
	var t := Time.get_ticks_msec()
	if t > e.seed.until:
		e.erase("seed")
	elif t >= e.seed.next:
		e.seed.next = t+1000
		for ally in host.enemies.values():
			if ally.kind in ["mushroomer","firefly"] and ally.pos.distance_to(e.seed.pos) < 45:
				_heal(host,ally,0.06)
