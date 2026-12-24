extends Node2D
## Новые листы из art/redesign/production. Позицию присылает хост, здесь — плавность и анимация.

const Crypt=preload("res://scripts/crypt_roles.gd")
const Patterns=preload("res://scripts/field_patterns.gd")
const MineArc := preload("res://scripts/mine_arc.gd")
const Danger := preload("res://scripts/danger.gd")
const SCORCHED := preload("res://assets/custom/actors/boss_arsonist_embers.png")
const Sheet := preload("res://scripts/sheet_pose.gd")   # листы в раскладке книги врагов
var sheet_rows := 0           # 6 или 8 — новая раскладка, иначе старые 3 ряда
var cast_row := 0
var after_t := 9.0            # секунд с удара
var roar_t := 0.0             # смена этапа боя
const CreatureArt=preload("res://scripts/creature_art.gd")
var art_sheet:Texture2D
var gait_clock:=0.0
var idle_clock:=0.0
const Motion := preload("res://scripts/enemy_motion.gd")
const SPRITES := {
	"slime": {"tex": preload("res://assets/custom/actors/slime.png"), "w": 30, "h": 26, "frames": 8, "fps": 8.0},
	"wolf": {"tex": preload("res://assets/custom/actors/wolf.png"), "w": 40, "h": 26, "frames": 8, "fps": 12.0},
	"golem": {"tex": preload("res://assets/custom/actors/golem.png"), "w": 58, "h": 58, "frames": 8, "fps": 5.0},
	"shell": {"tex": preload("res://assets/custom/actors/shell.png"), "w": 42, "h": 32, "frames": 8, "fps": 6.0},
	"ringer": {"tex": preload("res://assets/custom/actors/ringer.png"), "w": 34, "h": 38, "frames": 8, "fps": 8.0},
	"warden": {"tex": preload("res://assets/custom/actors/warden.png"), "w": 62, "h": 64, "frames": 8, "fps": 5.0},
	"undead": {"tex": preload("res://assets/custom/actors/undead.png"), "w": 32, "h": 38, "frames": 8, "fps": 8.0},
	"boar": {"tex": preload("res://assets/custom/actors/boar.png"), "w": 42, "h": 28, "frames": 8, "fps": 10.0},
	"spider": {"tex": preload("res://assets/custom/actors/spider.png"), "w": 40, "h": 28, "frames": 8, "fps": 10.0},
	"wasp": {"tex": preload("res://assets/custom/actors/wasp.png"), "w": 28, "h": 26, "frames": 8, "fps": 16.0},
	"bear": {"tex": preload("res://assets/custom/actors/bear.png"), "w": 52, "h": 40, "frames": 8, "fps": 8.0},
	"bat": {"tex": preload("res://assets/custom/actors/bat.png"), "w": 36, "h": 26, "frames": 8, "fps": 12.0},
	"looter": {"tex": preload("res://assets/custom/actors/looter.png"), "w": 32, "h": 38, "frames": 8, "fps": 9.0},
	"ember_dog": {"tex": preload("res://assets/custom/actors/ember_dog.png"), "w": 40, "h": 26, "frames": 8, "fps": 12.0},
	"arsonist": {"tex": preload("res://assets/custom/actors/boss_arsonist.png"), "w": 64, "h": 72, "frames": 8, "fps": 9.0},
	"mushroomer": {"tex": preload("res://assets/custom/actors/mushroomer.png"), "w": 32, "h": 36, "frames": 8, "fps": 10.0},
	"firefly": {"tex": preload("res://assets/custom/actors/firefly.png"), "w": 28, "h": 26, "frames": 8, "fps": 10.0},
	"boss_pike": {"tex": preload("res://assets/custom/actors/boss_pike.png"), "w": 112, "h": 64, "frames": 8, "fps": 10.0},
	"boss_mushroom": {"tex": preload("res://assets/custom/actors/boss_mushroom.png"), "w": 96, "h": 96, "frames": 8, "fps": 10.0},
	"drowned": {"tex": preload("res://assets/custom/actors/drowned.png"), "w": 64, "h": 52, "frames": 8, "fps": 9.0},
	"jellyfish": {"tex": preload("res://assets/custom/actors/jellyfish.png"), "w": 44, "h": 52, "frames": 8, "fps": 9.0},
	"founder": {"tex": preload("res://assets/custom/actors/founder.png"), "w": 60, "h": 54, "frames": 8, "fps": 9.0},
	"furnace_machine": {"tex": preload("res://assets/custom/actors/furnace_machine.png"), "w": 72, "h": 64, "frames": 8, "fps": 9.0},
	"boss_severin": {"tex": preload("res://assets/custom/actors/boss_severin.png"), "w": 132, "h": 116, "frames": 8, "fps": 9.0},
	"griffin": {"tex": preload("res://assets/custom/actors/griffin.png"), "w": 88, "h": 80, "frames": 8, "fps": 9.0},
	"stone_bird": {"tex": preload("res://assets/custom/actors/stone_bird.png"), "w": 60, "h": 54, "frames": 8, "fps": 9.0},
	"boss_stormbird": {"tex": preload("res://assets/custom/actors/boss_stormbird.png"), "w": 196, "h": 150, "frames": 8, "fps": 9.0},
	"boss_choir": {"tex": preload("res://assets/custom/actors/boss_choir.png"), "w": 136, "h": 108, "frames": 8, "fps": 9.0},
	"scorpion": {"tex": preload("res://assets/custom/actors/scorpion.png"), "w": 60, "h": 44, "frames": 8, "fps": 9.0},
	"glass_double": {"tex": preload("res://assets/custom/actors/glass_double.png"), "w": 48, "h": 48, "frames": 8, "fps": 9.0},
	"boss_mirror": {"tex": preload("res://assets/custom/actors/boss_mirror.png"), "w": 96, "h": 96, "frames": 8, "fps": 9.0},
	"shield_bandit": {"tex": preload("res://assets/custom/actors/shield_bandit.png"), "w": 48, "h": 48, "frames": 8, "fps": 9.0},
	"bow_bandit": {"tex": preload("res://assets/custom/actors/bow_bandit.png"), "w": 48, "h": 48, "frames": 8, "fps": 9.0},
	"boss_ataman": {"tex": preload("res://assets/custom/actors/boss_ataman.png"), "w": 96, "h": 84, "frames": 8, "fps": 9.0},
	"leech": {"tex": preload("res://assets/custom/actors/leech.png"), "w": 38, "h": 26, "frames": 8, "fps": 10.0},
	"bogman": {"tex": preload("res://assets/custom/actors/bogman.png"), "w": 44, "h": 48, "frames": 8, "fps": 9.0},
	"boss_bog_mother": {"tex": preload("res://assets/custom/actors/boss_bog_mother.png"), "w": 112, "h": 80, "frames": 8, "fps": 9.0},
	"crab": {"tex": preload("res://assets/custom/actors/crab.png"), "w": 36, "h": 26, "frames": 8, "fps": 10.0},
	"water_snake": {"tex": preload("res://assets/custom/actors/water_snake.png"), "w": 40, "h": 24, "frames": 8, "fps": 11.0},
	"shade": {"tex": preload("res://assets/custom/actors/shade.png"), "w": 32, "h": 38, "frames": 1, "fps": 0.0},   # портрет; в бою — shade_view.gd
}

