extends Node2D
## Воспоминание реликвии (relic_memory.gd): на месте, где жил прежний хозяин, из пыли собирается маленькая живая картина
## в тонах самой вещи, проигрывает одно действие и рассыпается. Рисунки - art/native-production/memory, сами сцены - memory_fx_scenes.gd.
## Каждая фигура - свой узел среди героев и сортируется по высоте вместе с ними. Пятно и следы лежат под фигурами.

const P := preload("res://scripts/pixel_paint.gd")
const Memory := preload("res://scripts/relic_memory.gd")
const Enemy := preload("res://scripts/enemy_view.gd")
const Isles := preload("res://scripts/sky.gd")
const TONES := preload("res://shaders/memory_tones.gdshader")
const Scenes := preload("res://scripts/memory_fx_scenes.gd")
const SHEETS := {"folk": preload("res://assets/custom/vfx/memory_folk.png"), "things": preload("res://assets/custom/vfx/memory_things.png")}
const FLOOR := preload("res://assets/custom/vfx/memory_floor.png")
const MARKS := preload("res://assets/custom/vfx/memory_marks.png")
const FOLK := ["boy", "lad", "bee", "gran", "fitter", "reader", "poor", "smith", "ringer", "mum", "imp", "papa", "girl", "regent", "singer", "glass", "twin", "coach", "watch", "folkman", "folkwoman"]
const THINGS := ["pond", "pups", "acorns", "web", "mite", "apple", "swarm", "cub", "bats", "nest", "shard", "crab", "kennel", "board", "locket", "bell", "table", "choir", "mirror", "boots", "fire", "spark"]
const CELL := 64
const FOOT := 46                       # строка земли в клетке
const RISE := 0.8                      # собирается
const ACT := 4.7                       # живёт
const FALL := 0.9                      # рассыпается
const LIKE := {"spare_minute": 1.0}    # где сторону решает рассказ: уходит к Броду, прочь от домов
const APART := 68.0                    # середина картины сбоку от героя, чтобы он её не заслонял

var game
var kind := ""
var t := 0.0
var side := 1.0                        # картина справа или слева от героя; слева она зеркальная
var ink := {}                          # тона реликвии
var figs := {}                         # имя -> {s: спрайт, m: краски, seen: кадр}
var pass_no := 0
var marks: Array = []                  # следы и цепь на земле: [место, тон]
var specks: Array = []                 # точки в воздухе на этот кадр
var dust: Array = []                   # пылинки: {from, to, age, life, tone, big}
var low: Node2D
var over: Node2D
var scene: Callable
var done := {}
var rng := RandomNumberGenerator.new()


static func recall(game_, id: String, at: Vector2) -> void:
	if not Memory.LIST.has(id) or not is_instance_valid(game_) or not is_instance_valid(game_.entities):
		return
	for old in game_.get_tree().get_nodes_in_group("memory_fx"):          # второй раз подряд то же место не рисуем поверх
		if old.kind == id and old.t < RISE + ACT:
			return
	var n = load("res://scripts/memory_fx.gd").new()
	n.game = game_
	n.kind = id
	n._place(at)
	game_.entities.add_child(n)


## Знак вокруг героя с вещью, чья судьба решена. Звать каждый кадр вместо обычных искр.
static func motes(view, it: Dictionary, _delta := 0.0) -> void:
	load("res://scripts/memory_fx_worn.gd").hold(view, it)


static func mark(way: String) -> Texture2D:
	var i := ["seen", "keep", "clean"].find(way)
	if i < 0:
		return null
	if not _marks.has(way):
		var a := AtlasTexture.new()
		a.atlas = MARKS
		a.region = Rect2(i * 11, 0, 11, 11)
		_marks[way] = a
	return _marks[way]


static var _marks := {}


## Четыре тона из свечения вещи: светлый, средний, тёмный, контур.
static func tones(id: String) -> Dictionary:
	var c: Color = Items.BASES[id].glow
	var h := c.h
	var s := clampf(c.s, 0.3, 0.75)
	return {"light": Color.from_hsv(h, s * 0.42, 1.0), "mid": Color.from_hsv(h, s * 0.85, 0.78), "dark": Color.from_hsv(fposmod(h + (0.03 if h > 0.2 and h < 0.7 else -0.03), 1.0), minf(1.0, s * 1.05), 0.44), "ink": Color.from_hsv(h, 0.5, 0.11)}


