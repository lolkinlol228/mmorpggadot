extends RefCounted
## Пиксельные ключи в ячейке 80 × 80, опора (40,54). Лево зеркалится в PlayerView.
## Пояс, шея, плечо, локоть, хват, кончик, вторая кисть, поза ног.
const SIDE := [
	[40,41,39,31,38,33,39,38,44,36,64,32,45,39,0],
	[39,42,38,32,36,34,41,36,45,33,57,15,43,40,1],
	[39,41,38,31,37,33,42,34,46,30,47,8,41,39,1],
	[40,41,41,31,41,33,46,32,50,30,60,11,40,38,2],
	[42,42,44,33,45,34,50,36,55,36,76,42,36,39,3],
	[42,42,45,34,47,35,51,38,54,42,67,55,35,40,3],
	[41,42,43,33,45,35,48,39,50,43,61,57,36,40,2],
	[40,41,41,32,42,34,43,39,46,42,60,55,40,40,0],
]
const FRONT := [
	[40,41,41,31,46,33,49,37,51,36,71,36,33,39,0],
	[41,42,42,32,46,33,51,35,52,31,65,13,35,38,1],
	[41,41,42,31,46,32,51,33,52,28,59,7,35,37,1],
	[40,41,40,31,45,33,50,34,53,36,72,31,32,39,2],
	[39,42,39,33,43,35,45,39,44,43,38,60,31,39,3],
	[39,42,38,34,41,36,38,40,34,42,15,51,30,38,3],
	[39,42,38,33,42,35,40,40,36,43,23,57,31,39,2],
	[40,41,39,32,44,34,45,39,43,42,47,58,32,40,0],
]
const BACK := [
	[40,41,41,31,46,33,50,36,52,33,71,21,33,40,0],
	[41,41,42,32,46,34,51,34,53,30,72,17,35,39,1],
	[41,40,42,31,46,32,51,32,53,28,69,12,35,38,1],
	[40,40,40,30,45,31,49,30,51,26,58,6,32,39,2],
	[39,40,39,29,43,30,47,28,46,24,34,8,31,39,3],
	[39,41,38,30,41,31,36,31,31,32,12,26,33,40,3],
	[39,41,38,31,42,32,38,34,34,35,19,35,33,40,2],
	[40,41,39,31,44,33,47,36,47,32,57,25,32,40,0],
]
# Свободная рука, от плеча до локтя. Кисть задана в основном ключе.
const FREE := [
	[[36,33,33,36],[38,33,34,35],[38,33,34,34],[35,34,31,36],
	 [35,35,31,36],[34,35,30,35],[34,35,31,36],[34,34,31,37]],
	[[36,33,33,36],[38,33,34,35],[38,33,34,35],[35,32,31,35],
	 [35,32,31,35],[34,33,31,36],[34,33,31,37],[34,33,31,36]],
	[[41,33,45,35],[41,34,43,37],[41,33,43,36],[42,33,43,37],
	 [42,34,38,36],[42,35,38,37],[41,35,37,37],[40,34,38,38]],
]

