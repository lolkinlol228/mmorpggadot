extends RefCounted
## Боевые позы на сетке 80 × 80. Вход, акцент, проход, выход.
## Последний рисунок первого удара начинает второй. Между ними
## держим нижнюю позицию, пока ноги продолжают текущий шаг.
const K=preload("res://scripts/sword_keys.gd")
const F=preload("res://scripts/sword_finish.gd")
const A=K.Arm
const B=K.Balance
# У других предметов фазы на ходу подбираются из одетого листа.
# Окончание действия переходит в переноску без возврата к бегу спиной.
static func carry(style:String,t:float,phase:int,base:int)->int:
	var pose=preload("res://scripts/native_pose.gd")
	match style:
		"chop":return [24,25,26,27,28,29][pose.key_at([42,65,24,54,65,90],t)]
		"stab":return 30+pose.key_at([18,21,18,31,29,43] if phase!=2 else [10,15,24,32,37,42],t)
		"bolt","shot":return 30+pose.key_at([23,26,29,39,45,58],t)
		"slash":return 23 if t>=1.0 else base
	return 0 if t>=1.0 else base

const START=70
const UP=78
const DOWN_MS=[20,45,18,38,22,26,33,38]
const UP_MS=[26,35,19,20,43,34,31,32]
const IMPACT_MS=[[30,44,24,58,47,37],[28,46,24,48,52,42],[39,48,35,32,45,41]]
# Плечо остаётся над поясом даже на полном выносе. Сгиб локтя
# отделён от края кирасы, край перчатки обхватывает рукоять.
const BENT=[9,5,[
	"..sss",".sAHAs",".sAMMAs",".sAAASo.ooo",
	"..sSSsoooLffo","..oCCssoFffo","..sCCCCCcFo","...sCcccco","....ossoo",
]]
const SWING=[12,5,[
	"..sss",".sAHAs",".sAMMAs",".sAAASso...ooo",
	"..sSSCCCsooLffo","...oCCCCCcoFffo","....ooccccsFo","......oooos",
]]
const LOW=[9,8,[
	".sss","sAHAs","sAMMAs","sAAASs",".sSSCo",".oCCCcs",
	"..oCCccsooo","...osCCcoLffo",".....ossoFffo","........oFo",
]]
const BACKHAND=[4,7,[
	"......sss",".....sHHMs","....sMAAAs","....sAAASs","...sCCCSso",
	"...oCCcso","...oLffo","...oFffo","....oFo",
]]
const WIND=[5,5,[
	"...sss","..sHHMs",".sMAAAs",".sAAASs","..sCoLffo","..oCoFffo","...soFoo",
]]
# Пауза между ударами. Манжета отделена от кисти тёмным краем.
const RELAX=[8,8,[
	".sss","sAHAs","sAMMAs","sAAASs",".sSSso",".oCCcs",
	".sCCccsooo","..sCCCcoLffo","...osccoFffo",".....oooFo",
]]
const REST_THREE_QUARTER=[7,5,[
	".sss","sAMMs","sAAASs",".sAASsooo",".sSSsoLffo",
	"..sCCsoffo","..sCCCcFo","...oscco","....ooo",
]]
const RISE_SIDE=[11,2,[
	"..........ooo",".........oLffo",".........oFffo",".sss....sCCFo",
	"sAHAs..sCCco","sAMMAsCCcco","sAAASsCCco",".sSSccco","..ossoo",
]]
# Профиль. Укороченный в проекции рукав виден на фоне кольчуги.
const CLOSE=[6,7,[
	"..sss",".sAHAs",".sAMMAs",".sAAASs","..sSSso",
	"..oCCooo","..sCoLffo","..sCoFffo","...ocoFo","....ooo",
]]
const GATHER_SIDE=[8,4,[
	".sss","sAHAs","sAMMAs.ooo","sAAASsoLffo",".sSSsoFffo",
	".oCCcsCCFo",".sCCCCCco","..scccco","...osso",
]]
const DRIVE_SIDE=[11,2,[
	".sss......ooo","sAHAs....oLffo","sAMMAs..soFffo","sAAASsssCCCFo",
	".sSSCCCCCcco","..oCCCCccco","...ossssoo",
]]
const EXTENDED=[13,4,[
	".sss","sHHAso","sAMMAsso....ooo","sAAASCCCssooLffo",
	".sSSsCCCCccoFffo","..oooscccccsoFo","......oooooo",
]]
const DRAW_IN=[9,5,[
	".sss","sAHAs","sAMMAs","sAAASo..ooo",".sSSCCsoLffo",
	"..oCCCcoFffo","...sCCcsoFo","....ossoo",
]]
const START_LOW=[
	[40,41,40,32,A.RETURN,44,41,53,58,B.RESTORE,[29,32],0],
	[40,41,40,31,RELAX,50,40,67,46,B.REAR_START,[30,31],0],
	[40,41,40,32,RELAX,45,40,60,52,B.SIDE_IN,[33,32],0],
]
const HIGH=[
	[40,41,40,32,REST_THREE_QUARTER,49,37,60,22,B.RESTORE,[29,32],0],
	[40,41,40,32,REST_THREE_QUARTER,50,37,64,24,B.REAR_START,[30,32],0],
	[40,41,40,32,CLOSE,44,39,55,24,B.SIDE_IN,[34,32],0],
]
# Открывающий удар. В профиль движение проходит перед лицом,
# в ракурсе со спины дальняя кисть уходит за плечо.
const OPEN=[
	[HIGH[0],
	 [41,41,42,31,A.SET,53,28,56,9,B.FOLD,[32,31],1],
	 [40,41,41,31,A.ACROSS,54,34,70,24,B.RELEASE,[30,31],2,0,[56,9,63,10,68,17,-6,5]],
	 [39,41,39,32,F.DRIVE,44,40,54,56,B.OPEN,[26,32],3,0,[70,24,76,40,67,51,-7,-2]],
	 [39,42,38,33,A.CROSS,35,41,19,51,B.TRAIL,[25,33],3,0,[54,56,40,62,26,58,1,-6]],
	 [39,42,38,33,BACKHAND,36,40,22,53,B.SINK,[26,33],3],
	 [40,41,39,32,A.FOLD_IN,40,42,36,61,B.RESTORE,[28,32],2],
	 START_LOW[0]],
	[HIGH[1],
	 [41,40,42,30,A.PEAK,52,26,59,8,B.REAR_LOAD,[29,30],1],
	 [40,40,40,30,A.ARC,46,24,40,6,B.REAR_TURN,[26,29],2,0,[59,8,53,5,48,5,0,6]],
	 [39,41,39,31,A.FAR,32,31,15,23,B.REAR_TRAIL,[24,31],3,0,[40,6,28,6,19,14,6,5]],
	 [39,41,38,32,A.FAR,32,33,15,34,B.REAR_SINK,[25,32],3,17],
	 [39,41,39,32,A.FAR,37,34,25,35,B.REAR_SETTLE,[27,32],2,12],
	 [40,41,40,32,A.EASE,44,34,49,23,B.REAR_RETURN,[29,32],0,11],
	 START_LOW[1]],
	[HIGH[2],
	 [39,42,38,33,GATHER_SIDE,44,37,49,18,B.SIDE_IN,[34,33],1],
	 [40,41,40,31,DRIVE_SIDE,49,34,61,19,B.SIDE_SWEEP,[32,32],2,0,[49,18,52,17,57,17,-2,4]],
	 [42,42,44,33,EXTENDED,55,37,74,40,B.SIDE_END,[30,33],3,0,[61,19,69,23,75,33,-6,1]],
	 [42,42,44,33,SWING,54,39,70,50,B.SIDE_DROP,[30,33],3,0,[74,40,74,43,73,47,-5,-2]],
	 [41,42,43,34,F.CHECK,52,41,63,57,B.SIDE_DROP,[31,34],3],
	 [41,41,42,33,LOW,49,41,61,56,B.SIDE_IN,[33,33],2],
	 START_LOW[2]],
]
const RETURN=[
	[START_LOW[0],
	 [40,42,40,33,BACKHAND,38,41,27,57,B.GATHER,[30,33],1],
	 [40,42,40,33,F.DRIVE,44,41,52,59,B.RELEASE,[29,33],2,0,[27,57,33,61,45,62,0,-6]],
	 [40,41,40,32,A.ACROSS,53,36,72,34,B.OPEN,[27,32],3,0,[52,59,65,54,72,44,-6,0]],
	 [41,41,41,31,A.BEND,53,32,66,18,B.TRAIL,[27,32],2,0,[72,34,73,28,71,22,-5,3]],
	 [41,41,42,30,A.SET,53,28,59,10,B.SINK,[28,31],1],
	 [41,41,42,31,A.RAISE,52,30,62,14,B.RESTORE,[30,31],1],
	 HIGH[0]],
	[START_LOW[1],
	 [40,42,40,33,A.REST,52,36,69,43,B.REAR_RAISE,[29,32],1],
	 [40,41,40,32,A.DRAW,53,35,72,31,B.REAR_LOAD,[29,32],2,0,[69,43,72,40,73,35,-5,0]],
	 [41,41,41,31,A.RAISE,54,29,66,14,B.REAR_TURN,[27,30],3,0,[72,31,74,24,71,18,-6,3]],
	 [41,40,41,30,A.PEAK,51,25,53,6,B.REAR_TRAIL,[26,30],3,0,[66,14,63,9,59,7,-3,5]],
	 [41,40,41,30,A.PEAK,50,26,52,7,B.REAR_SINK,[27,31],2],
	 [40,41,41,31,A.RAISE,52,29,62,13,B.REAR_RETURN,[29,31],1],
	 HIGH[1]],
	[START_LOW[2],
	 [39,42,38,33,RELAX,43,41,53,57,B.SIDE_IN,[32,33],1],
	 [40,42,40,33,F.CHECK,49,41,65,52,B.SIDE_TUCK,[39,32],2,0,[53,57,57,57,62,55,-4,-5]],
	 [41,41,43,32,SWING,53,36,72,31,B.SIDE_SWEEP,[32,32],3,0,[65,52,72,47,74,38,-6,0]],
	 [41,41,42,31,A.LEAD,52,31,63,15,B.SIDE_END,[30,32],3,0,[72,31,72,25,69,20,-5,4]],
	 [41,41,41,30,A.LEAD,51,30,58,12,B.SIDE_DROP,[31,31],2],
	 [40,41,41,32,DRAW_IN,47,38,58,21,B.SIDE_IN,[34,32],1],
	 HIGH[2]],
]
# Компактная амплитуда на ходу. Фаза контакта длится дольше прохода.
const END=[
	[[HIGH[0],[40,42,41,33,WIND,47,38,52,53,B.GATHER,[31,33],1,13],F.LUNGE[0][2],F.LUNGE[0][3],F.LUNGE[0][4],START_LOW[0]],
	 [HIGH[1],F.LUNGE[1][1],F.LUNGE[1][2],F.LUNGE[1][3],F.LUNGE[1][4],START_LOW[1]],
	 [HIGH[2],[39,42,38,33,F.COIL,41,39,60,33,B.SIDE_BEND,[39,33],1],
	  [40,41,41,32,BENT,47,37,66,34,B.SIDE_TUCK,[39,32],2],
	  [41,41,44,32,F.EXTEND,55,35,74,34,B.SIDE_END,[30,32],3],
	  [41,41,43,32,SWING,53,36,72,37,B.SIDE_DROP,[32,32],3],START_LOW[2]]],
	[[HIGH[0],F.RISING[0][1],RETURN[0][2],RETURN[0][3],F.RISING[0][4],HIGH[0]],
	 [HIGH[1],RETURN[1][1],RETURN[1][2],RETURN[1][3],F.RISING[1][4],HIGH[1]],
	 [HIGH[2],RETURN[2][1],RETURN[2][2],RETURN[2][3],RETURN[2][4],HIGH[2]]],
	[[HIGH[0],F.CRUSH[0][1],F.CRUSH[0][2],F.CRUSH[0][3],F.CRUSH[0][4],START_LOW[0]],
	 [HIGH[1],F.CRUSH[1][1],F.CRUSH[1][2],F.CRUSH[1][3],F.CRUSH[1][4],START_LOW[1]],
	 [HIGH[2],[39,41,38,30,A.FOLD,46,33,54,16,B.SIDE_IN,[32,31],1],
	  [39,41,37,31,RISE_SIDE,47,29,47,10,B.SIDE_IN,[31,32],1],
	  [41,42,43,33,SWING,53,38,70,47,B.SIDE_SWEEP,[32,33],3,0,[47,10,65,12,76,35,-8,1]],
	  [41,42,43,34,A.FINISH,51,43,56,62,B.SIDE_END,[30,33],3],START_LOW[2]]],
]
