extends SceneTree
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var Q
var Lake


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func heal() -> void:
	p.max_hp = 100000
	p.hp = 100000
	p.erase("hurt_at")
	p.invuln_until = 0


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Маршрут"
	Q = load("res://scripts/quiet_lake.gd")
	Lake = load("res://scripts/lake_moves.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	p = h.players[1]
	h.set_process(false)
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	p.firsts = []
	p.level = 7
	heal()
	seed(245)
	var g = load("res://scripts/whisper_grove.gd")
	var grove = load("res://scripts/grove_rules.gd")
	var stones = load("res://scripts/way_stones.gd")
	var progress = load("res://scripts/progress.gd")
	var items = root.get_node("Items")
	var finds = load("res://scripts/finds.gd")
	var seen := []
	for k in items.ENEMIES:
		check(finds.OF.has(k) and not seen.has(finds.OF.get(k)),k+" unique")
		seen.append(finds.OF.get(k))
	for at in g.NOTES+g.BLOOMS+[g.STONE+Vector2(0,18),g.BELL]:
		check(not world.blocked(at,9),"blocked "+str(at))
	p.xp = 0
	p.rest = 0.0
	p._xp_total = 0
	p._xp_kills = 0
	world.night = 0
	for at in g.NOTES:
		p.pos = at
		grove.tick(h)
	check(not stones.awake(p,"grove"),"day")
	world.night = 1
	for at in g.NOTES:
		p.pos = at
		grove.tick(h)
	check(stones.awake(p,"grove") and "story:grove" in p.firsts,"night")
	progress.tick(h,1,1.0)
	p.pos = Q.STONE
	progress.tick(h,1,1.0)
	for k in ["crab","water_snake","mushroomer","firefly"]:
		for j in 3:
			h.skills.on_kill(1,k,p.pos,{"enemy":{"kind":k,"level":7}})
	roads()
	print("XP kills=",p._xp_kills," total=",p._xp_total)
	check(p._xp_kills > 0 and p._xp_kills*2 < p._xp_total,"mixed XP")
	var rel = load("res://scripts/relics.gd")
	for key in rel.COMPONENTS:
		if key.begins_with("recipe_"):
			p.inv = [items.make(rel.COMPONENTS[key].items.keys()[0],0,p.name,false)]
			p.materials.herb = 3
			check(rel.craft(h,1,key).begins_with("Изготовлено") and p.inv[0].base == key and p.materials.herb == 0,key)
	var book = game.ui.bookwin
	game.me.quests = {"step":3,"journey":8,"count":1,"golem":true}
	game.me.firsts = ["story:grove"]
	book.toggle()
	book._switch()
	await process_frame
	await process_frame
	check(book.notes.visible and book.panel.size.y <= 344.0 and book.notes.get_child(1).text.contains("звон"),"journal objective")
	check(book.notes.get_child_count() >= 12,"journal notes")
	book._switch()
	book.toggle()
	var moves = load("res://scripts/grove_moves.gd")
	for i in world.zones.camps.size():
		var c: Dictionary = world.zones.camps[i]
		if c.kind in ["mushroomer","firefly","boss_pike","boss_mushroom"]:
			check(h.host_enemies.spawn_in_camp(i,true),"camp "+str(c))
	for kind in ["mushroomer","firefly","boss_pike","boss_mushroom"]:
		var all: Array = h.enemies.values().filter(func(e):return e.kind==kind)
		if all.is_empty():
			check(false,kind)
			continue
		var e: Dictionary = all[0]
		p.pos = e.pos + Vector2.LEFT*35
		var amount := 0
		for id in moves.MOVES:
			if moves.MOVES[id].who != kind:
				continue
			amount += 1
			check(id in h.moves.list_for(e),id)
			h.moves.start(id,e,1,items.ENEMIES[kind],1.0)
			if id == "fly_flash":
				var z: Dictionary = h.moves.zones.values().back()
				p.facing = Vector2.LEFT
				var hp := int(p.hp)
				h.moves._land(z,10,z.fx)
				check(p.hp == hp,"turned away")
				p.facing = Vector2.RIGHT
				h.moves._land(z,10,z.fx)
				check(p.hp < hp,"facing flash")
			if id == "cap_light":
				var z: Dictionary = h.moves.zones.values().back()
				var shape = load("res://scripts/zone_shape.gd")
				check(not shape.hits(z,p.pos) and shape.hits(z,p.pos+Vector2.RIGHT*65),"safe inner ring")
			if id == "cap_sleep":
				p.pos = g.BELL
				grove.act(h,1,"grove:bell")
				check(not e.has("move"),"bell")
				continue
			e.move.until = 0
			h.moves.tick(e)
			h.moves.drop_zones(e.id)
		if kind.begins_with("boss"):
			check(amount == 10,kind+" ten")
			var before: Dictionary = p.quests.duplicate(true)
			h.host_enemies._kill(e.id,1)
			check(p.quests == before,"quests "+kind)
	groups()
	print("OK roadmap " if not bad else "FAIL roadmap ",n," failed ",bad)
	quit(1 if bad else 0)


func roads() -> void:
	var m = h.events
	var road = load("res://scripts/road_events.gd")
	for kind in ["hunt","fog","packs","caravan","long","trader"]:
		p.pos = h.Sites.open_point(world,Vector2(1330,4360))
		var before := int(p.coins)
		var started: bool = m.begin("caravan" if kind=="long" else kind,1)
		check(started,"start "+kind)
		if not started:
			continue
		p.pos = m.event.pos
		if kind == "packs":
			var a: Dictionary = h.enemies[m.event.chiefs[0]]
			var b: Dictionary = h.enemies[m.event.chiefs[1]]
			var hp := int(b.hp)
			b.pos = a.pos + Vector2.RIGHT*16
			a.cd = 0
			road.duel(m,a,root.get_node("Items").ENEMIES[a.kind],0.1)
			check(a.has("duel_hit") and b.hp==hp,"pack windup")
			a.duel_hit.at = 0
			road.strike(m,a)
			check(b.hp<hp,"pack hit")
			hp = int(b.hp)
			a.duel_hit = {"at":0,"id":b.id}
			b.pos += Vector2.RIGHT*60
			road.strike(m,a)
			check(b.hp==hp,"no distant pack hit")
		if kind in ["caravan","long"]:
			road.act(m,1,"short" if kind=="caravan" else "long")
		elif kind == "trader":
			p.materials.gem = 1
			road.act(m,1,"trade")
			check(p.materials.gem==0,"trade")
		for j in 450:
			if m.event.is_empty():
				break
			p.pos = m.event.pos
			if kind == "hunt" and m.event.phase == 1:
				road.act(m,1,"bait")
			m.tick(0.5)
			for eid in m.foes.duplicate():
				if h.enemies.has(eid):
					h.host_enemies._kill(eid,1)
		check(m.event.is_empty() and m.alive()==0 and (p.coins>before or kind=="trader"),"finish "+kind)
		if not m.event.is_empty():
			m.finish(false,"test")


func groups() -> void:
	var m = h.events
	var road = load("res://scripts/road_events.gd")
	for count in [1,2,4,8]:
		p.pos = h.Sites.open_point(world,Vector2(1330,4360))
		var start := int(p.coins)
		for i in range(2,count+1):
			h.players[i] = p.duplicate(true)
			h.players[i].hid = "%032x" % i
			h.players[i].name = "Тест"+str(i)
		check(m.begin("hunt",1),"group hunt")
		if m.event.is_empty():
			return
		check(m.event.count==count,"party size "+str(count))
		for j in 60:
			for hero in h.players.values():
				hero.pos = m.event.pos
			if m.event.phase == 1:
				break
			m.tick(1.0)
		road.act(m,1,"bait")
		var id := int(m.event.eid)
		check(h.enemies.has(id),"hunt target")
		if h.enemies.has(id):
			var foe: Dictionary = h.enemies[id]
			var hp := int(foe.hp)
			# Изолируем выдачу личных наград за событие от опыта и монет за убийство.
			h.host_enemies.despawn(id)
			m.killed(foe,h.rewards.participants(foe,1))
			for hero in h.players.values():
				check(int(hero.coins)>start,"personal "+hero.name)
			print("hunt party=",count," hp=",hp)
		for kind in ["boss_pike","boss_mushroom"]:
			var e: Dictionary = h.enemies[h.host_enemies.spawn_at(kind,p.pos,7)]
			var base := int(e.hp)
			for hero in h.players.values():
				h.combat.join_boss(e,hero.hid)
			check(e.contributors.size()==count and e.hp==roundi(base*(1+h.combat.BOSS_PER_HERO*(count-1))),"scaling "+kind)
			h.host_enemies.despawn(e.id)
		for i in range(2,count+1):
			h.players.erase(i)
