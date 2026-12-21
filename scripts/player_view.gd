extends Node2D
## Игрок: спрайт собирается из слоёв тела и надетых вещей (char_baker.gd),
## оружие — в руке по точке из скелета. Легендарки дают ауру и искры.

const CharBaker := preload("res://scripts/char_baker.gd")
const ViewDirection := preload("res://scripts/view_direction.gd")
const NativePose := preload("res://scripts/native_pose.gd")
# стиль удара по оружию: первый кадр в листе и длительность
const Kin := preload("res://scripts/kin_motion.gd")
const STYLES := {"slash": [18, 0.24], "chop": [24, 0.34], "stab": [30, 0.16], "bolt": [30, 0.22], "shot": [30, 0.22]}
const ARC_SWING := false   # проба: тело идёт обычным шагом, удар показывает дуга, а не перерисованные руки
const RUN_SPEED := 150.0   # быстрее — играем анимацию бега

var pid := 0
var pname := ""
var equip := {}
var look := {}
var facing := Vector2.RIGHT
var target := Vector2.ZERO
var hp := 100
var max_hp := 100
var is_me := false
var role := ""              # должность жителя: видна, только когда герой рядом
var npc := false             # житель города: без полоски здоровья, имя голубым
var t := 0.0
var anim_t := 0.0
var _native_phase := 0.0
var _support_phase:=0.0
var moving := false
var move_dir := Vector2.DOWN
var _view_row := 0
var _swing_row := 2
const Flow=preload("res://scripts/sword_flow.gd")
var swing_phase:=0
var guard_time:=0.0
var combat_gait:=false
var guard_row:=0
const Finish=preload("res://scripts/sword_finish.gd")
var finish_move:=-1
var swing_t := 0.0
signal contact_reached
var pending_stop:=0.0
var hitstop_t := 0.0          # пауза попадания: взмах стоит на месте
var swing_dir := Vector2.RIGHT
var swing_len := 0.24
var style := "slash"
var speed := 0.0
# Снимки сети сглаживают координаты. Режим шага передаётся отдельно от скорости.
var gait := -1  # -1 — автономный спрайт, 0 — шаг, 1 — бег
var dash_t := 0.0
var trail: Array = []        # силуэты рывка: [позиция, кадр, направление, флип, время, лист, размер]
var use_t := 0.0
var parry_t := 0.0          # стойка парирования: оружие поднято, перед героем серебряная дуга
var hurt_t := 0.0
var skill_id := ""        # эффект умения: вспышка в момент применения
var skill_t := 0.0
var skill_dir := Vector2.RIGHT
var auras := {}             # усиления, видимые всем: id -> секунд осталось
var work_kind := ""         # добыча/ремесло (work_anim.gd): вид, сколько идёт, сколько всего, где источник
var work_t := 0.0
var work_total := 0.0
var work_at := Vector2.ZERO
var work_beat := -1
var work_hit_t := 0.0          # вспышка удара инструментом
var work_tier := 1             # тир инструмента в руке (спрайт простой / выкованный)
var work_side := 1.0           # куда герой развёрнут во время работы: 1 — вправо, -1 — влево
var work_from := Vector2.ZERO   # где герой стоял, когда начал: отошёл дальше 8 px — работа прервана
const WorkAnim := preload("res://scripts/work_anim.gd")
# цвета аур (по имени баффа) и вспышек умений (по id умения; иначе — по виду умения)
const SKILL_COLORS := {"stoneskin": Color(0.75, 0.7, 0.6), "warcry": Color(1.0, 0.35, 0.25),
	"pounce": Color(1.0, 0.85, 0.3), "dirty_trick": Color(0.5, 0.95, 0.3), "barrier": Color(0.5, 0.75, 1.0),
	"divine": Color(1.0, 0.92, 0.5),
	"fireball": Color(1.0, 0.55, 0.2), "meteor": Color(1.0, 0.45, 0.15), "frost_nova": Color(0.6, 0.9, 1.0),
	"blink": Color(0.6, 0.75, 1.0), "smite": Color(1.0, 0.95, 0.6), "holy_strike": Color(1.0, 0.92, 0.55),
	"arrow_rain": Color(0.85, 0.75, 0.55), "assassinate": Color(0.6, 1.0, 0.4), "blade_fan": Color(0.8, 0.95, 0.8),
	"strike": Color(0.9, 0.9, 1.0), "heal": Color(0.45, 1.0, 0.5), "buff": Color(1.0, 0.75, 0.4)}
