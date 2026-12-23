extends Node2D
## Экран Литейной: струя и горячие желоба, колёса и цепи под полом, решётка, прессы, мехи, колокол и то, что стоит в Броде.
## Правила — foundry_host.gd, окно голосования — foundry_vote.gd, рисунки поверх фигур — foundry_air.gd.

const F := preload("res://scripts/foundry.gd")
const Vote := preload("res://scripts/foundry_vote.gd")
const Air := preload("res://scripts/foundry_air.gd")
const FolkView := preload("res://scripts/folk_view.gd")
const DIR := "res://assets/custom/props/"
const SEVERIN := "kill:boss_severin"
const GLOW := [Color("#fff6c0"), Color("#ffc850"), Color("#f07a28"), Color("#a83820")]
const RAM_UP := 44.0                       # на столько поднята плита пресса

var game
var data := {"turned": [0, 0, 0, 0, 0], "chains": [-1, -1, -1, -1, -1], "open": false, "bell": "", "rest": 0}
var clock := 0.0
var streams: Array = []                    # [откуда, куда, прошло, бежит, остывает]
var lanes := []                            # [какие русла, до пуска, льётся, прошло]
var slams := [0.0, 0.0]                    # сколько до удара каждого пресса
var gates: Array = []
var rams: Array = []
var yard_rams: Array = []
var bellows: Sprite2D
var lattice: Sprite2D
var bell: Sprite2D
var town: Sprite2D
var iv
var pools: Array = []                      # расплав в трёх руслах
var vote := Vote.new()
var air := Air.new()


func _ready() -> void:
	air.game = game
	air.view = self
	vote.game = game
	var ground: Node = game.entities.get_parent()
	ground.add_child.call_deferred(air)
	(func(): game.ui.root.add_child(vote)).call_deferred()
	tree_exiting.connect(func():
		for n in [air, vote]:
			if is_instance_valid(n):
				n.queue_free())
	for r: Rect2 in F.LANES:
		var w := ColorRect.new()
		w.position = r.position
		w.size = r.size
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.visible = false
		w.material = ShaderMaterial.new()
		w.material.shader = preload("res://shaders/melt.gdshader")
		w.material.set_shader_parameter("size", r.size)
		add_child(w)
		pools.append(w)
	for i in F.GATES.size():
		gates.append(_put("gutter_l", F.GATES[i], 10))
	for i in 2:
		rams.append(_put("press_ram", F.PRESSES[i], 12))
	for at in [F.O + Vector2(1300, 722), F.O + Vector2(1450, 722)]:
		yard_rams.append(_put("press_ram", at, 12))
	bellows = _put("bellows_work", F.O + Vector2(350, 196), 10)
	bellows.hframes = 6
	bellows.offset.x = -67.0
	lattice = _put("pit_gate", F.GATE.get_center(), 12)
	bell = _put("shard_bell", F.BELL, 10)
	town = _put("town_belfry", F.TOWN_BELL, 10)
	iv = FolkView.new()
	iv.folk = "iv"
	iv.position = F.IV
	iv.visible = false
	game.entities.add_child(iv)


func _put(name: String, at: Vector2, down: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.position = at
	game.entities.add_child(s)
	_dress(s, name, down)
	return s


func _dress(s: Sprite2D, name: String, down: int) -> void:
	s.texture = load(DIR + name + ".png")
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height() + down)


func c_state(now: Dictionary) -> void:
	if now.turned != data.turned and F.inside(game.my_pos):
		Sfx.play("click", 0.0, 0.6)
	data = now
	World.bell = str(now.bell)
	for i in gates.size():
		_dress(gates[i], "gutter_r" if int(now.turned[i]) == int(F.SIDE[i] == "l") else "gutter_l", 10)
	_dress(lattice, "pit_gate_open" if now.open else "pit_gate", 12)
	if World.bell != "":
		_dress(town, {"recast": "town_belfry", "ring": "town_tongue"}.get(World.bell, "town_shards"), 10)


