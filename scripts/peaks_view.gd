extends Node2D
## Экран загадок Седых пиков: туры с указующим камнем, весы подъёмника, снег под карнизом,
## трещины, падающие комья с тенью и полоска раскопок над ящиком. Правила — peaks_host.gd.

const P := preload("res://scripts/peaks.gd")
const CAIRN := preload("res://assets/custom/props/peaks_cairn.png")
const HOIST := preload("res://assets/custom/props/peaks_hoist.png")
const STONE := preload("res://assets/custom/props/peaks_stone.png")
const CRATE := preload("res://assets/custom/props/peaks_crate.png")
const SNOW := preload("res://assets/custom/props/peaks_snow.png")
const CORNICE := preload("res://assets/custom/props/peaks_cornice.png")
const LUMP := preload("res://assets/custom/props/peaks_lump.png")
const FLAT := 16                     # кадр, где камень лежит плашмя
const FALL := 1.0                    # как DROP_FALL у хоста
const NEAR := 460.0
const GOLD := Color(1, 0.85, 0.4)

var game
var state := {}
var dig := -1.0                      # доля раскопок, -1 — герой не копает
var cairns: Array = []
var stones: Array = []
var hoist: Sprite2D
var crate: Sprite2D
var over := Node2D.new()             # комья, искры и полоска поверх героев
var drops: Array = []                # [место, сколько прошло секунд]
var tilt := -2                       # куда сейчас наклонены весы, идёт к нужному по шагу
var tilt_acc := 0.0
var shake := 0.0
var t := 0.0


func _ready() -> void:
	over.z_index = 4
	over.draw.connect(_over)
	add_child(over)
	for at in P.CAIRNS:
		cairns.append(_sprite(CAIRN, 34, 1, at, Vector2(0, -17)))
	hoist = _sprite(HOIST, 5, 1, P.HOIST, Vector2(0, -34))
	for i in P.STONES.size():
		stones.append(_sprite(STONE, 4, 1, P.STONES[i], Vector2(0, -8)))
		stones[i].frame = i
	crate = _sprite(CRATE, 3, 1, P.NICHE, Vector2(0, -12))
	_show()


