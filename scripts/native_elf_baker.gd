extends RefCounted
## Existing native elf poses with their own body, head anchor and appearance layers.
const Bow=preload("res://scripts/bow_art.gd")
const Pose=preload("res://scripts/native_pose.gd")
const Common=preload("res://scripts/native_human_baker.gd")
const DIR="res://assets/custom/native_elf/"
const SIZE=Vector2i(3360,240)
const Shield=preload("res://scripts/shield_art.gd")
const PARTS=["body","head","feet","weapon","offhand"]
const ACCENTS=[Color("b2b9b8"),Color("85a078"),Color("7393b0"),Color("9a80af"),Color("c2a46a"),Color("bd8199"),Color("f2dca8"),Color("c88ee0"),Color("7cc4f0"),Color("e0a83c")]
# Реликвии с чужого рисунка: свой цвет после обычных редкостей.
const RELIC={"tusk_axe":6,"silent_dagger":7,"winter_plate":8,"deep_shield":9}
static var images={}
static var cache={}
static var layout={}
static func image(name: String)->Image:
 if name.begins_with("eyes/") or name.begins_with("hair/") or name.begins_with("back/") or name.begins_with("marks/") or name.begins_with("beard/") or name.ends_with("-helm") or name.ends_with("-hood") or name.ends_with("-dawn_crown"):
  return Common.image(name)
 if not images.has(name):
  var texture=load(DIR+name+".png") as Texture2D
  assert(texture!=null,"Missing native layer: "+name)
  var img=texture.get_image()
  if img.is_compressed():img.decompress()
  img.convert(Image.FORMAT_RGBA8);images[name]=img
 return images[name]
static func art(item)->String:
 if not item is Dictionary:return ""
 var key=str(item.get("base",""))
 if key in ["bow","moon_bow","sword","abyss_blade","acid_blade","axe","dagger","shadow_fang","hammer","bell_hammer","mountain_hammer","dawn_scepter","soul_lantern","armor","jerkin","robe","boots","helm","hood","dawn_crown"]:return key
 var items=Engine.get_main_loop().root.get_node_or_null("Items")
 if items!=null:key=str(items.BASES.get(key,{}).get("art",key))
 return key
static func supported(equip: Dictionary,look: Dictionary)->bool:
 if look.get("race","human")!="elf":return false
 if equip.get("offhand") is Dictionary and art(equip.offhand)!="shield":return false
 return art(equip.get("body")) in ["","armor","jerkin","robe"] and art(equip.get("feet")) in ["","boots"] and art(equip.get("head")) in ["","helm","hood","dawn_crown"] and art(equip.get("weapon")) in ["","bow","moon_bow","sword","abyss_blade","acid_blade","axe","dagger","shadow_fang","hammer","bell_hammer","mountain_hammer","wand","dawn_scepter","staff","soul_lantern"]
static func rarity(item)->int:
 return RELIC.get(item.get("base",""),clampi(int(item.get("rarity",0)),0,5)) if item is Dictionary else 0
static func skin_color(c: Color,tone: String)->Color:
 if tone=="light":return c
 var index=0;var luma=(c.r*0.2126+c.g*0.7152+c.b*0.0722)*255.0
 for threshold in layout.skin.luma_thresholds:
  if luma>=threshold:index+=1
 var out=Color("#"+layout.skin.tones[tone].ramp[index]);out.a=c.a;return out
static func stamp(dst: Image,src: Image,at: Vector2i):
 var rect=src.get_used_rect()
 for y in range(rect.position.y,rect.end.y):
  for x in range(rect.position.x,rect.end.x):
   var c=src.get_pixel(x,y)
   if c.a>0:dst.set_pixelv(at+Vector2i(x,y),c)
static func static_part(name: String,row: int,sex: int,shared=false)->Image:
 return image(name).get_region(Rect2i(row*64,0 if shared else sex*64,64,64))
# Корень уха на уровне глаза. На затылке видны только кончики за волосами.
const PINNA=[
 ["o....","om...","olm..",".omo.","..osm"],
 ["o....","om...","olmo.",".osm.","..oo."],
 ["o......","om.....","ollmo..",".omsmo.","..osmo.","....o.."]
]
static func ears(tone:String,row:int)->Image:
 var out=Image.create(64,64,false,Image.FORMAT_RGBA8)
 var origin=[Vector2i(24,15),Vector2i(24,16),Vector2i(25,15)][row]
 var shades={"o":Color("52382f"),"s":Color("a46e58"),"m":Color("e0a882"),"l":Color("f6c9a2")}
 for symbol in shades:shades[symbol]=skin_color(shades[symbol],tone)
 for y in PINNA[row].size():
  var line:String=PINNA[row][y]
  for x in line.length():
   if line[x]==".":continue
   var p=origin+Vector2i(x,y)
   out.set_pixelv(p,shades[line[x]])
   if row!=2:out.set_pixel(63-p.x,p.y,shades[line[x]])
 return out
