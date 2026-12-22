extends RefCounted
## Свои значки умений 22x22 (art/ui/skills.py): по имени умения или его формы.

const SHEET := preload("res://assets/custom/ui/skills.png")
const SIZE := 22

static var _data := {}
static var _cache := {}


static func has(id: String) -> bool:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/ui/skills.json"))
	return id in _data.order


static func of(id: String) -> AtlasTexture:
	if not _cache.has(id):
		assert(has(id), "Нет значка умения " + id)
		var n: int = _data.order.find(id)
		var t := AtlasTexture.new()
		t.atlas = SHEET
		t.region = Rect2(n % int(_data.columns) * SIZE, n / int(_data.columns) * SIZE, SIZE, SIZE)
		_cache[id] = t
	return _cache[id]
