extends RefCounted
## Native 64 px head layers. Keep the eyes and hair on the common anchors.
const RACES=["dwarf","orc","goblin","felin","undead"]
const SKINS={
 "green":"24312a 344932 486039 637f4a 85a25c adc97c",
 "olive":"302e22 4b482c 666139 88814d aaa465 cdc585",
 "moss":"23322f 344e41 466958 5d8970 80ab85 a3c9a2",
 "lime":"263121 3d5227 587533 79954a a5bd61 c4dc80",
 "khaki":"372d20 584431 806238 a18752 c6aa68 e3cb90",
 "greygreen":"293135 384947 50645d 708474 92a58e b9c4a5",
 "pale":"292730 4b4449 756867 a39689 d0bfaa f2dfc5",
 "ash":"282733 434050 635e69 89818a aba4a1 d9d2c2",
 "bluish":"232536 353c50 4c5c72 687e94 90aabb bdd4d6"
}
const FUR={
 "brown":"34231c 563b2e 78523d bb8a61","black":"191920 262631 393946 5b5864",
 "red":"392022 66302a a04d31 d78245","white":"494348 7c7574 b3aba1 e0d8c7",
 "blond":"543527 8c5e34 bc8848 edc06c"
}
const TAIL=[
 ["...oHHo","...oBbo","....oBbo","....oBbo","...oBbo","ooobbo","bbbbbo","ooooo"],
 ["....oHH","....oBb","...oBbo","...oBbo","..oBbo","ooBbo","bbbo","ooo"],
 [".....oo","....oHH","...oBbo","..oBbo",".oBbo","oBbo","boo"],
 ["...ooo","..oBHH","..oBoo",".oBbo",".oBbo","oBbo","booo"]
]

static func pixels(dst:Image,x:int,y:int,rows:Array,colors:Dictionary,mirror:=false):
 for i in rows.size():
  for j in rows[i].length():
   var key:String=rows[i][j]
   if key!=".":dst.set_pixel(x+(-j if mirror else j),y+i,colors[key])

static func palette(skin:String,hair:String,layout:Dictionary)->Dictionary:
 var fur=FUR[hair].split(" ")
 var ramp=layout.skin.tones[skin].get("ramp",["34231c","704936","986d55","bf8e72","e4b192","f3c6a6"])
 return {"o":Color(fur[0]),"b":Color(fur[1]),"B":Color(fur[2]),"H":Color(fur[3]),
  "d":Color(ramp[1]),"s":Color(ramp[3]),"m":Color(ramp[4]),"l":Color(ramp[5]),
  "k":Color("27242c"),"t":Color("fcdfad"),"r":Color("ad6761"),"g":Color("dbab52")}

static func features(face:Image,look:Dictionary,row:int,layout:Dictionary,covered:bool):
 var c=palette(look.skin,look.hair_color,layout)
 var front=row==0
 var side=row==2
 var race=look.race
 if race=="felin":
  if not covered:
   var ear=["o.....","oBo...","oHBo..","oBrBo.","obrBBo",".bBBbo"]
   pixels(face,25 if not side else 26,8,ear,c)
   pixels(face,38 if not side else 35,9,ear,c,true)
  if front:pixels(face,29,21,["llrkll","slklls",".dssd."],c)
  if side:pixels(face,35,20,["mlrk","slls",".dd."],c)
 if race=="dwarf":
  if front:
   pixels(face,28,17,["bbbb.bbbb","HHb...bHH"],c)
   pixels(face,31,20,["mlm","rss"],c)
  if side:pixels(face,36,19,[".lm","msm",".d."],c)
  if not covered and look.beard=="braided" and row!=1:
   pixels(face,31 if front else 35,24,["bHBo","oBbo","oggo",".Bo.",".bo."],c)
 if race in ["goblin","orc"] and not covered:
  var ear=["k......","kdmm...","klmlms.","kssmmls",".kdsdsm","...kds."] if race=="goblin" else ["kd...", "klms.","kssms",".kds."]
  var x=20 if race=="goblin" else 23
  pixels(face,x+(3 if side else 0),15 if race=="goblin" else 17,ear,c)
  if not side:pixels(face,63-x,15 if race=="goblin" else 17,ear,c,true)
  if look.marks=="earrings":pixels(face,x+4+(3 if side else 0),20,["g","g"],c)
 if race=="orc":
  if front:pixels(face,27,20,["sm.......ms","smtssmsttms",".mstdddtsm.",".dsmmmmmsd.","..ddddddd.."],c)
  if side:pixels(face,34,20,["sm.t.","smmts","ssmmm",".ddd."],c)
 if race=="goblin":
  if front:pixels(face,31,20,[".m.","mlm","dsd"],c)
  if side:pixels(face,37,19,["l..","mml","dsd"],c)
 if race=="undead":
  var eye=Color({"cyan":"72e6df","red":"fc7151","green":"b4df6f","violet":"cb97ff"}.get(look.eyes,"72e6df"))
  c["e"]=eye
  if front:pixels(face,28,19,["dkk..kkd","kekmmkek",".sdkkds.",".lmlmlm.","..sdsd.."],c)
  if side:pixels(face,34,18,["dkk.","kekd",".sd.",".lml",".sds"],c)

static func tail(img:Image,row:int,col:int,hair:String):
 var phase=0 if col<2 or col in [18,23] else ([0,1,2,3,3,2,1,0][(col-2)%8] if col<18 else 2)
 var fur=FUR[hair].split(" ")
 var c={"o":Color(fur[0]),"b":Color(fur[1]),"B":Color(fur[2]),"H":Color(fur[3])}
 var layer=Image.create(80,80,false,Image.FORMAT_RGBA8)
 pixels(layer,43 if row==0 else (41 if row==1 else 36),42 if row==1 else 39,TAIL[phase],c,row!=0)
 if row==1:img.blend_rect(layer,Rect2i(0,0,80,80),Vector2i.ZERO)
 else:
  layer.blend_rect(img,Rect2i(0,0,80,80),Vector2i.ZERO)
  img.blit_rect(layer,Rect2i(0,0,80,80),Vector2i.ZERO)

# Anchors use the centre of the collar. Wide collars stay behind the arm.
static func stature(race:String)->int:
 return 2 if race=="goblin" else (1 if race=="dwarf" else 0)

static func shoulders(dst:Image,race:String,row:int,at:Vector2i,outfit:String):
 if race not in ["orc","dwarf"]:return
 var c={"o":Color("27262b"),"b":Color("453635"),"s":Color("695038"),"l":Color("aa7947")}
 if outfit=="armor":
  c["b"]=Color("38434b")
  c["s"]=Color("59636b")
  c["l"]=Color("a6a7a0")
 elif outfit=="robe":
  c["s"]=Color("524e60")
  c["l"]=Color("847986")
 elif outfit=="base":
  c["s"]=Color("35434a")
  c["l"]=Color("687b7d")
 var ridge=[".....oooo","..ooollls",".olllsssb","olssssbbb","ossbbbboo","obbbboo",".ooo"] if race=="orc" else ["...oooooo",".oollllss","olsssssbb","osbbbbboo","obboooo",".oo"]
 if row==2:
  pixels(dst,at.x-7,at.y+1,["..ooo",".olss","ossbb","osbbb","obboo","ooo"],c)
 else:
  var span=11 if race=="orc" else 10
  pixels(dst,at.x-span,at.y,ridge,c)
  pixels(dst,at.x+span,at.y,ridge,c,true)