## Рядом с местом, но сбоку от героя: где меньше стен, деревьев и людей, там и встаёт.
func _place(at: Vector2) -> void:
	var hero: Vector2 = game.my_pos if game.my_pos.distance_to(at) < 90.0 else at
	var near: Array = []
	var things: Array = []
	for n in game.entities.get_children():                      # квадраты с деревьями и домами — world_chunks.gd
		things.append_array(n.get_children() if n.y_sort_enabled else [n])
	for n in things:
		if n is Node2D and n.visible and n.position.distance_to(hero) < 180.0 and n.position.distance_to(hero) > 6.0:
			near.append(n.position)
	var best := INF
	for k in 28:
		var s := 1.0 if k % 2 == 0 else -1.0
		var dy: float = [0.0, 10.0, -10.0, 24.0, -22.0, 40.0, -38.0][k / 2 % 7]
		var far: float = 0.0 if k < 14 else 22.0
		var mid := hero + Vector2(s * (APART + far), dy)
		var cost := absf(dy) * 0.07 + far * 0.03 + (6.0 if LIKE.get(kind, s) != s else 0.0)
		for p in near:
			var d: Vector2 = p - mid
			if absf(d.x) < 58.0 and d.y > -20.0 and d.y < 64.0:   # что стоит ниже, то заслоняет
				cost += 1.0 if d.y < 0.0 else 2.0
		for x in range(-48, 49, 16):
			for y in [-8.0, 6.0, 24.0, 44.0]:
				if World.blocked(mid + Vector2(x, y), 1.0):
					cost += 0.9
			if not Isles.solid(mid + Vector2(x * 1.35, -16.0)) or not Isles.solid(mid + Vector2(x, 20.0)):
				cost += 3.0                                    # за краем острова картине не на чем стоять
			if cost > best:
				break
		if cost < best:
			best = cost
			side = s
			position = mid.round()


func _ready() -> void:
	rng.seed = kind.hash()
	y_sort_enabled = true
	ink = tones(kind)
	add_to_group("memory_fx")
	low = _layer(-1)
	over = _layer(4)
	low.draw.connect(_draw_low)
	over.draw.connect(_draw_dust)
	var spot := Sprite2D.new()
	spot.texture = FLOOR
	spot.region_enabled = true
	spot.region_rect = Rect2(0, 56 * (absi(kind.hash()) % 3), 144, 56)
	spot.material = _paint()
	spot.material.set_shader_parameter("ground", 1.0)
	spot.position = Vector2(0, -3)
	low.add_child(spot)
	figs["#floor"] = {"s": spot, "m": spot.material, "seen": -1, "own": 1.0}
	scene = Callable(Scenes, kind)
	var day := CanvasItemMaterial.new()
	day.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	low.material = day
	over.material = day
	_step()
	_scatter(true)
	Sfx.play_at("shimmer", position, game.my_pos, 0.7)


func _layer(z: int) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	add_child(n)
	return n


func _paint() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TONES
	for k in ink:
		m.set_shader_parameter(k, Vector3(ink[k].r, ink[k].g, ink[k].b))
	return m


func _process(delta: float) -> void:
	t += delta
	if t > RISE + ACT + FALL + 0.6:
		queue_free()
		return
	_step()
	if _once("fall", RISE + ACT):
		_scatter(false)
		Sfx.play_at("rustle", position, game.my_pos, 0.8)
	for d in dust:
		d.age += delta
	dust = dust.filter(func(d): return d.age < d.life)
	if t > RISE and t < RISE + ACT and int(t * 5.0) != int(done.get("air", -1)):          # изредка пылинка поднимается и из целой картины
		done.air = int(t * 5.0)
		var at := Vector2(rng.randf_range(-50, 50), rng.randf_range(-14, 14))
		dust.append({"from": at, "to": at + Vector2(rng.randf_range(4, 14), rng.randf_range(-34, -18)), "age": 0.0, "life": rng.randf_range(0.9, 1.5), "tone": 1, "big": false})
	low.queue_redraw()
	over.queue_redraw()


## Действие идёт по часам act, сборка и распад - по общему времени.
func _step() -> void:
	pass_no += 1
	marks.clear()
	specks.clear()
	var whole := clampf(t / RISE, 0.0, 1.0) if t < RISE + ACT else 1.0 - clampf((t - RISE - ACT) / FALL, 0.0, 1.0)
	scene.call(self, clampf(t - RISE, 0.0, ACT))
	for k in figs:
		var f: Dictionary = figs[k]
		var on: bool = k == "#floor" or f.seen == pass_no
		f.s.visible = on
		if on:
			f.m.set_shader_parameter("gather", minf(whole, f.own))


## Раз за сцену, act - время действия.
func _once(name: String, when: float) -> bool:
	if t < when or done.has(name):
		return false
	done[name] = true
	return true


