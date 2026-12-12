extends RefCounted
## Боковое парирование. Два рисунка привязаны к хвату (48,34) и (48,33)
## на сетке 80×80. Рука и окраска редкости накладываются в сборщике героя.
const INK := {
	"x": Color("#26242a"), "s": Color("#48525b"), "m": Color("#84949c"),
	"l": Color("#bec8c5"), "h": Color("#eff0de"), "b": Color("#73462b"),
	"g": Color("#d3a567"), "d": Color("#47302a"),
}
const RAISE := [
	"..............x",
	".............xhx",
	".............xlx",
	"............xhms",
	"............xlmx",
	"...........xhms",
	"...........xlmx",
	"..........xhms",
	"..........xlmx",
	".........xhms",
	".........xlmx",
	"........xhms",
	"........xlmx",
	".......xhms",
	".......xlmx",
	"......xhms",
	"......xlmx",
	".....xhms",
	"..xx.xlmx",
	"..xgmsms",
	"...xsggmx",
	"....xdbsgx",
	"...xdbx.xx",
	"...xbx",
	"..xgx",
	"..xsx",
]
const BRACE := [
	"..........x",
	".........xhx",
	".........xlx",
	"........xhms",
	"........xlmx",
	"........xlmx",
	".......xhms",
	".......xlmx",
	".......xlmx",
	"......xhms",
	"......xlmx",
	"......xlmx",
	".....xhms",
	".....xlmx",
	".....xlmx",
	"....xhms",
	"....xlmx",
	"....xlmx",
	"...xhms",
	".xxxlmx",
	".xgmmsx",
	"..xsggmgx",
	"...xdbxxx",
	"...xbx",
	"..xdx",
	"..xgx",
	"..xsx",
]


static func side_sword(column: int) -> Image:
	var tile := Image.create(80, 80, false, Image.FORMAT_RGBA8)
	var rows := RAISE if column == 40 else BRACE
	var origin := Vector2i(45, 12) if column == 40 else Vector2i(45, 10)
	for y in rows.size():
		var line: String = rows[y]
		for x in line.length():
			if line[x] != ".":
				tile.set_pixelv(origin + Vector2i(x, y), INK[line[x]])
	return tile
