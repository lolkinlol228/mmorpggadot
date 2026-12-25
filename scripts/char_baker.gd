extends RefCounted
## Собирает героя из новых слоёв art/redesign/production: раса + тело + надетые вещи.
## Все слои нарисованы по одному скелету, поэтому броня «сидит» на теле в каждом кадре.
## Раса меняет голову (уши, клыки, глаза), добавляет бороду / кошачьи уши / хвост и рост:
## верх тела сдвигается вниз (дварф — ниже) или вверх (эльф — выше).
## Столбцы: 0–1 стойка, 2–9 ходьба, 10–17 бег, 18–23 рубящий, 24–29 сверху,
## 30–35 укол, 36–37 работа, 38–39 урон, 40–41 блок. Строки: вниз, вверх, вправо.

const CompactSlash := preload("res://scripts/compact_slash.gd")
const NativeElf := preload("res://scripts/native_elf_baker.gd")
const NativeHuman := preload("res://scripts/native_human_baker.gd")
const Kin := preload("res://scripts/kin_baker.gd")
const DIR := "res://assets/custom/char_v2/"
const SLOT_FOR_LAYER := {"torso": "body", "arms_front": "body", "arms_back": "body", "skirt": "body",
	"feet": "feet", "headgear": "head", "hat": "head", "weapon": "weapon", "weapon_back": "weapon"}
const DEFAULT_LOOK := {"race": "human", "sex": "m", "skin": "light", "hair": "short", "hair_color": "brown",
	"eyes": "brown", "beard": "none", "marks": "none"}
const EYES := {"brown": Color8(110, 70, 42), "blue": Color8(70, 124, 214), "green": Color8(72, 156, 84),
	"grey": Color8(132, 142, 156), "amber": Color8(214, 150, 40), "violet": Color8(150, 92, 214),
	"red": Color8(214, 52, 40), "yellow": Color8(232, 206, 58), "cyan": Color8(110, 230, 255)}
const SEX_SHARED := ["hair_", "beard_", "ears_", "tail_", "marks_"]   # эти листы общие для обоих полов
const LOWER := ["legs", "feet"]                 # всё остальное — «верх», его сдвигает рост расы
const FACE_LAYERS := ["head","headgear","hair_back","beard","marks","ears","hat"]
const CELL := 48
const FRAMES := 42
const SHEET_SIZE := Vector2i(CELL * FRAMES, CELL * 3)
const RACE_NAMES := {"human": "человек", "elf": "эльф", "dwarf": "дварф", "orc": "орк",
	"undead": "нежить", "felin": "кошколюд", "goblin": "гоблин"}

static var meta := {}
static var _imgs := {}
static var _cache := {}


static func _load_meta() -> void:
	if meta.is_empty():
		meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "char.json"))


