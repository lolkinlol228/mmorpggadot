extends Node2D
## Экран Перекрёстка: стаканы напёрсточника, знаки на столбах, ограда круга, лошади во дворе и счёт поединка.
## Правила — cross_host.gd и arena.gd.

const Cross := preload("res://scripts/crossroads.gd")
const Rule := preload("res://scripts/cross_host.gd")
const HORSE := preload("res://assets/custom/props/cart_horse.png")
const MARKS := preload("res://assets/custom/props/cross_marks.png")
const CUP := preload("res://assets/custom/props/cross_cup.png")
const FONT := preload("res://assets/fonts/silver_ui.tres")
const TOP := Vector2(0, -21)         # высота сукна над ногами стола
const DARK := Color("1b1822")

var game
var dial := []
var shell := {}
var fight := {}
var clock := 0.0                     # сколько идёт партия, с
var t := 0.0
var table := Node2D.new()
var over := Node2D.new()
var horses: Array = []
var boards: Array = []


func _ready() -> void:
	over.z_index = 4
	over.draw.connect(_over)
	add_child(over)
	table.position = Cross.TABLE + Vector2(0, 1)
	table.draw.connect(_table)
	game.entities.add_child(table)
	for i in Cross.HORSES.size():
		var s := Sprite2D.new()
		s.texture = HORSE
		s.hframes = 9
		s.offset = Vector2(0, -22)
		s.flip_h = i == 1
		s.position = Cross.HORSES[i]
		game.entities.add_child(s)
		horses.append(s)
	for at in Cross.SIGNS:                                       # доска со знаком на столбе у дороги
		var b := Sprite2D.new()
		b.texture = MARKS
		b.hframes = 3
		b.offset = Vector2(0, -13)
		b.position = at + Vector2(0, 1)
		b.hide()
		game.entities.add_child(b)
		boards.append(b)
	var n := 14
	for i in n:                                                  # столбики и верёвки; у каждого пролёта своя глубина
		var a := PI + 0.27 + (TAU - 0.54) * i / (n - 1.0)
		var b := PI + 0.27 + (TAU - 0.54) * (i + 1) / (n - 1.0)
		var from := _edge(a)
		var to := _edge(b) if i < n - 1 else Vector2.INF
		var post := Node2D.new()
		post.position = from
		post.draw.connect(_post.bind(post, to - from if to != Vector2.INF else Vector2.INF, i))
		game.entities.add_child(post)


static func _edge(a: float) -> Vector2:
	return (Cross.RING + Vector2(cos(a) * (Cross.RING_R.x + 5.0), sin(a) * (Cross.RING_R.y + 5.0))).round()


func _post(ci: Node2D, step: Vector2, i: int) -> void:
	if step != Vector2.INF:
		for h in [[-17, Color("b8685c"), Color("68303e")], [-9, Color("e0d6b8"), Color("8f8069")]]:
			var len := int(maxf(absf(step.x), absf(step.y)))
			for k in len + 1:                                    # верёвка чуть провисает
				var q := float(k) / maxf(1.0, len)
				var p := (step * q + Vector2(0, h[0] + sin(q * PI) * 2.0)).round()
				ci.draw_rect(Rect2(p, Vector2(1, 1)), h[1])
				ci.draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, 1)), h[2])
	ci.draw_rect(Rect2(-3, -23, 6, 24), DARK)
	ci.draw_rect(Rect2(-2, -22, 4, 22), Color("79573b"))
	ci.draw_rect(Rect2(-2, -22, 1, 22), Color("a17b50"))
	ci.draw_rect(Rect2(-2, -22, 4, 3), Color("e0ac50") if i % 2 else Color("b8685c"))


func c_state(data: Dictionary) -> void:
	c_dial(data.dial)
	c_shell(data.shell)


func c_dial(data: Array) -> void:
	dial = data
	for i in dial.size():
		boards[i].frame = int(dial[i])
		boards[i].show()


func c_shell(data: Dictionary) -> void:
	shell = data
	clock = 0.0


func c_arena(data: Dictionary) -> void:
	fight = data


func _mixing() -> bool:
	return clock * 1000.0 < Rule.SHOW + Rule.SWAP * Rule.SWAPS


func spot_visible(id: String) -> bool:
	var what := id.get_slice(":", 1)
	match what:
		"shell":
			return shell.is_empty()
		"cup", "sleeve":
			return not shell.is_empty() and int(shell.pid) == game.my_id and not _mixing()
		"gong", "bout":
			return fight.is_empty()
	return true


