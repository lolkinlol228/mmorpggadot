extends Node2D
## Экран: высокая трава, валуны, тайники на полянах и метка, куда приведёт прыжок с уступа.

const Memory := preload("res://scripts/relic_memory.gd")
const Land := preload("res://scripts/terrain.gd")
const GRASS := preload("res://assets/custom/props/tall_grass.png")      # 4 кадра 16×24
const BOULDER := preload("res://assets/custom/props/boulder.png")
const CACHE := preload("res://assets/custom/props/chest.png")
const SHADE := {"foundry": Color(0.98, 0.9, 0.84), "sky": Color(0.95, 1.0, 0.8), "meadow": Color(1, 1, 1), "forest": Color(0.62, 0.78, 0.74), "highlands": Color(0.74, 0.86, 0.94), "grove": Color(0.46, 0.60, 0.56), "swamp": Color(0.62, 0.64, 0.46), "tract": Color(1.0, 0.86, 0.5), "cross": Color(1.0, 0.9, 0.6), "sands": Color(1.0, 0.92, 0.62), "sunken": Color(0.6, 0.78, 0.7)}
const HOP := 0.26
const LIFT := 15.0

var game
var stones: Array = []
var rolls := {}                  # номер -> [откуда, куда, сколько длится, прошло]
var hop := {}                    # прыжок своего героя: from, to, t
var target := Vector2.INF
var look := 0.0
var unseen := false
var secrets                      # secrets_view.gd
var riddles                      # riddles_view.gd: загадки Волчьего леса
var lake                         # lake_view.gd: зеркала, луч маяка и туман Тихого озера


func _ready() -> void:
	z_index = 1
	secrets = preload("res://scripts/secrets_view.gd").new()
	secrets.game = game
	add_child(secrets)
	riddles = preload("res://scripts/riddles_view.gd").new()
	riddles.game = game
	add_child(riddles)
	lake = preload("res://scripts/lake_view.gd").new()
	lake.game = game
	add_child(lake)
	var grove = preload("res://scripts/grove_view.gd").new()
	grove.game = game
	add_child(grove)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var grass := Node2D.new()
	grass.y_sort_enabled = true
	game.entities.add_child(grass)
	for t in Land.thickets:
		var region: String = str(t.id).get_slice(":", 0)
		var y: float = -t.size.y
		while y <= t.size.y:
			var x: float = -t.size.x
			while x <= t.size.x:
				var at: Vector2 = t.pos + Vector2(x + rng.randf_range(-3, 3), y + rng.randf_range(-2.5, 2.5))
				if ((at - t.pos) / t.size).length() < rng.randf_range(0.82, 1.08) and Land.cell(at) == Land.FREE and not World.blocked(at, 2.0):
					var s := Sprite2D.new()
					s.texture = GRASS
					s.hframes = 4
					s.frame = rng.randi() % 4
					s.flip_h = rng.randf() < 0.5
					s.offset = Vector2(0, -11)
					s.position = at.round()
					s.modulate = Color(SHADE.get(region, Color.WHITE)) * rng.randf_range(0.9, 1.08)
					s.modulate.a = 1.0
					grass.add_child(s)
				x += 8.0
			y += 7.0
	game.chunks.take(grass)
	for b in Land.boulders:
		var s := Sprite2D.new()
		s.texture = BOULDER
		s.offset = Vector2(0, -10)
		s.position = b.pos
		game.entities.add_child(s)
		stones.append(s)
	for g in Land.glades:
		var s := Sprite2D.new()
		s.texture = CACHE
		s.offset = Vector2(0, -CACHE.get_height() * 0.5 + 3)
		s.position = g.pos
		game.entities.add_child(s)


static func spots() -> Array:
	var out := []
	for i in Land.boulders.size():
		out.append({"kind": "land", "action": "boulder", "id": "boulder:%d" % i, "label": "Столкнуть валун на врагов внизу", "x": Land.boulders[i].pos.x, "y": Land.boulders[i].pos.y, "h": 22})
	for i in Land.glades.size():
		out.append({"kind": "land", "action": "cache", "id": "cache:%d" % i, "label": "Открыть тайник", "x": Land.glades[i].pos.x, "y": Land.glades[i].pos.y + 6, "h": 18})
	var Secrets := preload("res://scripts/secrets.gd")
	out.append_array(Secrets.spots())
	out.append_array(preload("res://scripts/grove_view.gd").spots())
	var road = preload("res://scripts/road_events.gd")
	out.append({"kind":"land", "action":"road", "id":"road:hunt", "label":"Взять след зверя", "x":road.CAMP.x - 36, "y":road.CAMP.y, "h":14})
	for cmd in road.ACTIONS:
		out.append({"kind":"land", "action":"road", "id":"road:" + cmd, "label":road.ACTIONS[cmd], "x":0, "y":0, "h":14})
	out.append_array(preload("res://scripts/riddles.gd").spots())
	out.append_array(preload("res://scripts/quiet_lake.gd").spots())
	out.append_array(Memory.spots())
	for s in [["dig", "Копать в конце тени"], ["stash", "Откопать тайник"]]:      # место меняется, его ставит secrets_view.gd
		out.append({"kind": "land", "action": "secret", "id": "secret:" + s[0], "label": s[1], "x": 0.0, "y": 0.0, "h": 14})
	return out


