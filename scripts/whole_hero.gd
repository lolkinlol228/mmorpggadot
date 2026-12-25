extends "res://scripts/kin_motion.gd"
## Целый герой: каждый кадр нарисован сразу с бронёй и мечом, голова ставится по выбору в редакторе. Для удара на бегу есть те же кадры без ног и отдельно ноги.
## shortcut: только мужчина-человек в латах, с мечом, молотом или без оружия; молот со щитом (дар «Хватка титана») рисует прежний герой; остальным героям листы рисуются после одобрения.

const DIR := "res://assets/custom/whole/human_m_armor_"
const HAMMERS := ["hammer", "bell_hammer", "mountain_hammer"]
const HEADS := "res://assets/custom/whole/human_m_heads"
const W := 80
const H := 64
const FEET := Vector2(-32, -52)
const FALL := 0.84              # сколько секунд падает
const OWN := 1000                # свои столбцы идут отдельно от общих номеров поз
# общий номер позы (начало, сколько) -> [набор, с какого кадра]
const POSES := [[0, 2, "idle", 0], [2, 8, "run", 0], [10, 8, "run", 0], [18, 6, "К", 0], [24, 6, "Д", 0], [30, 6, "ККД", 0], [36, 2, "idle", 0],
	[38, 2, "hurt", 0], [40, 2, "block", 0], [42, 6, "КК", 0], [48, 6, "ККД", 0], [54, 6, "КК", 0], [60, 6, "Д", 0],
	[66, 6, "cast", 0], [72, 6, "roar", 0], [78, 6, "slam", 0], [84, 2, "ККЗ", 1]]
# без оружия те же номера - работа инструментом
const WORK := {24: "overhead", 30: "stab", 36: "rod"}

static var _files := {}
static var _cache := {}

var art: Texture2D
var data := {}


static func wrap(tex: Texture2D, equip: Dictionary, look: Dictionary) -> Texture2D:
	var Bake = load("res://scripts/kin_baker.gd")
	var weapon: String = Bake.art_of(equip.get("weapon"), "weapon")
	var head: String = Bake.art_of(equip.get("head"), "head")
	if look.get("race") != "human" or look.get("sex") != "m" or not (weapon in ["", "sword"] or weapon in HAMMERS and not equip.get("offhand") is Dictionary) or Bake.art_of(equip.get("body"), "body") != "armor" or not head in ["", "helm"]:
		return tex
	var name := (weapon if weapon != "" else "bare") + ("_shield" if equip.get("offhand") is Dictionary else "")
	var grades := {}
	for slot in ["body", "weapon", "offhand", "head"]:
		grades[slot] = Bake.Old.rarity(equip.get(slot))
	var key := str([name, head, grades, look])
	if _cache.has(key):
		return _cache[key]
	var file := _open(name)
	var sheet := _paint(file.art, file.paint, look, grades, Bake)
	_place_heads(sheet, file.data.heads, _head(look, head != "", grades.head, Bake))
	sheet.blend_rect(_paint(file.over, file.paint_over, look, grades, Bake), Rect2i(Vector2i.ZERO, sheet.get_size()), Vector2i.ZERO)
	var old = tex.get_meta("kin")
	var kin = new()
	kin.art = ImageTexture.create_from_image(sheet)
	kin.data = file.data
	kin.grips = old.grips
	kin.lower = 0
	# общий лист для портрета, куклы в сумке, тени и шлейфа рывка: стойка, бег и работа
	var flat := tex.get_image()
	for row in 3:
		for col in range(18) + range(24, 38):
			flat.blit_rect(sheet, Rect2i(kin.own(col) * W, row * H + 6, CELL, H - 6), Vector2i(col * CELL, row * CELL))
	var out := ImageTexture.create_from_image(flat)
	out.set_meta("kin", kin)
	if _cache.size() >= 12:
		_cache.erase(_cache.keys()[0])
	_cache[key] = out
	return out


static func _picture(path: String) -> Image:
	var img: Image = (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


static func _open(name: String) -> Dictionary:
	if not _files.has(name):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + name + ".json"))
		_files[name] = {"data": d, "art": _picture(DIR + name + ".png"), "over": _picture(DIR + name + "_over.png"), "paint": _unpack(d.paint), "paint_over": _unpack(d.paint_over)}
	return _files[name]