const MINE_KINDS := ["shell", "ringer", "warden"]
# у этих зверей в листе 3 ряда (tools/art/enemy_poses.py): 0 — ходьба, 1 — замах ×2 и удар ×2, 2 — урон, падение, лежит
const POSED := ["slime", "wolf", "boar", "bear", "spider", "wasp", "bat", "undead"]
const DEATH_TIME := 1.4          # падение, полежать, раствориться
const FACES_LEFT := ["founder", "furnace_machine", "boss_severin", "griffin", "stone_bird", "boss_stormbird", "drowned", "jellyfish", "boss_choir", "scorpion", "glass_double", "boss_mirror", "shield_bandit", "bow_bandit", "boss_ataman", "leech", "bogman", "boss_bog_mother", "wolf", "shell", "ringer", "warden", "undead", "boar", "spider", "wasp", "bear", "looter", "ember_dog", "arsonist", "crab", "water_snake", "mushroomer", "firefly", "boss_pike", "boss_mushroom"]
const SETTLE := {"founder": 4, "furnace_machine": 5, "boss_severin": 6, "griffin": 3, "stone_bird": 3, "boss_stormbird": 5, "boss_choir": 6, "scorpion": 4, "leech": 3, "bogman": 4, "boss_bog_mother": 8}            # широкие туши лежат на своей тени, а не над ней
const FLYERS := ["wasp", "bat", "firefly"]                                  # парят над землёй: тень меньше, спрайт покачивается   # в листах эти враги смотрят влево
var phase_elapsed := 0.0
var phase := "":
	set(value):
		if phase != value:
			phase_elapsed = 0.0
			if value == "windup":
				windup(0.8,position+heading*(float(data.get("radius",12))+14.0))
			elif phase == "windup":
				windup_t = 0.0
				if value == "open" and not released: lunge()
		phase = value
