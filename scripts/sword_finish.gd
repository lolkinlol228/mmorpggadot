extends RefCounted
## Три концовки взмаха. В каждой строке шесть рисунков на сетке 80 px.
## Поза ног и положение свободной руки заданы вместе с поворотом корпуса.
const K=preload("res://scripts/sword_keys.gd")
const A=K.Arm
const B=K.Balance
const THRUST=0
const RISE=1
const HEAVY=2
const MOVES={
	"ККК":RISE,"ККД":THRUST,"ККЗ":RISE,"КДК":RISE,"КДД":THRUST,"КДЗ":THRUST,
	"ДКК":RISE,"ДКД":HEAVY,"ДКЗ":RISE,"ДДК":THRUST,"ДДД":HEAVY,"ДДЗ":HEAVY,
}
# Паузы на подготовке и после контакта отличаются. Сумма всегда 240 мс.
const TIMES=[
	[12,28,45,19,61,28,30,17],
	[12,27,42,20,24,51,46,18],
	[12,37,58,21,26,48,22,16],
]

# Профиль. Согнутый локоть у пояса, рука на уровне плеча и нижняя остановка.
const COIL=[7,6,[
	"...sss","..sAHAs",".sAMMAs","sCAAAss","sCcSsooo",
	"sCCcooLffo","sCCCcoFffo",".scccsFoo","..osso",
]]
const EXTEND=[13,3,[
	".sss","sAHAss......ooo","sAMMAsosssssoLffo","sAAASoCCCCCCoFffo",
	".sSSsoCcccccsFo","..ooosssssso",
]]
const CHECK=[10,8,[
	".sss","sAHAs","sAMAs","sAAASs",".sSSCo","..ooCCcs",
	"....sCCcsso",".....sCCoLffo","......osoFffo",".........oFo",
]]
# Анфас. При движении к зрителю предплечье закрывает часть локтя.
const CLOSE=[3,6,[
	"...sss","..sHHMs","..sMAAAs","..sAASs","..sSSCcs",
	"..oLffocs",".oFffoCs","..oFoss","...oo",
]]
const DRIVE=[3,8,[
	"....sss","...sHHMs","..sMAAAs","..sAASs",".sSSSso",
	".sCCCcs","sCCcccs","soLffos",".oFffo","..oFo",
]]
const OVER=[5,1,[
	"....ooo","...oLffo","...oFffo","...sCCFo","..sCCco",
	".sHHMco","sMAAAso","sAASso",".sss",
]]
# Со спины. Локоть виден справа даже при сильном сокращении клинка.
const UP=[4,1,[
	"...ooo","..oLffo","..oFffo","..sCCFo","..sCCcs",
	".sSCCcs",".sAAScs","sMAASso","sAASso",".sss",
]]
const OUT=[7,1,[
	"......ooo",".....oLffo","....ssFffo",".sssCCCFo",
	"sMAAAcco","sAAASso",".sSSs","..ss",
]]

