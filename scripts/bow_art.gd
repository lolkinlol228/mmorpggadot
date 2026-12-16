extends RefCounted
## Both bows share the player's poses. The lunar variant has silver tips and a turquoise inlay.
const LUNAR={"35383d":"252736","9a9b88":"9ed6d2","3b302e":"30293f",
 "89684c":"646896","b38d61":"c9c5e8","614a3d":"464663"}
static func finish(layer:Image,moon:bool,accent:Color,grade:int):
 var area=layer.get_used_rect()
 for y in range(area.position.y,area.end.y):
  for x in range(area.position.x,area.end.x):
   var c=layer.get_pixel(x,y)
   if c.a==0:continue
   if moon:
    var key=c.to_html(false)
    if key in LUNAR:layer.set_pixel(x,y,Color(LUNAR[key]))
   elif grade>0 and c.r>0.44 and c.r>c.b:
    layer.set_pixel(x,y,c.lerp(accent,0.30))

static func layout(base:Dictionary,dir:String)->Dictionary:
 var pose=JSON.parse_string(FileAccess.get_file_as_string(dir+"bow-layout.json"))
 var result=base.duplicate(true)
 result.grips.merge(pose.grips,true)
 for row in 3:
  result.attacks["shot:%d"%row]={"columns":[30,31,32,33,34,35],"frame_ms":pose.frame_ms,"embedded_sweep":true}
 return result