var sheet: Texture2D
var _sheet_bare: Texture2D      # тот же герой без оружия — во время добычи в руке только инструмент
var _last_pos := Vector2.ZERO
var label: Label
var overlay: Node2D          # имя и полоска здоровья — всегда поверх зданий и деревьев


func _ready() -> void:
	_last_pos = position
	sheet = CharBaker.bake(equip, look)
	overlay = Node2D.new()
	overlay.z_index = 50
	add_child(overlay)
	overlay.draw.connect(_draw_overlay)
	label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(120, 10)
	label.position = Vector2(-60, -57)          # имя выше полоски здоровья
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_y", 1)
	overlay.add_child(label)
	_update_label()


func set_equip(e: Dictionary) -> void:
	equip = e
	guard_time=0.0
	swing_phase=0
	finish_move=-1
	_sheet_bare = null
	sheet = CharBaker.bake(equip, look)
	_update_label()


static func style_for(equip_: Dictionary) -> String:
	return Items.style_of(equip_.get("weapon"))


## Хост: герой начал (kind) или закончил ("") работу у точки at.
func work(kind: String, seconds: float, at: Vector2, tier: int = 1) -> void:
	work_kind = kind
	work_tier = tier
	work_t = 0.0
	work_total = seconds
	work_at = WorkAnim.water_near(at) if kind == "fish" and at != Vector2.ZERO else at   # поплавок — в воду
	work_beat = -1
	work_from = Vector2.INF                           # запомнится в следующем кадре, когда позиция обновится
	if kind != "":                                    # работает боком к источнику — инструмент и удар видны
		var dx: float = work_at.x - position.x if work_at != Vector2.ZERO else facing.x
		work_side = -1.0 if dx < -1.0 else (1.0 if dx > 1.0 else (1.0 if facing.x >= 0.0 else -1.0))


func swing(dir: Vector2,phase:=0) -> void:
	if pending_stop>0.0:contact_reached.emit()
	pending_stop=0.0
	hitstop_t=0.0
	combat_gait=moving or (phase>1 and combat_gait and guard_time>0)
	swing_phase=phase
	finish_move=-1
	swing_dir = dir
	_swing_row = ViewDirection.row(dir,_view_row)
	guard_row=_swing_row
	style = style_for(equip)
	swing_len = STYLES[style][1]
	swing_t = swing_len
	guard_time=preload("res://scripts/sword_combo.gd").GAP*0.001 if phase in [1,2] else swing_len+0.16


func finish_swing(kind:String,code:String)->float:
	if swing_t<=0.0:return 0.0
	if kind=="sword" and style=="slash" and (sheet.has_meta("sword_finish") or sheet.has_meta("kin")):
		swing_phase=3
		guard_time=swing_t+0.16
		finish_move=Finish.MOVES.get(code,-1)
	return impact_delay()


func impact_delay()->float:
	if sheet!=null and sheet.has_meta("kin"):
		return maxf(0.0,float(Kin.CONTACT.get(style,0.0))-(swing_len-swing_t))
	var contact:float={"slash":0.108,"stab":0.062,"chop":0.16}.get(style,0.0)
	if combat_gait:
		contact={"stab":0.049 if swing_phase==2 else 0.057,"chop":0.131}.get(style,contact)
		if style=="slash" and sheet and sheet.has_meta("sword_finish"):
			var timing:Array=Flow.UP_MS if swing_phase==2 else Flow.DOWN_MS
			contact=(timing[0]+timing[1]+timing[2])*0.001
		elif style=="slash" and swing_phase==2:
			contact=0.1
	if finish_move>=0:
		var times:Array=Flow.IMPACT_MS[finish_move] if combat_gait else Finish.TIMES[finish_move]
		contact=(times[0]+times[1]+times[2]+(0 if combat_gait else times[3]))*0.001
	return maxf(0.0,contact-(swing_len-swing_t))


