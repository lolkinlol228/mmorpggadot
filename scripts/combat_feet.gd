extends RefCounted
## Приставной шаг на сетке 80 px. Центр пояса x=40, подошва y=53.
## Каждая строка — пара ног целиком. Носки развёрнуты к цели.
const OPEN=[
	"......opPPppuvvq",".....opPPpoquvvvq","....opPPpo..quvvq","....opPPo...quvvvq",
	"...opPPo.....quvvq","...oTTTo.....qdddq","...oKBTo.....qdEDq","...oKBTo.....qdDDq",
	"...oBBTo.....qdDDq","..oTBBTo.....qdDDdq","..oTTTTo.....qddddq","...oooo.......qqqq",
]
const GATHER=[
	"......opPPppuvq",".....opPPpoquvvq",".....opPPo.quvvq","....opPPo..quvvq",
	"....opPPo..quvvq","....oTTTo..qdddq","....oKBTo..qdEDq","....oBBTo..qdDDq",
	"....oTBTo..qdDDq","....oTTTo..qdDDdq",".....ooo...qddddq","............qqqq",
]
const PASS=[
	"......opPPppuvq","......opPPpuvvq","......opPPquvvq","......opPPquvvq",
	"......oTTToquvvq","......oKBToqdddq","......oBBToqdEDq","......oTTToqdDDq",
	"......oTTToqdDDq",".......oooqdDDq","..........qdddq","...........qqq",
]
const STEP=[
	"......opPPppuvq","......opPPpquvq","......opPPoquvq","......opPPoquvvq",
	"......opPPoquvvq","......oTTToqdddq","......oKBToqdEDq","......oKBToqdDDq",
	"......oBBToqdDDq",".....oTBBToqdDDq",".....oTTTToqdddq","......oooo..qqq",
]
const LAND=[
	"......opPPppuvq","......opPPpquvvq","......opPPoquvvq","......opPPo.quvvq",
	"......opPPo.qdddq","......oTTTo.qdEDq","......oKBTo.qdDDq","......oKBTo.qdDDq",
	"......oBBTo.qdddq",".....oTBBTo..qqq",".....oTTTTo","......oooo",
]
const PUSH=[
	"......opPPppuvq","......opPPpquvvq",".....opPPo..quvvq",".....opPPo..quvvvq",
	".....opPPo...quvvq",".....oTTTo...qdddq",".....oKBTo...qdEDq",".....oKBTo...qdDDq",
	".....oBBTo...qdDDq","....oTBBTo...qdddq","....oTTTTo....qqq",".....oooo",
]
# Профиль при поперечном движении. Ноги проходят друг за другом,
# передний сапог перекрывает дальний у щиколотки.
const WIDE=[
	"......quvvopPPo",".....quvvqopPPPo",".....quvvq.opPPo","....quvvq..opPPo",
	"....quvvq..opPPo","....qdddq..oTTTo","....qdEDq..oKBTo","....qdDDq..oKBTo",
	"....qdDDq..oBBTo","....qdddqq.oTBBo",".....qqqqq.oTBBTTo","............ooooo",
]
const LIFT=[
	"......quvvopPPo","......quvvopPPPo",".....quvvq.opPPo",".....quvvq.opPPo",
	".....qdddq.opPPo",".....qdEDq.oTTTo",".....qdDDq.oKBTo","......qdDDqoKBTo",
	"......qdddqoBBTo",".......qqqqoTBBo","...........oTBBTTo","............ooooo",
]
const TREAD=[
	"......quvvopPPo","......quvvopPPo","......quvvopPPo","......quvvopPPo",
	"......quvvoTTTo","......qdddoKBTo","......qdEDoKBTo","......qdDDoBBTo",
	"......qdDDoTBBTTo","......qdDdq.oooo","......qddddq",".......qqqq",
]
const CROSS=[
	"......quvvopPPo","......quvvopPPo","......quvopPPo","......quvopPPo",
	"......quvoTTTo","......qddoKBTo","......qdEoBBTo","......qdDoBBTo",
	"......qdDoTBBTTo","......qdDdqooo","......qddddq",".......qqqq",
]
# Правый сапог выносится, левый разгружается перед следующим шагом.
const REACH=[
	"......opPPppuvq",".....opPPpoquvvq",".....opPPo..quvvq","....opPPo....quvvq",
	"....opPPo.....qvvq","....oTTTo.....qdddq","....oKBTo.....qdEDq","....oBBTo.....qdDDq",
	"....oBBTo.....qdddqq","...oTBBTo......qqqq","...oTTTTo","....oooo",
]
const CATCH=[
	"......opPPppuvvq",".....opPPpoquvvvq","....opPPpo..quvvvq","....opPPo....quvvq",
	"...opPPo......quvvq","...oTTTo......qdddq","...oKBTo......qdEDq","...oKBTo......qdDDq",
	"...oBBTo......qdDDq","..oTBBTo......qdddqq","..oTTTTo.......qqqq","...oooo",
]
# В профиль дальняя нога выходит из-за ближней. Пока подошва
# остаётся внизу, меняется сгиб колена и перекрытие голени.
const FOLD=[
	"......quvvopPPo","......quvvopPPPo","......quvvqopPPo",".......quvqopPPo",
	".......qdddqoPPo",".......qdEDoTTTo",".......qdDDoKBTo",".......qdddoKBTo",
	"........qqqoBBTo","..........oTBBTo","..........oTBBTTo","...........ooooo",
]
const SET_DOWN=[
	"......quvvopPPo","......quvvopPPPo","......quvvopPPPo","......quvvqoPPPo",
	"......quvvqoPPo","......qdddoTTTo","......qdEDoKBTo","......qdDDoBBTo",
	"......qdDDoTBBo","......qdddoTBBTTo",".......qqqqooooo",
]
const DRIVE=[
	"......quvvopPPo",".....quvvqopPPPo",".....quvvq.opPPo",".....quvvq.opPPo",
	".....quvvq.oTTTo",".....qdddq.oKBTo",".....qdEDq.oBBTo",".....qdDDq.oBBTo",
	".....qdDDqoTBBTTo",".....qdDDqqooooo",".....qddddq","......qqqq",
]
const LOWER=[
	"......quvvopPPo",".....quvvqopPPPo",".....quvvqopPPPo","....quvvq.opPPo",
	"....quvvq.opPPo","....qdddq.oTTTo","....qdEDq.oKBTo","....qdDDq.oBBTo",
	"....qdDDq.oBBTo","....qdddqqoTBBTTo",".....qqqqq.ooooo",
]
# Вид со спины. Полоса пятки заменяет светлый носок.
const HEEL={"oTBBTo":"oTBTo.","qdDDdq":"qdDdq.","oTTTTo":"oTTTo.","qddddq":"qdddq."}
const FRAMES=[OPEN,GATHER,PASS,STEP,LAND,PUSH,REACH,CATCH]
const PROFILE=[WIDE,LIFT,FOLD,SET_DOWN,TREAD,CROSS,DRIVE,LOWER]
const BOOTS=["563d2d","7b573b","a37b53","3e322c","594633","796248"]

