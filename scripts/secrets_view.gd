extends Node2D
## Экран: пугала и знаки, вороны, люк погреба, тень башни на закате, трещины над ямами и следы в пепле.

const S := preload("res://scripts/secrets.gd")
const CROW_TURN := preload("res://assets/custom/props/scarecrow_turn.png")   # вправо, к нам, влево, от нас
const SIGNS := preload("res://assets/custom/props/scare_signs.png")
const CROW := preload("res://assets/custom/props/crow.png")
const HATCH := preload("res://assets/custom/props/cellar_hatch.png")
const SEE := 110.0                   # следы и трещины видны только вблизи

var game
var farm := {}
var pits: Array = []
var trail: PackedVector2Array = []
var men: Array = []
var boards: Array = []
var birds: Array = []
var lid: Sprite2D
var t := 0.0


func _ready() -> void:
	z_index = -1
	for at in S.CROWS:
		men.append(_sprite(CROW_TURN, 4, at, Vector2(0, -21)))
		boards.append(_sprite(SIGNS, 4, at + Vector2(15, 3), Vector2(0, -6)))
		var bird := _sprite(CROW, 1, at + Vector2(0, 1), Vector2(1, -46))
		bird.hide()
		birds.append(bird)
	lid = _sprite(HATCH, 2, S.HATCH, Vector2.ZERO)
	lid.reparent(self)