func finish_column()->int:
	if finish_move<0 or swing_t<=0.0 or sheet.has_meta("kin"):return -1
	var phase:=NativePose.key_at(Finish.TIMES[finish_move],1.0-swing_t/swing_len)
	if phase==0 or phase==7:return -1
	return finish_move*6+phase-1


# Удар подтверждён. Концовка может прийти чуть позже в том же пакете.
func schedule_contact(sec:float):
	pending_stop=maxf(pending_stop,sec)


func _advance_swing(delta:float):
	if hitstop_t>0.0:
		var held:=minf(delta,hitstop_t)
		hitstop_t-=held
		delta-=held
		if delta<=0.0:return
	if pending_stop>0.0:
		var left:=impact_delay()
		if left<=delta:
			# Попадаем внутрь нужной позы даже при пропуске кадра.
			swing_t=maxf(0.0,swing_t-left-0.00001-maxf(0.0,delta-left-pending_stop))
			hitstop_t=maxf(0.0,pending_stop-(delta-left))
			pending_stop=0.0
			contact_reached.emit()
			return
	swing_t=maxf(0.0,swing_t-delta)


func dash() -> void:
	dash_t = 0.24


func hurt() -> void:
	hurt_t = 0.22


func parry() -> void:
	parry_t = Rules.PARRY.window


func use() -> void:
	use_t = 0.35


func skill(id: String, dir: Vector2) -> void:
	skill_id = id
	skill_t = 0.5
	skill_dir = dir
	var sk: Dictionary = Rules.SKILLS[id]
	if sk.kind == "buff":
		auras[str(sk.buff)] = float(sk.dur)
	if sk.kind in ["strike", "bolt", "multi"]:
		swing(dir)
	elif sk.kind in ["heal", "buff"]:
		use()


func _best() -> Dictionary:
	var best := {}
	var score := -1.0
	for it in equip.values():
		if it is Dictionary:
			var s := float(it.rarity) + (4.5 if it.shiny else 0.0)
			if s > score:
				score = s
				best = it
	return best


func _update_label() -> void:
	if not label:
		return
	label.text = pname if role == "" or not _near_me() else "%s · %s" % [pname, role]
	var best := _best()
	var c := Color(1, 0.92, 0.65) if is_me else Color(0.9, 0.9, 0.95)
	if npc:
		c = Color(0.6, 0.82, 1.0)
	if not best.is_empty() and int(best.rarity) >= 2:
		c = Items.color(best)
	label.add_theme_color_override("font_color", c)


## Рядом ли свой герой (для подписи жителя: иначе соседние имена слипаются).
func _near_me() -> bool:
	var g = get_tree().current_scene if is_inside_tree() else null
	return g != null and g.get("my_pos") is Vector2 and position.distance_to(g.my_pos) < 90.0


func _running() -> bool:
	return gait == 1 if gait >= 0 else speed > RUN_SPEED


