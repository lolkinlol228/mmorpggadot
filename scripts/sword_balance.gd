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

# Со спины локоть остаётся виден, когда ладонь уходит за корпус.
# Тёмный рукав (c), полоса манжеты (SSS) и кулак как в _rear_idle_arm.
const BACK_LOW := [
	"....ssss",
	"...sAASs",
	"..ssASSs",
	".sSsSSss",
	"scccccss",
	"scccSs",
	"sccccs",
	"sSSScs",
	".soooss",
	".orllos",
	"..rbos",
	"..sss",
]
const BACK_BEND := [
	".....ssss",
	"....sAASs",
	"...ssASSs",
	"..sSsSSss",
	".sccccss",
	"scccSsoo",
	"scccSorll",
	".sccSSrbo",
	"..ssccso",
	"...sss",
]
const BACK_LIFT := [
	"......ssss",
	".....sAASs",
	"....ssASSs",
	"...sSsSSss",
	"..scccsss",
	".sccsooo",
	"scccSorll",
	".sccSSrbo",
	"..ssccss",
	"....ss",
]
const BACK_TURN := [
	"......ssss",
	".....sAASs",
	"....ssASSs",
	"...sSsSSss",
	"..sccccss",
	".scccSss",
	"sccccss",
	"sSSScs",
	".sooos",
	".orllo",
	"..rbo",
	"..ss",
]
const BACK_TRAIL := [
	".........ssss",
	"........sAASs",
	".......ssASSs",
	"......ssSSss",
	".....sScccss",
	"....scccccss",
	"..sssccccss",
	".sSSScccss",
	"sorlloss",
	".srbos",
	".sssss",
]
const BACK_SINK := [
	".......ssss",
	"......sAASs",
	".....ssASSs",
	"....sSsSSss",
	"...sccccss",
	"..sccccss",
	"..sccccs",
	".sSSScs",
	".soooss",
	".orllos",
	".srbos",
	"..ssss",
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
