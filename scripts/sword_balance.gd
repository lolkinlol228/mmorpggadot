extends RefCounted
## Свободная рука. Пиксели заданы от верхнего левого угла каждой позы.
## Передняя кисть проходит поверх нагрудника, дальнюю перекрывает корпус.
const LOW := [
	"....sss",
	"...sMAMs",
	"..sAASSs",
	".sCSSss",
	".sCCcs",
	"sSCcs",
	"sCCSsooo",
	".sSCorllo",
	"..sssrbo",
	".....oo",
]
const GATHER := [
	"....sss",
	"...sMAMs",
	"..sAASSs",
	".sCSssooo",
	"sSCcsorllo",
	"sCCsSCrbo",
	"sCCACsso",
	".sccss",
	"..ss",
]
const FOLD := [
	"....sss",
	"...sMAMsooo",
	"..sAASsorllo",
	".scsssCCrbo",
	"sCCsCACsso",
	"sCCCcss",
	".sccs",
	"..ss",
]
const RELEASE := [
	".....sss",
	"....sMAMs",
	"...sAASSs",
	"..sCSSss",
	".sCCsooo",
	"sSCsorllo",
	"sCCCsrbo",
	".sccsso",
	"..ss",
]
const OPEN := [
	".......sss",
	"......sAMAs",
	"..oo.sCSSSs",
	".olboSCcss",
	"olrbSCcs",
	"oo.sccs",
	"....ss",
]
const TRAIL := [
	"........sss",
	".......sAMAs",
	"..ooo.sCSSSs",
	".olbbSCCcss",
	"olrSCCCcs",
	"oo.ssccs",
	".....ss",
]
const SINK := [
	"........sss",
	".......sAMAs",
	"......sCSSSs",
	"...sssCCcss",
	".ooSACccs",
	"olbScsss",
	"orbos",
	".oo",
]
const RESTORE := [
	"....sss",
	"...sMAMs",
	"..sAASSs",
	".sCSSss",
	".sCCcs",
	"sSCcs",
	"sCCSs",
	".sCSs",
	".olbo",
	".orbo",
	"..oo",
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
	"........sAASs",
	".......sASSss",
	"......sCCcss",
	"....ssCCcs",
	"...sSCCcs",
	".ooSCCss",
	"olbScs",
	"orrso",
	".oo",
]
const BACK_SINK := [
	".......sss",
	"......sAASs",
	".....sASSss",
	"....sCSSss",
	"...sCCcs",
	"...sCCs",
	"..sSCs",
	".olbso",
	"olrbo",
	".o.o",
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
	"..sSCcsoorbo",
	"...sSCcsCCs",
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
	"......sAASs",
	".....sASSss",
	"....sCCcss",
	"..ssCCcs",
	".oSCCcs",
	"olbcss",
	"orro",
	".oo",
]
const SIDE_END := [
	".........sss",
	"........sAASs",
	".......sASSss",
	"..oo..sCCcss",
	".olbssCCcs",
	"olrSCCCcs",
	"oo.sccss",
	"....ss",
]
const SIDE_DROP := [
	"........sss",
	".......sAASs",
	"......sASSss",
	".....sCCcss",
	"..ossCCcs",
	".olbsCcs",
	"orbrsss",
	".oo",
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
