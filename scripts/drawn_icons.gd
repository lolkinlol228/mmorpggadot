extends RefCounted
## Авторские иконки по ID вещи: реликвия не теряет свой рисунок из-за art-алиаса.
const ROOT := "res://assets/custom/redesign/items/"
static var cache := {}
static func get_icon(base: String) -> AtlasTexture:
	if not cache.has(base):
		var path := ROOT+base+".png"
		var icon: AtlasTexture = null
		if ResourceLoader.exists(path):
			icon=AtlasTexture.new()
			icon.atlas=load(path)
			icon.region=Rect2(0,0,32,32)
		cache[base]=icon
	return cache[base]
