extends SceneTree
const DrawnIcons=preload("res://scripts/drawn_icons.gd")
func _initialize():
 var items=root.get_node("Items")
 var distinct={}
 for rarity in [5,0,3,1,4,2,5]:
  var icon: AtlasTexture=items.icon({"base":"boots","rarity":rarity})
  assert(icon!=null and icon.region.size==Vector2(32,32))
  var actual=icon.atlas.get_image()
  if actual.is_compressed():actual.decompress()
  actual.convert(Image.FORMAT_RGBA8)
  actual=actual.get_region(Rect2i(icon.region))
  var expected=Image.new()
  assert(expected.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/native-production/human-boots/icon-r%d.png"%rarity))==OK)
  for y in 32:
   for x in 32:
    var a=actual.get_pixel(x,y);var b=expected.get_pixel(x,y)
    assert(a.a==b.a and (b.a==0 or a==b),"Inventory selected wrong rarity artwork or altered visible pixels")
  distinct[hash(actual.get_data())]=true
 assert(distinct.size()==6,"Rarity cache aliases distinct boot icons")
 assert(DrawnIcons.get_icon("sword",0)==DrawnIcons.get_icon("sword",5),"Missing variants must use existing base artwork")
 assert(DrawnIcons.get_icon("not_an_existing_item",4)==null)
 print("OK: six live boot rarity icons, imported pixels exact, cache switching and base-art fallback")
 quit()
