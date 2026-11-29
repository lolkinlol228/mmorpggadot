extends RefCounted
## Хост: жилы (железо, уголь, глубинные) встают на случайные места своей локации
## (World.zones.vein_spots из tools/art/regions.py) при запуске мира и после каждой выработки
## переезжают — где будет руда, заранее не знаешь, её приходится искать.

const MIN_GAP := 50.0           # жилы не встают вплотную друг к другу
const AWAY := 160.0             # новая жила не вырастает прямо у героя

var host


static func is_vein(id: String) -> bool:
	return World.nodes.has(id) and str(World.nodes[id].sprite).begins_with("vein_")


## Все жилы — на случайные места (при запуске мира).
func shuffle_all() -> void:
	for id in World.nodes:
		if is_vein(id):
			relocate(id, false)


## Переносит жилу на новое случайное место её локации и возвращает его.
func relocate(id: String, avoid_players := true) -> Vector2:
	var n: Dictionary = World.nodes[id]
	var here := Vector2(n.x, n.y)
	var spots: Array = World.zones.get("vein_spots", {}).get(World.region_at(here), [])
	var options := []
	for s in spots:
		var p := Vector2(s[0], s[1])
		if p.distance_to(here) < 1.0 or _taken(id, p):
			continue
		if avoid_players and host.players.values().any(func(pl): return pl.pos.distance_to(p) < AWAY):
			continue
		options.append(p)
	if options.is_empty():
		return here
	var to: Vector2 = options.pick_random()
	n.x = to.x
	n.y = to.y
	return to


func _taken(id: String, p: Vector2) -> bool:
	for other in World.nodes:
		if other != id and is_vein(other) and Vector2(World.nodes[other].x, World.nodes[other].y).distance_to(p) < MIN_GAP:
			return true
	return false