var released := false
var heading := Vector2.LEFT
var elite := false
var gold := false            # золотой слизень (world_events.gd)
var mini := false            # малыш или поднятый: мельче обычного
var kind := "slime"
var data: Dictionary = {}
var hp := 1
var max_hp := 1
var target := Vector2.ZERO
var t := 0.0
var hit_t := 0.0
var hold_t := 0.0             # пауза попадания
var face := -1.0
var moving := false
static var hero_level := 1    # уровень своего героя — для цвета уровня врага
var level := 1
var level_label: Label
var windup_t := 0.0           # замах: сколько осталось и сколько всего
var windup_dur := 0.4
var hop_start:=Vector2.ZERO
var warning_mode := "melee"
var ground_mark: Node2D                                # метка удара на земле (danger.gd)
var windup_point := Vector2.ZERO
var lunge_t := 0.0            # выпад после замаха
var lunge_dir := Vector2.ZERO
var evade_t := 0.0            # отскок при уклонении / присед при блоке
var evade_how := ""
var evade_dir := Vector2.ZERO
var dying := false
var knock_t := 0.0            # отдача от попадания
var knock_dir := Vector2.ZERO


func knock(from: Vector2, strength: float) -> void:
	knock_dir = (position - from).normalized() * strength
	knock_t = 0.12
var death_t := 0.0


## Смерть: проиграть падение, полежать и раствориться (узел удаляет себя сам).
func die() -> void:
	dying = true
	set_process(true)                                         # вдали от героя вид спит
	if Sheet.known(sheet_rows):
		hit_t = 0.0
		knock_t = 0.0
		evade_t = 0.0
	if title: title.hide()
	death_t = 0.0
	windup_t = 0.0
	if level_label:
		level_label.visible = false


func windup(dur: float, point: Vector2, mode := "melee") -> void:
	cast_row = int(mode.get_slice(":", 1)) if ":" in mode else 0
	mode = mode.get_slice(":", 0)
	warning_mode = mode
	hop_start=position
	if mode=="cancel":
		windup_t=0.0
		lunge_t=0.0
		released=true
		queue_redraw()
		return
	released = false
	lunge_t = 0.0
	windup_dur = maxf(0.05, dur)
	windup_t = windup_dur
	windup_point = point
	lunge_dir = (point - position).normalized()
	if kind == "arsonist" and cast_row == 2:
		face = 1 if point.x > position.x else -1
	elif absf(lunge_dir.x) > 0.05:
		face = signf(lunge_dir.x)


func lunge() -> void:
	if released or dying: return
	released = true
	windup_t = 0.0
	lunge_t = 0.16
	after_t = 0.0


func evade(how: String) -> void:
	evade_how = how
	evade_t = 0.22
	evade_dir = Vector2.from_angle(randf() * TAU)