## Какие пиксели красить: в файле лежат разности соседних номеров.
static func _unpack(groups: Dictionary) -> Dictionary:
	var out := {}
	for g in groups:
		var list := Marshalls.base64_to_raw(groups[g][1]).decompress(int(groups[g][0]) * 4, FileAccess.COMPRESSION_DEFLATE).to_int32_array()
		for i in range(1, list.size()):
			list[i] += list[i - 1]
		out[g] = list
	return out


static func _tones(ramp: Array, Bake) -> Array:
	return Bake._tones(ramp).slice(0, 4)


static func _accent(c: Color, grade: int, Bake) -> Color:
	return c.lerp(Bake.Old.ACCENTS[grade], 0.2 if grade < 6 else 0.5)


## Кожа рук по редактору, сталь и отделка по редкости вещи.
static func _paint(src: Image, groups: Dictionary, look: Dictionary, grades: Dictionary, Bake) -> Image:
	var px := src.get_data().to_int32_array()
	var skin := _tones(Bake.data.skin[look.skin], Bake)
	for i in 4:
		var c: int = Bake._signed(Bake._rgba(skin[i]))
		for at in groups.get("ZCQL"[i], []):
			px[at] = c
	for pair in [["body", "body", false], ["weapon", "weapon", false], ["shield", "offhand", false], ["wtrim", "weapon", true], ["strim", "offhand", true]]:
		var grade: int = grades[pair[1]]
		if grade == 0:
			continue
		var made := {}
		for at in groups.get(pair[0], []):
			var v := px[at]
			if not made.has(v):
				var was := Color8(v & 255, v >> 8 & 255, v >> 16 & 255)
				made[v] = Bake._signed(Bake._rgba(Bake.Old.ACCENTS[grade].darkened(0.6 * (1.0 - was.get_luminance())) if pair[2] else _accent(was, grade, Bake)))
			px[at] = made[v]
	return Image.create_from_data(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8, px.to_byte_array())


## Столбец голов этого героя: лицо, отметина, борода, причёска или шлем.
static func _head(look: Dictionary, helm: bool, grade: int, Bake) -> Image:
	if not _files.has("heads"):
		_files.heads = {"art": _picture(HEADS + ".png"), "data": JSON.parse_string(FileAccess.get_file_as_string(HEADS + ".json"))}
	var info: Dictionary = _files.heads.data
	var size := Vector2i(int(info.size[0]), _files.heads.art.get_height())
	var parts: Array = ["face", "helm", "helm_marks_" + look.marks, "helm_beard_" + look.beard] if helm else ["bald" if look.hair == "bald" else "face", "marks_" + look.marks, "beard_" + look.beard, "hair_" + look.hair]
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for part in parts:
		var at: int = info.layers.find(part)
		if at >= 0:
			out.blend_rect(_files.heads.art, Rect2i(at * size.x, 0, size.x, size.y), Vector2i.ZERO)
	var lut := {}
	var skin := _tones(Bake.data.skin[look.skin], Bake)
	var hair := _tones(Bake.data.hair[look.hair_color], Bake)
	for i in 4:
		lut[_code(info.letters["ZCQL"[i]])] = skin[i]
		lut[_code(info.letters["HBDE"[i]])] = hair[i]
	lut[_code(info.letters.d)] = hair[3]
	if grade > 0:
		for l in "FJG":
			lut[_code(info.letters[l])] = _accent(Color8(int(info.letters[l][0]), int(info.letters[l][1]), int(info.letters[l][2])), grade, Bake)
		lut[_code(info.letters.b)] = Bake.Old.ACCENTS[grade].darkened(0.15)
	var pupil := _code(info.letters.r)
	for x in size.x:
		var above := 0
		for y in size.y:
			var c := out.get_pixel(x, y)
			var v := c.to_rgba32()
			if lut.has(v):
				out.set_pixel(x, y, lut[v])
			elif v == pupil and above == pupil and look.eyes != "brown":      # зрачок сверху, цвет глаз под ним
				out.set_pixel(x, y, Color(Bake.data.eyes[look.eyes]))
			above = v
	return out


static func _code(c: Array) -> int:
	return Color8(int(c[0]), int(c[1]), int(c[2])).to_rgba32()


