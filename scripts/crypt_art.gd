extends RefCounted
## 32 × 38, подошва на строке 34. Точки выпуска принадлежат кадру 4.
const TIPS={"archer":Vector2(3,18),"necromancer":Vector2(5,10)}
const PAL={"k":"211f28","o":"383039","s":"52515a","m":"858287","i":"d3be98","h":"f3dfb8","d":"977d60","b":"67412d","t":"bf7947","r":"913e2e","u":"773727","g":"335045","a":"537565","l":"90aa79","v":"473354","p":"75518a","j":"ba8adf","x":"f3d9ff","e":"ffb753"}
const SKULL=["..koook..",".odihido.","odhhhiido","ohhiidido","okkidkkdo","keodkeodo",".odkiddo.",".kihihk..","..oooo..."]
const CHEST=["..okkoo..",".oddiddo.","ohhiidddo","odookoodo",".khhiddo.",".ookikoo.",".khhiddo.","..oidoo..",".obbbbbbo","okttebbbok"]
const FEET=[
 ["..oido.odo.","..odo..oidk",".oidk...odk",".odk....odk",".oik....oik","kbbk....obok","kbbk....obbk","kook...kbbbk","kkk....kkkkk"],
 ["..oidk.odo.","..oido.oido","..odk...odk","..odk..oido","..oik..obbo","..obk.kbbko","..obk.kkk","kbbbk","kkkkk"],
 ["..oidkkido","...odkodo","..oido.odo","..odk...odk","..odk...oik",".obbk...obk","kbbbk...obk","kkkk..kbbbk","......kkkkk"],
 ["..odok.oidk",".oido...odo","oidk....oidk","odk......odk","oik......oik","bbk......obk","bbk......obbk","bok......kbbk","kkk......kkkk"]]
const SHIELD=["..kssmk..",".kmiiimk.","kmruttumk","ksurtrusk","ksutmtusk","ksutstusk",".ksrtusk.",".ksutusk.","..ksusk..","...ksk...","....k...."]
const BOW=[
 ["....it","...kt","..kt","..tb",".kt",".tb","kt","kt","kb","kb","kt",".tb",".kt","..tb","..kt","...kt","....it"],
 [".....it","....kt","...kt","..kt",".kt",".tb","kt","kt","kb","kb","kt",".tb",".kt","..kt","...kt","....kt",".....it"],
 ["......it","....btt","...kt","..kt",".kt",".tb","kt","kt","kb","kb","kt",".tb",".kt","..kt","...kt","....btt","......it"]]
const HOOD=["....kkkkkk...","..kkppjjppk..",".kppppvvvppk.","kpvvvkkkvvpk.","kkk......kvpk",".........kvpk",".........kvvk","........kvvpk",".......kvvpk.","......kvvpk.."]
const FOCUS=["..ooo..",".oiiio.","oihhhio","okkikko","ojokjok",".oihio.","..kbk.."]
static var cache={}
var img:Image
var pal:={}
func put(x:int,y:int,rows:Array):
	for j in rows.size():
		for i in rows[j].length():
			var token:String=rows[j][i]
			if token!="." and x+i>=0 and y+j>=0 and x+i<32 and y+j<38:
				img.set_pixel(x+i,y+j,pal[token])

func archer(f:int,y:int):
	put(20,y-6,["..i.i.i","..t.t.t",".obbbbko",".otttbk.","okbbbk..","obbbk...","obbk....","obk....."])
	put(10,y-10,["...kkkkkk..","..kllaaagk.",".kaggaaggak","kkk....kgak","........kgk","........kggk","........kgak",".......kgak.","......kggk.."])
	put(14,y-1,["kaalllaagk",".kgggaggaak","...kagggggk","...kgaagggk","....kgggggk","....kggkgk"])
	var active:=f in [1,2,3,4,5,6]
	var x:=3 if active else 5
	var h:int=y+([2,0,0,0,0,0,1,2][f])
	var bend:int=[0,0,1,2,1,0,0,0][f]
	var hand:int=[11,11,14,17,19,20,16,11][f]
	put(x+1,h,[".ooooooook","diihihiddo","doodddoook"])
	put(x,h-8,BOW[bend])
	var draw:int=hand if f<4 else x+4+bend
	for j in 17:
		var sx:=roundi(lerpf(draw,x+4+bend,absf(j-8)/8))
		put(sx,h+j-8,["m"])
	if f in [1,2,3]:
		for j in range(2,hand):put(j,h,["t"])
		put(0,h-1,[".s","iii",".s"])
	if f in [2,3,4,5]:
		put(hand-1,h-1,["..oooooo","ihiddiidk","ddookkkk"])
	else:put(hand-1,h,["ido...ok",".idooiko","..iiddo.","...ook.."])
	put(x+1,h,["id","do"])