var role:="warrior"
const Skeleton=preload("res://scripts/crypt_art.gd")

func release_shot(dir:Vector2)->Vector2:
	if absf(dir.x)>0.05:face=signf(dir.x)
	windup_t=0
	lunge_t=0.16
	released=true
	var scale_factor:=1.35 if elite else 1.0
	var tip:Vector2=Skeleton.TIPS[role]-Vector2(16,35)
	queue_redraw()
	return position+Vector2(0,6)+tip*Vector2(-face,1)*scale_factor

func setup(k: String, pos: Vector2, h: int, mh: int, archetype:="warrior") -> void:
	role=archetype
	mirrored = archetype == "image"
	if mirrored:                                            # отражение Зеркального: всё его, кроме тени
		k = "boss_mirror"
	kind = k
	data = Items.ENEMIES[k]
	sheet_rows = Sheet.rows_of(SPRITES.get(k, SPRITES.slime).tex, int(SPRITES.get(k, SPRITES.slime).h)) if k in ["looter", "founder", "furnace_machine", "boss_severin", "griffin", "stone_bird", "boss_stormbird", "drowned", "jellyfish", "boss_choir", "scorpion", "glass_double", "boss_mirror", "shield_bandit", "bow_bandit", "boss_ataman", "leech", "bogman", "boss_bog_mother", "ember_dog", "arsonist", "crab", "water_snake", "mushroomer", "firefly", "boss_pike", "boss_mushroom"] else 0
	if Sheet.known(sheet_rows):
		art_sheet = preload("res://assets/custom/actors/pike_fry.png") if role == "fry" else (preload("res://assets/custom/actors/leech_egg.png") if role == "egg" else SPRITES[k].tex)
	else:
		art_sheet=Skeleton.new().build(role,SPRITES.undead) if k=="undead" else CreatureArt.new().build(k,SPRITES.get(k,SPRITES.slime))
	idle_clock=randf()*3.6
	position = pos
	target = pos
	hp = h
	max_hp = mh


var mirrored := false
var last_source := Rect2()   # что нарисовано сейчас: отражения в стекле берут отсюда
var last_dest := Rect2()
var last_flip := false
const FAR := 1500.0
var level_tint := Color.TRANSPARENT
var viewer:Node2D
var title:Label
var plate_y:=0.0
var overlay: Node2D          # имя босса и полоска здоровья — поверх зданий


func _ready() -> void:
	t = randf() * 5.0
	overlay = Node2D.new()
	overlay.z_index = 50
	add_child(overlay)
	overlay.draw.connect(_draw_overlay)
	if kind in preload("res://scripts/boss_kinds.gd").FULL:
		var l := Label.new()
		title=l
		l.text = data.name
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(160, 10)
		l.position = Vector2(-80, -66)
		l.add_theme_font_size_override("font_size", 10)
		l.add_theme_color_override("font_color", Color(1, 0.6, 0.35))
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_color_override("font_shadow_color", Color.BLACK)
		overlay.add_child(l)
	level_label = Label.new()
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.size = Vector2(92 if kind=="undead" else 40, 10)
	level_label.add_theme_font_size_override("font_size", 10)
	level_label.add_theme_constant_override("shadow_offset_y", 1)
	level_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	overlay.add_child(level_label)


## Цвет уровня врага относительно героя: серый — слабее, белый — вровень, жёлтый/красный — опасен.
func level_color() -> Color:
	var gap := level - hero_level
	if gap <= -4:
		return Color(0.6, 0.6, 0.62)
	if gap <= 1:
		return Color(0.92, 0.92, 0.9)
	if gap <= 3:
		return Color(1.0, 0.82, 0.35)
	return Color(1.0, 0.35, 0.3)


func flash() -> void:
	hit_t = 0.12


## Пауза попадания: вспышка и отдача стоят на месте, затем идут как обычно.
func hold(sec: float) -> void:
	hold_t = maxf(hold_t, sec)


