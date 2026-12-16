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
	"......sHMAAs",
	".....sMAASs",
	"....sSSss",
	"....sCCcs",
	"...sCCcs",
	"...sCCcs",
	"...oFfo",
	"...oLffo",
	"....ofo",
]
const TRAIL := [
	"........sss",
	".......sHHAs",
	".......sHMAAs",
	"......sMAASs",
	".....sSSss",
	".....sCCcs",
	"....sCCcs",
	"....sCCcs",
	"....oFfo",
	"....oLffo",
	".....ofo",
]
const SINK := [
	"........sss",
	".......sHHAs",
	".......sHMAAs",
	"......sMAASs",
	".....sSSss",
	".....sCCcs",
	".....sCCcs",
	"....sCCcs",
	"....oFfo",
	"....oLffo",
	".....ofo",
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

# Спина на малом листе 48 px.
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
	".sCCcs",
	"..sCCsoo",
	"..sSCorbo",
	"...sCClbo",
	"....ssoo",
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
	".....sCCcs",
	"....sCCcs",
	"....sCCcs",
	"...oSCcs",
	"..olbrs",
	"..olbo",
	"...oo",
]
const SIDE_END := [
	".........sss",
	"........sAMAs",
	".......sAASss",
	"......sCCcss",
	"......sCCcs",
	".....sCCcs",
	"....oSCcs",
	"...olbrs",
	"...olbo",
	"....oo",
]
const SIDE_DROP := [
	"........sss",
	".......sAMAs",
	"......sAASss",
	"......sCCcs",
	"......sCCcs",
	".....sCCcs",
	".....oCcs",
	"....olbrs",
	"....olbo",
	".....oo",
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

# Спина на листе 80 px. Отдельные позы от наплечника до кисти.
# Кромка наплечника перекрывает край спины. Локоть выходит за силуэт,
# оставляя место для кисти при повороте корпуса.

const REAR_REST := [
	"...ssss",
	"..sMMASs",
	".sMAAASs",
	".sASSss",
	"sCCcss",
	"sCcccs",
	"sCcccs",
	"sSSScs",
	".sooos",
	".orllo",
	".srbos",
	".sssss",
]

const REAR_START := [
	"....sss",
	"...sMMAss",
	"..sMAAASs",
	".sAASss",
	"sCCcss",
	"sCcccs",
	"sCcccs",
	"sSSScs",
	".sooos",
	".orllo",
	".srbos",
	".sssss",
]

const REAR_GATHER := [
	".....sss",
	"....sMMAs",
	"...sMAAASs",
	"..sAASsss",
	".sCCcss",
	"sCcccss",
	"sCcSSso",
	"sccSooo",
	".sorllo",
	"..srbos",
	"..ssss",
]

const REAR_RAISE := [
	".....ssss",
	"....sMMAAs",
	"...sMAAASs",
	"..sAASsss",
	".sCCcss",
	"sCcccss",
	"sCcSSooo",
	"sccSorllo",
	".sscsrbo",
	"...ssss",
]

const REAR_LOAD := [
	".....ssss",
	"....sMMAAs",
	"...sMAAASs",
	"..sAASsss",
	".sCCcss",
	".sCccsooo",
	"sCccSSorllo",
	"sccSSsrbo",
	".ssccsss",
	"...sss",
]

const REAR_PEAK := [
	"......sss",
	".....sMMAs",
	"....sMAAASs",
	"..ssAASss",
	".sCCcsss",
	"sCccssooo",
	"sCccSSorllo",
	".scSSsrbo",
	"..sccsss",
	"...sss",
]

const REAR_TURN := [
	"......sss",
	".....sMMAs",
	"....sMAAASs",
	"...sAASss",
	".ssCCcss",
	"sCcccss",
	"sCcccs",
	"sSSScs",
	".sooos",
	".orllo",
	".srbos",
	"..sss",
]

const REAR_TRAIL := [
	".........sss",
	"........sMMAs",
	".......sMAASs",
	"......ssAASs",
	".....sCCcsss",
	"...ssCccccs",
	".ssCCccccs",
	".sSSSccss",
	".orllo",
	".srbos",
	".sssss",
]

const REAR_SINK := [
	".......sss",
	"......sMMAs",
	".....sMAASs",
	"....ssAASss",
	"...sCCCcss",
	"..sCccccs",
	".sCCcccss",
	"sSSSccss",
	".sooos",
	".orllo",
	".srbos",
	"..sss",
]

const REAR_SETTLE := [
	"......sss",
	".....sMMAs",
	"....sMAAASs",
	"...sAASss",
	"..sCCcss",
	".sCcccs",
	".sCcccs",
	"sSSScs",
	".sooos",
	".orllo",
	".srbos",
	".sssss",
]

const REAR_RETURN := [
	".....sss",
	"....sMMAs",
	"...sMAAASs",
	"..sAASss",
	".sCCcss",
	"sCcccs",
	"sCcccs",
	"sSSScs",
	".sooos",
	".orllo",
	".srbos",
	".sssss",
]