func _sprite(tex: Texture2D, frames: int, at: Vector2, off: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = frames
	s.position = at
	s.offset = off
	if is_inside_tree():
		game.entities.add_child(s)
	return s


func c_secret(what: String, data) -> void:
	match what:
		"talk": game.ui.shop.talk.folk(data)
		"farm":
			if not farm.is_empty() and farm.dirs != data.dirs:
				Sfx.play("step", 0.0, 0.8)
			farm = data
			for i in 4:
				men[i].frame = int(farm.dirs[i])
				boards[i].frame = int(farm.signs[i])
				birds[i].visible = i in farm.crows
			lid.frame = int(farm.open)
		"pits": pits = data
		"trail": trail = data
		"riddles": game.land_view.riddles.c_secret(data)
		"braziers": game.land_view.riddles.c_fire(data)
		"echo": game.land_view.riddles.c_echo(data)
		"names": game.land_view.riddles.names = data
		"mine_riddles": game.land_view.riddles.mine.water = data
		"peaks": game.land_view.riddles.peaks.c_state(data)
		"peaks_drop": game.land_view.riddles.peaks.drop(data)
		"peaks_slide": game.land_view.riddles.peaks.slide()
		"peaks_dig": game.land_view.riddles.peaks.dig = float(data)
		"woods": game.land_view.riddles.woods.c_state(data)
		"woods_fall": game.land_view.riddles.woods.fall(data)
		"woods_fly": game.land_view.riddles.woods.fly_to(data)
		"woods_paw": game.land_view.riddles.woods.paw()
		"bog": game.land_view.riddles.bog.c_state(data)
		"cross": game.land_view.riddles.cross.c_state(data)
		"cross_dial": game.land_view.riddles.cross.c_dial(data)
		"cross_shell": game.land_view.riddles.cross.c_shell(data)
		"cross_arena": game.land_view.riddles.cross.c_arena(data)
		"sands": game.land_view.riddles.sands.c_state(data)
		"sands_warm": game.land_view.riddles.sands.c_warm(data)
		"sands_heat": game.land_view.riddles.sands.c_heat(data)
		"foundry": game.land_view.riddles.foundry.c_state(data)
		"eve": game.land_view.riddles.eve.c_state(data)
		"eve_strike": game.land_view.riddles.eve.c_strike()
		"ringer": game.land_view.riddles.ringer.c_state(data)
		"ringer_ring": game.land_view.riddles.ringer.c_ring(int(data))
		"fd_flow": game.land_view.riddles.foundry.c_flow(data)
		"fd_lanes": game.land_view.riddles.foundry.c_lanes(data)
		"fd_press": game.land_view.riddles.foundry.c_press(data)
		"fd_vote": game.land_view.riddles.foundry.c_vote(data)
		"fd_toll": game.land_view.riddles.foundry.air.c_toll(data)
		"fd_draft": game.land_view.riddles.foundry.air.c_draft(data)
		"fd_mold": game.land_view.riddles.foundry.air.c_mold(data)
		"fd_hot": game.land_view.riddles.foundry.air.c_hot(data)
		"sky": game.land_view.riddles.sky.c_state(data)
		"sky_wind": game.land_view.riddles.sky.c_wind(data)
		"sky_gust": game.land_view.riddles.sky.c_gust(data)
		"sky_chain": game.land_view.riddles.sky.c_chain(data)
		"sky_vane": game.land_view.riddles.sky.c_vane(data)
		"sky_fly": game.land_view.riddles.sky.c_fly(data)
		"sky_fall": game.land_view.riddles.sky.c_fall(data)
		"sunken": game.land_view.riddles.sunken.c_state(data)
		"sunken_air": game.land_view.riddles.sunken.c_air(data)
		"sunken_hold": game.land_view.riddles.sunken.c_hold(data)
		"sunken_wrong": game.land_view.riddles.sunken.c_wrong(data)
		"sunken_candles": game.land_view.riddles.sunken.c_candles(data)
		"road": game.land_view.riddles.road.c_state(data)
		"road_cart": game.land_view.riddles.road.c_cart(data)
		"road_rush": game.land_view.riddles.road.c_rush(data)
		"road_mark": game.land_view.riddles.road.c_mark(data)
		"road_duel": game.land_view.riddles.road.c_duel(data)
		"bog_luck": game.land_view.riddles.bog.luck(bool(data))
		"bog_drink": game.land_view.riddles.bog.drinks(data)
		"mine_bell": game.land_view.riddles.mine.ring(data)
		"grove_note": Sfx.tone(float(data.pitch))
		"lake": game.land_view.lake.c_state(data)


func done(key: String) -> bool:
	return key in game.me.get("firsts", [])


## Точки, которых нет в постоянном списке: конец тени и тайник мародёров.
func spot_visible(s: Dictionary) -> bool:
	match str(s.id):
		"secret:dig":
			if farm.is_empty() or done("secret:tower") or not S.dusk(S.phase()):
				return false
			s.x = farm.shadow.x
			s.y = farm.shadow.y
		"secret:stash":
			if trail.is_empty():
				return false
			s.x = trail[-1].x
			s.y = trail[-1].y
			return game.my_pos.distance_to(trail[-1]) < SEE
		"secret:hatch": return not done("secret:farm")
		"secret:tower": return not done("secret:tower")
		"secret:note": return not done("secret:farm")
	if str(s.id).begins_with("secret:crow") and not farm.is_empty():
		s.label = "Повернуть пугало · знак: " + S.SIGNS[int(farm.signs[int(str(s.id).get_slice(":", 2))])]
	return true


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var me: Vector2 = game.my_pos
	if not farm.is_empty() and me.distance_to(S.TOWER) < 520.0:
		_shadow()
	if World.region_at(me) != "burnt":
		return
	var all: Array = S.pits(World)
	for i in all.size():
		var near := clampf((SEE + 60.0 - me.distance_to(all[i])) / 60.0, 0.0, 1.0)
		if i in pits:
			draw_set_transform(all[i], 0, Vector2(1, 0.55))
			draw_circle(Vector2.ZERO, 17.0, Color(0.27, 0.23, 0.23))
			draw_circle(Vector2(0, 3), 14.0, Color(0.05, 0.04, 0.05))
			draw_set_transform(Vector2.ZERO)
		elif near > 0.0:
			_cracks(all[i], i, near)
	for i in trail.size() - 1:
		var seen := clampf((SEE - me.distance_to(trail[i])) / 40.0, 0.0, 1.0)
		if seen <= 0.0:
			continue
		var dir := trail[i].direction_to(trail[i + 1])
		var at := (trail[i] + dir.orthogonal() * (3.0 if i % 2 == 0 else -3.0)).round()
		var long := Vector2(4, 2) if absf(dir.x) > absf(dir.y) else Vector2(3, 4)
		draw_rect(Rect2(at - long * 0.5 + Vector2(0, 1), long), Color(0.5, 0.45, 0.45, 0.55 * seen))
		draw_rect(Rect2(at - long * 0.5, long), Color(0.07, 0.06, 0.08, 0.9 * seen))


## Трещины и тонкий дымок над пустотой.
func _cracks(at: Vector2, i: int, a: float) -> void:
	for k in 5:
		var ang := TAU * k / 5.0 + i
		var p := at
		for step in 3:
			var q := (p + Vector2.from_angle(ang + sin(float(i * 7 + k * 3 + step * 5)) * 0.7) * Vector2(5, 3)).round()
			draw_line(p, q, Color(0.06, 0.05, 0.07, 0.9 * a), 1.0)
			p = q
	for k in 3:
		var up := fmod(t * 9.0 + k * 8.0 + i * 3.0, 24.0)
		draw_rect(Rect2((at + Vector2(sin(up * 0.35 + k) * 3.0, -up)).round(), Vector2(2, 2)), Color(0.72, 0.68, 0.7, 0.4 * a * (1.0 - up / 24.0)))


func _shadow() -> void:
	var phase := S.phase()
	if not S.dusk(phase):
		return
	var a := 0.6 * clampf(minf(phase - S.DUSK[0], S.DUSK[1] - phase) / 0.02, 0.0, 1.0)
	var dir: Vector2 = S.TOWER.direction_to(farm.shadow)
	var side := dir.orthogonal()
	var end: Vector2 = farm.shadow
	var from: Vector2 = S.TOWER + Vector2(0, -5)
	var head: Vector2 = end - dir * 26.0
	draw_colored_polygon(PackedVector2Array([from + side * 10, head + side * 10, head + side * 14, end + side * 14, end + side * 6, end - dir * 7 + side * 6,
		end - dir * 7 - side * 6, end - side * 6, end - side * 14, head - side * 14, head - side * 10, from - side * 10]), Color(0.05, 0.05, 0.14, a))