func _process(delta: float) -> void:
	if hold_t > 0.0 and not dying:
		hold_t = maxf(0.0, hold_t - delta)
		queue_redraw()
		return
	t += delta
	phase_elapsed += delta
	if dying:
		death_t += delta
		if death_t >= DEATH_TIME:
			queue_free()
		queue_redraw()
		overlay.queue_redraw()
		return
	var cam := get_viewport().get_camera_2d()                  # за экраном не рисуем и не считаем походку
	if cam != null and position.distance_squared_to(cam.global_position) > FAR * FAR and target.distance_squared_to(cam.global_position) > FAR * FAR:
		position = target
		hide()
		set_process(false)                                     # разбудит client_session.c_state, когда подойдёт
		return
	hit_t = maxf(0.0, hit_t - delta)
	after_t += delta
	roar_t = maxf(0.0, roar_t - delta)
	if windup_t > 0.0:
		windup_t = maxf(0.0, windup_t - delta)
		if windup_t <= 0.0:
			lunge()                                     # замах закончился — выпад
	lunge_t = maxf(0.0, lunge_t - delta)
	knock_t = maxf(0.0, knock_t - delta)
	evade_t = maxf(0.0, evade_t - delta)
	if title and is_instance_valid(viewer):
		# Когда герой обходит босса с севера, табличка уходит выше обоих.
		var offset:=viewer.position-position
		var lift:=clampf(1.0-(absf(offset.x)-36.0)/34.0,0,1)
		var dy:=clampf(1.0-(offset.y+18.0)/26.0,0,1)*clampf(1.0-(-offset.y-74.0)/32.0,0,1)
		plate_y=roundf(minf(0,offset.y-26)*lift*dy)
		title.position.y=-69+plate_y
	if level_label and title:
		level_label.hide()
		title.text = "%s  ·  ур.%d" % [data.name, level]
	elif level_label:
		var s: Dictionary = SPRITES.get(kind, SPRITES.slime)
		var words: String = ("%s · %d" % [Crypt.NAMES[role],level]) if kind=="undead" else "ур.%d" % level
		var tint: Color = level_color()
		if level_label.text != words:
			level_label.text = words
		if tint != level_tint:                                 # смена цвета перестраивает надпись: только когда он другой
			level_tint = tint
			level_label.add_theme_color_override("font_color", tint)
		level_label.position = Vector2(-level_label.size.x/2, (12.0 if kind in preload("res://scripts/boss_kinds.gd").FULL else 6.0) - s.h - 16.0 + plate_y)
	var dx := target.x - position.x
	if absf(dx) > 0.5 and windup_t<=0.0 and lunge_t<=0.0:
		face = signf(dx)
	moving = position.distance_to(target) > 0.6
	var previous:=position
	# A committed step must land before the recovery pose. Only interpolate
	# toward the position received from the host, never toward the warning.
	if warning_mode=="burst" and windup_t>0:
		position=hop_start.lerp(windup_point,Patterns.flight(1.0-windup_t/windup_dur))
	elif warning_mode=="burst" and lunge_t>0:
		position=windup_point
	elif lunge_t>0 and warning_mode=="melee" and kind not in MINE_KINDS:
		position = position.lerp(target, 1.0-exp(-36.0*delta))
	else:
		position = position.lerp(target, minf(1.0, delta * 10.0))
	if moving:
		gait_clock+=position.distance_to(previous)/maxf(1.0,float(data.get("speed",1)))
		idle_clock=0.0
	else:idle_clock+=delta
	_mark_ground()
	queue_redraw()
	overlay.queue_redraw()


