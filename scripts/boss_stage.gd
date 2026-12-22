extends Node2D
## Экран: что бой с боссом делает с полем. Голему — горящий край круга, Стражу — темнота и колокола.
## Состояние присылает хост (boss_fights.gd), здесь только вид.

const EnemyView := preload("res://scripts/enemy_view.gd")
const Danger := preload("res://scripts/danger.gd")
const DARK := 0.93
const SIGHT := [0.0, 104.0, 84.0]        # радиус света героя по ступеням боя

var game
var fights := {}                         # id врага -> состояние
var dark: ColorRect
var bells: Array = []
var t := 0.0
var sparks: Array = []
var blaze: Node2D                        # горящая земля вокруг Голема (danger.gd)


func _ready() -> void:
	blaze = Danger.new()
	blaze.show_behind_parent = true
	add_child(blaze)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	dark = ColorRect.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/boss_dark.gdshader")
	dark.material = m
	dark.hide()
	layer.add_child(dark)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 60:                                               # искры: [угол, место в полосе, фаза]
		sparks.append([i * TAU / 60.0 + rng.randf() * 0.08, rng.randf_range(0.04, 0.96), rng.randf()])


func apply(state: Dictionary) -> void:
	var id := int(state.id)
	if int(state.stage) < 0:
		fights.erase(id)
	else:
		var grown: bool = fights.has(id) and int(state.stage) > int(fights[id].stage)
		state.born = t
		fights[id] = state
		if int(state.get("rung", -1)) >= 0:
			Sfx.play_at("bell", game.my_pos, game.my_pos)
			game.fx.shake = maxf(game.fx.shake, 0.35)
		elif grown and World.region_at(state.center) == World.region_at(game.my_pos):
			game.fx.shake = maxf(game.fx.shake, 0.7)
			Sfx.play_at("hit_stone" if state.kind in ["golem", "arsonist"] else "bell", game.my_pos, game.my_pos)
			var v = game.enemy_views.get(id)
			if v != null:
				v.roar_t = v.Sheet.ROAR
	_place_bells()
	queue_redraw()


func fight_of(kind: String) -> Dictionary:
	for s in fights.values():
		if s.kind == kind and int(s.stage) > 0:
			return s
	return {}


## Сколько осталось от присланных хостом секунд.
func left(state: Dictionary, seconds: float) -> float:
	return maxf(0.0, seconds - (t - float(state.born)))


func _process(delta: float) -> void:
	t += delta
	_darkness(delta)
	if not fight_of("golem").is_empty():
		queue_redraw()


# ---------- темнота Стража ----------

func _darkness(delta: float) -> void:
	var s := fight_of("warden")
	var here: bool = not s.is_empty() and World.region_at(game.my_pos) == "mine" and game.my_pos.distance_to(s.center) < 420.0
	var m: ShaderMaterial = dark.material
	var want := 0.0
	if here:
		want = 0.25 if left(s, float(s.lit)) > 0.0 else DARK
	var amount := move_toward(float(m.get_shader_parameter("amount")) if m.get_shader_parameter("amount") != null else 0.0, want, delta * (3.0 if want < 0.5 else 1.2))
	m.set_shader_parameter("amount", amount)
	dark.visible = amount > 0.01
	if not dark.visible or not here:
		return
	var lights: Array = []
	var sight: float = SIGHT[int(s.stage)] * (1.35 if Rules.Gifts.has_flag(game.me, "night_vision") else 1.0)
	for v in game.player_views.values():
		if v.pid >= 0:
			lights.append([v.position + Vector2(0, -12), sight + sin(t * 5.0) * 2.0])
	for z in game.client_combat.zone_views.values():       # опасная зона светится сама: удар видно всегда
		if is_instance_valid(z) and z.z.get("look", "") != "guard":
			var along: bool = z.z.shape == "line"
			for i in 3 if along else 1:
				lights.append([z.position + (Vector2(z.z.dir) * float(z.z.r) * (0.17 + 0.33 * i) if along else Vector2.ZERO), maxf(34.0, float(z.z.r) * (0.36 if along else 1.25))])
	for i in bells.size():
		lights.append([bells[i].position + Vector2(0, -12), 30.0 if bells[i].ready_in <= 0.0 else 16.0])
	var boss = game.enemy_views.get(int(s.id))
	if boss != null:
		lights.append([boss.position + Vector2(0, -22), 30.0])
	var to_screen: Transform2D = game.get_viewport().get_canvas_transform()
	var packed := PackedVector3Array()
	for l in lights.slice(0, 32):
		var p: Vector2 = to_screen * Vector2(l[0])
		packed.append(Vector3(p.x, p.y, l[1]))
	m.set_shader_parameter("count", packed.size())
	packed.resize(32)
	m.set_shader_parameter("lights", packed)
	m.set_shader_parameter("screen", game.get_viewport().get_visible_rect().size)


func _place_bells() -> void:
	var s := fight_of("warden")
	if s.is_empty():
		for b in bells:
			b.queue_free()
		bells.clear()
		return
	var spots: Array = preload("res://scripts/boss_fights.gd").BELLS
	while bells.size() < spots.size():
		var b = preload("res://scripts/bell_post.gd").new()
		b.position = spots[bells.size()]
		game.entities.add_child(b)
		bells.append(b)
	for i in bells.size():
		bells[i].ready_in = float(s.bells[i])
		if i == int(s.get("rung", -1)):
			bells[i].swing = 1.6


# ---------- огонь Голема ----------

func _draw() -> void:
	var s := fight_of("golem")
	blaze.visible = not s.is_empty()
	if s.is_empty():
		return
	var c: Vector2 = s.center
	var r := float(s.r)
	var w := float(s.width)
	var wait := left(s, float(s.wait))
	var hot := wait <= 0.0
	var ground: Rect2 = World.region_rect(c).grow(-4.0)
	blaze.position = c
	blaze.lay({"shape": "ring", "r": r + w, "inner": r}, Color("ff8a3c"), "ember", Danger.LIE if hot else Danger.SWING, 0.0 if hot else clampf(1.0 - wait / 1.2, 0.0, 1.0), t, 1.0)
	if not hot:
		return
	for k in sparks:                                             # искры поднимаются из щелей
		var at: Vector2 = c + Vector2.from_angle(k[0]) * (r + w * float(k[1]))
		var up := fmod(t * 0.45 + float(k[2]), 1.0)
		if up < 0.6 and ground.has_point(at):
			draw_rect(Rect2((at + Vector2(sin(up * 9.0 + float(k[2])) * 3.0, -up * 34.0)).round(), Vector2.ONE), Color(1.0, 0.72, 0.3, 1.0 - up * 1.5))
