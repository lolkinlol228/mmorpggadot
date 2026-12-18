extends RefCounted
const G := preload("res://scripts/whisper_grove.gd")
const Stones := preload("res://scripts/way_stones.gd")
const Wake := preload("res://scripts/stone_wake.gd")


static func tick(host) -> void:
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if p.hp <= 0 or World.night < 0.5 or not G.RECT.has_point(p.pos):
			p.erase("_song")
			continue
		var current := -1
		for j in G.NOTES.size():
			if p.pos.distance_to(G.NOTES[j]) <= 22.0:
				current = j
		var song: Dictionary = p.get_or_add("_song", {"step":0, "last":-1})
		if song.last == current:
			continue
		song.last = current
		if current < 0:
			continue
		if current != song.step:
			song.step = 0
			if current != 0:
				host._to(pid, "c_announce", ["Гриб молчит. Начни у дороги с холмов.", Color.WHEAT])
				continue
		song.step += 1
		host._to(pid, "c_secret", ["grove_note", {"pitch":[0.84, 1.06, 1.26][current]}])
		host._all("c_world_pulse", [G.NOTES[current], 28.0, Color.AQUAMARINE])
		if song.step == 3:
			if not Stones.awake(p, "grove"):
				Wake.wake(host, pid, "grove")
			preload("res://scripts/story.gd").show(host, pid, "story:grove")
			host._send_self(pid)


static func act(host, pid: int, arg: String) -> void:
	var p: Dictionary = host.players[pid]
	if not G.RECT.has_point(p.pos):
		return
	if arg == "grove:bell" and p.pos.distance_to(G.BELL) <= 48:
		host._all("c_world_pulse", [G.BELL, 65.0, Color.GOLD])
		for e in host.enemies.values():
			if e.kind == "boss_mushroom" and e.get("move", {}).get("id") == "cap_sleep":
				host.moves.cancel(e)
				e.recover_until = Time.get_ticks_msec() + 2200
				host._all("c_announce", ["Мать-Гриб проснулась и пошатнулась!", Color.GOLD])
		return
	if arg not in ["grove:0", "grove:1"] or World.night < 0.5 or Stones.in_fight(host, pid) or p.has("work"):
		return
	var i := int(arg.get_slice(":", 1))
	if p.pos.distance_to(G.BLOOMS[i]) <= 42:
		host.talents.travel(pid, host.Sites.open_point(World, G.BLOOMS[1-i]))
