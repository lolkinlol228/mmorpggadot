extends RefCounted
## Усиление видно всё время, пока действует. Рисуется в _draw героя.

const P := preload("res://scripts/pixel_paint.gd")


## front: false - часть за спиной, true - перед героем.
static func draw(v, front: bool) -> void:
	for id in v.auras:
		var t: float = v.t
		var left: float = v.auras[id]
		if left < 1.0 and int(left * 10.0) % 3 == 0:       # мигает перед концом
			continue
		match id:
			"warcry":
				var m := P.ramp("blood")
				for i in 7:
					var a := i * TAU / 7.0 + 0.3
					if (sin(a) > 0.0) == front:
						P.flame(v, Vector2(cos(a) * 11.0, sin(a) * 4.0), 7.0 + sin(t * 9.0 + i * 2.0) * 2.0, t * 14.0 + i, m)
				if front:
					for i in 3:
						var u := fposmod(t * 0.9 + i / 3.0, 1.0)
						P.px(v, sin(i * 2.1 + u * 4.0) * 10.0, -4.0 - u * 26.0, m[1 if u < 0.6 else 2], 1, 2)
			"stoneskin" when v.shaded:
				var m := P.ramp("shadow")
				var puffs := []
				for i in 6:
					var u := fposmod(t * 0.7 + i / 6.0, 1.0)
					if (i % 2 == 0) == front:
						puffs.append([Vector2(sin(i * 2.4 + u * 2.0) * 10.0, 1.0 - u * 24.0), 4.5 * sin(u * PI)])
				P.cloud(v, puffs, [m[1], m[2], m[3]])
			"stoneskin":
				var m := P.ramp("earth")
				for i in 5:
					var a := t * 1.3 + i * TAU / 5.0
					if (sin(a) > 0.0) == front:
						var at := Vector2(cos(a) * 14.0, sin(a) * 5.0 - 12.0 + sin(t * 3.0 + i) * 1.5)
						P.px(v, at.x - 3, at.y - 4, Color("2a2022"), 6, 9)
						P.px(v, at.x - 2, at.y - 3, m[1], 4, 7)
						P.px(v, at.x - 2, at.y - 3, m[0], 4, 1)
						P.px(v, at.x + 1, at.y - 2, m[2], 1, 6)
			"barrier":
				_dome(v, front, P.ramp("ice"), t, 16.0)
			"divine":
				_dome(v, front, P.ramp("holy"), t * 1.6, 17.0)
				if front:
					P.ring(v, Vector2(0, -35), 7.0, 5.0, P.ramp("holy")[1], 1.0, 0.35)
			"pounce":
				var m := P.ramp("wind")
				if not front:
					P.ring(v, Vector2(0, 0), 10.0 + sin(t * 8.0), 9.0 + sin(t * 8.0), m[2])
				var back := -1.0 if v.move_dir.x >= 0.0 else 1.0
				for i in 5:
					var u := fposmod(t * 2.4 + i * 0.2, 1.0)
					if (i % 2 == 0) == front:
						P.px(v, back * (4.0 + u * 14.0) - 3.0, -3.0 - i * 4.0, m[0 if u < 0.5 else 1], 7.0 * (1.0 - u) + 1.0, 1)
			"dirty_trick":
				if front:
					var m := P.ramp("poison")
					var at := Vector2(9.0 if v.move_dir.x >= 0.0 else -9.0, -13.0)
					if int(t * 5.0) % 4 == 0:
						P.sign(v, "spark", at + Vector2(0, -4), m)
					for i in 3:
						var u := fposmod(t * 1.3 + i / 3.0, 1.0)
						P.px(v, at.x + i * 2 - 2, at.y + u * 12.0, m[1 if u < 0.7 else 2], 1, 2)


## Прозрачный купол: кольцо у ног, контур и бегущий блик.
static func _dome(v, front: bool, m: Array, t: float, r: float) -> void:
	var mid := Vector2(0, -13)
	if not front:
		P.disc(v, mid, r, Color(m[2], 0.2))
		P.ring(v, Vector2(0, 0), r, r - 1.0, m[2])
		return
	for i in 44:
		var a := i * TAU / 44.0
		var hot := fposmod(a - t * 2.2, TAU) < 0.9 or fposmod(a - t * 2.2 + PI, TAU) < 0.5
		if hot or i % 2 == 0:
			var at := mid + Vector2.from_angle(a) * r
			P.px(v, at.x, at.y, m[0 if hot else 1], 2.0 if hot else 1.0, 2.0 if hot else 1.0)
