extends Node2D
## Видимый снаряд: летит от from к to со скоростью speed. Летящие снаряды хоста (c_shot_fly)
## обрываются в точке попадания через finish(); урон считает хост в момент касания.

const BOTTLE := preload("res://assets/custom/actors/arsonist_bottle.png")
const P := preload("res://scripts/pixel_paint.gd")
const SPEED := 520.0
const LOOKS := {   # цвет ядра, цвет следа, толщина
	"arrow": [Color(0.95, 0.9, 0.75), Color(0.75, 0.6, 0.4, 0.5), 1.0],
	"fire": [Color(1.0, 0.85, 0.4), Color(1.0, 0.35, 0.1, 0.7), 3.0],
	"holy": [Color(1.0, 1.0, 0.8), Color(1.0, 0.85, 0.35, 0.6), 2.0],
	"arcane": [Color(0.85, 0.75, 1.0), Color(0.55, 0.35, 1.0, 0.6), 2.0],
	"rock": [Color(0.62, 0.52, 0.42), Color(0.4, 0.33, 0.26, 0.6), 5.0],
	"goo": [Color(0.62, 0.9, 0.66), Color(0.3, 0.62, 0.48, 0.6), 4.0],
	"clod": [Color(0.55, 0.4, 0.27), Color(0.42, 0.3, 0.2, 0.5), 3.0],
	"shield": [Color(0.72, 0.74, 0.8), Color(0.45, 0.3, 0.2, 0.6), 4.0],
	"web": [Color(0.92, 0.92, 0.96), Color(0.8, 0.8, 0.88, 0.45), 2.5],
}

var launch_offset:=Vector2.ZERO
var from := Vector2.ZERO
var to := Vector2.ZERO
var kind := "arcane"
var look := ""           # вид снаряда умения: ice, lightning, knife, snare, power
var big := false
var boom := 0.0          # радиус вспышки в конце (огненный шар)
var t := 0.0
var speed := SPEED
var dur := 0.2
var game
var landed := false


func _ready() -> void:
	z_index = 40
	if kind == "fire_bottle":
		var move: Dictionary = preload("res://scripts/burnt_moves.gd").MOVES.fire_bottle
		dur = float(move.cast) - float(move.pose)
		# Рука в кадре выпуска (10,28), ноги в (32,72) на 6 пикселей ниже центра.
		launch_offset = Vector2(22 if to.x > from.x else -22, -38)
		return
	dur = 0.6 if kind == "rock" else maxf(0.08, from.distance_to(to) / speed)   # камень падает вместе с уроном


## Хост сообщил, где снаряд кончился: укоротить полёт до этой точки.
func finish(at: Vector2, blast: float) -> void:
	if landed:
		return
	to = at
	boom = blast
	dur = minf(dur, maxf(t, from.distance_to(at) / speed))


func _process(delta: float) -> void:
	t += delta
	if t >= dur + 0.25:
		queue_free()
		return
	if t >= dur and not landed and game and game.client_combat:
		landed = true
		game.client_combat.skill_fx.game = game
		game.client_combat.skill_fx.impact("fire" if kind == "fire_bottle" else (look if look != "" else kind), to, boom)       # взрыв / столп света / искры
	queue_redraw()


func _draw() -> void:
	var lk: Array = LOOKS.get(kind, LOOKS.arcane)
	var k := clampf(t / dur, 0.0, 1.0)
	if kind == "fire_bottle":
		if t < dur:
			var center := (from + launch_offset).lerp(to, k) - Vector2(0, 20.0 * sin(PI * k))
			var cell := int(k * 8.0) % 4
			var right := launch_offset.x > 0.0
			draw_set_transform(center.round(), 0, Vector2(1 if right else -1, 1))
			draw_texture_rect_region(BOTTLE, Rect2(-5, -5, 11, 11), Rect2(11 * cell, 0, 11, 11))
		return
	var lift := Vector2(0, -12)                         # снаряд летит на уровне рук, а не по земле
	var head := (from+launch_offset).lerp(to, k) + lift
	var tail := (from+launch_offset).lerp(to, maxf(0.0, k - (0.35 if kind == "arrow" else 0.25))) + lift
	if t < dur:
		if kind=="arrow" and not launch_offset.is_zero_approx():
			var axis:=(to-from-launch_offset).normalized()
			var shaft:=head-axis*12.0
			draw_line(shaft,head,Color("ce9453"),1)
			for side in [-1,1]:
				var fin:Vector2=axis.orthogonal()*side*1.6
				draw_line(head-axis*3+fin,head,Color("ebe7c8"),1)
				draw_line(shaft+fin,shaft+axis*3,Color("98bc83"),1)
			return
		var form := look if look != "" else kind
		if form in ["arrow", "fire", "holy", "arcane", "ice", "lightning", "knife", "snare", "power"]:
			_fly(form, head, (to - from - launch_offset).normalized(), minf(1.0, t / 0.06))
			return
		draw_line(tail, head, lk[1], lk[2] + 1.0)
		draw_circle(head, lk[2], lk[0])


