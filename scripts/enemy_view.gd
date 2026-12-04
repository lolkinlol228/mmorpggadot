extends Node2D
## Новые листы из art/redesign/production. Позицию присылает хост, здесь — плавность и анимация.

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
}

const MINE_KINDS := ["shell", "ringer", "warden"]
# у этих зверей в листе 3 ряда (tools/art/enemy_poses.py): 0 — ходьба, 1 — замах ×2 и удар ×2, 2 — урон, падение, лежит
const POSED := ["slime", "wolf", "boar", "bear", "spider", "wasp", "bat", "undead"]
const DEATH_TIME := 1.4          # падение, полежать, раствориться
const FACES_LEFT := ["wolf", "shell", "ringer", "warden", "undead", "boar", "spider", "wasp", "bear"]
const FLYERS := ["wasp", "bat"]                                  # парят над землёй: тень меньше, спрайт покачивается   # в листах эти враги смотрят влево
var phase_elapsed := 0.0
var phase := "":
	set(value):
		if phase != value:
			phase_elapsed = 0.0
			if value == "windup":
				windup(0.8,position+heading*(float(data.get("radius",12))+14.0))
			elif phase == "windup":
				windup_t = 0.0
				if value == "open": lunge()
		phase = value
var heading := Vector2.LEFT
var elite := false
var kind := "slime"
var data: Dictionary = {}
var hp := 1
var max_hp := 1
var target := Vector2.ZERO
var t := 0.0
var hit_t := 0.0
var face := -1.0
var moving := false
static var hero_level := 1    # уровень своего героя — для цвета уровня врага
var level := 1
var level_label: Label
var windup_t := 0.0           # замах: сколько осталось и сколько всего
var windup_dur := 0.4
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
	death_t = 0.0
	windup_t = 0.0
	if level_label:
		level_label.visible = false


func windup(dur: float, point: Vector2) -> void:
	windup_dur = maxf(0.05, dur)
	windup_t = windup_dur
	windup_point = point
	lunge_dir = (point - position).normalized()


func lunge() -> void:
	lunge_t = 0.16


func evade(how: String) -> void:
	evade_how = how
	evade_t = 0.22
	evade_dir = Vector2.from_angle(randf() * TAU)


func setup(k: String, pos: Vector2, h: int, mh: int) -> void:
	kind = k
	data = Items.ENEMIES[k]
	position = pos
	target = pos
	hp = h
	max_hp = mh


var overlay: Node2D          # имя босса и полоска здоровья — поверх зданий


func _ready() -> void:
	t = randf() * 5.0
	overlay = Node2D.new()
	overlay.z_index = 50
	add_child(overlay)
	overlay.draw.connect(_draw_overlay)
	if kind in ["golem", "warden"]:
		var l := Label.new()
		l.text = data.name
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(160, 10)
		l.position = Vector2(-80, -66)
		l.add_theme_font_size_override("font_size", 9)
		l.add_theme_color_override("font_color", Color(1, 0.6, 0.35))
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_color_override("font_shadow_color", Color.BLACK)
		overlay.add_child(l)
	level_label = Label.new()
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.size = Vector2(40, 10)
	level_label.add_theme_font_size_override("font_size", 9)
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


func _process(delta: float) -> void:
	t += delta
	phase_elapsed += delta
	if dying:
		death_t += delta
		if death_t >= DEATH_TIME:
			queue_free()
		queue_redraw()
		overlay.queue_redraw()
		return
	hit_t = maxf(0.0, hit_t - delta)
	if windup_t > 0.0:
		windup_t = maxf(0.0, windup_t - delta)
		if windup_t <= 0.0:
			lunge()                                     # замах закончился — выпад
	lunge_t = maxf(0.0, lunge_t - delta)
	knock_t = maxf(0.0, knock_t - delta)
	evade_t = maxf(0.0, evade_t - delta)
	if level_label:
		var s: Dictionary = SPRITES.get(kind, SPRITES.slime)
		level_label.text = "ур.%d" % level
		level_label.add_theme_color_override("font_color", level_color())
		level_label.position = Vector2(-20, (12.0 if kind in ["golem", "warden"] else 6.0) - s.h - 16.0)
	var dx := target.x - position.x
	if absf(dx) > 0.5:
		face = signf(dx)
	moving = position.distance_to(target) > 0.6
	position = position.lerp(target, minf(1.0, delta * 10.0))
	queue_redraw()
	overlay.queue_redraw()


