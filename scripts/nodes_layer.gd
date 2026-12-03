extends Node
## Точки добычи на карте (World.nodes): жилы, рубимые деревья, ростки. Спрайт и тень в общем
## y-сортированном слое; выработанная точка меняет вид (щебень, пень, стерня), а через время
## вырастает снова. Состояние присылает хост: c_node(id, секунд до восстановления), c_nodes(всё сразу).

const DIR := "res://assets/custom/props/"
const PAD := 3

var game
var sprites := {}        # id -> Sprite2D
var shadows := {}        # id -> Sprite2D
var ready_at := {}       # id -> мс, когда точка снова доступна (только у выработанных)
var pending := {}        # id -> новое место жилы: переедет, когда отрастёт


func populate(sorted_parent: Node2D, shadow_parent: Node2D) -> void:
	for id in World.nodes:
		var n: Dictionary = World.nodes[id]
		var s := Sprite2D.new()
		s.centered = false
		s.position = Vector2(n.x, n.y)
		sorted_parent.add_child(s)
		sprites[id] = s
		var sh := Sprite2D.new()
		sh.centered = false
		sh.position = s.position
		shadow_parent.add_child(sh)
		shadows[id] = sh
		_show(id, false)


func _show(id: String, done: bool) -> void:
	var n: Dictionary = World.nodes[id]
	var kind: String = (("vein" if str(n.sprite).begins_with("vein_") else str(n.sprite)) + "_done") if done else str(n.sprite)
	if n.get("yield_base") == "oak" and not done:
		kind = "oak"
	var tex: Texture2D = load(DIR + kind + ".png")
	var s: Sprite2D = sprites[id]
	if int(n.get("tier", 1)) >= 3:
		s.modulate = Color("#c4b5ff") if int(n.tier) == 3 else Color("#ffcb75")
	if n.get("yield_base") == "oak":
		s.scale = Vector2(1.5, 1.2)
	s.texture = tex
	s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height() + PAD)
	var sh_path := DIR + kind + "_shadow.png"
	var sh: Sprite2D = shadows[id]
	sh.texture = load(sh_path) if ResourceLoader.exists(sh_path) else null
	if sh.texture:
		sh.offset = Vector2(-tex.get_width() / 2.0, -sh.texture.get_height() + PAD)


func is_ready(id: String) -> bool:
	return Time.get_ticks_msec() >= int(ready_at.get(id, 0))


## Хост: точка выработана, восстановится через seconds (0 — уже восстановилась); pos — где вырастет жила.
func set_state(id: String, seconds: float, pos := Vector2.ZERO) -> void:
	if not sprites.has(id):
		return
	if pos != Vector2.ZERO:
		pending[id] = pos
	if seconds <= 0.0:
		ready_at.erase(id)
		_move(id)
		_show(id, false)
		return
	ready_at[id] = Time.get_ticks_msec() + roundi(seconds * 1000.0)
	_show(id, true)


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 20 != 0:
		return
	var now := Time.get_ticks_msec()
	for id in ready_at.keys():
		if now >= int(ready_at[id]):
			ready_at.erase(id)
			_move(id)                                      # жила вырастает уже на новом месте
			_show(id, false)                               # выросло снова


func _move(id: String) -> void:
	if not pending.has(id):
		return
	var p: Vector2 = pending[id]
	pending.erase(id)
	sprites[id].position = p
	shadows[id].position = p
	World.nodes[id].x = p.x
	World.nodes[id].y = p.y
	if game and game.interact:
		game.interact.move_node(id, p)
