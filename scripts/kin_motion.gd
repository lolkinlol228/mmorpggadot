extends RefCounted
## Движение героя в новом стиле. Ноги, корпус и то, что за спиной, лежат отдельно:
## стоя удар идёт со своим выпадом, на ходу ноги продолжают шаг.

const Pose := preload("res://scripts/native_pose.gd")
const CELL := 64
const BACK := 42                 # обратный рез, второй в серии
const FINISH := 48               # концовки: укол, подъём, обвал, по шесть поз
# Замах держится, рез быстрый, проводка с весом. Касание приходится на начало третьей или четвёртой позы.
const MS := {"slash": [30, 72, 22, 40, 46, 30], "thrust": [20, 70, 14, 50, 50, 36], "crush": [30, 60, 12, 50, 58, 30],
	"chop": [70, 90, 22, 54, 64, 40], "stab": [22, 34, 14, 34, 32, 24], "bolt": [22, 38, 22, 50, 50, 38], "shot": [40, 40, 50, 24, 36, 30]}
const CONTACT := {"slash": 0.104, "chop": 0.184, "stab": 0.071, "bolt": 0.062, "shot": 0.06}

var back: Texture2D
var legs: Texture2D
var upper: Texture2D
var grips := {}
var shift := Vector2.ZERO        # прыжок и выпад умения: фигура сдвигается, тень остаётся
var lower := 7                   # на сколько голова ниже, чем у прежних героев: по ней ставится имя


func _init(sheets := [], points := {}, shoulders := 29) -> void:
	if sheets.is_empty():
		return
	back = ImageTexture.create_from_image(sheets[0])
	legs = ImageTexture.create_from_image(sheets[1])
	upper = ImageTexture.create_from_image(sheets[2])
	grips = points
	lower = shoulders - 24


## Рука с инструментом относительно ступней.
func grip(row: int, col: int) -> Vector2:
	var g: Array = grips["%d:%d" % [row, col]]
	return Vector2(g[0], g[1]) - Pose.PIVOT


static func column(style: String, phase: int, finish: int, progress: float) -> int:
	if style == "slash":
		if finish >= 0:
			return FINISH + finish * 6 + Pose.key_at(MS[["thrust", "slash", "crush"][finish]], progress)
		return (BACK if phase == 2 else 18) + Pose.key_at(MS.slash, progress)
	return (24 if style == "chop" else 30) + Pose.key_at(MS.get(style, MS.stab), progress)


## Длинная тень вправо, как у домов. В ударе остаётся тень стойки: дуга клинка тени не даёт.
func shadow(view: Node2D, flat: Texture2D, col: int, row: int, flip: bool) -> void:
	view.draw_set_transform_matrix(Transform2D(Vector2(-1 if flip else 1, 0), Vector2(-0.85, 0.22), Vector2(0, -1)))
	view.draw_texture_rect_region(flat, Pose.body_rect(CELL), Rect2((col if col < 18 else 0) * CELL, row * CELL, CELL, CELL), Color(0.05, 0.08, 0.1, 0.36))
	view.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


## step - столбец шага под корпусом или -1, если ноги стоят в позе удара.
func draw(view: Node2D, col: int, row: int, flip: bool, step := -1, travel := 0, left := false) -> void:
	var rect := Pose.body_rect(CELL)
	var pose := Rect2(col * CELL, row * CELL, CELL, CELL)
	var side := Vector2(-1 if flip else 1, 1)
	view.draw_set_transform(shift, 0, side)
	view.draw_texture_rect_region(back, rect, pose)
	if step < 0:
		view.draw_texture_rect_region(legs, rect, pose)
	else:
		view.draw_set_transform(shift, 0, Vector2(-1 if travel == 2 and left else 1, 1))
		view.draw_texture_rect_region(legs, rect, Rect2(step * CELL, travel * CELL, CELL, CELL))
		view.draw_set_transform(shift, 0, side)
	view.draw_texture_rect_region(upper, rect, pose)


## Ноги на ходу: пятясь, герой смотрит на цель и перебирает ногами назад.
func stride(view: Node2D, col: int, row: int, flip: bool, step: int, travel: int, left: bool) -> void:
	if (travel == 2) == (row == 2) and (travel != row or travel == 2 and left != flip):
		travel = row
		left = flip
	draw(view, col, row, flip, step, travel, left)