func _draw() -> void:
	var s: Dictionary = SPRITES.get(kind, SPRITES.slime)
	var w: int = s.w
	var h: int = s.h
	var fps: float = s.fps if (moving or kind not in ["wolf", "boar", "spider", "bear"]) else 0.0
	var frame := int(t * fps) % int(s.frames)
	var row := 0
	if kind in Motion.KINDS:
		var pose := Motion.pose(kind,t,moving,dying,death_t,windup_t,windup_dur,lunge_t,maxf(hit_t,evade_t),phase,phase_elapsed)
		frame = pose.x
		row = pose.y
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
	var foot := 12.0 if kind in ["golem", "warden"] else 6.0
	draw_set_transform(Vector2(0, foot), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, w * (0.25 if kind in FLYERS else 0.42), Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if kind in FLYERS and not dying:
		foot -= 12.0 + sin(t * 6.0) * 2.0                       # в воздухе над своей тенью
	elif kind in FLYERS:
		foot -= 12.0 * maxf(0.0, 1.0 - death_t / 0.25)          # убитый летун падает на землю
	var tint := Color(1, 0.45, 0.45) if hit_t > 0.0 else (Color.PLUM if elite else Color.WHITE)
	var off := Vector2.ZERO
	var squash := Vector2.ONE
	if windup_t > 0.0:                                   # замах: присел, дрожит, наливается красным
		var k := 1.0 - windup_t / windup_dur
		if kind in Motion.KINDS:
			off = -lunge_dir*1.5*k
		else:
			squash = Vector2(1.0+0.12*k,1.0-0.12*k)
			off = Vector2(sin(t*60.0)*k*1.2,0)-lunge_dir*3.0*k
		tint = tint.lerp(Color(1.0, 0.5, 0.3), 0.6 * k)
		_draw_warning(k)
	if lunge_t > 0.0:
		off += lunge_dir * 9.0 * sin(lunge_t / 0.16 * PI)
	if knock_t > 0.0:
		off += knock_dir * (knock_t / 0.12)
	if evade_t > 0.0:
		if evade_how == "dodge":
			off += evade_dir * 10.0 * sin(evade_t / 0.22 * PI)
			tint.a = 0.7
		else:
			squash *= Vector2(1.08, 0.92)
			tint = tint.lerp(Color(0.8, 0.85, 1.0), 0.5)
	if kind in MINE_KINDS and hit_t <= 0.0 and phase == "open":
		tint = Color(0.6, 1.0, 0.9)          # окно уязвимости после замаха
	var right := heading.x > 0.0 if kind in ["shell", "warden"] else face > 0.0   # щит панцирника смотрит туда же, куда его броня
	var big := 1.35 if elite else 1.0                         # вожак крупнее остальных
	draw_set_transform(Vector2(0, foot) * (1.0 - big * squash.y) + off, 0, Vector2((-big if (kind in FACES_LEFT and right) else big) * squash.x, big * squash.y))
	if dying:
		tint = Color(tint, clampf((DEATH_TIME - death_t) / 0.5, 0.0, 1.0))      # растворяется в конце
	draw_texture_rect_region(s.tex, Rect2(-w / 2.0, foot - h + 3, w, h), Rect2(frame * w, row * h, w, h), tint)   # +3: запас холста
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


## Красная метка там, куда придёт удар: дуга заполняется к концу замаха.
func _draw_warning(k: float) -> void:
	var at := windup_point - position
	var r := float(data.radius) + 14.0
	draw_set_transform(at, 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, r * k, Color(1.0, 0.2, 0.15, 0.22))
	draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color(1.0, 0.3, 0.2, 0.7), 1.5)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _draw_overlay() -> void:
	if dying:
		return                                          # у павшего врага нет полоски здоровья
	if phase == "ring":
		var at := Vector2(0, -51)
		overlay.draw_circle(at, 5, Color.GOLD)
		overlay.draw_rect(Rect2(at + Vector2(-7, 0), Vector2(14, 3)), Color.GOLD)
		overlay.draw_circle(at + Vector2(0, 5), 2, Color.ORANGE)
	if kind in ["shell", "warden"] and phase != "open":
		var angle := heading.angle()
		var windup := phase == "windup"
		overlay.draw_arc(Vector2.ZERO, data.radius + (24 if windup else 4), angle - 1, angle + 1, 16, Color.ORANGE_RED if windup else Color.LIGHT_STEEL_BLUE, 3)
	if hp < max_hp or kind in ["golem", "warden"]:
		var s: Dictionary = SPRITES.get(kind, SPRITES.slime)
		var bw: float = s.w * 0.9
		var ratio := clampf(float(hp) / max_hp, 0.0, 1.0)
		var y: float = (12.0 if kind in ["golem", "warden"] else 6.0) - s.h - 5.0
		overlay.draw_rect(Rect2(-bw / 2, y, bw, 3), Color(0, 0, 0, 0.7))
		overlay.draw_rect(Rect2(-bw / 2, y, bw * ratio, 3), Color(0.85, 0.22, 0.2))