# Носок заднего ботинка и передняя подошва остаются на земле.
const PROFILE := [
	["......quvvopPPo","......quvvvpPPPo","......quvvvoPPPo","......quvvvopPPPo","......quvvvqopPPPo","......qddddq.oTTTo","......qdEDdq.TKBTo","......qdEDdq.TKBTo","......qdDDdq.TKBTo","......qdDdq..TBTo","......qdDDddqoTBBTTo","......qqqqqqqooooooo"],
	[".....quvvopPPo",".....quvvvpPPPo",".....quvvvopPPPo","......quvvqopPPPo","......quvvvqopPPPo","......qddddq.oTTTo","......qdEDdq.TKBTo","......qdEDdq.TKBTo","......qdDDdq.TKBTo","......qdDdq..TBTo","......qdDDddqoTBBTTo","......qqqqqqqooooooo"],
	["......quvvopPPo","......quvvvoPPPo","......quvvvqopPPo","......quvvvq.opPPo","......quvvq..opPPo",".....qddddq..oTTTo",".....qdEDdq..TKBTo",".....qdEDdq..TKBTo",".....qdDDq...TKBTo",".....qdDdq...TBTo","......qdDdddqoTBBTTo",".......qqqqqqooooooo"],
	[".......quvvopPPo",".......quvvvoPPPo",".......quvvvqopPPo","......quvvvq..pPPPo",".....quvvvq...pPPPo","....qdddvq...oTTTTo","....qdEDdq...TKKBTo","....qdEDdq...TKBTo",".....qDDdq...TKBTo","......qDDdq..TBTo",".......qDDddqoTBBTTo",".........qqqqooooooo"],
]
const FACE_ON := [
	[".....opPPoppquvvq",".....pPPPo..uvvvq",".....pPPPo..uvvvq",".....pPPPo..uvvvq",".....opPPo..quvvq",".....oTTTo..qdddq",".....TKBTo..dEDdq",".....TKBTo..dEDdq",".....TKBTo..dEDdq",".....TBBTo..dDDdq","....oTBBTo.qdDDdq",".....oooo...qqqq"],
	["......opPPoppquvvq","......pPPPo..uvvvq","......pPPPo..uvvvq",".....opPPo...uvvvq",".....opPPo..quvvq",".....oTTTo..qdddq",".....TKBTo..dEDdq",".....TKBTo..dEDdq",".....TKBTo..dEDdq",".....TBBTo..dDDdq","....oTBBTo.qdDDdq",".....oooo...qqqq"],
	[".....opPPoppquvvq","....opPPpo..uvvvq","....opPPo...uvvvq","....pPPPo...quvvq","....opPPo...quvvq","....oTTTo...qdddq","....oTKBTo..dEDdq",".....TKBTo..dEDdq",".....TKBTo..dEDdq",".....TBBTo..dDDdq","....oTBBTo.qdDDdq",".....oooo...qqqq"],
	["....opPPopquvvq","...opPPpo.quvvvq","...opPPo...quvvq","...pPPPo...quvvq","...opPPo...quvvq","...oTTTTo..qdddq","....TKBTo..qdEDq","....oTKBTo..dEDdq",".....TKBTo..dEDdq",".....TBBTo..dDDdq","....oTBBTo.qdDDdq",".....oooo...qqqq"],
]
# Вид со спины. Обе пятки сохраняют опору при переносе веса.
# На высоте пояса бёдра сходятся под ним. Сгиб читается над манжетами.
const REAR := [
	[
		"......opPPpuuvq",
		".....opPPpquvvvq",
		".....opPPo.quvvq",
		"....opPPpo.quvvq",
		"....opPPo..quvvq",
		"....opppo..qdddq",
		"....oTTTo..qdEDq",
		"....oKBTo..qdDDq",
		"....oBBTo..qdDdq",
		"....oTBTo..qdddq",
		"....oTTTo...qqq",
		".....ooo",
	],
	[
		"......opPPpppuvq",
		"......pPPpouuvvq",
		".....opPPo.quvvq",
		".....opPPo.quvvq",
		"....opPPo..quvvq",
		"....opppo..qdddq",
		"....oTTTo..qdEDq",
		"....oKBTo..qdDDq",
		"....oBBTo..qdDdq",
		"....oTBTo..qdddq",
		"....oTTTo...qqq",
		".....ooo",
	],
	[
		".....opPPpppuvq",
		".....pPPpoquvvq",
		"....opPPo..quvvq",
		"....pPPpo..quvvq",
		"....opPpo..quvvq",
		"....opppo..qdddq",
		"....oTTTo..qdEDq",
		"....oKBTo..qdDDq",
		"....oBBTo..qdDdq",
		"....oTBTo..qdddq",
		"....oTTTo...qqq",
		".....ooo",
	],
	[
		".....opPPppuvq",
		".....pPPpouuvvq",
		"....pPPpo.quvvq",
		"....pPPpo..quvvq",
		"....opPpo..quvvq",
		"....opppo..qdddq",
		"....oTTTo..qdEDq",
		"....oKBTo..qdDDq",
		"....oBBTo..qdDdq",
		"....oTBTo..qdddq",
		"....oTTTo...qqq",
		".....ooo",
	],
]