## Снаряды героев пиксельные: ядро, хвост и свой силуэт. open - хвост вырастает после выстрела.
func _fly(form: String, head: Vector2, way: Vector2, open: float) -> void:
	var s := way.orthogonal()
	match form:
		"arrow", "power", "snare":
			var long := 13.0 * open
			if form == "power":
				var m := P.ramp("wind")
				P.poly(self, PackedVector2Array([head - way * 34.0 * open, head - way * 4.0 + s * 4.0, head + way * 3.0, head - way * 4.0 - s * 4.0]), m[2])
				P.poly(self, PackedVector2Array([head - way * 26.0 * open, head - way * 4.0 + s * 2.0, head + way * 3.0, head - way * 4.0 - s * 2.0]), m[0])
			else:
				P.line(self, head - way * 26.0 * open, head - way * long, Color(1, 1, 1, 0.35))
			P.line(self, head - way * long, head, Color("b48050"))
			for k in [-1.0, 1.0]:
				P.line(self, head - way * long + s * k * 2.0, head - way * (long - 3.0), Color("7ab86a"))
			P.poly(self, PackedVector2Array([head + way * 3.0, head - way * 2.0 + s * 2.5, head - way * 2.0 - s * 2.5]), Color("eef2f4"))
			if form == "snare":
				var m := P.ramp("steel")
				for k in [-1.0, 1.0]:
					P.line(self, head - way * 2.0, head + s * k * 6.0 - way * 1.0, m[2], 2.0)
					P.line(self, head + s * k * 6.0, head + s * k * 4.0 + way * 4.0, m[1], 2.0)
		"knife":
			var turn := Vector2.from_angle(t * 26.0)
			P.line(self, head - way * 16.0 * open, head, Color(1, 1, 1, 0.3))
			P.line(self, head - turn * 5.0, head - turn, Color("8a5c3c"), 2.0)
			P.line(self, head, head + turn * 6.0, Color("e6eef2"), 2.0)
		"ice":
			var m := P.ramp("ice")
			for i in 5:
				P.px(self, head.x - way.x * (14 + i * 6) * open + s.x * sin(i * 2.0 + t * 20.0) * 4.0, head.y - way.y * (14 + i * 6) * open + s.y * sin(i * 2.0 + t * 20.0) * 4.0, m[i % 3], 2, 2)
			P.crystal(self, head - way * 13.0, way, 18.0, 4.0, m)
		"lightning":
			var m := P.ramp("ice")
			var at := head
			for i in 5:
				var to_ := head - way * (i + 1) * 7.0 * open + s * (sin(t * 70.0 + i * 2.4) * 5.0)
				P.line(self, at, to_, m[2], 3.0)
				P.line(self, at, to_, m[0])
				at = to_
			P.disc(self, head, 3.0, m[0])
		_:
			var m := P.ramp(form)
			var r := (7.0 if big else 4.5) if form == "fire" else 3.0
			for i in range(6, 0, -1):
				var q := head - way * i * r * 0.85 * open + s * sin(t * 34.0 + i * 1.3) * r * 0.3
				P.disc(self, q, r * (1.05 - i * 0.14), m[3 if i > 4 else 2])
				if i < 4:
					P.disc(self, q, r * (0.75 - i * 0.14), m[1])
			P.disc(self, head, r, m[1])
			P.disc(self, head + way, r * 0.55, m[0])
			if form == "holy":
				P.line(self, head - s * (r + 3.0), head + s * (r + 3.0), m[1])
				P.line(self, head - way * 3.0, head + way * (r + 4.0), m[0])
