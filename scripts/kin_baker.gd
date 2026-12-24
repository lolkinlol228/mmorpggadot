extends RefCounted
## Герои в новом стиле. Слои хранят материал и тон, а цвета кожи, волос и редкости
## подставляются здесь. Рисунки собирает art/kin/bake.py.
## Лист 42 столбца для сумки, меню и портрета; полный набор с ударами на ходу в мете "kin".

const DIR := "res://assets/custom/kin/"
const CELL := 64
const BASE := 42
const RACES := ["human", "elf", "dwarf", "orc", "undead", "felin", "goblin"]
const BOWS := ["bow", "moon_bow"]
const ARTS := {"body": ["armor", "jerkin", "robe"], "feet": ["boots"], "head": ["helm", "hood", "dawn_crown", "mirror_visor"], "offhand": ["shield"],
	"weapon": ["sword", "abyss_blade", "acid_blade", "axe", "dagger", "shadow_fang", "hammer", "bell_hammer", "mountain_hammer",
		"wand", "dawn_scepter", "staff", "soul_lantern", "choir_fork", "bow", "moon_bow"]}
const CLOSED := ["helm", "mirror_visor"]     # под глухим шлемом волос не видно
const SLOTS := ["", "body", "feet", "head", "weapon", "offhand"]
const Old := preload("res://scripts/native_human_baker.gd")
const TINTED := ["steel", "iron"]
const TRAIL_ALPHA := [235, 200, 120, 120, 120]

static var enabled := true        # старые тесты сверяют прежний сборщик, он ещё нужен другим расам
static var data := {}
static var _layers := {}
static var _cache := {}


static func _load() -> void:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string(DIR + "kin.json"))


