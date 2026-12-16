extends RefCounted
## Пиксельные ключи в ячейке 80 × 80, опора (40,54). Лево зеркалится в PlayerView.
## Пояс, шея, цельный рисунок руки, хват, направление клинка, свободная рука и её начало, поза ног.
const Arm = preload("res://scripts/sword_arm.gd")
const Balance = preload("res://scripts/sword_balance.gd")
const SIDE := [
	[40,41,39,31,Arm.LIFT,43,38,58,52,Balance.SIDE_LOW,[39,31],0],
	[39,42,39,32,Arm.COCK,39,38,24,40,Balance.SIDE_TUCK,[38,33],1],
	[39,42,38,32,Arm.COCK,37,36,22,30,Balance.SIDE_TUCK,[38,33],1],
	[39,42,37,32,Arm.COCK,36,35,21,25,Balance.SIDE_TUCK,[38,33],1],
	[42,42,45,33,Arm.REACH,56,36,75,40,Balance.SIDE_SWEEP,[32,32],3],
	[42,42,45,34,Arm.FINISH,53,42,64,58,Balance.SIDE_END,[31,33],3],
	[41,42,43,33,Arm.DROP,49,43,58,60,Balance.SIDE_DROP,[31,33],2],
	[40,41,41,32,Arm.LOW,45,41,61,52,Balance.SIDE_IN,[34,32],0],
]
const FRONT := [
	[40,41,41,31,Arm.OPEN,50,38,69,41,Balance.LOW,[30,31],0],
	[41,42,42,32,Arm.BEND,52,33,67,21,Balance.GATHER,[32,32],1],
	[41,42,42,32,Arm.SET,53,29,57,10,Balance.FOLD,[32,32],1],
	[40,41,39,31,Arm.ACROSS,53,35,72,30,Balance.RELEASE,[29,31],2],
	[39,42,39,33,Arm.TURN,44,43,44,61,Balance.OPEN,[26,33],3],
	[39,42,38,34,Arm.CROSS,35,42,18,52,Balance.TRAIL,[25,33],3],
	[39,42,38,33,Arm.FOLD_IN,38,43,28,60,Balance.SINK,[25,33],2],
	[40,41,39,32,Arm.RETURN,44,41,49,58,Balance.RESTORE,[29,32],0],
]
const BACK := [
	[40,41,41,31,Arm.DRAW,52,33,71,21,Balance.REAR_START,[30,31],0],
	[41,41,42,32,Arm.RAISE,53,30,72,17,Balance.REAR_RAISE,[30,32],1],
	[41,40,42,31,Arm.RAISE,53,28,69,12,Balance.REAR_LOAD,[29,31],1],
	[40,40,40,30,Arm.PEAK,51,26,58,6,Balance.REAR_PEAK,[27,30],2],
	[39,40,39,29,Arm.ARC,46,24,34,8,Balance.REAR_TURN,[26,29],3],
	[39,41,38,30,Arm.FAR,31,32,12,26,Balance.REAR_TRAIL,[24,31],3],
	[39,41,38,31,Arm.FAR,37,34,21,33,Balance.REAR_SINK,[25,31],2],
	[40,41,39,31,Arm.EASE,43,33,42,21,Balance.REAR_SETTLE,[27,31],0],
]
# Оба перехода к стойке используют ту же систему поз, что и удар.
static func ready(dy:int=0)->Array:
	return [40,40+dy,40,31+dy,Arm.REST,52,34+dy,68,18+dy,Balance.REAR_REST,[30,31+dy],0]

static func rear_poses(elf:bool)->Array:
	var poses:=BACK.duplicate()
	if not elf:
		poses.insert(1,[41,41,41,32,Arm.BEND,53,32,72,20,Balance.REAR_GATHER,[30,32],1])
		poses.append([40,40,40,31,Arm.DRAW,49,33,61,18,Balance.REAR_RETURN,[29,31],0])
	return poses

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