func _draw() -> void:
	var s: Dictionary = SPRITES.get(kind, SPRITES.slime)
	var w: int = s.w
	var h: int = s.h
	var fps: float = s.fps if (moving or kind not in ["wolf", "boar", "spider", "bear"]) else 0.0
	var frame := int(t * fps) % int(s.frames)
	var row := 0
	if Sheet.known(sheet_rows):
		var cell := Sheet.pose({"kind": kind, "rows": sheet_rows, "moving": moving, "gait": gait_clock, "idle": idle_clock, "dying": dying, "death": death_t,
			"windup": windup_t, "windup_dur": windup_dur, "after": after_t, "row": cast_row, "hit": hit_t, "roar": roar_t})
		frame = cell.x
		row = cell.y
	elif kind in Motion.KINDS:
		var pose := Motion.pose(kind,gait_clock if moving and kind not in ["slime","bat","wasp"] else t,moving,dying,death_t,windup_t,windup_dur,lunge_t,maxf(hit_t,evade_t),phase,phase_elapsed)
		frame = pose.x
		row = pose.y
		if not moving and row==0 and kind not in ["slime","bat","wasp"] and art_sheet:
			var rest:=fmod(idle_clock,4.6)
			row=art_sheet.get_height()/h-1
			frame=1 if rest>3.5 and rest<3.72 else (2 if rest>=3.72 and rest<4.03 else (3 if rest>=4.03 and rest<4.13 else 0))
	elif kind in POSED:                                    # боевые кадры важнее ходьбы
		if dying:
			row = 2
			frame = 1 if death_t < 0.25 else 2
		elif windup_t > 0.0:
			row = 1
			frame = 0 if windup_t > windup_dur * 0.5 else 1
		elif lunge_t > 0.0:
			row = 1
			frame = 2 if lunge_t > 0.08 else 3
		elif hit_t > 0.0 or evade_t > 0.0:
			row = 2
			frame = 0
	var foot := 12.0 if kind in preload("res://scripts/boss_kinds.gd").FULL else 6.0
	draw_set_transform(Vector2(0, foot), 0, Vector2(1, 0.35))
	var lift:=Patterns.lift(1.0-windup_t/windup_dur) if warning_mode=="burst" and windup_t>0 else 0.0
	if not mirrored:
		draw_circle(Vector2.ZERO, w * (0.25 if kind in FLYERS or kind == "arsonist" else 0.42)-lift*0.15, Color(0, 0, 0, 0.3-lift*0.005))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if kind == "boss_pike" and windup_t > 0.0:
		if cast_row == 6 and windup_t < 0.32:
			foot -= roundf(sin(PI * windup_t / 0.32) * 26.0)
		elif cast_row == 5 and windup_t < 0.65:
			Danger.ticks(self, Vector2.ZERO, 19.0, Color.SKY_BLUE)
			return
	if kind in FLYERS and not dying:
		foot -= 12.0 + sin(t * 6.0) * 2.0                       # в воздухе над своей тенью
	elif kind in FLYERS:
		foot -= 12.0 * maxf(0.0, 1.0 - death_t / 0.25)          # убитый летун падает на землю
	var tint := Color(1, 0.45, 0.45) if hit_t > 0.0 else (Color.PLUM if elite and kind != "arsonist" else Color.WHITE)
	if kind == "boss_mushroom" and hit_t <= 0.0:
		tint = Color(0.86,0.83,0.9).lerp(Color(1.26,1.4,1.6),World.night)
	if gold:
		tint = Color(2.6, 1.3, 0.35) if hit_t <= 0.0 else Color(3.0, 2.4, 1.6)
	var off := Vector2(0,-lift)
	var squash := Vector2.ONE
	if windup_t > 0.0:                                   # замах: присел, дрожит, наливается красным
		var k := 1.0 - windup_t / windup_dur
		if not Sheet.known(sheet_rows): # У новых листов перенос веса уже есть в кадрах.
			if kind in Motion.KINDS:
				if warning_mode!="burst" and kind!="undead":off = -lunge_dir*1.5*k
			else:
				squash = Vector2(1.0+0.12*k,1.0-0.12*k)
				off = Vector2(sin(t*60.0)*k*1.2,0)-lunge_dir*3.0*k
		tint = tint.lerp(Color(1.0, 0.5, 0.3), 0.6 * k)
	if lunge_t > 0.0 and warning_mode not in Patterns.REACH and kind!="undead" and not Sheet.known(sheet_rows):
		# Host already moves the enemy. Keep heavy contact poses planted.
		var reach:=1.0 if kind in Motion.WEIGHTY else (3.0 if kind in Motion.QUICK else 2.0)
		off += lunge_dir * reach * sin(lunge_t / 0.16 * PI)
	if knock_t > 0.0:
		off += knock_dir * (knock_t / 0.12)
	if evade_t > 0.0:
		if evade_how == "dodge":
			off += evade_dir * 10.0 * sin(evade_t / 0.22 * PI)
			tint.a = 0.7
		else:
			if not Sheet.known(sheet_rows):
				squash *= Vector2(1.08, 0.92)
			tint = tint.lerp(Color(0.8, 0.85, 1.0), 0.5)
	if kind in MINE_KINDS and hit_t <= 0.0 and phase == "open":
		tint = Color(0.6, 1.0, 0.9)          # окно уязвимости после замаха
	var right := heading.x > 0.0 if kind in MINE_KINDS else face > 0.0   # щит панцирника смотрит туда же, куда его броня
	var big := 1.35 if elite and kind != "arsonist" else (0.7 if mini and not mirrored else 1.0)                         # вожак крупнее остальных
	draw_set_transform(Vector2(0, foot) * (1.0 - big * squash.y) + off.round(), 0, Vector2((-big if (kind in FACES_LEFT and right) else big) * squash.x, big * squash.y))
	if dying:
		tint = Color(tint, clampf((DEATH_TIME - death_t) / 0.5, 0.0, 1.0))      # растворяется в конце
	var dest := Rect2(-w / 2.0, foot - h + (int(SETTLE.get(kind, 0)) if Sheet.known(sheet_rows) else 3), w, h)
	var source := Rect2(frame * w, row * h, w, h)
	last_source = source
	last_dest = dest
	last_flip = kind in FACES_LEFT and right
	if kind == "boss_mirror" and not mirrored and not dying:          # по этой тени отличают настоящего
		draw_set_transform_matrix(Transform2D(Vector2(-1 if last_flip else 1, 0), Vector2(-0.8, 0.2), Vector2(0, foot - 3)))
		draw_texture_rect_region(art_sheet, Rect2(dest.position - Vector2(0, foot - 3), dest.size), source, Color(0.05, 0.07, 0.12, 0.42))
		draw_set_transform(Vector2(0, foot) * (1.0 - big * squash.y) + off.round(), 0, Vector2((-big if last_flip else big) * squash.x, big * squash.y))
	if kind == "arsonist" and ((row == 2 and frame in [4, 5]) or (row == 3 and frame == 4)):
		var trail := frame if row == 2 else 6
		draw_texture_rect_region(SCORCHED, dest, Rect2(trail * w, 0, w, h), Color(1, 1, 1, 0.8))
	draw_texture_rect_region(art_sheet if art_sheet else s.tex, dest, source, tint)
	if kind == "arsonist" and not dying and hp * 10 <= max_hp * 7:
		draw_texture_rect_region(SCORCHED, dest, source, tint)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


