extends RefCounted
## Цельные позы от наплечника до пальцев. Первые два числа — центр кисти
## внутри рисунка. Рука перекрывает дальнюю часть рукояти.
## Цвета ткани, брони и кожи берутся у героя при сборке листа.

# Профиль. Пока кисть поднимается, локоть остаётся ниже наплечника.
const LIFT := [8,6,[
	".sss",
	"sAHAs",
	"sAMAs",
	"sAAAs",
	".sSSo..ooo",
	".oooosoLffo",
	".sCCCcoFffo",
	".sCCccsoFo",
	"..ossoo",
]]
const FOLD := [10,3,[
	".sss",
	"sAHAs....ooo",
	"sAMAs...oLffo",
	"sAAASs..oFffo",
	".sSSso.sCCFo",
	"..oooosCCco",
	"..sCCCCcco",
	"...sCCcco",
	"....osso",
]]
const LOAD := [10,1,[
	".........ooo",
	"........oLffo",
	"........oFffo",
	".sss....sCFo",
	"sAHAs..sCCco",
	"sAMMAs.sCCcs",
	"sAAASosCCcs",
	".sSSsoCCco",
	"..ooCCcco",
	"...oscco",
	"....ooo",
]]
# Профиль, замах: рука отведена назад на уровне груди, клинок смотрит назад-вверх
# за спину. Короткая рука не складывается у лица (Slynyrd 56: замах за плечо).
const COCK := [2,4,[
	"....sss",
	"...sAHAs",
	"...sAMAs",
	".ooosAAAs",
	"oLffosSSs",
	"oFffoCCcs",
	".oFoCCcs",
	"..ssccs",
	"...sss",
]]
const LEAD := [11,1,[
	"..........ooo",
	".sss.....oLffo",
	"sAHAs...soFffo",
	"sAMAAs.sCCcFo",
	"sAAASooCCcco",
	".sSSsoCCco",
	"..ooCCCco",
	"...oscco",
	"....ooo",
]]
const REACH := [12,4,[
	".sss",
	"sAHAs",
	"sAMMAs.sss.ooo",
	".sAAAsCCCsoLffo",
	".sSSsoCCCCoFffo",
	"..oooCCcccsFoo",
	".....osssso",
]]
const FINISH := [9,9,[
	".sss",
	"sAHAs",
	"sAMAs",
	"sAAASs",
	".sSSso",
	"..ooCCs",
	"...sCCcs",
	"....sCCcoo",
	".....osCLfo",
	"......oFffo",
	".......oFfo",
	"........oo",
]]
const DROP := [7,10,[
	".sss",
	"sAHAs",
	"sAMAs",
	"sAAAs",
	".sSSs",
	"..ooos",
	"..sCCcs",
	"...sCCcs",
	"....sCco",
	"....ooLfo",
	".....oFffo",
	"......oFfo",
	".......oo",
]]
const LOW := [6,9,[
	".sss",
	"sAHAs",
	"sAMAs",
	"sAAAs",
	".sSSs",
	".ooos",
	".sCCcs",
	"..sCcco",
	"...soLfo",
	"....oFffo",
	".....oFfo",
	"......oo",
]]

# Анфас. При проходе перед грудью видно наружную сторону предплечья.
const OPEN := [7,6,[
	".sss",
	"sHHMs",
	"sMMAAs",
	".sAASs",
	"..sSSsooo",
	"..sCCoLffo",
	"..sCCcFffo",
	"...sccsFo",
	"....soo",
]]
const BEND := [9,1,[
	".sss....ooo",
	"sHHMs..oLffo",
	"sMMAAs.oFffo",
	".sAASssCCFo",
	"..sSSoCCCco",
	"...sCCccco",
	"....ossoo",
]]
const SET := [9,1,[
	"........ooo",
	".......oLffo",
	".......oFffo",
	"..sss..sCFo",
	".sHHMs.CCco",
	"sMMAAsCCCco",
	".sAASsCCco",
	"..sSSocso",
	"....ooo",
]]
const ACROSS := [11,5,[
	".sss",
	"sHHMs",
	"sMMAAs",
	".sAASss...ooo",
	"..sSSCCCsoLffo",
	"...sCCCCccFffo",
	"....occscsoFo",
	".....ooo",
]]
const TURN := [3,10,[
	".sss",
	"sHHMs",
	"sMMAAs",
	".sAASs",
	"..sSSso",
	"..sCCCso",
	"...sCCco",
	"..sCCCco",
	"..sCCco",
	"..oLfo",
	".oFffo",
	"..oFfo",
	"...oo",
]]
const CROSS := [2,8,[
	"........sss",
	".......sHHMs",
	"......sAMMAs",
	"......sAASs",
	"......sSSso",
	"....ssCCCso",
	"...sCCCcco",
	".oLfCccco",
	"oFffosso",
	".oFfo",
	"..oo",
]]
const FOLD_IN := [2,10,[
	".......sss",
	"......sHHMs",
	"......sMAAs",
	"......sAASs",
	"......sSSso",
	".....sCCCso",
	".....sCCco",
	"....sCCcco",
	"...sCCcco",
	".oLfscso",
	"oFffo",
	".oFfo",
	"..oo",
]]
const RETURN := [2,10,[
	"..sss",
	".sHHMs",
	".sMMAAs",
	"..sAASs",
	"...sSSs",
	"...sCCcs",
	"...sCCco",
	"..sCCco",
	".oscco",
	".oLfo",
	".oFffo",
	"..oFo",
]]

# Спина. Дальние позы рисуются под торсом и головой.
const REST := [8,5,[
	".sss",
	"sAMMs",
	"sAAASs",
	".sAASs.oo",
	".sSSs.oLfo",
	"..sCCsCffo",
	"..oCAMcoo",
	"...sSco",
	"....oo",
]]
const DRAW := [8,2,[
	".sss...oo",
	"sAMMssoLfo",
	"sAAASsoffo",
	".sAASsAMo",
	"..sSSCCco",
	"...oScco",
	"....ooo",
]]
const RAISE := [9,1,[
	"........ooo",
	".......oLffo",
	".......oFfo",
	".......sACo",
	"..sss.sCMo",
	".sAMMsACco",
	"sAAASsCco",
	".sASSCso",
	"..ossoo",
]]
const PEAK := [8,1,[
	".......ooo",
	"......oLffo",
	"......oFfo",
	"......sACo",
	".....sCCo",
	"..sssAMco",
	".sAMMSco",
	"sAAASso",
	".sSso",
]]
const ARC := [5,1,[
	"....ooo",
	"...oLffo",
	"....oFfo",
	"....sCCs",
	"....sACo",
	"...sCMco",
	"..sSAco",
	".sAAso",
	"ssso",
]]
const FAR := [2,3,[
	".........sss",
	".oo....ssAAAss",
	"oLfoosAMAAASs",
	"offcCCCSSSss",
	".oFCCcssoo",
	"..oooo",
]]
const EASE := [5,2,[
	"....oo",
	".ssoLfo",
	"sAMoffo",
	"sASsCo",
	".sCMco",
	"..sco",
	"..oo",
]]
