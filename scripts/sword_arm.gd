extends RefCounted
## Цельные позы от наплечника до пальцев. Первые два числа — центр кисти
## внутри рисунка. Рука перекрывает дальнюю часть рукояти.
## Цвета ткани, брони и кожи берутся у героя при сборке листа.

# Профиль. Пока кисть поднимается, локоть остаётся ниже наплечника.
const LIFT := [8,6,[
	".sss",
	"sHHMs",
	"sMAASs",
	"sAASss",
	".sSSs..oo",
	".oCcssoLfo",
	".sCAMCcfFo",
	".sSCCcooo",
	"..osso",
]]
const FOLD := [10,3,[
	".sss",
	"sHHMs....oo",
	"sMAAAs..oLfo",
	"sAASSss.offo",
	".sSSs..sCoF",
	"..sCcsCMcs",
	"..oCACCcs",
	"...sSCco",
	"....ooo",
]]
const LOAD := [10,1,[
	".........ooo",
	"........oLffo",
	"........oFfo",
	".ssss...sCCo",
	"sHHMMs..sMAo",
	"sMAAAs.sCAco",
	".sAASssCMco",
	"..sSCCAMco",
	"...osScco",
	"....oooo",
]]
const LEAD := [11,1,[
	"..........ofo",
	"..sss....oLffo",
	".sHHMMs..oFfo",
	"sMAAAAsoCCMo",
	"sAAASCsCMAo",
	".ssSSACcco",
	"...oSScco",
	"....oooo",
]]
const REACH := [12,4,[
	".ssss",
	"sHHMMs",
	"sMAAAAss...oo",
	".sAASsCAAsolffo",
	"..sSSSCCCMcfFo",
	"...osScccsooo",
	"......ooo",
]]
const FINISH := [9,9,[
	".ssss",
	"sHHMMs",
	"sMAAAs",
	"sAAASs",
	".sSSCs",
	"..sCAMs",
	"..sCCMAs",
	"...osCCCso",
	".....osCLfo",
	".......oFfo",
	"........oFo",
]]
const DROP := [7,10,[
	".sss",
	"sHHMs",
	"sMAAAs",
	"sAASs",
	".sSSs",
	"..sCCs",
	"..oCAMs",
	"...sCCco",
	"....osco",
	".....oLfo",
	".....oFffo",
	"......ooF",
]]
const LOW := [6,9,[
	".sss",
	"sHHMs",
	"sMAAs",
	"sAASs",
	".sSSs",
	".sCCs",
	".oMAcs",
	"..sCcco",
	"...ooLfo",
	"....oFffo",
	".....oFo",
]]

# Анфас. При проходе перед грудью видно наружную сторону предплечья.
const OPEN := [7,6,[
	".sss",
	"sHHMs",
	"sMAAAs",
	".sAASs",
	"..sSSsoo",
	"..sCCoLfo",
	"..oCMcfFo",
	"...sccoo",
	"....oo",
]]
const BEND := [9,1,[
	".sss....ofo",
	"sHHMs..oLffo",
	"sMAAAs.oFfo",
	".sAASs.CCo",
	"..sSSsAMco",
	"...sCCSco",
	"....osso",
]]
const SET := [9,1,[
	"........ooo",
	".......oLffo",
	".......oFfo",
	"...ss..sCCo",
	".sHHMs.CMco",
	"sMAAASsCCo",
	".sAASsCco",
	"..sssSso",
	".....oo",
]]
const ACROSS := [11,5,[
	".sss",
	"sHHMs",
	"sMAAAs",
	".sAASss...oo",
	"..sSSCCMsoLffo",
	"...sCCCAAcfFo",
	"....oSccssoo",
	".....ooo",
]]
const TURN := [3,10,[
	".sss",
	"sHHMs",
	"sMAAAs",
	".sAASs",
	"..sSSCs",
	"...sCCs",
	"...sMCo",
	"..sACco",
	"..sCco",
	"..oLfo",
	".oFffo",
	"..oFo",
]]
const CROSS := [2,8,[
	"........sss",
	".......sHHMs",
	"......sAMMAs",
	"......sAASs",
	"......sSSs",
	"....ssACCso",
	"...sMCCSco",
	".ofLCccco",
	"oFffosso",
	".oFo",
]]
const FOLD_IN := [2,10,[
	".......sss",
	"......sHHMs",
	"......sMAAs",
	"......sAASs",
	"......sSSs",
	"......sCco",
	".....sACco",
	"....sMCco",
	"...sCcco",
	".oLfsoo",
	"oFffo",
	".oFo",
]]
const RETURN := [2,10,[
	"..sss",
	".sHHMs",
	".sMAAAs",
	"..sAASs",
	"...sSSs",
	"....sCCs",
	"...sMACo",
	"..sCCco",
	"..scco",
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