func _process(delta: float) -> void:
	if npc and role != "" and Engine.get_process_frames() % 15 == 0:
		_update_label()
	t += delta
	if work_kind != "" and work_from == Vector2.INF:
		work_from = position
	if work_kind != "" and is_me and position.distance_to(work_from) > 8.0:
		work_kind = ""                                    # ушёл — работа прервана (хост подтвердит)
	WorkAnim.tick(self, delta)
	work_hit_t = maxf(0.0, work_hit_t - delta)
	_advance_swing(delta)
	guard_time=maxf(0.0,guard_time-delta)
	if hp<=0 or dash_t>0 or work_kind!="" or parry_t>0 or use_t>0 or hurt_t>0:guard_time=0.0
	use_t = maxf(0.0, use_t - delta)
	parry_t = maxf(0.0, parry_t - delta)
	hurt_t = maxf(0.0, hurt_t - delta)
	skill_t = maxf(0.0, skill_t - delta)
	for id in auras.keys():
		auras[id] -= delta
		if auras[id] <= 0.0 or (id == "dirty_trick" and swing_t > 0.0 and auras[id] < 5.7):
			auras.erase(id)
	if not is_me:
		position = position.lerp(target, minf(1.0, delta * 12.0))
	var d := position - _last_pos
	_last_pos = position
	moving = d.length() > 20.0 * delta
	if moving and (swing_t>0 or guard_time>0):combat_gait=true
	speed = lerpf(speed, d.length() / maxf(delta, 0.001), minf(1.0, delta * 10.0))
	if moving:
		if NativePose.authored(sheet):
			# цикл из 8 кадров на длину шага: ходьба ~36 px, бег ~60 px — ноги не «семенят» и не скользят
			_stride_distance(d)
		move_dir = d.normalized()
		anim_t += delta * (1.35 if _running() else 1.0)
	if dash_t > 0.0:
		dash_t -= delta
		if int(t * 60.0) % 3 == 0:
			var extra:=finish_column()
			var tex:Texture2D=sheet.get_meta("sword_finish") if extra>=0 else sheet
			trail.append([position, extra if extra>=0 else _frame_col(), _swing_row if swing_t > 0.0 else _dir_index(),
				swing_dir.x < 0 if swing_t > 0.0 else move_dir.x < 0, 0.25, tex, NativePose.cell_size(sheet)])
	for g in trail:
		g[4] -= delta
	trail = trail.filter(func(g): return g[4] > 0.0)
	queue_redraw()
	overlay.queue_redraw()


func _frame_col() -> int:
	if work_kind != "" and swing_t <= 0.0:
		return WorkAnim.frame(self)
	if swing_t > 0.0:
		if sheet!=null and sheet.has_meta("kin"):
			return Kin.column(style,swing_phase,finish_move,1.0-swing_t/swing_len)
		if finish_move>=0:return 0
		var progress := 1.0 - swing_t / swing_len
		if style=="slash" and sheet!=null and sheet.has_meta("compact_slash"):
			var times:=CharBaker.CompactSlash.BACK_TIMING if _swing_row==1 else CharBaker.CompactSlash.TIMING
			return 18+NativePose.key_at(times,progress)
		return NativePose.attack_column(sheet, style, _swing_row, progress, str(look.get("race","human"))) if NativePose.authored(sheet) else STYLES[style][0] + mini(5, int(progress * 6.0))
	if parry_t > 0.0:
		return 40 + (NativePose.key_at([120,120], 1.0-parry_t/Rules.PARRY.window) if NativePose.authored(sheet) else 0)
	if hurt_t > 0.0:
		return 38 + (NativePose.key_at([90,110],1.0-hurt_t/0.22) if NativePose.authored(sheet) else int(t * 12.0) % 2)
	if use_t > 0.0:
		return 36 + (NativePose.key_at([180,180],1.0-use_t/0.35) if NativePose.authored(sheet) else int(t * 4.0) % 2)
	return _gait_col()


# Разворот меняет направление следующего шага, а не текущую опору.
func _stride_distance(d:Vector2):
	var distance:=d.length()/(60.0 if _running() or dash_t>0.0 else 36.0)
	var reverse:=false
	if (swing_t>0 or guard_time>0) and dash_t<=0.0:
		var aim:=swing_dir if swing_t>0 or facing.length_squared()<0.01 else facing
		var row:=_swing_row if swing_t>0 else ViewDirection.row(aim,guard_row)
		var travel:=ViewDirection.row(d,_view_row)
		if (travel==2)!=(row==2):
			reverse=d.x<0 if travel==2 else d.y<0
		else:
			reverse=d.x*aim.x<0 if row==2 else d.y*aim.y<0
	else:
		_support_phase=_native_phase
	_support_phase=fposmod(_support_phase+(-distance if reverse else distance),1.0)
	_native_phase=fposmod(_native_phase+distance,1.0)


