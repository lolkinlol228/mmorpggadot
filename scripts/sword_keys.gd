extends RefCounted
## Пиксельные ключи в ячейке 80 × 80, опора (40,54). Лево зеркалится в PlayerView.
## Пояс, шея, плечо, локоть, хват, кончик, вторая кисть, поза ног.
const SIDE := [
	[40,41,39,31,39,33,40,38,45,37,67,32,44,40,0],
	[39,41,38,31,38,33,42,36,47,31,48,8,44,40,1],
	[40,40,40,30,40,32,45,34,49,29,60,9,38,40,1],
	[41,41,43,31,43,33,48,34,53,34,76,30,35,39,2],
	[42,42,45,33,45,35,50,37,54,39,73,51,34,39,3],
	[42,42,45,33,45,35,49,39,52,42,66,56,34,40,3],
	[41,42,43,32,43,34,46,39,48,42,60,56,36,41,2],
	[40,41,41,31,41,33,42,38,44,41,59,53,43,40,0],
]
const FRONT := [
	[40,41,41,31,46,33,48,37,51,36,71,31,33,39,0],
	[41,41,42,31,46,32,50,34,52,30,63,11,35,38,1],
	[41,40,41,30,46,32,51,34,54,33,75,23,34,39,1],
	[40,41,40,32,45,34,48,38,50,41,69,51,32,39,2],
	[39,42,38,33,43,35,44,40,40,43,31,61,31,39,3],
	[39,42,38,33,42,35,39,39,34,41,13,47,31,37,3],
	[39,42,38,32,43,34,40,39,36,42,21,54,31,38,2],
	[40,41,39,31,44,33,42,38,42,41,47,57,33,39,0],
]
const BACK := [
	[40,40,40,31,45,32,49,35,52,31,62,11,33,40,0],
	[41,41,41,32,46,33,51,32,50,27,39,8,34,41,1],
	[41,40,41,30,46,31,50,30,50,25,50,4,33,40,1],
	[40,40,39,29,45,31,49,29,51,24,60,4,32,39,2],
	[39,40,39,29,44,31,49,29,54,28,75,19,31,38,3],
	[39,41,39,30,44,32,49,32,54,33,76,39,31,39,3],
	[39,41,39,31,44,33,49,36,54,36,75,40,32,40,2],
	[40,41,40,31,45,33,49,37,53,35,74,28,33,40,0],
]

# Верх голени отмечен манжетой. Задняя пятка отрывается от земли, носок остаётся на месте.
const PROFILE := [
	["......quvvopPPo",".....quvvvpPPPo",".....quvvvopPPo","....quvvvqopPPo","....quvvq.opPPo","...qddddq..oTTTo","...qdEDdq..TKBTo","..qdEDdq...TKBTo","..qdDDdq...TKBTo","..qdDdq....TBTo","..qdDDddq..oTBBTTo","..qqqqqqq..ooooooo"],
	[".....quvvopPPPo","....quvvvopPPPo","....quvvqopPPPo","....quvvq.pPPPo","....quvvq.opPPo","...qddddq.oTTTo","...qdEDdq.TKBTo","..qdEDdq..TKBTo","..qdDDdq..TKBTo","..qdDdq....TBTo","..qdDDddq..oTBBTTo","..qqqqqqq..ooooooo"],
	["......quvvvopPPo",".....quvvvq.pPPPo",".....quvvq..opPPPo","....quvvq....pPPPo","...quvvq.....pPPPo","...qdddq.....oTTTo","..qdEDdq.....TKBTo","..qdDDq......TKBTo","..qdDdq......TKBTo","...qDDq......TBTo","...qdDddq....oTBBTTo","....qqqqq....ooooooo"],
	[".......quvvvopPPo","......quvvvq.pPPPo",".....quvvvq...pPPPo","....quvvvq....opPPPo","...quvvvq......pPPPo","..qdddvq......oTTTTo","..qdEDdq......TKKBTo",".qdEDdq.......TKBTo",".qdDdq........TKBTo","..qDDq.......oTBTo","...qDDdq.....oTBBTTo","....qqqq.....ooooooo"],
]
const FACE_ON := [
	[".....opPPoppquvvq",".....pPPPo..uvvvq",".....pPPPo..uvvvq",".....pPPPo..uvvvq",".....opPPo..quvvq",".....oTTTo..qdddq",".....TKBTo..dEDdq",".....TKBTo..dEDdq",".....TKBTo..dEDdq",".....TBBTo..dDDdq","....oTBBTo.qdDDdq",".....oooo...qqqq"],
	["......opPPoppquvvq","......pPPPo..uvvvq","......pPPPo..uvvvq","......opPPo..uvvvq",".......pPPo..quvvq","......oTTTo..qdddq","......TKBTo..dEDdq",".....oTKBTo..dEDdq",".....oTBBo...dEDdq",".....oTBTo...dDDdq","....oTBBTo..qdDDdq",".....oooo...qqqqq"],
	[".....opPPoppquvvq","....opPPPo..uvvvq","...opPPPo...uvvvq","...pPPPo....quvvq","...opPPo....quvvq","...oTTTo....qdddq","...TKBTo....qdEDdq","...TKBTo.....dEDdq","...TKBTo.....dDDdq","..oTBBo......qdDq",".oTBBTo......qdDDdq","..oooo.......qqqqq"],
	["....opPPopquvvq","...opPPPo.quvvvq","..opPPPo...quvvq","..pPPPo.....quvvq","..opPPo.....quvvq","...oTTTo.....qdddq","...TKBTo.....qdEDdq","...TKBTo......dEDdq","..oTKBTo......dDDdq","..oTBBo.......qdDq",".oTBBTo.......qDDdq","..oooo.........qqq"],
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