static func head(look: Dictionary,equip: Dictionary,row: int)->Array:
 var sex=0 if look.sex=="m" else 1
 var face=static_part("face-"+look.skin,row,sex)
 # Боковые остатки старых ушей на слое лица, в том числе под шлемом.
 if row==0:
  face.fill_rect(Rect2i(25,19,3,4),Color.TRANSPARENT)
  face.fill_rect(Rect2i(37,19,3,4),Color.TRANSPARENT)
 if row==1:
  face.fill_rect(Rect2i(26,19,2,2),Color.TRANSPARENT)
  face.fill_rect(Rect2i(37,19,1,2),Color.TRANSPARENT)
 var eyes=static_part("eyes/"+look.eyes,row,sex)
 stamp(face,eyes,Vector2i.ZERO)
 if look.marks!="none":stamp(face,static_part("marks/"+look.marks,row,sex),Vector2i.ZERO)
 if look.beard!="none":stamp(face,static_part("beard/"+look.beard+"-"+look.hair_color,row,0,true),Vector2i.ZERO)
 var hair=look.hair+"-"+look.hair_color
 var helmet=art(equip.get("head"))
 var back=Image.create(64,64,false,Image.FORMAT_RGBA8)
 if helmet not in ["helm","hood"]:
  stamp(face,static_part("hair/"+hair,row,0,true),Vector2i.ZERO)
 if helmet!="helm":back=static_part("back/"+hair,row,0,true)
 if helmet!="":
  var gear=static_part(("male" if sex==0 else "female")+"-"+helmet,row,0,true)
  var grade=5 if helmet=="dawn_crown" else rarity(equip.get("head"))
  if grade>0:
   for y in 64:
    for x in 64:
     var c=gear.get_pixel(x,y)
     if c.a>0:gear.set_pixel(x,y,c.lerp(Color(ACCENTS[grade],c.a),0.18))
  stamp(face,gear,Vector2i.ZERO)
 if helmet not in ["helm","hood"]:stamp(face,ears(look.skin,row),Vector2i.ZERO)
 return [face,back]
