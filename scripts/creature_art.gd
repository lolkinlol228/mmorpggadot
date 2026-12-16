extends RefCounted
## Additional native clusters for the existing poses and four quiet idle keys.
## All cells are baked once per species. No per-frame image reads.
const INK={
 "o":"24272c","k":"32313a","s":"41434d","m":"5d6069","l":"898989","i":"c8c8ac",
 "w":"553b30","b":"724a32","B":"996339","t":"c78c4f","g":"eab95e","h":"ffdf98",
 "v":"443553","p":"795578","r":"c56452","R":"ec8958","e":"ffda8b",
 "d":"244741","a":"438274","u":"75b498","x":"bae1ad","j":"84d7cd","n":"427782"
}
# Native airborne silhouettes. The bottom of each cell is the foot anchor.
const RISE=[
 ".....ooo.....",
 "...ooduuoo...",
 "..oduxxxuuo..",
 ".oduxxuuuuuo.",
 ".oauxuuaaauo.",
 "odauuaaaaaado",
 "oauuaaaadaado",
 "oaaaadaaddado",
 "oadodaadoaado",
 "oadjdaadjaddo",
 ".oaddaaadddo.",
 ".odaaddadddo.",
 ".odaaaaadddo.",
 "..odaaddddo..",
 "..oddaadddo..",
 "...odddddo...",
 "...oduuado...",
 "....odddo....",
 ".....ooo....."]
const APEX=[
 "......ooooo.....",
 "....ooduuuudo...",
 "...oduxxxxuuuo..",
 "..oduxxuuuuuuuo.",
 ".oduuxuuaaaauuo.",
 ".oauuuaaaaaaaado",
 "odauaaadaaaadado",
 "oaaadodaaadodado",
 "oaaadjaaaadjaado",
 "odaaaddaaaaddddo",
 ".oaaauaaaaadddo.",
 ".odaaaaaaaddddo.",
 "..oddaaaaddddo..",
 "...oddduddddo...",
 "....ooddddoo....",
 "......oooo......"]
const EARS=[
 ["..o",".om","olm","oss"],
 [".o",".mo","olmo","oss"],
 ["..oo","olmo","oss"],
 ["...oo",".olmo","oss"]
]
const RUFF=[
 ["...ssm..m","..slmmlmm",".slmmsmms","..lmsmls.","..mslss..",".ssms....","..ss....."],
 ["..s.m..sm",".slmmmlm.","slmmmsmms",".lmsmlss.","..mlms...",".ssms....","..ss....."],
 ["..s.m..m.","..lmmmlm.",".slmmsms.","..lmsmls.","..mlms...",".ssms...."]
]
const TUSK=[["...i","..ii","..ig",".igw","oww"],["...i","..ii",".iiw","igw","ow"]]
const BRASS=[
 ["..ww...","..tg...","..ho...",".gBBw..",".tBBw..","thggtw.","..ob..."],
 ["...ww..","...tg..","..ghw..","..tBw..",".gtBw..","hgggt..","..b...."],
 ["..ww...","..ht...","..tBw..","..tBBw.",".gttgt.","..ohhgt","....b.."]
]
const CORE=[
 ["..kkk..",".ksmsk.","ksBtBsk","kmtgtsk","ksBtBsk",".ksmsk.","..kkk.."],
 ["..kkk..",".ksBsk.","ksRgtmk","kBghgBk","kstgRsk",".ksBsk.","..kkk.."],
 ["..ktk..",".kBgBk.","kBghgBk","tghhhgt","kBghgBk",".kBgBk.","..ktk.."]
]
const PLATES=[
 [".ssmlll","smlimmms","ssmskkss","mssmlmm.","..sssm.."],
 ["..mlili",".mlmmms.","ssskkkss","msslmlms","..ssmsm."],
 ["...llii","..mmmms.","..kkkk.s","ssmllmms",".ssmsmm."]
]
static var cache={}
static var colors={}
var tile:Image
var bounds:Rect2i
var h:int
var w:int

func _paint(x:int,y:int,rows:Array,inside:=true):
 for j in rows.size():
  for i in rows[j].length():
   var letter:String=rows[j][i]
   if letter=="." or x+i<1 or y+j<1 or x+i>=w-1 or y+j>=h-1:continue
   if inside and tile.get_pixel(x+i,y+j).a<0.5:continue
   tile.set_pixel(x+i,y+j,colors[letter])

