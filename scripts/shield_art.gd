extends RefCounted
## Щит за спиной. Центр ремня следует за воротником в том числе при выпадах.
const FACE=[
 "...okkkko...",
 "..oliigllo..",
 ".olbbsmwbso.",
 "olBbbsmwbbso",
 "osBbbsmwbbso",
 "oslllimmmmso",
 "ogmmmllssmgo",
 "osbbbsswbbso",
 ".osbbsswbso.",
 "..osbgswso..",
 "...osssso...",
 "....oooo...."]
const EDGE=[
 ".oko","olis","osbo","osbo","osbo","ogmo",
 "osso","osbo","osbo","oswo",".oso",".oo."]
const RIM=["979298","82a18c","7c9ab4","a48db7","c7a16c","c48590","c48590","c48590","c48590","f0c050"]
static var layers={}
static func paint(dst:Image,row:int,neck:Vector2i,grade:int):
 if row==0 or grade<0:return
 var key=row*10+grade
 if not layers.has(key):
  var pal={"o":Color("28242b"),"k":Color("414048"),"s":Color("535059"),
   "b":Color("764e39"),"w":Color("533a34"),"B":Color("996542"),
   "i":Color("e2d9c5"),"m":Color("726e77"),"g":Color("e8b975"),"l":Color(RIM[grade])}
  if grade==9:pal.merge({"b":Color("257078"),"w":Color("184c56"),"B":Color("3c9a9a"),"m":Color("b07c30"),"s":Color("7c5020")},true)
  var layer=Image.create(12,12,false,Image.FORMAT_RGBA8)
  var art=FACE if row==1 else EDGE
  for y in art.size():
   for x in art[y].length():
    if art[y][x]!=".":layer.set_pixel(x,y,pal[art[y][x]])
  layers[key]=layer
 dst.blend_rect(layers[key],Rect2i(0,0,12,12),neck+Vector2i(-6 if row==1 else -7,0))