static func _layer(race: String, name: String) -> Image:
	var path := "%s%s/%s.png" % [DIR, race, name]
	if not _layers.has(path):
		var img: Image = null
		if ResourceLoader.exists(path):
			img = (load(path) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
		_layers[path] = img
	return _layers[path]


## Чей рисунок: свой, если он есть, иначе основы.
static func art_of(item, slot: String) -> String:
	var base := str(item.get("base", "")) if item is Dictionary else ""
	return base if base in ARTS[slot] else Old.art(item)


static func supported(equip: Dictionary, look: Dictionary) -> bool:
	if not enabled or not look.get("race", "human") in RACES:
		return false
	for slot in ARTS:
		if equip.get(slot) is Dictionary and not art_of(equip[slot], slot) in ARTS[slot]:
			return false
	return true


## [слой, за телом ли] снизу вверх, тремя стопками: спина, ноги, верх.
static func stacks(equip: Dictionary, look: Dictionary) -> Array:
	var art := {}
	for slot in ARTS:
		art[slot] = art_of(equip.get(slot), slot)
	var body: String = art.body if art.body != "" else "base"
	var bow: String = "-bow" if art.weapon in BOWS else ""
	var arms := "arms-%s-%s%s" % [body, look.sex, bow]
	var weapon: String = "weapon-" + art.weapon if art.weapon != "" else ""
	var shield := "shield" if art.offhand != "" else ""
	var locks: String = "locks-" + look.hair if not art.head in CLOSED else ""
	var open: bool = look.race != "felin" or not art.head in CLOSED + ["hood"]      # кошачьи уши прячутся под капюшоном
	var ears: String = "ears-" + look.sex if look.race in ["elf", "orc", "felin", "goblin"] and open else ""
	var tail := "tail" if look.race == "felin" else ""
	return [
		[[weapon, true], [shield, true], [locks, true], [tail, true], [arms, true], ["fists" + bow, true]],
		[["legs-" + look.sex, false], ["boots" if art.feet != "" else "", false]],
		[["torso-%s-%s" % [body, look.sex], false], ["head", false], ["marks-" + look.marks, false], ["eyes-" + look.sex, false],
			["scarf", false], ["beard-" + look.beard, false], ["hair-" + look.hair if not art.head in CLOSED + ["hood"] else "", false],
			["hat-" + art.head if art.head != "" else "", false], [ears, false], [tail, false], [locks, false], [arms, false], [shield, false], [weapon, false],
			["fists" + bow, false]]]


static func bake(equip: Dictionary, look: Dictionary) -> Texture2D:
	var job := draft(equip, look)
	return _cache[job.key] if _cache.has(job.key) else finish(job, tint(job))


## Непокрашенные стопки слоёв и таблица цветов. Читает картинки, поэтому только из главного потока.
static func draft(equip: Dictionary, look: Dictionary) -> Dictionary:
	_load()
	var grades := [0]
	for i in range(1, SLOTS.size()):
		grades.append(Old.rarity(equip.get(SLOTS[i])))
	var plan := stacks(equip, look)
	var job := {"key": str([plan, grades, look]), "race": look.race, "stacks": []}
	if _cache.has(job.key):
		return job
	job.lut = colors(look, grades)
	var size := Vector2i(CELL * int(data.columns), CELL * 3)
	for stack in plan:
		var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		for part in stack:
			var src: Image = _layer(look.race, part[0]) if part[0] != "" else null
			if src != null:
				img.blend_rect(src, Rect2i(Vector2i(0, size.y if part[1] else 0), size), Vector2i.ZERO)
		job.stacks.append(img)
	return job


## Самая долгая часть. Текстур не трогает: её можно отдать другому потоку.
static func tint(job: Dictionary) -> Array:
	return job.stacks.map(func(img): return paint(img, job.lut))


static func finish(job: Dictionary, sheets: Array) -> Texture2D:
	if _cache.has(job.key):
		return _cache[job.key]
	var flat := Image.create(CELL * BASE, CELL * 3, false, Image.FORMAT_RGBA8)
	for img in sheets:
		flat.blend_rect(img, Rect2i(0, 0, CELL * BASE, CELL * 3), Vector2i.ZERO)
	var texture := ImageTexture.create_from_image(flat)
	texture.set_meta("kin", preload("res://scripts/kin_motion.gd").new(sheets, data.grips[job.race], int(data.shoulders[job.race])))
	if _cache.size() >= 40:
		_cache.erase(_cache.keys()[0])
	_cache[job.key] = texture
	return texture


static func _rgba(c: Color) -> int:
	return c.r8 | c.g8 << 8 | c.b8 << 16 | c.a8 << 24


static func _signed(v: int) -> int:
	return v - 0x100000000 if v >= 0x80000000 else v


static func _tones(ramp: Array) -> Array:
	var c := []
	for v in ramp:
		c.append(Color8(int(v[0]), int(v[1]), int(v[2])))
	var ink := Color8(int(data.ink[0]), int(data.ink[1]), int(data.ink[2]))
	return [c[0], c[1], c[2], c[3].lerp(ink, 0.12), c[3].lerp(ink, 0.45)]


## Код пикселя слоя -> готовый цвет.
static func colors(look: Dictionary, grades: Array) -> Dictionary:
	var lut := {}
	var fur := "fur" if look.race == "felin" else "skin"
	for slot in SLOTS.size():
		var grade: int = grades[slot]
		var accent: Color = Old.ACCENTS[grade]
		for r in data.roles.size():
			var role: String = data.roles[r]
			var tones: Array
			match role:
				"skin": tones = _tones(data[fur][look.skin])
				"hair": tones = _tones(data.hair[look.hair_color])
				"iris": tones = [0, 0, 0, 0, 0].map(func(_i): return Color(data.eyes[look.eyes]))
				_: tones = _tones(data.ramps[role])
			if grade > 0 and role == "trim":
				tones = [accent.lightened(0.2), accent.darkened(0.08), accent.darkened(0.35), accent.darkened(0.68), accent.darkened(0.76)]
			elif grade > 0 and role in TINTED:
				for i in 5:
					tones[i] = tones[i].lerp(accent.darkened([0.0, 0.1, 0.35, 0.65, 0.7][i]), 0.2 if grade < 6 else 0.5)
			for t in 5:
				var c: Color = tones[t]
				if role == "trail":
					if grade > 0:
						c = c.lerp(accent, 0.35)
					c.a8 = TRAIL_ALPHA[t]
				lut[_signed((r + 1) | (t * 40) << 8 | (slot * 40) << 16 | 0xff << 24)] = _signed(_rgba(c))
	return lut


static func paint(img: Image, lut: Dictionary) -> Image:
	var px := img.get_data().to_int32_array()
	for i in px.size():
		var v := px[i]
		if v != 0:
			px[i] = lut.get(v, 0)
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, px.to_byte_array())