## Метка на земле там, куда придёт удар: жар доходит до края к концу замаха.
func _mark_ground() -> void:
	var area := {}
	var at := position
	var ink := Color("ff9060")
	var look := "hit"
	var k := 1.0 - windup_t / windup_dur
	var hit := false
	if dying:
		pass
	elif kind in ["shell", "warden"]:
		if phase == "windup":
			area = {"shape": "cone", "r": data.radius + MineArc.REACH, "half": acos(MineArc.STRIKE_DOT), "dir": heading}
			k = phase_elapsed / 0.8
	elif warning_mode in Patterns.REACH:
		if windup_t > 0.0 or lunge_t > 0.0:
			hit = windup_t <= 0.0
			area = Patterns.area(warning_mode, windup_point - position)
			at += area.at
			ink = Color(Patterns.TINT[warning_mode])
			look = warning_mode
			if hit:
				k = 1.0 - lunge_t / 0.16
	elif windup_t > 0.0 and warning_mode != "cast":
		if warning_mode == "melee":
			at = windup_point
			area = {"shape": "circle", "r": float(data.radius) + preload("res://scripts/enemy_combat.gd").HIT_RADIUS}
		else:
			var shot := warning_mode == "projectile"
			var way := windup_point - position + (lunge_dir * 60.0 if shot else Vector2.ZERO)
			if not way.is_zero_approx():
				area = {"shape": "line", "r": way.length(), "dir": way, "width": preload("res://scripts/host_shots.gd").PLAYER_R if shot else float(data.radius) + 10.0}
	if area.is_empty():
		if ground_mark:
			ground_mark.visible = false
		return
	if ground_mark == null:
		ground_mark = Danger.under(self)
	ground_mark.position = at
	ground_mark.lay(area, ink, look, Danger.HIT if hit else Danger.SWING, k, t)


