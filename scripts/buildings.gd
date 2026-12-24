extends Node
## Постройки, собранные из трёхмерных блоков (art/buildings): ветряк на Межевых холмах, водяная мельница
## у Тихого озера, два дома города и руина башни в роще. У мельниц крутятся крылья и колесо, из труб идёт дым.

const DIR := "res://assets/custom/props/"
const PAD := 3
# старый дом -> новый вид; стены для прохода остаются прежними
const SWAP := {Vector2(2070, 4215): "windmill"}
const NEW := [["watermill", Vector2(4168, 3420), [Rect2(-34, -20, 68, 20), Rect2(34, -10, 30, 10)]],
	["ruin_tower", Vector2(4345, 4540), [Rect2(-21, -20, 42, 20)]]]
# кадров, кадров в секунду, где в кадре середина стены
const MOVING := {"windmill": [12, 7.0, 52], "watermill": [8, 7.0, 45], "goat_shed": [48, 8.0, 52]}
const CHIMNEY := {"forge": Vector2(26, -85), "tavern": Vector2(28, -85), "house": Vector2(24, -85), "house_b": Vector2(9, -84), "house_c": Vector2(-25, -111), "home_red": Vector2(10, -85), "home_straw": Vector2(-27, -83), "home_slate": Vector2(16, -87), "home_moss": Vector2(-26, -84), "home_wash": Vector2(10, -84), "bakery": Vector2(15, -87), "barracks": Vector2(-48, -96), "tall_red": Vector2(11, -111), "tall_slate": Vector2(-27, -111),
	"watermill": Vector2(-26, -111), "inn": Vector2(-47, -117), "exchange": Vector2(24, -121), "glassworks": Vector2(-13, -98)}   # верх трубы от места дома

var _wheels := []
var _clock := 0.0


static func install(data: Dictionary) -> void:
	for p in data.props:
		if p.k == "house" and SWAP.has(Vector2(p.x, p.y)):
			p.k = SWAP[Vector2(p.x, p.y)]
	for n in NEW:
		var at: Vector2 = n[1]
		data.props.append({"k": n[0], "x": at.x, "y": at.y})
		for r: Rect2 in n[2]:
			data.rects.append([at.x + r.position.x, at.y + r.position.y, r.size.x, r.size.y])


func populate(sorted_parent: Node2D, shadow_parent: Node2D, layer: Node) -> void:
	for p in World.props:
		var at := Vector2(p.x, p.y)
		if CHIMNEY.has(p.k):
			var smoke: Node2D = layer._smoke(CHIMNEY[p.k])
			var holder := Node2D.new()
			holder.position = at
			holder.add_child(smoke)
			sorted_parent.add_child(holder)
		if not MOVING.has(p.k):
			continue
		var m: Array = MOVING[p.k]
		var s := Sprite2D.new()
		s.texture = load(DIR + p.k + "_anim.png")
		s.hframes = m[0]
		s.centered = false
		s.offset = Vector2(-m[2], -s.texture.get_height() + PAD)
		s.position = at
		sorted_parent.add_child(s)
		_wheels.append([s, m[1]])
		var sh := Sprite2D.new()
		sh.texture = load(DIR + p.k + "_shadow.png")
		sh.centered = false
		sh.offset = s.offset
		sh.position = at
		shadow_parent.add_child(sh)


func _process(delta: float) -> void:
	_clock += delta
	for w in _wheels:
		w[0].frame = int(_clock * w[1]) % w[0].hframes