func _support_col()->int:
	if not moving:return 0
	return (10 if _running() else 2)+mini(7,int(_support_phase*8.0))


func _gait_col() -> int:
	if NativePose.authored(sheet):
		if moving or dash_t > 0.0:
			return (10 if _running() or dash_t > 0.0 else 2) + mini(7,int(_native_phase*8.0))   # бег — только с Shift
		return int(t * 2.0) % 2
	if dash_t > 0.0 or (moving and _running()):
		return 10 + int(anim_t * 20.0) % 8
	if moving:
		return 2 + int(anim_t * 16.0) % 8
	return int(t * 2.0) % 2


func _dir_index() -> int:
	_view_row = ViewDirection.row(move_dir,_view_row)
	return _view_row


func _combat_col(base:int)->int:
	var progress:=1.0-swing_t/swing_len
	if sheet.has_meta("compact_slash") and swing_phase==2:
		return Flow.UP+NativePose.key_at([39,40,21,26,62,52],progress)
	if style=="shot" and sheet.has_meta("native_layout"):return base if swing_t>0.0 else 35
	if not sheet.has_meta("sword_finish") or style!="slash":
		return Flow.carry(style,progress,swing_phase,base)
	if finish_move>=0:
		return 50+finish_move*6+NativePose.key_at(Flow.IMPACT_MS[finish_move],progress)
	if swing_phase==2:return Flow.UP+NativePose.key_at(Flow.UP_MS,progress)
	return Flow.START+NativePose.key_at(Flow.DOWN_MS,progress)


## Пробуждённые реликвии: у каждой свой огонёк на орбите вокруг героя.
func _awake_motes() -> void:
	var n := 0
	for it in equip.values():
		if it is Dictionary and it.get("awake", false):
			var a := t * 1.8 + n * TAU / 4.0
			var at := (Vector2(cos(a) * 15.0, -14.0 + sin(a) * 6.0)).round()
			var c := Items.color(it)
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(5, 5)), Color(c, 0.25))
			draw_rect(Rect2(at - Vector2(1, 0), Vector2(3, 1)), c)
			draw_rect(Rect2(at - Vector2(0, 1), Vector2(1, 3)), c.lightened(0.5))
			n += 1