func c_flow(now: Array) -> void:
	streams.append([now[0], now[1], 0.0, float(now[2]), float(now[3])])
	if F.inside(game.my_pos):
		Sfx.tone(0.55)


func c_lanes(now: Array) -> void:
	lanes = [now[0], float(now[1]), float(now[2]), 0.0]


func c_press(now: Array) -> void:
	slams[int(now[0])] = float(now[1])


func c_vote(now: Dictionary) -> void:
	vote.show_vote(now)


func spot_visible(id: String) -> bool:
	var firsts: Array = game.me.get("firsts", [])
	var over: bool = SEVERIN in firsts and World.bell == "" and _boss() == null
	match id.get_slice(":", 1):
		"fate", "ivbell":
			return over
		"plans":
			return "secret:foundry_plans" not in firsts
		"shift":
			return "secret:foundry_shift" not in firsts
	return true


## Колесо говорит, куда сейчас пойдёт металл и какое колесо повернётся следом.
func label(id: String, usual: String) -> String:
	if not id.begins_with("riddle:gate:"):
		return usual
	var i := int(id.get_slice(":", 2))
	return "Колесо %d: %s%s" % [i + 1, "в отвод" if int(data.turned[i]) else "прямо", "" if int(data.chains[i]) < 0 else " · цепь к колесу %d" % (int(data.chains[i]) + 1)]


func _boss():
	for v in game.enemy_views.values():
		if is_instance_valid(v) and v.kind == "boss_severin":
			return v
	return null


func _process(delta: float) -> void:
	clock += delta
	World.shut["pit_gate"] = Rect2() if data.open else F.GATE
	town.visible = World.bell != ""
	World.shut["town_bell"] = Rect2(F.TOWN_BELL + Vector2(-26, -20), Vector2(52, 22)) if town.visible else Rect2()
	for i in range(streams.size() - 1, -1, -1):
		streams[i][2] += delta
		if streams[i][2] > streams[i][3] + streams[i][4]:
			streams.remove_at(i)
	if not lanes.is_empty():
		lanes[3] += delta
		if lanes[3] > lanes[1] + lanes[2] + 0.6:
			lanes = []
	for i in 2:
		var was: float = slams[i]
		slams[i] = maxf(0.0, was - delta)
		if was > 0.0 and slams[i] <= 0.0 and F.inside(game.my_pos):
			Sfx.play("hit", 0.0, 0.5)
			game.fx.dust(F.PRESSES[i], 12)
		var lift := RAM_UP
		if was > 0.0:
			lift = RAM_UP * clampf(slams[i] / 0.16, 0.0, 1.0) + (sin(clock * 50.0) if slams[i] > 0.16 else 0.0)
		elif rams[i].has_meta("down") and clock - float(rams[i].get_meta("down")) < 0.9:
			lift = RAM_UP * clampf((clock - float(rams[i].get_meta("down")) - 0.35) / 0.55, 0.0, 1.0)
		if was > 0.0 and slams[i] <= 0.0:
			rams[i].set_meta("down", clock)
			lift = 0.0
		rams[i].position = F.PRESSES[i] + Vector2(0, 1)
		rams[i].offset.y = -rams[i].texture.get_height() + 10 - roundf(lift)
	for i in 2:                                                          # в кузне прессы стучат по очереди сами
		var beat := fposmod(clock * 0.45 + i * 0.5, 1.0)
		yard_rams[i].offset.y = -yard_rams[i].texture.get_height() + 10 - roundf(RAM_UP * (beat / 0.8 if beat < 0.8 else 1.0 - (beat - 0.8) / 0.2))
	var here: bool = F.inside(game.my_pos)
	air.visible = here
	visible = here
	if not here:
		return
	bellows.frame = int(clock * 5.0) % 6
	var over: bool = SEVERIN in game.me.get("firsts", []) and World.bell == "" and _boss() == null
	bell.visible = over
	iv.visible = over
	queue_redraw()


# ---------- на земле ----------