func mage(f:int,y:int):
	put(10,y-10,HOOD)
	put(11,y-1,["...kppjjjpppk","..kvvvvvvpppvk","..kvvpjjppvvpvk","..kvvpjppvvvvvk","..kvvpjvvvvvvvk","..kvvppvvvvvvvk","..koootettoook.","..kvppvvvvvvvpk",".kvppvvvvvvvvpk",".kvppvvvvvvvvvpk","kvppvvvvvvvvvvvk","kppvvvvvvvvpvvvk","kjvvvvvpvvppvppk","kkvppvvvvpppkvpk",".kkkvpjpjpkk.kk","...kkkkkkk....."])
	var x:int=[8,7,6,5,5,5,6,8][f]
	var top:int=[7,6,5,7,7,7,7,7][f]+y-18
	for j in range(top+5,33):put(x-1,j,["otb" if j%6==0 else "obk"])
	put(x-3,top,FOCUS)
	put(x+1,y+1,["...kkppppk","kddhppvvvk","oihppvvvk",".kkpvvvk","...kkkk"])
	if f in [1,2,3,4]:
		put(x-1,top+2,[".j.","jxj",".j."])
		if f in [2,3]:put(x-5,top,["..p......p","j...j.....j","..j....j...","p..jxxj..p.","..p.jj..j..","j........p."])
		if f==3:put(x-2,top+1,["..x..",".jxj.","xxxxx",".jxj.","..x.."])

func fighter(f:int,y:int):
	put(10,y-9,["..okmmmso.",".osmiiimso","kmmsmssssok","okkkkkksso",".......oso",".......oso"])
	put(12,y-2,[".kuuuuuuuuk","krttrrrruuk",".kkssmmsssk","...kmmisksso","...ksmssssso","...kssssssk"])
	put(18,y,[".osmmso","omimmmso","ossmsso.",".oosso.."])
	if f in [1,2,3]:
		put(4,y-16,["i","it","kit","kit",".kit",".kit","..kit","..kit","...kit","...kit","....kit","....kit",".....kit","......it",".....soo","....smms","......kb","......kdido",".......ohido"])
		put(12,y-2,["...oss","..oimo",".oidso","oidok.","ook..."])
	elif f in [4,5]:
		put(0,y-1,["..........m","..ittttttsm...oooooo","hiiiiiiidmmobohiidik",".kkkkkkkkks...okkkk","..........m"])
	else:
		put(0,y+2,[".........mkidok","........okmmboo","......iitkm","....iitbk.m","..iiitk","iitbk","ik"])
	put(15 if f in [4,5] else 13,y+2,SHIELD)

func build(role:String,spec:Dictionary)->Texture2D:
	if cache.has(role):return cache[role]
	for key in PAL:pal[key]=Color(PAL[key])
	var out:Image=spec.tex.get_image()
	if out.is_compressed():out.decompress()
	out.convert(Image.FORMAT_RGBA8)

	var atlas=Image.create(256,152,false,Image.FORMAT_RGBA8)
	atlas.blit_rect(out,Rect2i(0,76,256,38),Vector2i(0,76))
	for row in 4:
		for col in (4 if row==3 else 8):
			if row==2 and col>=2:continue
			img=Image.create(32,38,false,Image.FORMAT_RGBA8)
			var f:=col if row==1 else 0
			var gait:int=[0,1,1,0,3,2,2,3][col] if row==0 else (3 if f in [3,4,5] else 0)
			var y:int=18+(1 if (row==0 and col in [0,4]) or (row==3 and col==2) or row==2 else 0)
			put(11,26,FEET[gait])
			put(13,y-1,CHEST)
			put(11,y-9,SKULL)
			match role:
				"archer":archer(f,y)
				"necromancer":mage(f,y)
				_:fighter(f,y)
			atlas.blit_rect(img,Rect2i(0,0,32,38),Vector2i(col*32,row*38))
	cache[role]=ImageTexture.create_from_image(atlas)
	return cache[role]
