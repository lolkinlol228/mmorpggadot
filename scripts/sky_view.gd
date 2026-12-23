extends Node2D
## Экран Парящих скал: ветер и его снос, ветродуи, полёты, падения, мастер и осколки. Пустота под островами — shaders/sky_abyss.gdshader,
## всё, что рисуется поверх фигур, — sky_air.gd. Правила — sky_host.gd.

const S := preload("res://scripts/sky.gd")
const Air := preload("res://scripts/sky_air.gd")
const FolkView := preload("res://scripts/folk_view.gd")
const Stones := preload("res://scripts/way_stones.gd")
const DIR := "res://assets/custom/props/"
const CLOTH := "secret:sky_cloth"
const MILL := "secret:sky_mill"
const MASTER := "secret:third_master"
const CHUNK := "secret:sky_chunk"
const DRIVE := ["secret:sky_mill", "secret:sky_winds", "kill:boss_stormbird"]      # что запускает каждый ветродуй

var game
var data := {"torn": -1, "tear": 0, "stay": 0, "charged": -1, "left": 0, "spent": [], "turned": []}
var clock := 0.0
var wind := {"dir": Vector2.RIGHT, "warn": 0.0, "blow": 0.0, "force": 0.0}
var gust := []                       # куда, сколько осталось до порыва, сколько всего
var chain := []                      # отмеченные герои, сколько осталось, сколько всего
var tear := 0.0                      # сколько до отрыва
var tear_all := 1.0
var stay := 0.0
var left := 0.0                      # сколько до взрыва мачты
var flights := {}                    # pid -> [откуда, куда, прошло, всего, номер]
var falls := []                      # [где, куда вытянет, прошло, pid]
var seen := {}                       # осмотренные флюгеры: какой -> который ветер
var under := ColorRect.new()
var paint := ShaderMaterial.new()
var air := Air.new()
var fans: Array = []
var chunks: Array = []
var master


func _ready() -> void:
	process_priority = 5                                          # после фигур: полёт двигает их сам
	paint.shader = preload("res://shaders/sky_abyss.gdshader")
	paint.set_shader_parameter("ground", S.HEIGHT)
	paint.set_shader_parameter("area", S.RECT.size)
	under.material = paint
	under.position = S.O
	under.size = S.RECT.size
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	air.game = game
	air.view = self
	var ground: Node = game.entities.get_parent()
	ground.add_child.call_deferred(under)
	ground.move_child.call_deferred(under, game.entities.get_index())
	ground.add_child.call_deferred(air)
	tree_exiting.connect(func():
		for n in [under, air]:
			if is_instance_valid(n):
				n.queue_free())
	for at in S.FANS:
		var s := _put("wind_fan_spin", at, 3)
		s.hframes = 10
		s.offset.x = -s.texture.get_width() / 20.0
		fans.append(s)
		var sh := Sprite2D.new()
		sh.texture = preload("res://assets/custom/props/wind_fan_shadow.png")
		sh.centered = false
		sh.offset = s.offset
		sh.position = at
		ground.add_child.call_deferred(sh)
		ground.move_child.call_deferred(sh, game.entities.get_index())
	for i in 3:
		_put("rope_post", S.FLIGHTS[3 + i][1] + S.END, 2)
	for i in 3:
		chunks.append(_put("sky_chunk", S.CHUNKS[i], 2))
	master = FolkView.new()
	master.folk = "master3"
	master.position = S.MASTER
	master.visible = false
	game.entities.add_child(master)


func _put(name: String, at: Vector2, down: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(DIR + name + ".png")
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height() + down)
	s.position = at
	game.entities.add_child(s)
	return s


func c_state(now: Dictionary) -> void:
	if int(now.torn) >= 0 and int(data.torn) != int(now.torn):
		tear_all = maxf(0.1, float(now.tear) / 1000.0)
		if S.inside(game.my_pos):
			Sfx.play("swing", 0.0, 0.4)
	data = now
	tear = float(now.tear) / 1000.0
	stay = float(now.stay) / 1000.0
	left = float(now.left) / 1000.0


func c_wind(now: Array) -> void:
	wind = {"dir": Vector2.from_angle(int(now[0]) * TAU / 8.0), "warn": float(now[1]), "blow": float(now[2]), "force": float(now[3])}


func c_gust(now: Array) -> void:
	gust = [now[0], float(now[1]), float(now[1])]
	Sfx.tone(0.7)


func c_chain(now: Array) -> void:
	chain = [now[0], float(now[1]), float(now[1])]


func c_vane(now: Array) -> void:
	seen[int(now[0])] = int(now[1])


func c_fly(now: Array) -> void:
	var pid := int(now[0])
	if int(now[4]) >= 3:                                           # по канату едут под самым канатом
		now = [now[0], S.POSTS[int(now[4]) - 3], now[2], now[3], now[4]]
	if pid == int(game.my_id):
		game.land_view.hop = {"from": now[1], "to": now[2], "t": 0.0, "dur": float(now[3]), "lift": 46.0 if int(now[4]) < 3 else -14.0}
	flights[pid] = [now[1], now[2], 0.0, float(now[3]), int(now[4])]
	Sfx.play("swing", 0.0, 0.6)