func _sprite(tex: Texture2D, cols: int, rows: int, at: Vector2, offset: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = cols
	s.vframes = rows
	s.position = at
	s.offset = offset
	game.entities.add_child(s)
	return s


func c_state(data: Dictionary) -> void:
	if not state.is_empty():
		if state.on != data.on and _near(P.HOIST):
			Sfx.play("hit_stone", -8.0, 0.8, false)
		if int(state.step) > int(data.step) and int(data.step) == 0 and _near(P.CAIRNS[0], 900.0):
			Sfx.play("hit_stone", -4.0, 0.6, false)
		if int(state.cracks) < int(data.cracks) and _near(P.NICHE):
			shake = 0.35
			Sfx.play("hit_stone", -4.0, 1.3, false)
	state = data
	_show()


func _near(at: Vector2, r := NEAR) -> bool:
	return game.my_pos.distance_to(at) < r


func _show() -> void:
	var point: Array = state.get("point", [])
	for i in cairns.size():
		var d := int(point[i]) if i < point.size() else -1
		cairns[i].frame = (FLAT if d < 0 else d) + (17 if i == 0 else 0)
	_plate()
	var done: bool = P.PAGES[2] in game.me.get("firsts", [])
	crate.frame = 1 if state.get("buried", false) else (2 if done else 0)


## Куда должны наклониться весы: корзина тяжелее — влево, камни тяжелее — вправо.
func lean() -> int:
	var diff: int = P.weigh(state.get("on", [])) - int(state.get("load", 9))
	return signi(diff) * (2 if absi(diff) >= 4 else 1)


func _plate() -> void:
	hoist.frame = tilt + 2
	var on: Array = state.get("on", [])
	var slot := 0
	for i in stones.size():
		var up: bool = i < on.size() and on[i]
		stones[i].position = P.STONES[i]
		stones[i].offset = Vector2(0, -8)
		if up:                                               # лежит на площадке: по два в ряд, второй ряд сверху
			stones[i].position = P.HOIST + Vector2(P.PLATE.x + (-8 if slot % 2 == 0 else 8), 0.5 + slot * 0.1)
			stones[i].offset = Vector2(0, -8 - 18 + tilt * 4 - (slot / 2) * 8)
			slot += 1


func drop(at: Vector2) -> void:
	if _near(at):
		drops.append([at, 0.0])


func slide() -> void:
	if not _near(P.NICHE):
		return
	drops.clear()
	shake = 0.9
	Sfx.play("hit_stone", 0.0, 0.45, false)
	for i in 14:
		drops.append([Vector2(randf_range(P.SLOPE.position.x, P.SLOPE.end.x), randf_range(P.SLOPE.position.y, P.SLOPE.end.y)), randf_range(0.45, 0.8)])


func label(s: Dictionary) -> String:
	var id := str(s.id)
	if id.begins_with("riddle:weight"):
		var i := int(id.get_slice(":", 2))
		var on: Array = state.get("on", [])
		return "%s камень · зарубок %d" % ["Снять" if i < on.size() and on[i] else "Положить", P.NOTCHES[i]]
	if id == "riddle:basket":
		return "Открыть корзину" if state.get("open", false) else "Корзина · зарубок %d" % int(state.get("load", 0))
	if id == "riddle:niche" and state.get("buried", false):
		return "Ящик завален снегом"
	return str(s.label)


func _process(delta: float) -> void:
	t += delta
	shake = maxf(0.0, shake - delta)
	for d in drops.duplicate():
		d[1] += delta
		if d[1] > FALL + 0.35:
			drops.erase(d)
	tilt_acc += delta
	if tilt_acc >= 0.1:
		tilt_acc = 0.0
		if tilt != lean():
			tilt += signi(lean() - tilt)
			_plate()
	if World.region_at(game.my_pos) == "highlands":
		if int(t * 2.0) != int((t - delta) * 2.0):
			_show()                                          # ящик открывается у того, кто получил долю
		queue_redraw()
		over.queue_redraw()


func _draw() -> void:
	if not _near(P.NICHE, 620.0) or World.region_at(game.my_pos) != "highlands":
		return
	var mid: Vector2 = P.SLOPE.get_center()
	draw_texture(SNOW, (mid - SNOW.get_size() / 2.0).round())
	var frame := 3 if state.get("buried", false) else clampi(int(state.get("cracks", 0)), 0, 2)
	var dx := roundf(sin(t * 60.0)) if shake > 0.0 else 0.0
	draw_texture_rect_region(CORNICE, Rect2(P.CORNICE + Vector2(-56 + dx, -14), Vector2(112, 46)), Rect2(frame * 112, 0, 112, 46))


func _over() -> void:
	if World.region_at(game.my_pos) != "highlands":
		return
	var way: Array = state.get("route", [])
	for i in way:                                            # отмеченный тур: золотая искра над камнем
		var at: Vector2 = P.CAIRNS[i] + Vector2(0, -40 + roundf(sin(t * 3.0 + i)))
		over.draw_rect(Rect2(at + Vector2(-1, -3), Vector2(2, 6)), GOLD)
		over.draw_rect(Rect2(at + Vector2(-3, -1), Vector2(6, 2)), GOLD)
		over.draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2)), Color.WHITE)
	for d in drops:
		_lump(d[0], d[1])
	if dig >= 0.0:
		var at: Vector2 = (P.NICHE + Vector2(-17, -58)).round()
		over.draw_rect(Rect2(at, Vector2(34, 6)), Color("1b1822"))
		over.draw_rect(Rect2(at + Vector2.ONE, Vector2(32, 4)), Color("3a4350"))
		over.draw_rect(Rect2(at + Vector2.ONE, Vector2(roundf(32.0 * dig), 4)), Color("bfe3ee"))


## Ком снега: тень растёт секунду, в последнюю треть он падает и разлетается.
func _lump(at: Vector2, age: float) -> void:
	var p := at.round()
	if age < FALL:
		var r := 5.0 + 10.0 * age / FALL
		for y in range(-int(r * 0.6), int(r * 0.6) + 1):
			var half := roundf(r * sqrt(maxf(0.0, 1.0 - pow(y / (r * 0.6 + 0.5), 2.0))))
			over.draw_rect(Rect2(p + Vector2(-half, y), Vector2(half * 2.0, 1)), Color(0.08, 0.10, 0.17, 0.42))
			over.draw_rect(Rect2(p + Vector2(-half, y), Vector2(1, 1)), Color(1.0, 0.78, 0.45, 0.9))
			over.draw_rect(Rect2(p + Vector2(half - 1.0, y), Vector2(1, 1)), Color(1.0, 0.78, 0.45, 0.9))
		if age > 0.6:
			over.draw_texture(LUMP, p + Vector2(-8, -9 - roundf(110.0 * (FALL - age) / 0.4)))
		return
	var k := (age - FALL) / 0.35
	for i in 9:
		var dir := Vector2.from_angle(i * TAU / 9.0) * Vector2(1.0, 0.6)
		var q := p + (dir * (5.0 + 14.0 * k) + Vector2(0, -9.0 * sin(k * PI))).round()
		over.draw_rect(Rect2(q, Vector2(3, 2) if k < 0.6 else Vector2(1, 1)), Color("dfeaec"))
