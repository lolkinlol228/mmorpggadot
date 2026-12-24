extends RefCounted
## Анимация работы героя (добыча, разделка, рыбалка, ремесло): настоящий инструмент из листа
## assets/custom/tools.png в руке, удар в три такта (замах — удар — отдача), в момент удара вспышка,
## частицы и звук; полоска прогресса над головой. Состояние — в player_view (work_*), начало и конец
## присылает хост (c_work, с тиром инструмента).

const GatherTools := preload("res://scripts/gather_tools.gd")
const HeroPose := preload("res://scripts/hero_pose.gd")
const NativePose := preload("res://scripts/native_pose.gd")
const Baker := preload("res://scripts/char_baker.gd")
const SHEET := GatherTools.SHEET
const CONTACT := preload("res://assets/custom/work_contact.png")
## инструмент, длина такта (с), цвет частиц, звук удара, стиль движения
const KINDS := {
	"wood": ["axe", 0.75, Color(0.66, 0.48, 0.28), "chop", "overhead"],
	"ore": ["pick", 0.8, Color(0.78, 0.76, 0.72), "pick", "overhead"],
	"coal": ["pick", 0.8, Color(0.2, 0.2, 0.24), "pick", "overhead"],
	"hide": ["knife", 0.45, Color(0.6, 0.12, 0.12), "cut", "stab"],
	"fish": ["rod", 1.6, Color(0.6, 0.8, 1.0), "splash", "rod"],
	"cloth": ["sickle", 0.6, Color(0.74, 0.82, 0.45), "rustle", "sweep"],
	"herb": ["sickle", 0.6, Color(0.45, 0.82, 0.4), "rustle", "sweep"],
	"weave": ["", 0.5, Color(0.9, 0.86, 0.72), "rustle", "sweep"],
	"craft": ["hammer", 0.55, Color(1.0, 0.7, 0.3), "anvil", "anvil"],
}
const STRIKE := 0.62            # доля такта, в которую инструмент касается цели
# Столбцы 24–29 и 30–35. Контакт на четвёртом ключе.
const KEYS={
	"overhead":[0.20,0.50,0.59,0.71,0.86],
	"anvil":[0.15,0.42,0.56,0.69,0.79],
	"stab":[0.21,0.48,0.58,0.72,0.82],
	"sweep":[0.12,0.36,0.54,0.69,0.89]
}


## Рыбалка: точка в воде рядом с местом ловли (само место — на берегу). Поплавок падает туда,
## на 10 px дальше кромки, чтобы не лежать на песке. Воды рядом нет — остаётся само место.
static func water_near(spot: Vector2) -> Vector2:
	var Sites = load("res://scripts/adventure_sites.gd")
	for r in range(8, 72, 6):
		var best := Vector2.INF
		for i in 24:
			var p: Vector2 = spot + Vector2.from_angle(i * TAU / 24.0) * r
			if Sites.water(p) and (best == Vector2.INF or p.distance_to(spot) < best.distance_to(spot)):
				best = p
		if best != Vector2.INF:
			var deeper: Vector2 = best + spot.direction_to(best) * 10.0
			return deeper if Sites.water(deeper) else best
	return spot


static func _phase(v) -> float:
	var k: Array = KINDS.get(v.work_kind, KINDS.wood)
	return fmod(v.work_t, float(k[1])) / float(k[1])


## Каждый кадр: в момент касания — частицы у источника, вспышка и звук.
static func tick(v, delta: float) -> void:
	if v.work_kind == "":
		return
	var k: Array = KINDS.get(v.work_kind, KINDS.wood)
	var before := _phase(v)
	var beat_before := int(v.work_t / float(k[1]))
	v.work_t += delta
	var after := _phase(v)
	var crossed: bool = (before < STRIKE and after >= STRIKE) or (int(v.work_t / float(k[1])) != beat_before and after >= STRIKE)
	if v.work_kind == "fish":
		crossed = randf() < delta * 0.6                       # поклёвка — в случайный момент
	if not crossed:
		return
	v.work_hit_t = 0.18
	var at: Vector2 = v.work_at if v.work_at != Vector2.ZERO else v.position + Vector2(v.work_side * 16.0, 0)
	var game = v.get_tree().current_scene
	if game != null and game.get("fx") != null:
		game.fx.burst(at + Vector2(randf_range(-3, 3), -8), k[2], 9 if v.work_kind != "fish" else 5, false)
	if game != null and (v.is_me or v._near_me()):
		Sfx.play_at(k[3], v.position, game.my_pos)


## Кадр листа героя в такт: замах — удар — отдача (рыбалка: стоит с удочкой).
static func frame(v) -> int:
	var ph:=_phase(v)
	var style=KINDS.get(v.work_kind,KINDS.wood)[4]
	if style=="rod":return 37 if ph>=0.52 and ph<0.72 else 36
	var step:=0
	for at in KEYS[style]:
		if ph>=at:step+=1
	return (30 if style in ["stab","sweep"] else 24)+step