static func _place_heads(sheet: Image, heads: Array, head: Image) -> void:
	var size := Vector2i(int(_files.heads.data.size[0]), int(_files.heads.data.size[1]))
	var other: Image = head.duplicate()
	other.flip_x()
	for row in heads.size():
		for col in heads[row].size():
			var e: Array = heads[row][col]
			if e.is_empty():
				continue
			var line := 9 if int(e[0]) > 2 else int(e[0]) * 3
			if e.size() == 5:
				sheet.blend_rect(other if int(e[3]) else head, Rect2i(0, (line + (int(e[4]) if line < 9 else 0)) * size.y, size.x, size.y).intersection(Rect2i(Vector2i.ZERO, head.get_size())), Vector2i(col * W + int(e[1]), row * H + int(e[2])))
				continue
			for i in e[1].size():                    # голова падающего повёрнута: каждый пиксель знает своё место
				var c := head.get_pixel(int(e[2][i]) % size.x, line * size.y + int(e[2][i]) / size.x)
				if c.a > 0.0:
					sheet.set_pixel(col * W + int(e[1][i]) % W, row * H + int(e[1][i]) / W, c)


func own(col: int) -> int:
	if col >= OWN:
		return col - OWN
	for p in POSES:
		if col >= p[0] and col < p[0] + p[1]:
			var name: String = WORK[p[0]] if data.clips.has("rod") and WORK.has(p[0]) else (data.get("thrust", p[2]) if p[2] == "ККД" else p[2])
			return int(data.clips[name].at) + int(p[3]) + col - int(p[0])
	return 0


func grip(row: int, col: int) -> Vector2:
	for from in WORK:
		var g: Array = data.grips.get("%s:%d" % [WORK[from], col - from], [])
		if not g.is_empty():
			return Vector2(g[0], g[1])
	return super(row, col)


## Кадр короткого движения вне ударов: блок и отбитый удар.
func moment(name: String, progress: float) -> int:
	var clip: Dictionary = data.clips[name]
	return OWN + int(clip.at) + Pose.key_at(clip.ms[0], progress)


## Падение: последняя поза остаётся лежать.
func fallen(view: Node2D, seconds: float, row: int, flip: bool) -> void:
	var clip: Dictionary = data.clips.fall
	draw(view, OWN + int(clip.at) + Pose.key_at(clip.ms[row], seconds / FALL), row, flip)
	view.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


## Удар серии code (К, КД, ДДД…): тот же вид, что у движений умений.
func plan(code: String, row: int, dir: Vector2) -> Dictionary:
	var name := code if data.clips.has(code) else ("Д" if code.ends_with("Д") else ("КК" if code.length() == 2 else "К"))
	var clip: Dictionary = data.clips[name]
	var ms: Array = clip.ms[row]
	var act := {"name": name, "cols": range(OWN + int(clip.at), OWN + int(clip.at) + ms.size()), "ms": ms, "hit": int(clip.hit), "dir": dir, "len": 0.0, "contact": 0.0}
	for i in ms.size():
		if i < act.hit:
			act.contact += ms[i] * 0.001
		act.len += ms[i] * 0.001
	return act


## Ноги всегда смотрят туда же, куда корпус: боком под прямым торсом они шагали вширь.
func stride(view: Node2D, col: int, row: int, flip: bool, step: int, _travel: int, _left: bool) -> void:
	draw(view, col, row, flip, step, row, flip)


func draw(view: Node2D, col: int, row: int, flip: bool, step := -1, travel := 0, left := false) -> void:
	var at := own(col)
	var rect := Rect2(FEET, Vector2(W, H))
	if step < 2:
		view.draw_set_transform(shift, 0, Vector2(-1 if flip else 1, 1))
		view.draw_texture_rect_region(art, rect, Rect2(at * W, row * H, W, H))
		return
	var i := (step - 2) % 8
	view.draw_set_transform(shift, 0, Vector2(-1 if travel == 2 and left else 1, 1))
	view.draw_texture_rect_region(art, rect, Rect2((int(data.columns) + i) * W, travel * H, W, H))
	# кадры бега уже качаются сами, ударам качание даёт шаг
	var bob: float = 0.0 if col < 18 else float(data.bob[i % 4])
	view.draw_set_transform(shift + Vector2(0, bob), 0, Vector2(-1 if flip else 1, 1))
	view.draw_texture_rect_region(art, rect, Rect2(at * W, (3 + row) * H, W, H))