# ---------- что ставят сцены. x вправо от середины, y вниз по земле, up - высота над землёй
func fig(key: String, tex: Texture2D, cell: Rect2, foot: Vector2, at: Vector2, flip := false, up := 0.0, own := 1.0) -> Sprite2D:
	var f: Dictionary = figs.get(key, {})
	if f.is_empty():
		var s := Sprite2D.new()
		s.centered = false
		s.region_enabled = true
		s.material = _paint()
		add_child(s)
		f = {"s": s, "m": s.material}
		figs[key] = f
	var s: Sprite2D = f.s
	f.seen = pass_no
	f.own = own
	s.texture = tex
	s.region_rect = cell
	s.flip_h = flip != (side < 0.0)
	s.offset = Vector2(-foot.x, -foot.y - roundf(up))
	s.position = Vector2(roundf(at.x * side), roundf(at.y))
	return s


func folk(key: String, col: int, x: float, y: float, flip := false, up := 0.0, own := 1.0) -> Sprite2D:
	return fig(key, SHEETS.folk, Rect2(col * CELL, FOLK.find(key.get_slice(":", 0)) * CELL, CELL, CELL), Vector2(32, FOOT), Vector2(x, y), flip, up, own)


func thing(key: String, col: int, x: float, y: float, flip := false, up := 0.0, own := 1.0) -> Sprite2D:
	return fig(key, SHEETS.things, Rect2(col * CELL, THINGS.find(key.get_slice(":", 0)) * CELL, CELL, CELL), Vector2(32, FOOT), Vector2(x, y), flip, up, own)


## Зверь из листа врагов: в листах все смотрят влево.
func beast(key: String, col: int, row: int, x: float, y: float, flip := false, up := 0.0, own := 1.0) -> Sprite2D:
	var s: Dictionary = Enemy.SPRITES[key.get_slice(":", 0)]
	return fig(key, s.tex, Rect2(col * s.w, row * s.h, s.w, s.h), Vector2(s.w * 0.5, s.h - 1), Vector2(x, y), flip, up, own)


func print_at(x: float, y: float, tone := "dark") -> void:
	marks.append([Vector2(x * side, y).round(), tone])


## Точка в воздухе на один кадр: роса, снег, звено цепи.
func fleck(x: float, y: float, tone := "light", wide := 1) -> void:
	specks.append([Vector2(x * side, y).round(), tone, wide])


func sound(name: String, act: float, when: float, group: String, pitch := 1.0) -> void:
	if act >= when and not done.has(name):
		done[name] = true
		if act < when + 0.5:
			Sfx.play_at(group, position, game.my_pos, pitch)


## Крошки отлетают от места: удар, всплеск, снег.
func puff(name: String, act: float, when: float, x: float, y: float, n := 8, tone := 0) -> void:
	if act < when or done.has(name):
		return
	done[name] = true
	for i in n:
		var a := rng.randf_range(PI, TAU)
		var from := Vector2(x * side, y)
		dust.append({"from": from, "to": from + Vector2(cos(a) * 1.4, sin(a)) * rng.randf_range(6, 17), "age": -rng.randf() * 0.05, "life": rng.randf_range(0.3, 0.55), "tone": tone, "big": i % 3 == 0})


# ---------- пыль
func _scatter(rise: bool) -> void:
	for k in figs:
		var s: Sprite2D = figs[k].s
		if not s.visible or k == "#floor":
			continue
		var size := s.region_rect.size
		for i in 26:
			var spot := s.position + Vector2(rng.randf_range(-0.26, 0.26) * size.x, -rng.randf_range(0.0, 0.62) * size.y)
			var far := spot + (Vector2(rng.randf_range(-46, 46), rng.randf_range(-26, 14)) if rise else Vector2(rng.randf_range(8, 52), rng.randf_range(-40, -6)))
			dust.append({"from": far if rise else spot, "to": spot if rise else far, "age": -rng.randf() * 0.35, "life": rng.randf_range(0.45, 0.8) if rise else rng.randf_range(0.6, 1.1), "tone": i % 3, "big": i % 4 == 0})


func _draw_dust() -> void:
	if t > RISE * 0.7 and t < RISE + ACT + FALL * 0.4:
		for q in specks:
			P.px(over, q[0].x, q[0].y, ink[q[1]], q[2], 1 if q[2] < 2 else 2)
	for d in dust:
		if d.age < 0.0:
			continue
		var u: float = d.age / d.life
		if u > 0.75 and int(d.age * 24.0) % 2:                      # мигает, а не бледнеет
			continue
		var p: Vector2 = d.from.lerp(d.to, u * u * (3.0 - 2.0 * u)) + Vector2(sin(d.age * 7.0 + d.life * 40.0) * 1.6, 0)
		var c: Color = ink[["light", "mid", "dark"][d.tone]]
		P.px(over, p.x, p.y, c, 2 if d.big and u < 0.6 else 1, 2 if d.big and u < 0.6 else 1)


func _draw_low() -> void:
	if t < RISE * 0.7 or t > RISE + ACT + FALL * 0.4:
		return
	for m in marks:
		P.px(low, m[0].x, m[0].y, ink[m[1]], 2, 1)
