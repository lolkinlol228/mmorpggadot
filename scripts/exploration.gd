extends RefCounted
## Туман войны на мини-карте (только у своего клиента): какие клетки локации герой уже видел.
## Клетка CELL px; вокруг героя открывается круг SIGHT. Хранится в сохранении героя (explored).
## Город открыт всегда. Прочитанная карта местности (p.maps) открывает локацию целиком.

const CELL := 48.0
const SIGHT := 150.0
const ENEMY_SIGHT := 170.0      # враги на мини-карте — только в этом радиусе

const TOWNS := ["town", "cross", "ringer", "eve"]                                      # города известны сразу, тумана нет
const WAS_COLS := {"meadow": 34, "forest": 38, "highlands": 19, "burnt": 25}   # ширина локаций до расширения вправо

var seen := {}                  # регион -> PackedByteArray (1 — видел)
var dirty := false


func _grid(id: String) -> PackedByteArray:
	if not seen.has(id):
		var r: Rect2 = World.regions[id].rect
		var a := PackedByteArray()
		a.resize(int(ceil(r.size.x / CELL)) * int(ceil(r.size.y / CELL)))
		seen[id] = a
	return seen[id]


func cols(id: String) -> int:
	return int(ceil(World.regions[id].rect.size.x / CELL))


## Открыть клетки вокруг героя.
func reveal(pos: Vector2) -> void:
	var id := World.region_at(pos)
	if id == "" or id in TOWNS or not World.regions.has(id):
		return
	var g := _grid(id)
	var r: Rect2 = World.regions[id].rect
	var c := cols(id)
	var rows := g.size() / c
	var cx := int((pos.x - r.position.x) / CELL)
	var cy := int((pos.y - r.position.y) / CELL)
	var reach := int(ceil(SIGHT / CELL))
	for y in range(maxi(0, cy - reach), mini(rows, cy + reach + 1)):
		for x in range(maxi(0, cx - reach), mini(c, cx + reach + 1)):
			var center := r.position + Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)
			if center.distance_to(pos) <= SIGHT and g[y * c + x] == 0:
				g[y * c + x] = 1
				dirty = true


func is_seen(id: String, x: int, y: int) -> bool:
	if id in TOWNS or not World.regions.has(id):
		return true
	var g := _grid(id)
	var i := y * cols(id) + x
	return i >= 0 and i < g.size() and g[i] == 1


## Для сохранения: {регион: base64}.
func dump() -> Dictionary:
	var out := {}
	for id in seen:
		out[id] = Marshalls.raw_to_base64(seen[id])
	return out


func load_from(d) -> void:
	if not (d is Dictionary):
		return
	for id in d:
		if World.regions.has(str(id)) and d[id] is String:
			var raw := Marshalls.base64_to_raw(d[id])
			var g := _grid(str(id))
			if raw.size() == g.size():
				seen[str(id)] = raw
			elif WAS_COLS.has(str(id)) and raw.size() == g.size() / cols(str(id)) * int(WAS_COLS[str(id)]):
				for i in raw.size():                      # старое сохранение: разведанное остаётся разведанным
					g[i / int(WAS_COLS[str(id)]) * cols(str(id)) + i % int(WAS_COLS[str(id)])] = raw[i]
				seen[str(id)] = g
