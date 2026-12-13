extends RefCounted
## Свободная рука. Пиксели заданы от верхнего левого угла каждой позы.
## Передняя кисть проходит поверх нагрудника, дальнюю перекрывает корпус.
const LOW := [
	"....sss",
	"...sHHAs",
	"..sHMAAs",
	".sMAASs",
	".sSSss",
	".sCCcs",
	".sCccooo",
	"..sCoFffo",
	"...soLfo",
	".....fo",
]
const GATHER := [
	"....sss",
	"...sHHAs",
	"..sHMAAs",
	".sMAASooo",
	".sSSsoLffo",
	"sCCcooFffo",
	"sCCCCcFoo",
	".scccss",
	"..sss",
]
const FOLD := [
	"....sss",
	"...sHHAsooo",
	"..sHMAAoLffo",
	".sMAAScoFffo",
	"sSSsCCccFoo",
	"sCCCCcss",
	".sccss",
	"..ss",
]
const RELEASE := [
	".....sss",
	"....sHHAs",
	"...sHMAAs",
	"..sMAASss",
	".sSSsooo",
	"sCCcoLffo",
	"sCCCcFffo",
	".sccsoFo",
	"..ss",
]
const OPEN := [
	".......sss",
	"......sHHAs",
	"..ooo.sHMAAs",
	".oLffoMAASs",
	"oFffoCSSss",
	".oFCCCcs",
	"...sccs",
	"....ss",
]
const TRAIL := [
	"........sss",
	".......sHHAs",
	"..ooo.sHMAAs",
	".oLffoMAASs",
	"oFffoCSSss",
	".oFCCCcs",
	"...sccs",
	"....ss",
]
const SINK := [
	"........sss",
	".......sHHAs",
	"......sHMAAs",
	"....ssMAASs",
	"..ooCCSSss",
	".oLfCCCcs",
	"oFffoccs",
	".oFos",
	"..o",
]
const RESTORE := [
	"....sss",
	"...sHHAs",
	"..sHMAAs",
	".sMAASs",
	".sSSss",
	"sCCcs",
	"sCCcs",
	"sCCcs",
	".oFfo",
	".oLffo",
	"..ofo",
]

# Со спины ближний локоть остаётся виден, когда ладонь уходит за грудь.
const BACK_LOW := [
	"....sss",
	"...sAASs",
	"..sASSss",
	".sCSSss",
	".sCCcs",
	"sSCcs",
	"sCCSs",
	".sCCs",
	"..olbo",
	"..orbo",
	"...oo",
]
const BACK_BEND := [
	".....sss",
	"....sAASs",
	"...sASSss",
	"..sCSSss",
	".sCCcsooo",
	"sSCcsorllo",
	"sCCSCCrbo",
	".scccsso",
	"..sss",
]
const BACK_LIFT := [
	"......sss",
	".....sAASs",
	"...ssASSss",
	"..sCCSSss",
	".sCCcsorr",
	"sSCCCScoo",
	".scccss",
	"..sss",
]
const BACK_TURN := [
	"......sss",
	".....sAASs",
	"...ssASSss",
	"..sCCSSss",
	".sCCcss",
	"sSCcs",
	"sCCSs",
	".sCSo",
	".olbo",
	"..orbo",
	"...oo",
]
const BACK_TRAIL := [
	".........sss",
	"........sAMAs",
	".......sAASss",
	"......sCSSss",
	"....ssCCCcs",
	"...sSCCCcs",
	".ooSCCCcs",
	"olbbscss",
	"olrro",
	".oo",
]
const BACK_SINK := [
	".......sss",
	"......sAMAs",
	".....sAASss",
	"....sCSSss",
	"...sCCCcs",
	"..sSCCcs",
	"..sCCcs",
	".olbss",
	"olrbo",
	".ooo",
]

# Профиль. Дальняя кисть показывается под локтем, затем за поясом.
const SIDE_LOW := [
	".sss",
	"sAASs",
	"sASSss",
	".sCCcs",
	"..sCCs",
	"..sCSsoo",
	"...sCorlo",
	"....ssrbo",
	"......oo",
]
const SIDE_BEND := [
	".sss",
	"sAASs",
	"sASSs",
	".sCCcs",
	"..sCCss",
	"..sSCscsooo",
	"...sSCCorllo",
	"....sCCCrbo",
	".....scss",
	"......ss",
]
const SIDE_UP := [
	".sss",
	"sAASs",
	"sASSs",
	".sCCcs...ooo",
	"..sCCcs.orllo",
	"..sSCcsoolbo",
	"...sSCcsCCro",
	"....sCCCCs",
	".....sccs",
	"......ss",
]
const SIDE_TUCK := [
	".sss",
	"sAASs",
	"sASSs",
	"sCCcs",
	".sCCsoo",
	".sCSorbo",
	"..sCCro",
	"...sss",
]
const SIDE_SWEEP := [
	".......sss",
	"......sAMAs",
	".....sAASss",
	"...ssCCcss",
	"..sCCCccs",
	".oSCCcss",
	"olbrsss",
	"olbo",
	".oo",
]
const SIDE_END := [
	".........sss",
	"........sAMAs",
	".......sAASss",
	"..ooo.sCCcsss",
	".olbrsCCccs",
	"olrbCCCCcs",
	".ooscccss",
	"....sss",
]
const SIDE_DROP := [
	"........sss",
	".......sAMAs",
	"......sAASss",
	"....ssCCcss",
	"..ooCCCccs",
	".olbCCCcs",
	"olrbscs",
	".ooos",
]
const SIDE_IN := [
	".....sss",
	"....sAASs",
	"...sASSss",
	"..sCSSss",
	"..sCCcs",
	".sCCcs",
	".sSCs",
	"olbos",
	"orbo",
	".oo",
]
