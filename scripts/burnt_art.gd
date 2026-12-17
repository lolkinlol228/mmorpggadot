extends RefCounted
## Рисунки Сгоревшего квартала, которые нужны сразу в нескольких местах: знаки над дверьми и живой огонь.

const PAL := {"k": Color("221b22"), "g": Color("e8b657"), "y": Color("ffe08c"), "b": Color("7fb3d8"), "w": Color("e8efe9"), "n": Color("6fa45a"), "r": Color("b8623c"), "s": Color("a9b0bb")}
# порядок как у SIGNS в burnt_quarter.gd: подкова, ключ, рыба, колос, подсолнух, колокольчик
const SIGNS := [
	["ss.....ss", "ss.....ss", "sw.....ws", "ss.....ss", "ss.....ss", "ssw...wss", ".sss.sss.", "..sssss..", "........."],
	["..ggg....", ".gg.gg...", ".g...g...", ".gg.gg...", "..ggg....", "...g.....", "...ggg...", "...g.....", "...ggg..."],
	[".........", "...bbb..b", "..bbbbbbb", ".bkbbwbbb", "bbbbbwbb.", ".bbbbwbbb", "..bbbbbbb", "...bbb..b", "........."],
	["....y....", "...yyy...", ".y.gyg.y.", ".yygygyy.", "..ggygg..", ".yygygyy.", "..ggygg..", "....n....", "....n...."],
	["..y.y.y..", ".yyyyyyy.", "yyrrrrryy", ".yrrkrry.", "yyrkrkryy", ".yrrkrry.", "yyrrrrryy", ".yyyyyyy.", "..y.y.y.."],
	["....g....", "...ggg...", "..gyygg..", "..gyggg..", "..gyggg..", ".ggygggg.", ".ggggggg.", "ggggggggg", "....w...."]]
static var _signs := []


## Деревянная дощечка 15×15 со знаком дома.
static func sign_texture(i: int) -> Texture2D:
	if _signs.is_empty():
		for rows in SIGNS:
			var img := Image.create(15, 15, false, Image.FORMAT_RGBA8)
			img.fill(Color("1c161c"))
			img.fill_rect(Rect2i(1, 1, 13, 13), Color("8a6742"))
			img.fill_rect(Rect2i(2, 2, 11, 11), Color("3c2d2c"))
			for y in 9:
				for x in 9:
					if rows[y][x] != ".":
						img.set_pixel(x + 3, y + 3, PAL[rows[y][x]])
			_signs.append(ImageTexture.create_from_image(img))
	return _signs[i]


## Язычки пламени в круге радиуса r. Рисует на переданном узле.
static func flames(on: CanvasItem, at: Vector2, r: float, t: float, alpha := 1.0) -> void:
	var count := clampi(int(r / 2.6), 3, 13)
	var spots := []
	for i in count:
		spots.append(Vector2.from_angle(i * 2.4) * r * sqrt((i + 0.4) / count) * Vector2(0.86, 0.78))
	spots.sort_custom(func(a, b): return a.y < b.y)
	for i in count:
		var p: Vector2 = (at + spots[i]).round()
		var beat := sin(t * 9.0 + i * 1.9)
		var h := roundf(6.0 + r * 0.12 + 2.5 * beat)
		on.draw_rect(Rect2(p + Vector2(-3, -2), Vector2(6, 3)), Color(0.73, 0.24, 0.13, alpha))
		on.draw_rect(Rect2(p + Vector2(-2, -h * 0.7), Vector2(4, h * 0.7)), Color(0.91, 0.42, 0.17, alpha))
		on.draw_rect(Rect2(p + Vector2(-1 + signf(beat), -h), Vector2(2, h * 0.5)), Color(0.91, 0.42, 0.17, alpha))
		on.draw_rect(Rect2(p + Vector2(-1, -h * 0.45), Vector2(2, h * 0.45)), Color(1.0, 0.86, 0.48, alpha))
