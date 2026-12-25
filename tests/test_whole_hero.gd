extends SceneTree
## Целый воин: все наборы на месте, у каждой серии своё движение, прежний герой нигде не вылезает.
const Baker := preload("res://scripts/char_baker.gd")

func _initialize(): run.call_deferred()

func run():
	var items = root.get_node("Items")
	var look: Dictionary = Baker.sanitize_look({"race": "human", "sex": "m"})
	var bad := []
	for mask in 8:
		var equip := {"body": items.make("armor", 2, "", false)}
		if mask & 1: equip.weapon = items.make("sword", 2, "", false)
		if mask & 2: equip.head = items.make("helm", 2, "", false)
		if mask & 4: equip.offhand = items.make("shield", 2, "", false)
		var kin = Baker.bake(equip, look).get_meta("kin")
		if not kin.has_method("plan"):
			bad.append("старый герой %d" % mask)
			continue
		var width: int = int(kin.data.columns)
		for col in 86:
			if kin.own(col) >= width: bad.append("поза %d вне листа" % col)
		var starts := {}
		for code in preload("res://scripts/combo_book.gd").SETS.sword:
			for row in 3:
				var act: Dictionary = kin.plan(code, row, Vector2.RIGHT)
				if act.contact > 0.185 or act.contact <= 0.0 or act.cols.size() != act.ms.size(): bad.append(code)
				starts[act.cols[0]] = code
		for name in ["block", "parried"]:
			var seen := {}
			for i in 50: seen[kin.moment(name, i / 50.0)] = true
			if seen.size() != kin.data.clips[name].ms[0].size() or seen.keys().max() - kin.OWN >= width: bad.append(name)
		if starts.size() != 12: bad.append("серии делят движение")
		if not mask & 1:
			for col in range(24, 38):
				if kin.data.grips.size() != 14 or kin.grip(2, col).length() > 40.0: bad.append("рука с инструментом %d" % col)
	# у каждого молота свои двенадцать серий, свой рисунок и блок
	var hammers := {}
	for base in ["hammer", "bell_hammer", "mountain_hammer"]:
		var equip := {"body": items.make("armor", 0, "", false), "weapon": items.make(base, 0, "", false)}
		var kin = Baker.bake(equip, look).get_meta("kin")
		if not kin.has_method("plan"):
			bad.append("старый герой с " + base)
			continue
		hammers[pixels(equip, look)] = base
		var starts := {}
		for code in preload("res://scripts/combo_book.gd").SETS.hammer:
			for row in 3:
				var act: Dictionary = kin.plan(code, row, Vector2.RIGHT)
				if act.name != code or act.contact > 0.185 or act.contact <= 0.0 or act.cols.size() != act.ms.size(): bad.append(base + code)
				starts[act.cols[0]] = code
		if starts.size() != 12: bad.append("серии молота делят движение")
		for col in 86:
			if kin.own(col) >= int(kin.data.columns): bad.append("поза %d вне листа молота" % col)
		if kin.own(48) != int(kin.data.clips["ДДК"].at): bad.append("молот колет")
		equip.offhand = items.make("shield", 0, "", false)
		if Baker.bake(equip, look).get_meta("kin").has_method("plan"): bad.append("щит при молоте не виден")
	if hammers.size() != 3: bad.append("молоты на одно лицо")
	# всё, что выбирают в редакторе, видно на герое
	var worn := {"body": items.make("armor", 0, "", false), "weapon": items.make("sword", 0, "", false)}
	var plain := pixels(worn, look)
	for pair in [["hair", "hair"], ["beard", "beards"], ["marks", "marks"], ["skin", "tones"], ["eyes", "eyes"]]:
		var seen := {}
		for v in Baker.options("human", pair[1]):
			var other := look.duplicate()
			other[pair[0]] = v
			seen[pixels(worn, Baker.sanitize_look(other))] = v
		if seen.size() != Baker.options("human", pair[1]).size(): bad.append("редактор: " + pair[0])
	for c in Baker.meta.hair_colors:
		var other := look.duplicate()
		other.hair_color = c
		if c != look.hair_color and pixels(worn, other) == plain: bad.append("цвет волос " + c)
	for slot in ["body", "weapon"]:
		var rare := worn.duplicate(true)
		rare[slot].rarity = 3
		if pixels(rare, look) == plain: bad.append("редкость не видна: " + slot)
	var robe: Dictionary = {"body": items.make("robe", 0, "", false), "weapon": items.make("sword", 0, "", false)}
	if Baker.bake(robe, look).get_meta("kin").has_method("plan"): bad.append("роба нарисована латами")
	print("FAIL " + str(bad) if bad else "OK whole hero: 11 sets, 24 series, 14 tool poses")
	quit(1 if bad else 0)


func pixels(equip: Dictionary, look: Dictionary) -> PackedByteArray:
	return Baker.bake(equip, look).get_meta("kin").art.get_image().get_region(Rect2i(0, 0, 320, 192)).get_data()