static func _img(name: String) -> Image:
	if not _imgs.has(name):
		var path := DIR + name + ".png"
		var img: Image = null
		if ResourceLoader.exists(path):
			img = (load(path) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
		_imgs[name] = img
	return _imgs[name]


static func _layer_source(layer: String, equip: Dictionary, look: Dictionary) -> String:
	var slot: String = SLOT_FOR_LAYER.get(layer, "")
	var it = equip.get(slot) if slot != "" else null
	var items = Engine.get_main_loop().root.get_node_or_null("Items")
	var art := ""
	if it is Dictionary:
		art = str(it.base)
		if not meta.gear.has(art) and items != null:
			art = str(items.BASES.get(art, {}).get("art", art))
	if it is Dictionary and meta.gear.has(art) and layer in meta.gear[art]:
		var r := 5 if art in ["dawn_crown", "abyss_blade"] else int(it.rarity)
		return "%s_%s_%s_r%d" % [look.sex, art, layer, r]
	var head = equip.get("head")
	var covered: bool = head is Dictionary and head.base in ["helm", "hood"]
	match layer:
		"head":
			return "%s_head_%s_%s" % [look.sex, look.race, look.skin]
		"hands", "hands_back":
			return "%s_%s_%s" % [look.sex, layer, look.skin]
		"marks":
			return "marks_" + look.marks if look.marks != "none" else ""
		"headgear":
			return "hair_%s_%s" % [look.hair, look.hair_color]
		"hair_back":                                  # пряди за плечами; под шлемом их нет
			var full: bool = head is Dictionary and head.base == "helm"
			return "" if full else "hairb_%s_%s" % [look.hair, look.hair_color]
		"beard":
			return "beard_%s_%s" % [look.beard, look.hair_color] if look.beard != "none" else ""
		"ears":
			return "ears_" + look.hair_color if look.race == "felin" and not covered else ""
		"tail":
			return "tail_" + look.hair_color if look.race == "felin" else ""
		"skirt", "hat", "weapon", "weapon_back":
			return ""
	return "%s_body_%s" % [look.sex, layer]


## Что доступно расе: kind = "tones", "hair", "beards", "marks" или "eyes" (первое — по умолчанию).
static func options(race: String, kind: String) -> Array:
	_load_meta()
	var r: Dictionary = meta.races.get(race, meta.races.human)
	match kind:
		"hair": return r.get("hair", meta.hair_styles)
		"beards": return r.get("beards", ["none"] + meta.beards)
		"marks": return r.get("marks", ["none"] + meta.marks)
		"eyes": return r.get("eyes", EYES.keys())
	return r.tones


static func sanitize_look(look) -> Dictionary:
	_load_meta()
	var out := DEFAULT_LOOK.duplicate()
	var src: Dictionary = look if look is Dictionary else {}
	if str(src.get("race", "")) in meta.races: out.race = str(src.race)
	if str(src.get("sex", "")) in ["m", "f"]: out.sex = str(src.sex)
	if str(src.get("hair_color", "")) in meta.hair_colors: out.hair_color = str(src.hair_color)
	# всё остальное — из списка расы; чужое (каре у гоблина, борода у эльфа) сбрасывается на расовое
	for pair in [["skin", "tones"], ["hair", "hair"], ["beard", "beards"], ["marks", "marks"], ["eyes", "eyes"]]:
		var opts := options(out.race, pair[1])
		var v := str(src.get(pair[0], ""))
		out[pair[0]] = v if v in opts else opts[0]
	if out.sex == "f":
		out.beard = "none"                                    # бороды и у дварфиек нет
	return out


static func bake(equip: Dictionary, look: Dictionary = {}) -> Texture2D:
	_load_meta()
	look = sanitize_look(look)
	if Kin.supported(equip, look):
		return preload("res://scripts/whole_hero.gd").wrap(Kin.bake(equip, look), equip, look)
	if NativeHuman.supported(equip, look):
		return NativeHuman.bake(equip, look)
	if NativeElf.supported(equip, look):
		return NativeElf.bake(equip, look)
	var dy := int(meta.races[look.race].get("dy", 0))
	var w := int(meta.races[look.race].get("w", 0))
	var parts: Array = []
	for layer in meta.layers:
		parts.append([layer, _layer_source(layer, equip, look)])
	var sig := "%s|%d|%d|%s" % [str(parts), dy, w, look.eyes]      # цвет глаз тоже меняет картинку
	if _cache.has(sig):
		return _cache[sig]
	var out := Image.create(SHEET_SIZE.x, SHEET_SIZE.y, false, Image.FORMAT_RGBA8)
	var rect := Rect2i(Vector2i.ZERO, SHEET_SIZE)
	var sword: bool = equip.get("weapon") is Dictionary and equip.weapon.get("base","") in ["sword","abyss_blade","acid_blade"]
	var counter:Image
	var lower:=Image.create(SHEET_SIZE.x,SHEET_SIZE.y,false,Image.FORMAT_RGBA8) if equip.get("weapon") is Dictionary else null
	var layers := {}
	for p in parts:
		if p[1] == "":
			continue
		var src := _img(p[1])
		if src == null:
			continue
		if sword:
			if p[0] == "head":
				counter=out.duplicate()
				CompactSlash.draw(counter,layers,dy,w,true)
				CompactSlash.draw(out,layers,dy,w)
			layers[p[0]] = src
		var plate:bool=sword and p[0]=="torso" and equip.get("body") is Dictionary and equip.body.get("base","") in ["armor","winter_plate"]
		if sword and not plate:
			src = CompactSlash.mask_layer(src,p[0])
		if w != 0 and not p[0] in FACE_LAYERS:
			src = _reshape(src,w)                         # телосложение не растягивает глаза и нос
		if plate:
			# Сначала подогнать кирасу по ширине, затем наклонить над поясом.
			src = CompactSlash.mask_layer(src,p[0],true)
		if p[0] in LOWER:
			if lower:lower.blend_rect(src,rect,Vector2i.ZERO)
			out.blend_rect(src, rect, Vector2i.ZERO)
			if dy < 0 and p[0] == "legs":                 # эльф: ноги длиннее — без щели под туникой
				out.blend_rect(src, rect, Vector2i(0, dy))
				if lower:lower.blend_rect(src,rect,Vector2i(0,dy))
		else:
			out.blend_rect(src, rect, Vector2i(0, dy))
			if counter:counter.blend_rect(src,rect,Vector2i(0,dy))
	if counter:_recolor_eyes(counter,EYES[look.eyes])
	_recolor_eyes(out, EYES[look.eyes])
	var tex := ImageTexture.create_from_image(out)
	if lower:preload("res://scripts/attack_stride.gd").new(48,25 if sword else 19).compact(tex,out,lower,counter)
	if sword:tex.set_meta("compact_slash",true)
	_cache[sig] = tex
	return tex


## Телосложение расы: w > 0 раздвигает левую и правую половины кадра от оси (орк, дварф — шире,
## повторяя центральные столбцы), w < 0 вынимает столбец у оси (эльф, гоблин, нежить — уже).
## Применяется к слоям тела и экипировки; черты лица и волосы сохраняют исходный рисунок.
static func _reshape(src: Image, w: int) -> Image:
	var out := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	var mid := CELL >> 1                                 # ось тела: между столбцами 23 и 24
	for row in 3:
		for col in FRAMES:
			var o := Vector2i(col * CELL, row * CELL)
			if w > 0:
				var a := w / 2
				out.blit_rect(src, Rect2i(o + Vector2i(a, 0), Vector2i(mid - a, CELL)), o)
				out.blit_rect(src, Rect2i(o + Vector2i(mid, 0), Vector2i(mid - a, CELL)), o + Vector2i(mid + a, 0))
				for i in a:
					out.blit_rect(src, Rect2i(o + Vector2i(mid - 1, 0), Vector2i(1, CELL)), o + Vector2i(mid - 1 - i, 0))
					out.blit_rect(src, Rect2i(o + Vector2i(mid, 0), Vector2i(1, CELL)), o + Vector2i(mid + i, 0))
			else:
				var k := -w
				out.blit_rect(src, Rect2i(o, Vector2i(mid, CELL)), o)
				out.blit_rect(src, Rect2i(o + Vector2i(mid + k, 0), Vector2i(mid - k, CELL)), o + Vector2i(mid, 0))
	return out


## Радужка нарисована цветом-ключом — меняем на выбранный цвет глаз.
static func _recolor_eyes(img: Image, eye: Color) -> void:
	var k: Array = meta.eye_key
	var key := Color8(int(k[0]), int(k[1]), int(k[2]))
	for row in 3:                                   # глаза только в верхней части клетки
		for y in range(row * CELL + 8, row * CELL + 26):
			for x in img.get_width():
				var p := img.get_pixel(x, y)
				if p.a > 0.5 and absf(p.r - key.r) < 0.02 and absf(p.g - key.g) < 0.02 and absf(p.b - key.b) < 0.02:
					img.set_pixel(x, y, eye)