func c_fall(now: Array) -> void:
	falls.append([now[1], now[2], 0.0, int(now[0])])
	Sfx.play("swing", 0.0, 0.5)


func label(id: String, usual: String) -> String:
	if id.begins_with("riddle:vane:"):
		var i := int(id.get_slice(":", 2))
		if seen.has(i):
			return "%s: ветер %d" % [S.VANES[i][2], int(seen[i]) + 1]
	return usual


func spot_visible(id: String) -> bool:
	var firsts: Array = game.me.get("firsts", [])
	var i := int(id.get_slice(":", 2))
	match id.get_slice(":", 1):
		"cloth":
			return CLOTH not in firsts
		"sail":
			return MILL not in firsts
		"griffnest":
			return "secret:sky_nest" not in firsts
		"master3":
			return MASTER in firsts
		"valve":
			return DRIVE[1] not in firsts and i not in data.turned
		"chunk":
			return CHUNK + str(i) not in firsts and not Stones.awake(game.me, "sky")
		"fly":
			return i != 0 or MILL in firsts                       # пока нет парусины, у ветродуя одно дело
		"mast":
			return i == int(data.charged)
	return true


## Мачта рядом держит, если не сгорела и не заряжена.
func held(at: Vector2) -> bool:
	for i in S.MASTS.size():
		if at.distance_to(S.MASTS[i]) <= S.HOLD and i not in data.spent and i != int(data.charged):
			return true
	return false


func _process(delta: float) -> void:
	clock += delta
	for key in ["warn", "blow"]:
		if key == "warn" or wind.warn <= 0.0:
			wind[key] = maxf(0.0, wind[key] - delta)
	tear = maxf(0.0, tear - delta)
	stay = maxf(0.0, stay - delta)
	left = maxf(0.0, left - delta)
	for list in [gust, chain]:
		if not list.is_empty():
			list[1] -= delta
			if list[1] < -0.4:
				list.clear()
	var torn := int(data.torn)
	World.shut["sky_torn"] = S.PIECES[torn] if torn >= 0 and tear <= 0.0 and stay > 0.0 else Rect2()
	_flights(delta)
	var here: bool = S.inside(game.my_pos)
	under.visible = here
	air.visible = here
	if not here:
		return
	_drift(delta)
	var firsts: Array = game.me.get("firsts", [])
	master.visible = MASTER in firsts
	for i in 3:
		fans[i].frame = int(clock * 14.0) % 10 if DRIVE[i] in firsts else 0
		chunks[i].visible = CHUNK + str(i) not in firsts and not Stones.awake(game.me, "sky")
	paint.set_shader_parameter("cam", game.my_pos - S.O)
	paint.set_shader_parameter("night", World.night)
	paint.set_shader_parameter("storm", 0.0 if DRIVE[2] in firsts and _boss() == null else clampf(1.0 - game.my_pos.distance_to(S.BOSS) / 700.0, 0.0, 0.7))
	var r: Rect2 = S.PIECES[torn] if torn >= 0 else Rect2()
	paint.set_shader_parameter("torn", Vector4(r.position.x - S.O.x, r.position.y - S.O.y, r.size.x, r.size.y))
	paint.set_shader_parameter("crack", 1.0 - tear / tear_all)


func _boss():
	for v in game.enemy_views.values():
		if is_instance_valid(v) and v.kind == "boss_stormbird":
			return v
	return null


## Порыв сносит своего героя шаг за шагом. С края не столкнёт: шагом не падают.
func _drift(delta: float) -> void:
	if wind.warn > 0.0 or wind.blow <= 0.0 or int(game.me.get("hp", 0)) <= 0 or game.land_view.flying() or held(game.my_pos):
		return
	game.my_pos = World.move(game.my_pos, wind.dir * wind.force * delta)


func _flights(delta: float) -> void:
	for pid in flights.keys():
		var f: Array = flights[pid]
		f[2] += delta
		var v = game.player_views.get(pid)
		if v == null or not is_instance_valid(v) or f[2] >= f[3]:
			flights.erase(pid)
		elif pid != int(game.my_id):
			v.position = Vector2(f[0]).lerp(f[1], f[2] / f[3]) + Vector2(0, -sin(PI * f[2] / f[3]) * (46.0 if f[4] < 3 else -14.0))
	for i in range(falls.size() - 1, -1, -1):
		falls[i][2] += delta
		var v = game.player_views.get(falls[i][3])
		var done: bool = falls[i][2] >= 0.8
		if v != null and is_instance_valid(v):
			v.modulate.a = 1.0 if done else 0.0
		if done:
			game.fx.dust(falls[i][1], 10)
			falls.remove_at(i)
