extends RefCounted
## Авторские иконки по ID вещи; отдельный рисунок редкости используется при наличии.
const ROOT := "res://assets/custom/redesign/items/"
static var cache := {}
static func get_icon(base: String, rarity: int = -1) -> AtlasTexture:
 var path := ROOT+base+".png"
 if rarity >= 0:
  var variant := ROOT+base+"_r%d.png"%rarity
  if ResourceLoader.exists(variant):path=variant
 if not cache.has(path):
  var icon: AtlasTexture = null
  if ResourceLoader.exists(path):
   icon=AtlasTexture.new()
   icon.atlas=load(path)
   icon.region=Rect2(0,0,32,32)
  cache[path]=icon
 return cache[path]