func _top(x:int)->int:
 for y in range(bounds.position.y,bounds.end.y):
  if tile.get_pixel(x,y).a>0.5:return y
 return bounds.position.y

func _detail(kind:String,row:int,f:int,idle:int):
 var x:=bounds.position.x
 var y:=bounds.position.y
 var middle:=w/2
 var loaded:=row==1 and f in [2,3,4]
 var pulse:=2 if loaded else (1 if idle in [1,2] or row==3 else 0)
 var blink:=idle==3
 var beat:=idle if idle>=0 else int(f/2)
 match kind:
  "wolf":
   var neck:=_top(16)
   _paint(14,neck+3,RUFF[pulse])
   _paint(12,neck-2,EARS[beat],false)
   _paint(x+3,_top(x+4)+2,["oo" if blink else "eo"])
  "bear":
   if row==1 and f in [4,5]:
    if f==4:_paint(8,30,["....bBbb","..wBbbbw",".wwbbwwk",".iwbwwk","i.ii.k","..i.i"],false)
    else:_paint(2,24,["..wwbbb","iiwwBbb",".iwwbbk","iiwwwwk","..iikk"],false)
   var shoulder:=_top(23)
   _paint(16,shoulder+1,["....BtttBB","..BBtttBBBBt",".BBtBBbBBBbb","..BBBb.Bb..B","B..Bb..b","b..b"])
   _paint(16,shoulder+7-pulse,["..b....bb","..BBb..bb","..btBBBBb","...BtggtB","...bBgtB","....bBB",".....b"])
   _paint(30,_top(33)+1,["..BtBBB..","bBBBb..BB","..b.....b"])
   _paint(x+4,_top(x+4)+3,["oo" if blink else "go"])
  "boar":
   _paint(14,_top(18)-1,["....w..w","..wwb.wb.",".wBbbBbbww","wbbBwbbBbw","..w..w..w"],false)
   _paint(x+2,y+7,TUSK[int(loaded)],false)
   _paint(x+6,y+6,["oo" if blink else "eo"])
  "spider":
   var top:=_top(25)
   _paint(20,top+1,["..pp...pp",".pvrr.rrvp",".v.pRRRp.v","...vrRrv","....pvp","...vrrrv","...pv.vp"])
   _paint(11,_top(14)+4,["..r.r","ohoho" if loaded else "ogogo",".ovo"])
  "slime":
   if row==1 and f in [2,3]:
    tile.fill(Color.TRANSPARENT)
    var air=RISE if f==2 else APEX
    _paint((w-air[0].length())/2,h-3-air.size(),air,false)
    return
   var lip:=h-9
   _paint(middle-3,lip,[".aa.","ajxa","axud",".dd."] if f in [1,2,3] else [".a..","aja.","axud",".dd."])
   _paint(middle+3,y+3,[".u","uxu",".a"])
   _paint(middle-6,h-7,["dd..dd"] if f==5 else ["od..od","jo..jo"])
  "bat":
   _paint(middle-4,h-13,["o.....o","pm...mp","sps.sps",".ssmss.",".eo.oe.",".ksssk.","..iri..","...v..."])
   _paint(middle-2,h-6,[".rr.","rBBr",".ww."])
  "wasp":
   _paint(8,h-11,[".kk","ngj","nno"])
   _paint(16,h-10,[".g..g","otw.g","ottot",".Btot",".wB.w"])
   _paint(15,y+2,["i..i","..l..i",".l..i","l..i"])
  "undead":
   var skull:=_top(15)
   var sx:=12
   if row==1:
    skull=[11,11,9,10,13,14,11,11][f]
    sx=[12,11,13,8,9,9,11,11][f]
   _paint(sx,skull+4,["okko","ojok" if not blink else "okko",".sk"])
   _paint(sx+3,skull+7,[".rrBBt","vwbbBbw",".vvwwbb","..v..vw"])
   _paint(sx+5,skull+10,["mssk","sill","slss","ssli","smss"])
  "shell":
   var plate:=_top(19)
   _paint(13,plate+2,PLATES[pulse])
   _paint(21,_top(25)+2,[".mlmmm","mssslmms","skoosssmm","sknjsms","mskss","..ss"])
   if row==3:_paint(15,plate+6,["..ja.n","njxxja",".ajjn..","..aa."])
  "ringer":
   var hood:=_top(16)
   _paint(12,hood+1,[".BtttB","BgBbbBB","tBwwwbt","Bwwwwww","Bwnnw","wjjw" if not blink else "wwww"])
   _paint(17,hood+11,["vrrrp","prwvv",".pww",".rv",".v."])
   _paint(19,hood+14,BRASS[[0,1,0,2][beat]],false)
  "golem":
   var crown:=_top(27)
   _paint(21,crown+4,[".msksmm","skoooos","sgghggk" if loaded else "stggttk",".ssksks"])
   _paint(22,crown+10,CORE[pulse])
   _paint(34,_top(37)+1,["..ii..m","lli..ms",".ll.msk","...smk","..msk","...sml","....ml"])
  "warden":
   var helm:=_top(25)
   var hx:=19
   # The raised fist crosses the helmet column during anticipation.
   if row==1:
    helm=[18,17,17,17,24,28,23,20][f]
    hx=[19,20,30,32,14,15,17,16][f]
   _paint(hx,helm+2,["..ltttBB","..msBtms","skkkokko","sghhhhgo" if pulse else "sBtggtBo","sksBskks",".kkBkk.","..sBs"])
   _paint(23,helm+13,[".stBssBts","..stBBts","...sggs","....ss"])
   _paint(34,_top(38)+3,["...llml","..msttBs",".sstBBtB","smtBssBt","msBsggtB","ssBsttss","..smsks"])
   _paint(24,h-15,["wrvrBw","wrrrBw","wvrrBw","wrrvBw","wrvrrw","vvwvwv"])

