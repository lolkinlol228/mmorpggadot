extends RefCounted
## Пиксельные ключи в ячейке 80 × 80, опора (40,54). Лево зеркалится в PlayerView.
## Пояс, шея, цельный рисунок руки, хват, направление клинка, вторая кисть, поза ног.
const Arm = preload("res://scripts/sword_arm.gd")
const SIDE := [
	[40,41,39,31,Arm.LIFT,43,38,62,41,44,39,0],
	[39,42,38,32,Arm.FOLD,45,35,60,22,43,40,1],
	[39,42,37,32,Arm.LOAD,48,30,44,11,43,38,1],
	[41,41,42,31,Arm.LEAD,52,31,60,13,40,38,2],
	[42,42,45,33,Arm.REACH,56,36,75,40,36,39,3],
	[42,42,45,34,Arm.FINISH,53,42,64,58,35,40,3],
	[41,42,43,33,Arm.DROP,49,43,58,60,36,40,2],
	[40,41,41,32,Arm.LOW,45,41,61,52,40,40,0],
]
const FRONT := [
	[40,41,41,31,Arm.OPEN,50,38,69,41,33,39,0],
	[41,42,42,32,Arm.BEND,52,33,67,21,35,38,1],
	[41,42,42,32,Arm.SET,53,29,57,10,35,37,1],
	[40,41,39,31,Arm.ACROSS,53,35,72,30,32,39,2],
	[39,42,39,33,Arm.TURN,44,43,44,61,31,39,3],
	[39,42,38,34,Arm.CROSS,35,42,18,52,30,38,3],
	[39,42,38,33,Arm.FOLD_IN,38,43,28,60,31,39,2],
	[40,41,39,32,Arm.RETURN,44,41,49,58,32,40,0],
]
const BACK := [
	[40,41,41,31,Arm.DRAW,52,33,71,21,33,40,0],
	[41,41,42,32,Arm.RAISE,53,30,72,17,35,39,1],
	[41,40,42,31,Arm.RAISE,53,28,69,12,35,38,1],
	[40,40,40,30,Arm.PEAK,51,26,58,6,32,39,2],
	[39,40,39,29,Arm.ARC,46,24,34,8,31,39,3],
	[39,41,38,30,Arm.FAR,31,32,12,26,33,40,3],
	[39,41,38,31,Arm.FAR,37,34,21,33,33,40,2],
	[40,41,39,31,Arm.EASE,43,33,42,21,32,40,0],
]
# Свободная рука, от плеча до локтя. Кисть задана в основном ключе.
const FREE := [
	[[36,33,33,36],[38,33,34,35],[38,33,34,34],[35,34,31,36],
	 [35,35,31,36],[34,35,30,35],[34,35,31,36],[34,34,31,37]],
	[[36,33,33,36],[38,33,34,35],[38,33,34,35],[35,32,31,35],
	 [35,32,31,35],[34,33,31,36],[34,33,31,37],[34,33,31,36]],
	[[41,33,45,35],[41,34,43,37],[40,34,43,35],[42,33,43,37],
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
