extends "res://scripts/riddle_base.gd"
## Хост: вехи героя — когда о них узнают, как их выбирают и смена набора умений. Данные — feats.gd.

const Feats := preload("res://scripts/feats.gd")
const Questions := preload("res://scripts/town_questions.gd")
const CALM := 5000                   # мс без боя, чтобы поменять набор


func handle(pid: int, what: String, i: int) -> void:
	match what:
		"habit", "wake", "path": _choose(pid, what, i)
		"skillset": _swap(pid)


func _choose(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	var firsts: Array = p.get_or_add("firsts", [])
	var who: String = Feats.WHO[what]
	if int(p.hp) <= 0 or Feats.due(who, firsts) != what or not Questions.places(who).any(func(at): return p.pos.distance_to(at) <= Questions.NEAR):
		return
	var ways: Array = Feats.row(what, p).ways
	if i < 0 or i >= ways.size():
		return
	var key: String = ways[i][0]
	if what != "wake":
		p.gift_state[what] = key
		firsts.append(key)
		Story.show(host, pid, "feat:" + what)
		host._all("c_title", [pid, Feats.Paths.title(p)])
	else:
		if i < ways.size() - 1:
			p.gifts.append(Feats.gifts(p)[i])
		Story.show(host, pid, key)
	host._send_self(pid)


func _swap(pid: int) -> void:
	var p: Dictionary = host.players[pid]
	if int(p.hp) <= 0 or Feats.level_of(p) < Feats.SETS:
		return
	if Time.get_ticks_msec() - maxi(int(p.get("hurt_at", -CALM)), int(p.get("atk_at", -CALM))) < CALM:
		tell(pid, "Не до ремней: сначала закончи бой.")
		return
	var before: Array = Rules.class_skills(p)
	Feats.swap(p)
	for id in Rules.class_skills(p):                              # новое умение начинает с перезарядки, как при замене
		if id not in before:
			p.cds[id] = maxi(int(p.cds.get(id, 0)), Time.get_ticks_msec() + int(Rules.skill_cooldown(p, id, host.gifts.mod(pid, "cd")) * 1000.0))
	tell(pid, "Набор умений сменён.", GOLD)
	host._send_self(pid)


## Вести приходят в городе: сначала сама веха, потом то, чем обернулся выбор.
func tick(t: int) -> void:
	var next_at: Dictionary = host.land.riddles.deeds.next_at      # одна очередь с последствиями решений
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if not p.has("hp") or int(p.hp) <= 0 or Feats.level_of(p) < Feats.HABIT or World.region_at(p.pos) not in ["town", "cross"] or t < int(next_at.get(pid, 0)):
			continue
		var firsts: Array = p.get("firsts", [])
		var key := ""
		for level in Feats.MARKS:
			if key == "" and Feats.level_of(p) >= level and Feats.MARKS[level] not in firsts:
				key = Feats.MARKS[level]
		if key == "":
			key = Feats.echo(firsts)
		if key != "" and Story.show(host, pid, key):
			next_at[pid] = t + 45000
			host._send_self(pid)