func label(id: String, usual: String) -> String:
	if id.get_slice(":", 1) == "mark" and not dial.is_empty():
		var i := int(id.get_slice(":", 2))
		return "Повернуть знак · %s: %s" % [Cross.ROADS[i], Cross.MARKS[dial[i]]]
	if id == "riddle:shell":
		return "%s · %d монет" % [usual, Rule.BET]
	return usual


func _process(delta: float) -> void:
	t += delta
	clock += delta
	if not fight.is_empty():
		if fight.wait > 0.0:
			fight.wait -= delta
		else:
			fight.left -= delta
	if not Cross.inside(game.my_pos):
		return
	for i in horses.size():                                      # переступают с ноги на ногу
		var beat := fmod(t + i * 3.1, 6.0)
		horses[i].frame = 1 + int(beat * 7.0) % 8 if beat < 1.1 else 0
	table.queue_redraw()
	over.queue_redraw()


## Где сейчас каждый стакан (по номеру) и под каким шарик.
func _cups() -> Array:
	var slot := [0, 1, 2]                                        # slot[стакан] = место
	var at := [Vector2(-22, 0), Vector2(0, 0), Vector2(22, 0)]
	var ms := clock * 1000.0 - Rule.SHOW
	var out := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	if shell.is_empty() or ms < 0.0:
		return at
	var step := int(ms / Rule.SWAP)
	for k in mini(step, Rule.SWAPS):
		var pair: Array = shell.swaps[k]
		for c in 3:
			slot[c] = pair[1] if slot[c] == pair[0] else (pair[0] if slot[c] == pair[1] else slot[c])
	for c in 3:
		out[c] = at[slot[c]]
	if step < Rule.SWAPS:
		var pair: Array = shell.swaps[step]
		var q := smoothstep(0.0, 1.0, fmod(ms, Rule.SWAP) / Rule.SWAP)
		for c in 3:
			if slot[c] in pair:
				var to: Vector2 = at[pair[1] if slot[c] == pair[0] else pair[0]]
				out[c] = at[slot[c]].lerp(to, q) + Vector2(0, sin(q * PI) * (4.0 if slot[c] == pair[0] else -4.0))
	return out


func _table() -> void:
	var cups := _cups()
	var ms := clock * 1000.0
	var order := [0, 1, 2]
	order.sort_custom(func(a, b): return cups[a].y < cups[b].y)
	var lift := 0.0
	if not shell.is_empty() and ms < Rule.SHOW:
		lift = sin(clampf(ms / Rule.SHOW, 0.0, 1.0) * PI) * 9.0
		_ball(TOP + cups[shell.ball] + Vector2(0, -2))
	for c in order:
		var up := lift if not shell.is_empty() and c == int(shell.ball) else 0.0
		table.draw_texture(CUP, (TOP + cups[c] + Vector2(-CUP.get_width() / 2.0, -CUP.get_height() + 3 - up)).round())
	if shell.is_empty():
		return
	var from: float = Rule.SHOW + Rule.SWAP * (int(shell.slip) + 0.15)      # шарик блеснул и ушёл в рукав или под шляпу
	var q := (ms - from) / (Rule.SWAP * 0.75)
	if q >= 0.0 and q <= 1.0:
		var goal: Vector2 = [Vector2(-12, -37), Vector2(12, -37), Vector2(0, -60)][shell.sleeve]
		var p: Vector2 = (TOP + cups[shell.ball] + Vector2(0, -3)).lerp(goal, q)
		_ball(p)
		if q < 0.5:
			table.draw_rect(Rect2(p.round() + Vector2(-3, 0), Vector2(7, 1)), Color(1, 1, 0.9, 0.8))
			table.draw_rect(Rect2(p.round() + Vector2(0, -3), Vector2(1, 7)), Color(1, 1, 0.9, 0.8))


func _ball(p: Vector2) -> void:
	p = p.round()
	table.draw_rect(Rect2(p + Vector2(-2, -2), Vector2(5, 5)), DARK)
	table.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(3, 3)), Color("d0605a"))
	table.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(1, 1)), Color("ffd9c0"))


func _over() -> void:
	if fight.is_empty() or not Cross.inside(game.my_pos):
		return
	var text := "Бой через %d" % ceili(fight.wait) if fight.wait > 0.0 else "%d:%02d" % [int(fight.left) / 60, int(fight.left) % 60]
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var at := (Cross.RING + Vector2(-w / 2.0, -Cross.RING_R.y - 30)).round()
	over.draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, DARK)
	over.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe0a0"))