func _draw() -> void:
	if hp <= 0:
		draw_rect(Rect2(-5, -12, 10, 13), Color(0.35, 0.35, 0.42))
		draw_rect(Rect2(-1, -10, 2, 8), Color(0.2, 0.2, 0.25))
		draw_rect(Rect2(-3, -8, 6, 2), Color(0.2, 0.2, 0.25))
		return
	_awake_motes()
	var best := _best()
	if not best.is_empty() and (int(best.rarity) >= 4 or best.shiny):
		var c := Items.color(best)
		for i in 3:
			draw_circle(Vector2(0, -10), 11.0 + i * 3.0 + sin(t * 3.0 + i), Color(c, 0.08))
		for i in 6:
			var a := t * 1.5 + i * TAU / 6.0
			draw_rect(Rect2(Vector2(cos(a) * 9.0, 0.0 - fmod(t * 14.0 + i * 6.0, 26.0)), Vector2(1, 1)), Color(c, 0.95))
	if not sheet.has_meta("kin"):
		draw_set_transform(Vector2(0, 0), 0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, 7, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for g in trail:                         # шлейф рывка: полупрозрачные силуэты
		var gp: Vector2 = g[0] - position
		draw_set_transform(gp, 0, Vector2(-1 if (g[2] == 2 and g[3]) else 1, 1))
		var C:int=g[6]
		draw_texture_rect_region(g[5], NativePose.body_rect(C), Rect2(g[1] * C, g[2] * C, C, C),
			Color(0.6, 0.8, 1.0, g[4] * 1.6))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var dir := _dir_index()
	var look := move_dir
	var col := _frame_col()
	var arc:=ARC_SWING and style=="slash" and swing_t>0.0
	if arc:
		col=_gait_col()
	var combat_step:=not (ARC_SWING and style=="slash") and combat_gait and dash_t<=0.0 and (swing_t>0.0 or guard_time>0.0) and (sheet.has_meta("attack_stride") or sheet.has_meta("kin"))
	if swing_t > 0.0 or combat_step:         # взгляд остаётся на цели между ударами
		look = swing_dir
		dir = _swing_row
		if swing_t<=0.0 and facing.length_squared()>0.01:
			guard_row=ViewDirection.row(facing,guard_row)
			look=facing
			dir=guard_row
	elif work_kind != "":                   # добыча и ремесло — всегда боком, лицом к источнику
		look = Vector2(work_side, 0.0)
		dir = 2
	var flip := dir == 2 and look.x < 0
	if flip:
		draw_set_transform(Vector2.ZERO, 0, Vector2(-1, 1))
	var body := sheet
	if work_kind != "" and swing_t <= 0.0:
		if _sheet_bare == null:
			var bare := equip.duplicate()
			bare.erase("weapon")
			bare.erase("offhand")
			_sheet_bare = CharBaker.bake(bare, self.look)
		body = _sheet_bare
	var body_cell := NativePose.cell_size(body)
	var extra:=-1 if arc else finish_column()
	var arc_back:=arc and look.y<-0.5
	if arc_back:
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		_draw_arc_swing()
		if flip:draw_set_transform(Vector2.ZERO,0,Vector2(-1,1))
	if extra>=0:
		body=sheet.get_meta("sword_finish")
		col=extra
	var kin=body.get_meta("kin") if body.has_meta("kin") and not arc else null
	var stride=sheet.get_meta("attack_stride") if combat_step and sheet.has_meta("attack_stride") else null
	var slot:=_combat_col(col) if combat_step else col
	if kin:
		kin.shadow(self,body,_support_col() if combat_step else col,dir,flip)
		if combat_step and moving:kin.stride(self,col if swing_t>0.0 else _support_col(),dir,flip,_support_col(),_view_row,move_dir.x<0)
		else:kin.draw(self,col,dir,flip)
	elif stride and stride.slots.has(slot):
		stride.draw(self,slot,dir,flip,_support_col() if stride.cell==80 else _gait_col(),_view_row,move_dir.x<0)
	else:
		draw_texture_rect_region(body, NativePose.body_rect(body_cell), Rect2(col * body_cell, dir * body_cell, body_cell, body_cell))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if arc:
		if not arc_back:_draw_arc_swing()
	elif swing_t > 0.0:
		if not NativePose.has_sweep(sheet, style, _swing_row) and not (kin and style in ["slash","stab"]):
			_draw_swing_fx()
	elif work_kind != "":
		WorkAnim.draw(self)
	if parry_t > 0.0:
		var a := facing.angle()
		var k := parry_t / Rules.PARRY.window
		draw_arc(Vector2(0, -12) + facing * 4.0, 13.0, a - 1.1, a + 1.1, 12, Color(0.85, 0.92, 1.0, 0.85 * k), 2.0)
	_draw_skill_fx()


## Умения: вспышка в момент применения и ауры усилений, пока они действуют.
func _draw_skill_fx() -> void:
	for id in auras:
		var c: Color = SKILL_COLORS.get(id, Color.WHITE)
		var pulse := 0.5 + 0.5 * sin(t * 6.0)
		match id:
			"stoneskin":                               # каменные пластины вокруг
				for i in 6:
					var a := t * 0.8 + i * TAU / 6.0
					draw_rect(Rect2(Vector2(cos(a) * 12.0 - 1.5, sin(a) * 5.0 - 12.0 - 1.5), Vector2(3, 3)), Color(c, 0.85))
			"warcry", "pounce":                # огненная / тёмная / золотая аура у ног
				draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.4))
				draw_arc(Vector2.ZERO, 11.0 + pulse * 2.0, 0, TAU, 20, Color(c, 0.55), 1.5)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
				for i in 4:
					var a := i * TAU / 4.0 + t
					draw_rect(Rect2(Vector2(cos(a) * 8.0, -fmod(t * 20.0 + i * 7.0, 28.0)), Vector2(1, 2)), Color(c, 0.8))
			"barrier":                                 # голубой купол
				draw_arc(Vector2(0, -14), 15.0 + pulse, PI, TAU, 18, Color(c, 0.6), 1.5)
				draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.4))
				draw_arc(Vector2.ZERO, 15.0, 0, TAU, 20, Color(c, 0.45), 1.0)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			"divine":                                  # золотое сияние
				draw_circle(Vector2(0, -14), 14.0 + pulse * 2.0, Color(c, 0.22))
				draw_arc(Vector2(0, -14), 14.0 + pulse * 2.0, 0, TAU, 20, Color(c, 0.8), 1.0)
			"dirty_trick":                             # зелёный блеск на клинке
				draw_circle(Vector2(8, -16), 1.5 + pulse, Color(c, 0.8))
	if skill_t <= 0.0 or not Rules.SKILLS.has(skill_id):
		return
	var sk: Dictionary = Rules.SKILLS[skill_id]
	var c: Color = SKILL_COLORS.get(skill_id, SKILL_COLORS.get(str(sk.kind), Color.WHITE))
	var k := 1.0 - skill_t / 0.5
	if str(sk.kind) in ["strike", "heal", "buff", "blink"]:
		return                                          # эти умения рисует skill_fx.gd спрайтами
	match str(sk.kind):
		"strike":
			if float(sk.off) <= 0.0:                    # вокруг себя: вихрь, волна, веер
				draw_set_transform(Vector2(0, -8), 0, Vector2(1, 0.55))
				draw_arc(Vector2.ZERO, 10.0 + k * float(sk.r) * 0.8, t * 9.0, t * 9.0 + TAU * 0.8, 28, Color(c, 1.0 - k), 2.5)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			else:                                       # удар в точку впереди: ударная волна
				draw_set_transform(skill_dir * float(sk.off), 0, Vector2(1, 0.45))
				draw_arc(Vector2.ZERO, 6.0 + k * float(sk.r), 0, TAU, 24, Color(c, 1.0 - k), 2.5)
				draw_arc(Vector2.ZERO, k * float(sk.r) * 0.6, 0, TAU, 18, Color(1, 1, 1, (1.0 - k) * 0.7), 1.0)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"heal":
			for i in 8:
				var x := -10.0 + i * 3.0
				var y := -6.0 - k * 30.0 - (i % 3) * 5.0
				draw_rect(Rect2(x, y, 1, 3), Color(c, 1.0 - k))
				draw_rect(Rect2(x - 1, y + 1, 3, 1), Color(c, 1.0 - k))
		"buff":
			for r in 3:
				draw_arc(Vector2(0, -20), 8.0 + (k + r * 0.3) * 40.0, 0, TAU, 24, Color(c, maxf(0.0, 0.8 - k - r * 0.2)), 1.5)
		"blink":
			draw_circle(Vector2(0, -12), 6.0 + k * 14.0, Color(c, (1.0 - k) * 0.5))
		_:
			draw_circle(skill_dir * 8.0 + Vector2(0, -12), 2.0 + k * 6.0, Color(c, (1.0 - k) * 0.7))