func _draw() -> void:
	for i in 5:
		_chain(i)
	for s in streams:
		var run := clampf(s[2] / maxf(0.01, s[3]), 0.0, 1.0)
		_metal(s[0], Vector2(s[0]).lerp(s[1], run), clampf((s[2] - s[3]) / s[4], 0.0, 1.0))
	_arrows()
	for w in pools:
		w.visible = false
	if not lanes.is_empty():
		_flood()


## Раскалённая полоса: белая в середине, остывая темнеет от жёлтого к вишнёвому.
func _metal(a: Vector2, b: Vector2, cold: float) -> void:
	var fade := 1.0 - maxf(0.0, cold - 0.8) / 0.2
	var tone := 0 if cold < 0.15 else 1 if cold < 0.4 else 2
	var side := a.direction_to(b).orthogonal()
	draw_line(a, b, Color(GLOW[3], 0.3 * fade), 17.0)
	draw_line(a, b, Color(GLOW[mini(3, tone + 1)], fade), 9.0)
	draw_line(a, b, Color(GLOW[tone], fade), 5.0)
	var n := int(a.distance_to(b) / 9.0)
	for i in n:                                                         # корка плывёт вместе со струёй
		var k := fposmod(i + clock * (4.0 if cold < 0.15 else 0.6), maxf(1.0, n)) / maxf(1.0, n)
		draw_rect(Rect2((a.lerp(b, k) + side * (i % 3 - 1) * 2.0).round(), Vector2(3, 1)), Color(GLOW[mini(3, tone + 2)], fade))


## Цепь под решёткой пола: от колеса к тому, которое оно тянет.
func _chain(i: int) -> void:
	var j := int(data.chains[i])
	if j < 0:
		return
	var a: Vector2 = F.GATES[i] + Vector2(0, 8)
	var b: Vector2 = F.GATES[j] + Vector2(0, 8)
	var n := int(a.distance_to(b) / 6.0)
	for k in range(2, n - 1):
		var at := (a.lerp(b, float(k) / n) + Vector2(0, sin(PI * k / n) * 14.0)).round()
		draw_rect(Rect2(at - Vector2(2, 1), Vector2(5, 4)), Color("#17161d"))
		draw_rect(Rect2(at - Vector2(1, 0), Vector2(3, 1) if k % 2 else Vector2(1, 2)), Color("#8a929c") if k % 2 else Color("#5a626e"))


## Стрелка у заслонки: туда уйдёт металл.
func _arrows() -> void:
	for i in F.GATES.size():
		var to := F.point(F.FORK[i][int(data.turned[i])])
		var dir: Vector2 = Vector2(F.GATES[i]).direction_to(to)
		var at: Vector2 = F.GATES[i] + dir * (25.0 + absf(sin(clock * 3.0)) * 3.0)
		var side := dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([at + dir * 9.0, at + side * 7.0 - dir * 2.0, at - side * 7.0 - dir * 2.0]), Color("#2a1a18"))
		draw_colored_polygon(PackedVector2Array([at + dir * 6.5, at + side * 4.5 - dir * 0.5, at - side * 4.5 - dir * 0.5]), GLOW[1])


## Металл заливает русло от стены к дальнему краю.
func _flood() -> void:
	var t: float = lanes[3] - lanes[1]
	for i in lanes[0]:
		var r: Rect2 = F.LANES[i]
		if t < 0.0:                                                     # сначала течёт тонкая струйка по жёлобу
			var x: float = F.O.x + [600.0, 760.0, 920.0][i]
			_metal(Vector2(x, r.position.y - 46), Vector2(x, r.position.y - 46 + 46.0 * clampf(lanes[3] / maxf(0.1, lanes[1]), 0.0, 1.0)), 0.2)
			continue
		var ink: ShaderMaterial = pools[i].material
		pools[i].visible = true
		ink.set_shader_parameter("clock", clock)
		ink.set_shader_parameter("front", clampf(t / 0.35, 0.0, 1.0))
		ink.set_shader_parameter("cold", clampf((t - lanes[2] * 0.6) / 0.8, 0.0, 1.0))
		ink.set_shader_parameter("fade", clampf((lanes[2] + 0.6 - t) / 0.4, 0.0, 1.0))