# A separate row for the exposed core. Keep the grounded fist and bell
# from the impact keys. The two edges of the chest open outwards.
const BREACH=[
 ["..lllllll..",".smmtgtmms.","kskkgjgkksk","kskmnjmmksk",".mskknkksm.","..mskkksm..","...msssm..."],
 [".lli...ill.","smtkknkktms","skknajankks","kmknjxjnkmk","msknujunksm",".mskankksm.","..mssnssm.."],
 ["li.......il","mtk.nnn.ktm","skknujjunks","mknjxxxjnkm","sknjxxxjnks","msknujunksm",".msknjnksm.","..mssnssm.."],
 ["li...j...il","mtk.njn.ktm","skknujjunks","mknjxjxjnkm","sknujxjunks","msknujunksm",".msknjnksm.","..mssnssm.."]
]

func _exposed(f:int):
 var stage:int=[0,1,2,3,2,2,1,0][f]
 var offset:=Vector2i(19,36) if f in [0,7] else Vector2i(17,40)
 _paint(offset.x,offset.y,BREACH[stage])
 if stage>=2:
  _paint(offset.x+11,offset.y-6,["...mm..","..mll..",".mssks.","msknk..","sknk...","knk...."])
  _paint(offset.x-6,offset.y+2,[".ssms.","msnksm",".naks.",".ks..."])

func build(kind:String,s:Dictionary)->Texture2D:
 if cache.has(kind):return cache[kind]
 if colors.is_empty():
  for key in INK:colors[key]=Color(INK[key])
 w=s.w
 h=s.h
 var source:Image=s.tex.get_image()
 if source.is_compressed():source.decompress()
 source.convert(Image.FORMAT_RGBA8)
 var rows:=source.get_height()/h
 var idle_row:=rows+int(kind=="warden")
 var out:=Image.create(w*8,h*(idle_row+1),false,Image.FORMAT_RGBA8)
 for row in idle_row+1:
  for f in (4 if row==idle_row else 8):
   var at:=Vector2i(f*w,row*h)
   var idle:=row==idle_row
   if row==rows and not idle:
    var contact:=6 if f in [0,7] else 5
    tile=out.get_region(Rect2i(contact*w,h,w,h))
    _exposed(f)
    out.blit_rect(tile,Rect2i(0,0,w,h),at)
    continue
   var src:=Vector2i.ZERO if idle else at
   if kind=="slime" and row==1:
    src=Vector2i([0,3,2,3,3,0,1,0][f]*w,0 if f in [6,7] else h)
   tile=source.get_region(Rect2i(src,Vector2i(w,h)))
   bounds=tile.get_used_rect()
   if row!=2 or f<2:_detail(kind,0 if idle else row,f,f if idle else -1)
   out.blit_rect(tile,Rect2i(0,0,w,h),at)
 cache[kind]=ImageTexture.create_from_image(out)
 return cache[kind]