func _draw_overlay() -> void:
	overlay.position.y = float(sheet.get_meta("kin").lower) if sheet.has_meta("kin") else 0.0      # новые герои ниже ростом
	if npc or hp <= 0:
		return
	WorkAnim.draw_bar(self, overlay)
	var ratio := clampf(float(hp) / max_hp, 0.0, 1.0)
	overlay.draw_rect(Rect2(-12, -43, 24, 3), Color(0, 0, 0, 0.75))
	overlay.draw_rect(Rect2(-12, -43, 24 * ratio, 3), Color(0.4, 0.85, 0.4) if ratio > 0.35 else Color(0.9, 0.3, 0.25))


## След удара: дуга (меч), удар о землю (топор), выпад (кинжал). Цвет — по редкости оружия.
func _draw_swing_fx() -> void:
	var w = equip.get("weapon")
	var col := Items.color(w) if w is Dictionary and int(w.rarity) >= 1 else Color(1, 1, 1)
	var k := 1.0 - swing_t / swing_len
	var a := swing_dir.angle()
	match style:
		"slash":
			if k > 0.25:
				draw_arc(Vector2(0, -12), 19, a - 1.3, a - 1.3 + 2.6 * minf(1.0, (k - 0.25) * 1.6), 14, Color(col, (1.0 - k) * 0.9), 2.0)
		"chop":
			if k > 0.6:
				var hit := swing_dir * 16.0 + Vector2(0, -2)
				var r := 4.0 + (k - 0.6) * 30.0
				draw_set_transform(hit, 0, Vector2(1, 0.45))
				draw_arc(Vector2.ZERO, r, 0, TAU, 18, Color(col, (1.0 - k) * 2.0), 1.5)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"stab":
			if k > 0.2 and k < 0.8:
				var from := swing_dir * 8.0 + Vector2(0, -12)
				draw_line(from, from + swing_dir * 20.0, Color(col, 0.8 * (1.0 - k)), 1.5)
				draw_line(from + Vector2(0, 2), from + swing_dir * 14.0 + Vector2(0, 2), Color(col, 0.4 * (1.0 - k)), 1.0)