# Боковой шаг в бою. Складка на бедре следует за коленом.
# Строки 41–53. У опорного сапога подошва всегда на 53.
const WALK=[
	[".......ooooooo",".......quvpPPpo",".......quvopPPo",".......quvoopPPo",
	 "......quvvq.opPPo","......quvvq.oPPPo",".....qdddq..oTTTTo",
	 ".....qdEDq..oTKBTo","....qdEDdq...oKBTo","....qdEDq....oKBTo",
	 "....qdDdq....oTBTo",".....qDDddq..oTBBTTo","......qqqqq..ooooooo"],
	[".......ooooooo",".......quopPPpo",".......quopPPpo",".......quvopPPo",
	 ".......quvoPPPo","......quvqoPPPo",".....qdddqoTTTTo",
	 ".....qdEDqoTKBTo",".....qdEDqoTKBTo","......qdDdqoKBTo",
	 ".......qdddoTBTo","........qqqoTBBTTo","...........ooooooo"],
	[".......ooooooo","........opPPpo","........opPPpo","........opPPpo",
	 "........opPPpo",".......qopPPpo","......qdoTTTTo",
	 ".....qdEoTKBTo",".....qdEoTKBTo","......qdoTKBTo",
	 ".......qoTBTTo","........oTBBTTo","........ooooooo"],
	[".......ooooooo",".......opPPuvq",".......opPPouvq",".......opPPoquvq",
	 ".......opPPoquvvq","......opPPoqdddq","......oTTTToDEDq",
	 "......oTKBToDEDq","......oTKBToDdq",".....oTKBTodDDddq",
	 ".....oTBTToqqqqqq",".....oTBBTTo",".....ooooooo"],
	[".......ooooooo",".......opPPpuvq",".......opPPquvq","......opPPoquvvq",
	 "......opPPo.quvvq",".....opPPo..quvvq",".....oTTTTo.qdddq",
	 ".....oTKBTo.qdEDq","....oTKBTo...qdEDq","....oTKBTo...qdEDq",
	 "....oTBTo....qdDdq",".....oTBBTTo.qdDDddq","......oooooo.qqqqqqq"],
	[".......ooooooo",".......opPPpuvq",".......opPPpuvq",".......opPPouvq",
	 ".......opPPouvq","......opPPoquvq",".....oTTTToqdddq",
	 ".....oTKBToqdEDq",".....oTKBToqdEDq","......oTBToqdEDq",
	 ".......oTBTToDdq","........oooqdDDddq","...........qqqqqqq"],
	[".......ooooooo","........opPPuq","........opPPpoq","........opPPPPo",
	 "........opPPPPo","........qoPPPo",".......oTTTToo",
	 ".......oTKBToq",".......oTKBToq","........oTBBTTo",
	 "........qoooooo","........qdDDddq","........qqqqqqq"],
	[".......ooooooo",".......quopPPo",".......quvopPPo",".......quvqoPPPo",
	 ".......quvqoPPPPo","......quvvqoTTTTo","......qdddqoTKBTo",
	 "......qdEDqoTKBTo","......qdEDqoTBTo",".....qdEDdqoTBBTTo",
	 ".....qdDdq.ooooooo",".....qdDDddq",".....qqqqqqq"],
]

static func paint(dst:Image,layout:Dictionary,feet,sword:bool):
	var colors:={"o":"29272a","p":"33363a","P":"515356","q":"25272b","u":"272d32","v":"3c4448"}
	var ramp=BOOTS
	if feet is Dictionary:
		var boots=layout.boots[clampi(int(feet.get("rarity",0)),0,5)]
		ramp=boots.near+boots.far
	for i in 6:colors["TBKdDE"[i]]=ramp[i]
	for step in (8 if sword else 0):
		var base:=40*step
		dst.fill_rect(Rect2i(base,40,40,20),Color.TRANSPARENT)
		for y in WALK[step].size():
			var pixels:String=WALK[step][y]
			for x in pixels.length():
				if pixels[x]!=".":dst.set_pixel(base+10+x,41+y,Color(colors[pixels[x]]))
	for row in 3:
		for step in 8:
			var key:Array=PROFILE[step] if row==2 else FRAMES[step]
			for y in key.size():
				var line:String=key[y]
				if row==1 and y>7:
					for patch in HEEL:line=line.replace(patch,HEEL[patch])
				for x in line.length():
					if line[x]!=".":
						dst.set_pixel((16+step)*40+10+x,row*20+2+y,Color(colors[line[x]]))
