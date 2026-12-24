extends RefCounted
## Дополняем загруженную карту, чтобы не менять сгенерированные локации.
static func install(data: Dictionary) -> void:
	var z: Dictionary = data.zones
	z.regions.append({"id":"highlands", "name":"Северный перевал", "sub":"ур. 8–12 · серебро и дуб · вожак на севере", "rect":[1600,300,900,1120]})
	for r in z.regions:
		r.sub = str(r.sub).replace("1–3", "1–4").replace("3–6", "5–8")
	for e in z.exits:
		e.label = str(e.label).replace("1–3", "1–6").replace("3–6", "5–9")
		if e.id == "meadow_n":
			e.merge({"locked":false, "to":[2050,1340], "min_level":8, "label":"Северный перевал · вход с 8 ур."}, true)
		elif e.get("locked", false):
			e.label = str(e.label).get_slice(" · ", 0) + " · ещё строится"
	z.exits.append({"id":"highlands_s","region":"highlands","rect":[2000,1380,100,40],"side":"bottom","to":[1240,1690],"label":"Тихие луга"})
	data.props = data.props.filter(func(p): return Vector2i(p.x,p.y) not in [Vector2i(1216,1658),Vector2i(1254,1658),Vector2i(1240,1664)])
	data.rects = data.rects.filter(func(r): return Vector2i(r[0],r[1]) not in [Vector2i(1196,1653),Vector2i(1234,1653),Vector2i(1220,1659)])
	z.roads.append([[2050,1420],[2050,1200],[2100,1010],[2000,790],[2050,590]])
	for c in [["wolf",1810,1050,8],["bat",2290,910,9],["bear",1790,730,10],["wolf",2080,453,10]]:
		z.camps.append({"kind":c[0],"x":c[1],"y":c[2],"level":c[3],"r":94,"n":3,"leader":"Седой клык" if c[2] == 453 else ("Северный Шатун" if c[0] == "bear" else "")})
	for at in [[1800,1250],[1870,1210],[1900,900],[2260,1160],[2340,1200],[2250,1040]]:
		data.circles.append([at[0],at[1],7])
		z.nodes.append({"id":"oak%d" % at[1],"sprite":"birch","label":"Дуб","yield_base":"oak","res":"wood","tier":2,"x":at[0],"y":at[1]})
	for at in [[1740,825],[1890,625],[2200,660],[2320,600]]:
		z.nodes.append({"id":"north%d" % at[1],"sprite":"vein_rich","res":"ore","tier":2,"x":at[0],"y":at[1]})
	var rng := RandomNumberGenerator.new()
	rng.seed = 617
	for i in 100:
		var x := rng.randi_range(1620,1700) if i % 2 == 0 else rng.randi_range(2400,2480)
		var y := rng.randi_range(342,1410)
		if i >= 80:
			x = rng.randi_range(1720,2380)
			y = rng.randi_range(320,360)
		data.props.append({"k":"pine_big" if i % 3 else "pine", "x":x, "y":y})
		data.circles.append([x,y,8])