static func bake(equip: Dictionary,look: Dictionary)->Texture2D:
 assert(supported(equip,look))
 if layout.is_empty():layout=JSON.parse_string(FileAccess.get_file_as_string(DIR+"layout.json"))
 var shield=rarity(equip.offhand) if equip.get("offhand") is Dictionary else -1
 var signature=[look]
 for slot in PARTS:signature.append([art(equip.get(slot)),rarity(equip.get(slot))])
 var key=str(signature)
 if cache.has(key):return cache[key]
 var sex="male" if look.sex=="m" else "female"
 var weapon=art(equip.get("weapon"));var armed=weapon!=""
 var outfit=art(equip.get("body"));outfit="base" if outfit=="" else outfit
 var prefix=sex+"-"+outfit+("-armed" if armed else "-bare")
 var bow=weapon in ["bow","moon_bow"]
 if bow:prefix+="-bow"
 var source=image(prefix);var mask=image(prefix+"-mask")
 var family=weapon if weapon in ["hammer","bell_hammer","mountain_hammer","wand","dawn_scepter","staff","soul_lantern"] else ("axe" if weapon=="axe" else ("dagger" if weapon in ["dagger","shadow_fang"] else ""))
 if bow:family="bow"
 var weapons=image(sex+"-weapon"+("-"+family if family!="" else "")) if armed else null
 var fingers=image(sex+("-fingers-bow" if bow else "-fingers")) if armed else null
 var body_grade=rarity(equip.get("body"));var foot_grade=rarity(equip.get("feet"))
 var idle_blade:Image
 var weapon_grade=rarity(equip.get("weapon"))
 var boot_keys=["563d2d","7b573b","a37b53","3e322c","594633","796248"]
 var boot_values=layout.boots[foot_grade].near+layout.boots[foot_grade].far
 var sword=weapon in ["sword","abyss_blade","acid_blade"]
 var stride=preload("res://scripts/attack_stride.gd").new(80,49 if sword else 13) if armed else null
 var out=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
 for row in 3:
  var appearance=head(look,equip,row)
  for col in 42:
   var source_col=29 if family in ["axe","hammer","bell_hammer","mountain_hammer"] and col<2 else (35 if family in ["dagger","wand","dawn_scepter","staff","soul_lantern"] and col<2 else col)
   var rect=Rect2i(source_col*80,row*80,80,80);var cell=Image.create(80,80,false,Image.FORMAT_RGBA8)
   if source.get_region(rect).get_used_rect().size==Vector2i.ZERO:
    out.blit_rect(cell,Rect2i(0,0,80,80),Vector2i(col*80,row*80));continue   # пустой кадр — без висящей головы
   var dy=Pose.bob(col)                                           # пружинка корпуса в этом кадре
   var at=Vector2i(8,7)+Vector2i(0,dy)   # голова идёт за корпусом (плечи в листах всегда на одной высоте)
   stamp(cell,appearance[1],at-Vector2i(0,dy-Pose.bob_lag(col)))      # волосы сзади отстают на кадр
   var body=source.get_region(rect);var flags=mask.get_region(rect)
   var used=body.get_used_rect()
   for y in range(used.position.y,used.end.y):
    for x in range(used.position.x,used.end.x):
     var c=body.get_pixel(x,y);var flag=flags.get_pixel(x,y)
     if c.a==0:continue
     if flag.r>0:c=skin_color(c,look.skin)
     elif flag.g>0 and equip.get("feet") is Dictionary:
      var index=boot_keys.find(c.to_html(false))
      if index>=0:c=Color("#"+boot_values[index])
     elif flag.b>0 and body_grade>0:c=c.lerp(Color(ACCENTS[body_grade],c.a),0.16 if body_grade<6 else 0.45)
     body.set_pixel(x,y,c)
   if row==2:Shield.paint(cell,row,Vector2i(40,30+dy),shield)
   stamp(cell,Pose.bob_body(body,dy,41),Vector2i.ZERO)
   if row==1:Shield.paint(cell,row,Vector2i(40,30+dy),shield)
   if armed:
    var blade=weapons.get_region(rect)
    if bow:Bow.finish(blade,weapon=="moon_bow",Color(ACCENTS[weapon_grade]),weapon_grade)
    if family=="" and row==2 and col in [40,41]:
     blade=preload("res://scripts/native_guard.gd").side_sword(col)
    for y in 80:
     for x in 80:
      var c=blade.get_pixel(x,y)
      if c.a==0:continue
      var metal=maxf(c.r,maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b))<0.18
      if weapon=="hammer":metal=c.to_html(false) in ["35383d","465158","59666c","8b969b","b2b9b8","d0d3c9","eeeee0"]
      if weapon in ["bell_hammer","mountain_hammer","dawn_scepter","soul_lantern"]:metal=false
      if weapon=="staff":metal=c.to_html(false) in ["48525b","84949c","bec8c5","405d73","668eab","9dbbcc","dee2cf"]
      if weapon=="wand":metal=c.to_html(false) in ["665c4b","a69b7c","c8b88b","4f706c","719b8c","a4c0a6","e1e2bd"]
      if not bow and weapon_grade>0 and metal:
       c=c.lerp(Color(ACCENTS[weapon_grade],c.a),0.2 if weapon_grade<6 else 0.6);blade.set_pixel(x,y,c)
      if weapon in ["abyss_blade","acid_blade","shadow_fang"] and c.b>c.r*0.85:
       blade.set_pixel(x,y,c.lerp(Color("9d86c7" if weapon in ["abyss_blade","shadow_fang"] else "94b86d"),0.4))
    if family=="" and row==0 and col==0:idle_blade=blade
    stamp(cell,blade,Vector2i(0,dy))
    var hand=fingers.get_region(rect)
    for y in 80:
     for x in 80:
      var c=hand.get_pixel(x,y)
      if c.a>0:hand.set_pixel(x,y,skin_color(c,look.skin))
    stamp(cell,hand,Vector2i(0,dy))
   stamp(cell,appearance[0],at)
   if armed and (col==0 or (col>=2 and col<18) or (sword and col in [18,23]) or (not sword and col>=24 and col<36)):
    stride.native(cell,body,flags,row,col)
   out.blit_rect(cell,Rect2i(0,0,80,80),Vector2i(col*80,row*80))
 var motion=layout
 if weapon in ["hammer","bell_hammer","mountain_hammer"]:
  motion=layout.duplicate(true)
  for row in 3:motion.attacks["chop:%d"%row]={"columns":[24,25,26,27,28,29],"frame_ms":Pose.timings("chop"),"embedded_sweep":true}
 if weapon in ["wand","dawn_scepter","staff","soul_lantern"]:
  motion=layout.duplicate(true)
  for row in 3:motion.attacks["bolt:%d"%row]={"columns":[30,31,32,33,34,35],"frame_ms":Pose.timings("stab"),"embedded_sweep":true}
 if bow:motion=Bow.layout(layout,DIR)
 var texture: Texture2D
 if weapon in ["sword","abyss_blade","acid_blade"]:
  var cut=preload("res://scripts/sword_motion.gd").new()
  texture=cut.build(load("res://scripts/native_elf_baker.gd"),out,Pose.bob_grips(motion),look,equip,outfit,weapon,idle_blade,stride)
 else:
  texture=Pose.bind_layout(ImageTexture.create_from_image(out),Pose.bob_grips(motion))
 if armed:
  preload("res://scripts/combat_feet.gd").paint(stride.stride,layout,equip.get("feet"),sword)
  stride.bind(texture)
 if cache.size()>=20:cache.erase(cache.keys()[0])
 cache[key]=texture
 return texture