func _draw_overlay() -> void:
	if dying:
		return                                          # у павшего врага нет полоски здоровья
	if phase == "ring":
		var marker:=Vector2(48,-55+plate_y) if kind=="warden" else Vector2(28,-37+plate_y)
		_draw_bell(marker)
	if kind in ["shell", "warden"] and phase not in ["open","windup"]:
		var angle := heading.angle()
		var half:=acos(MineArc.ARMOR_DOT)
		Danger.ticks(overlay, Vector2.ZERO, data.radius+4, Color.LIGHT_STEEL_BLUE, angle-half, half*2.0)
	if kind == "boss_mirror":
		return                                          # здоровье настоящего видно только в полосе наверху
	if hp < max_hp or kind in preload("res://scripts/boss_kinds.gd").FULL:
		var s: Dictionary = SPRITES.get(kind, SPRITES.slime)
		var bw: float = s.w * 0.9
		var ratio := clampf(float(hp) / max_hp, 0.0, 1.0)
		var y: float = (12.0 if kind in preload("res://scripts/boss_kinds.gd").FULL else 6.0) - s.h - 5.0 + plate_y
		overlay.draw_rect(Rect2(-bw / 2, y, bw, 3), Color(0, 0, 0, 0.7))
		overlay.draw_rect(Rect2(-bw / 2, y, bw * ratio, 3), Color(0.85, 0.22, 0.2))

# Hand-drawn brass icon. Keep the clapper out of the health bar.
const BELL=[
 ".....kkk.....",
 ".....kgk.....",
 "....ktttk....",
 "...kghgttk...",
 "...khggttk...",
 "...khgtttk...",
 "...kggttbk...",
 "..kgtttttbk..",
 ".khgggggttbk.",
 ".kkkkkkkkkkk."
]
static var bell_icon:Texture2D
func _draw_bell(at:Vector2):
	if not bell_icon:
		var img:=Image.create(13,10,false,Image.FORMAT_RGBA8)
		var palette={"k":Color("352535"),"h":Color("fff5bb"),"g":Color("ffda72"),"t":Color("d68a38"),"b":Color("965033")}
		for y in BELL.size():
			for x in 13:
				if BELL[y][x]!=".":img.set_pixel(x,y,palette[BELL[y][x]])
		bell_icon=ImageTexture.create_from_image(img)
	var beat:=int(phase_elapsed*10)%8
	overlay.draw_texture(bell_icon,at-Vector2(6,6))
	overlay.draw_rect(Rect2(at+Vector2([-1,0,1,2,1,0,-1,-2][beat]-1,4),Vector2(3,2)),Color("ffce62"))
	if beat%4<2:
		var gap:=8+beat%4*2
		for side in [-1,1]:
			overlay.draw_rect(Rect2(at+Vector2(side*gap,-3),Vector2(1,4)),Color("ffdf98"))
			for y in [-4,1]:
				overlay.draw_rect(Rect2(at+Vector2(side*(gap-1),y),Vector2.ONE),Color("ffdf98"))