static func draw(v) -> void:
	if v.work_kind == "":
		return
	var k: Array = KINDS.get(v.work_kind, KINDS.wood)
	var tool: String = k[0]
	var style: String = k[4]
	var side: float = v.work_side
	var key:=frame(v)%6
	var pose := HeroPose.pose(2,frame(v),str(v.look.get("sex","m")))
	var point: Vector2 = pose.hand
	var race: Dictionary = Baker.meta.races.get(str(v.look.get("race","human")),Baker.meta.races.human)
	var width := int(race.get("w",0))
	point.x += (width/2 if point.x >= 24.0 else -width/2) if width > 0 else (width if point.x >= 24.0 else 0)
	point.y += int(race.get("dy",0))
	var hand := (point-Vector2(24,38))*Vector2(side,1)
	var body = v._sheet_bare if v._sheet_bare != null else v.sheet
	var kin=body.get_meta("kin") if body.has_meta("kin") else null
	if kin:hand=kin.grip(2,frame(v))*Vector2(side,1)
	if NativePose.authored(body) and body.has_meta("native_layout"):
		var sex := "male" if str(v.look.get("sex","m")) == "m" else "female"
		var grip = body.get_meta("native_layout").get("grips",{}).get("%s:2:%d"%[sex,frame(v)],[])
		if grip.size() == 2:
			hand = (Vector2(grip[0],grip[1])-Vector2(40,54))*Vector2(side,1)
	if v.work_kind == "weave":                                  # в руке челнок с ниткой
		v.draw_rect(Rect2(hand.round() + Vector2(-3, -1), Vector2(7, 3)), Color("4a3024"))
		v.draw_rect(Rect2(hand.round() + Vector2(-1, -1), Vector2(3, 2)), Color("f2ead0"))
		return
	var tier:=clampi(v.work_tier,1,GatherTools.MAX_TIER)-1
	var col:int=GatherTools.COLUMN[tool]
	var contact:bool=style!="rod" and key in [2,3,4]
	var raised:bool=key==1 and style in ["overhead","anvil"]
	v.draw_set_transform(hand.round(),0,Vector2(side,1))
	if raised:
		v.draw_texture_rect_region(CONTACT,Rect2(-13,-16,28,20),Rect2(col*28,(tier+GatherTools.MAX_TIER)*20,28,20))
	elif contact:
		v.draw_texture_rect_region(CONTACT,Rect2(-4,-9,28,20),Rect2(col*28,tier*20,28,20))
	else:
		var h:=4 if style=="rod" else 20
		v.draw_texture_rect_region(SHEET,Rect2(-4,-16,20,h),Rect2(col*20,tier*20,20,h))
		if style=="rod":
			v.draw_texture_rect_region(SHEET,Rect2(-4,-12,16,16),Rect2(col*20,tier*20+4,16,16))
	# Пальцы и манжета остаются перед рукоятью.
	if kin:
		v.draw_set_transform(hand.round(),0,Vector2(side,1))
		v.draw_texture_rect_region(body,Rect2(-1,-1,3,3),Rect2(kin.grip(2,frame(v))+NativePose.PIVOT+Vector2(frame(v)*64-1,127),Vector2(3,3)))
	elif NativePose.authored(body):
		var grip_at:=Vector2i(Vector2(40,54)+hand*Vector2(side,1))
		v.draw_set_transform(hand.round(),0,Vector2(side,1))
		v.draw_texture_rect_region(body,Rect2(-1,-1,3,3),Rect2(Vector2i(frame(v)*80,160)+grip_at-Vector2i.ONE,Vector2i(3,3)))
	v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var at: Vector2 = (v.work_at - v.position) if v.work_at != Vector2.ZERO else Vector2(side * 16.0, -2.0)
	if style == "rod":                                          # леска от кончика удилища к поплавку
		var tip: Vector2 = hand + Vector2(14,-15) * Vector2(side, 1)
		var bob: Vector2 = at + Vector2(0, sin(v.work_t * 3.0) * 1.2 + (2.0 if v.work_hit_t > 0.0 else 0.0))
		v.draw_line(tip, bob, Color(0.92, 0.94, 0.96, 0.75), 1.0)
		v.draw_circle(bob, 2.0, Color(0.95, 0.3, 0.25))
		v.draw_circle(bob + Vector2(0, -1), 1.0, Color.WHITE)
		var ring := fmod(v.work_t, 1.6) / 1.6
		v.draw_set_transform(bob + Vector2(0, 2), 0, Vector2(1, 0.45))
		v.draw_arc(Vector2.ZERO, 3.0 + ring * 9.0, 0, TAU, 16, Color(0.8, 0.92, 1.0, 0.6 * (1.0 - ring)), 1.0)
		v.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if v.work_hit_t > 0.0 and style != "rod":                    # вспышка в точке удара
		var hit: Vector2 = at + Vector2(0, -8)
		var f: float = v.work_hit_t / 0.18
		v.draw_circle(hit, 2.0 + (1.0 - f) * 7.0, Color(1, 1, 0.9, 0.5 * f))
		for i in 4:
			var d := Vector2.from_angle(i * TAU / 4.0 + 0.4)
			v.draw_line(hit + d * (3.0 + (1.0 - f) * 4.0), hit + d * (6.0 + (1.0 - f) * 7.0), Color(1, 0.95, 0.75, f), 1.0)


## Полоска прогресса над головой (рисуется на слое имени, поверх деревьев).
static func draw_bar(v, canvas: CanvasItem) -> void:
	if v.work_kind == "" or v.work_total <= 0.0:
		return
	var ratio := clampf(v.work_t / v.work_total, 0.0, 1.0)
	canvas.draw_rect(Rect2(-12, -54, 24, 4), Color(0, 0, 0, 0.75))
	canvas.draw_rect(Rect2(-11, -53, 22 * ratio, 2), Color(1.0, 0.82, 0.35))