## Полумесяц удара: широкая залитая дуга перед героем, как в Hades и Hyper Light Drifter.
## Направление чередуется в серии, добивание — шире и больше.
func _draw_arc_swing() -> void:
	var w = equip.get("weapon")
	var tint := Items.color(w) if w is Dictionary and int(w.rarity) >= 1 else Color(0.85, 0.93, 1.0)
	var k := 1.0 - swing_t / swing_len
	var big := swing_phase >= 3
	var spread := 3.6 if big else 2.7
	var outer := 24.0 if big else 19.0
	var dir_sign := -1.0 if swing_phase % 2 == 1 else 1.0
	var head := clampf(k / 0.3, 0.0, 1.0)              # фронт дуги пробегает за ~70 мс
	var tail := clampf((k - 0.3) / 0.45, 0.0, 1.0)     # хвост догоняет и гасит след
	if head <= 0.0 or tail >= 1.0:
		return
	var a := swing_dir.angle()
	var center := Vector2(0, -12 - 5.0 * absf(swing_dir.y)) + swing_dir * 5.0   # спереди и сзади дуга на уровне пояса, а не у ног
	var steps := 16
	var pts_out := PackedVector2Array()
	var pts_in := PackedVector2Array()
	for i in steps + 1:
		var u := lerpf(tail, head, float(i) / steps)
		var ang := a + dir_sign * (u - 0.5) * spread
		var thick := sin(float(i) / steps * PI * 0.5) * (8.0 if big else 6.0)
		var d := Vector2(cos(ang), sin(ang) * 0.75)
		pts_out.append((center + d * outer).round())
		pts_in.append((center + d * (outer - thick)).round())
	var poly := pts_out.duplicate()
	for i in range(steps, -1, -1):
		poly.append(pts_in[i])
	var alpha := 1.0 - tail * 0.7
	draw_colored_polygon(poly, Color(tint, 0.55 * alpha))
	draw_polyline(pts_out, Color(1, 1, 1, 0.95 * alpha), 1.0)