# Поля как у SwordKeys. Дополнительно задаются проекция длины и дуга
# следа. Нулевая длина оставляет полную длину надетого клинка.
const LUNGE=[
	[K.FRONT[0],
	 [41,42,42,33,CLOSE,46,39,53,56,B.GATHER,[32,33],1,14],
	 [40,41,40,32,CLOSE,44,39,47,56,B.RELEASE,[30,32],2,12],
	 [39,42,38,34,DRIVE,40,42,39,62,B.TRAIL,[25,33],3,15],
	 [39,42,39,34,DRIVE,42,42,44,61,B.SINK,[26,33],3,14],
	 K.FRONT[7]],
	[K.BACK[0],
	 [41,41,42,33,A.REST,52,36,65,25,B.REAR_RAISE,[30,32],1,14],
	 [40,40,40,31,A.DRAW,51,32,58,17,B.REAR_PEAK,[27,30],2,12],
	 [39,40,38,29,UP,46,22,47,4,B.REAR_TRAIL,[24,31],3,15],
	 [39,40,39,30,OUT,49,27,55,11,B.REAR_SINK,[25,31],3,14],
	 K.BACK[0]],
	[K.SIDE[0],
	 [39,42,37,33,COIL,40,39,60,36,B.SIDE_UP,[38,34],1],
	 [41,41,41,32,A.LIFT,47,38,66,35,B.SIDE_TUCK,[39,32],2],
	 [42,42,46,33,EXTEND,57,36,76,35,B.SIDE_END,[31,33],3],
	 [42,42,44,33,A.REACH,54,36,73,38,B.SIDE_DROP,[31,33],3],
	 K.SIDE[7]],
]
const RISING=[
	[K.FRONT[7],
	 [41,42,41,34,A.FOLD_IN,39,44,30,60,B.GATHER,[31,33],1],
	 [40,42,40,34,A.TURN,43,44,54,60,B.RELEASE,[29,33],2,0,[29,61,34,65,48,66,0,-8]],
	 [39,41,39,32,A.ACROSS,53,36,71,31,B.TRAIL,[25,32],3,0,[54,60,65,54,74,44,-7,0]],
	 [39,41,39,31,A.SET,50,27,54,9,B.SINK,[26,31],2],
	 K.FRONT[1]],
	[K.BACK[0],
	 [41,42,42,33,A.REST,53,36,71,38,B.REAR_RAISE,[30,32],1],
	 [40,41,40,32,A.DRAW,54,34,72,26,B.REAR_LOAD,[29,31],2,0,[72,38,74,35,74,30,-7,0]],
	 [39,40,39,30,A.PEAK,50,26,59,8,B.REAR_TURN,[26,29],3,0,[72,26,72,19,67,12,-4,6]],
	 [39,40,38,29,UP,46,22,46,3,B.REAR_TRAIL,[24,31],3,18],
	 K.BACK[1]],
	[K.SIDE[7],
	 [39,42,37,34,A.DROP,43,44,48,63,B.SIDE_BEND,[38,34],1],
	 [40,42,41,34,CHECK,50,42,66,54,B.SIDE_TUCK,[39,33],2,0,[48,63,54,63,61,60,-3,-6]],
	 [42,42,45,33,A.REACH,56,36,74,31,B.SIDE_SWEEP,[32,32],3,0,[66,54,74,49,77,40,-7,0]],
	 [42,41,44,31,A.LEAD,54,31,61,13,B.SIDE_END,[31,32],3],
	 K.SIDE[1]],
]
const CRUSH=[
	[K.FRONT[1],
	 [41,41,42,30,OVER,50,26,52,7,B.FOLD,[32,31],1],
	 [40,41,40,31,A.BEND,52,31,69,23,B.RELEASE,[29,31],2,0,[52,7,58,9,65,14,-6,5]],
	 [39,42,38,34,DRIVE,42,42,46,61,B.OPEN,[26,33],3,0,[69,23,77,40,64,59,-8,-3]],
	 [39,42,38,34,A.TURN,42,44,42,63,B.TRAIL,[25,33],3],
	 K.FRONT[7]],
	[K.BACK[1],
	 [41,40,42,29,UP,48,22,47,3,B.REAR_LOAD,[29,31],1,18],
	 [40,40,40,30,A.PEAK,51,26,62,10,B.REAR_PEAK,[27,30],2,0,[47,4,52,4,58,6,-4,7]],
	 [39,41,38,32,OUT,51,31,69,23,B.REAR_TRAIL,[24,31],3,17,[62,10,67,13,69,17,-7,2]],
	 [39,42,38,34,A.DRAW,52,34,68,30,B.REAR_SINK,[25,31],3,14],
	 K.BACK[0]],
	[K.SIDE[1],
	 [39,41,37,30,A.LOAD,46,27,34,11,B.SIDE_UP,[39,33],1],
	 [40,41,41,31,A.LEAD,51,30,60,13,B.SIDE_TUCK,[39,32],2,0,[34,11,43,7,52,8,-2,7]],
	 [42,42,45,34,CHECK,54,41,69,54,B.SIDE_SWEEP,[32,32],3,0,[60,13,79,23,78,43,-8,0]],
	 [42,42,45,34,A.FINISH,53,43,57,62,B.SIDE_END,[31,33],3],
	 K.SIDE[7]],
]
const POSES=[LUNGE,RISING,CRUSH]

# Шаг внутри силуэта. Один ботинок остаётся на земле, второй перекатывается
# через носок. Сетка 20 px с началом (30, 42). Положение героя не меняется.
const TRANSFER=[
	[".....opPPopquvvq","....opPPpo.quvvq","....opPPo..quvvq","....opPPo..quvvq",
	 "....opPPo..quvvq","....oTTTo..qdddq","....oTKBTo.qdEDq",".....TKBTo.qdDDq",
	 ".....TKBTo.qdDdq",".....TBBTo.qdDDq","....oTBBTo.qdddq",".....oooo...qqq"],
	[".....opPPppuvq",".....pPPpoquvvq","....opPPo..quvvq","....opPpo..quvvq",
	 "....opppo..quvvq","....oTTTo..qdddq","....oKBTo..qdEDq","....oBBTo..qdDDq",
	 "....oTBTo..qdDdq","....oTTTo..qdddq",".....ooo....qqq"],
	["......quvvopPPo","......quvvvoPPPo","......quvvvqopPPo","......quvvvq.opPPo",
	 "......quvvq...pPPPo",".....qddddq...oTTTo",".....qdEDdq...oTKBTo",".....qdEDdq...oTKBTo",
	 ".....qdDDdq...oTBTo",".....qdDdq....oTBBTTo","......qdDdddqo.oooooo",".......qqqqqq"],
]
const PLANT=[
	["....opPPopquvvq","...opPPpo.quvvvq","...opPPo...quvvq","...pPPPo...quvvq",
	 "...opPPo...quvvq","...opppo...qdddq","...oTTTTo..qdEDq","...oTKBTo..qdEDq",
	 "....TKBTo..qdEDq","....TKBTo..qdDDq","....TBBTo.qdDDdq","...oTBBTTo..qqqq","....ooooo"],
	[".....opPPppuvq","....opPPpouuvvq","....pPPpo.quvvq","...opPppo..quvvq",
	 "...opppo...quvvq","...oTTTo...qdddq","...oKBTo...qdEDq","...oBBTo...qdDDq",
	 "...oTBTo...qdDdq","...oTTTo...qdddq","....ooo.....qqq"],
	[".......quvvopPPo",".......quvvvoPPPo","......quvvvqopPPPo","......quvvq..opPPPo",
	 ".....quvvq....opPPPo","....qdddvq.....oTTTTo","....qdEDdq.....oTKKBTo","....qdEDdq.....oTKBTo",
	 ".....qDDdq.....oTBTo","......qDDdq....oTBTo",".......qDDddqo.oTBBTTTo",".........qqqq..oooooooo"],
]
static func footing(move:int,row:int,key:int)->Array:
	if move==RISE:return []
	if key==2:return TRANSFER[row]
	if key in [3,4]:return PLANT[row]
	return []