func spot_visible(s: Dictionary) -> bool:
	if s.action == "grove":
		return s.id == "grove:bell" or World.night >= 0.5
	if s.action == "road":
		if game.event_view == null:
			return false
		var ev: Dictionary = game.event_view.state
		var cmd := str(s.id).get_slice(":", 1)
		if cmd == "hunt":
			return ev.is_empty()
		var kind := str(ev.get("kind", ""))
		if not ((cmd in ["short", "long"] and kind == "caravan" and ev.phase == 0) or (cmd == "bait" and kind == "hunt" and ev.phase == 1) or (cmd == "trade" and kind == "trader")):
			return false
		s.x = ev.pos.x + (-16 if cmd == "short" else 16 if cmd == "long" else 0)
		s.y = ev.pos.y
		return true
	if s.action == "memory":                                     # место памяти видит только тот, чья вещь туда просится
		return not Memory.restless(game.me, s.relic).is_empty()
	if s.action == "secret":
		return secrets.spot_visible(s)
	if s.action == "riddle":
		return riddles.spot_visible(s)
	if s.action == "lake":
		return lake.spot_visible(s)
	var i := int(str(s.id).get_slice(":", 1))
	if s.action == "boulder":
		return stones[i].visible and not rolls.has(i)
	return game.my_pos.distance_to(Vector2(s.x, s.y)) < 60.0 and "glade:" + str(Land.glades[i].id) not in game.me.get("firsts", [])


func label(s: Dictionary) -> String:
	if s.action == "riddle":
		return riddles.label(s)
	return lake.label(s) if s.action == "lake" else str(s.label)


func c_land(what: String, i: int, to: Vector2, seconds: float) -> void:
	match what:
		"roll":
			rolls[i] = [Land.boulders[i].pos, to, maxf(0.1, seconds), 0.0]
			Sfx.play("swing", 0.0, 0.5)
		"gone":
			stones[i].hide()
		"back":
			stones[i].position = Land.boulders[i].pos
			stones[i].rotation = 0.0
			stones[i].modulate.a = 1.0
			stones[i].show()


## Рывок с кромки: герой летит по дуге. false — обрыва нет, нужен обычный рывок.
func leap(dir: Vector2) -> bool:
	var to: Vector2 = Land.jump(World, game.my_pos, dir)
	if to == Vector2.INF:
		return false
	hop = {"from": game.my_pos, "to": to, "t": 0.0}
	return true


func flying() -> bool:
	return not hop.is_empty()


## Двигает героя в прыжке; вызывает client_input вместо ходьбы.
func fly(delta: float) -> void:
	hop.t = float(hop.t) + delta / float(hop.get("dur", HOP))
	game.my_pos = Vector2(hop.from).lerp(hop.to, minf(1.0, hop.t))
	if hop.t >= 1.0:
		game.my_pos = hop.to
		hop = {}
		game.fx.dust(game.my_pos, 14)
		Sfx.play("step")


func lift() -> Vector2:
	return Vector2(0, -sin(PI * clampf(float(hop.t), 0.0, 1.0)) * float(hop.get("lift", LIFT))) if flying() else Vector2.ZERO


func say(kind: String) -> void:
	unseen = kind == "hidden"
	if unseen:
		game.client_combat.float_text(game.my_pos + Vector2(0, -52), "Тебя не видно", Color(0.65, 0.9, 0.6))
	elif kind == "ambush":
		game.client_combat.float_text(game.my_pos + Vector2(0, -52), "Удар из засады", Color(1.0, 0.82, 0.4))


func _process(delta: float) -> void:
	for i in rolls.keys():
		var r: Array = rolls[i]
		r[3] += delta
		var k := clampf(r[3] / r[2], 0.0, 1.0)
		stones[i].position = Vector2(r[0]).lerp(r[1], k)
		stones[i].rotation = k * Vector2(r[0]).distance_to(r[1]) / 11.0
		if int(r[3] * 14.0) != int((r[3] - delta) * 14.0):
			game.fx.dust(stones[i].position, 3)
		if k >= 1.0:
			stones[i].modulate.a = maxf(0.0, 1.0 - (r[3] - r[2]) / 0.6)
			if r[3] > r[2] + 0.6:
				rolls.erase(i)
				stones[i].hide()
	look -= delta
	if look <= 0.0:
		look = 0.08
		var dir: Vector2 = game.client_input.wish()
		target = Land.jump(World, game.my_pos, dir) if dir != Vector2.ZERO and not flying() else Vector2.INF
		for pid in game.player_views:
			var v = game.player_views[pid]
			v.self_modulate.a = 0.6 if not Land.thicket(v.position).is_empty() else 1.0
	queue_redraw()


func _draw() -> void:
	if target == Vector2.INF or game.stamina < game.client_input.DASH_COST:
		return
	draw_set_transform(target, 0, Vector2(1, 0.45))            # сюда приведёт рывок
	draw_arc(Vector2.ZERO, 11.0, 0, TAU, 20, Color(0, 0, 0, 0.45), 3.0)
	draw_arc(Vector2.ZERO, 11.0, 0, TAU, 20, Color(1, 0.9, 0.55, 0.85), 1.5)
	draw_set_transform(Vector2.ZERO)
