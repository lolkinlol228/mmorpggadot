extends "res://scripts/enemy_view.gd"
## Тень из Разлома: тот же герой, чьи удары она повторяет, — его вещи, его походка, но из лилового дыма.
const PlayerView := preload("res://scripts/player_view.gd")
const SMOKE := Color(0.62, 0.42, 1.0)
const INK := """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	vec3 dark = vec3(0.07, 0.04, 0.14);
	vec3 mid = vec3(0.27, 0.16, 0.50);
	vec3 high = vec3(0.80, 0.62, 1.0);
	c.rgb = l < 0.45 ? mix(dark, mid, floor(l / 0.15) / 2.0) : mix(mid, high, floor(min(l - 0.3, 0.6) / 0.15) / 4.0);
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
"""
static var ink: ShaderMaterial

var game
var image: Node2D
var worn_as := 0


func setup(k: String, pos: Vector2, h: int, mh: int, archetype := "warrior") -> void:
	role = archetype
	kind = k
	data = Items.ENEMIES[k]
	position = pos
	target = pos
	hp = h
	max_hp = mh


func _ready() -> void:
	super()
	if ink == null:
		ink = ShaderMaterial.new()
		ink.shader = Shader.new()
		ink.shader.code = INK
	image = PlayerView.new()
	image.npc = true
	image.position = position
	image.target = position
	image.material = ink
	_wear()
	get_parent().add_child.call_deferred(image)
	tree_exiting.connect(func():
		if is_instance_valid(image):
			image.queue_free())


## Чей облик сейчас у Тени: того, чьи удары она повторяет.
func _wear() -> void:
	var pid: int = int(game.event_view.state.get("copy", -1)) if game.event_view != null else -1
	if not game.player_views.has(pid):
		pid = worn_as if worn_as != 0 else int(game.my_id)
	var v = game.player_views.get(pid)
	if v == null or (pid == worn_as and image.equip.hash() == v.equip.hash()):
		return
	worn_as = pid
	image.look = v.look
	image.equip = v.equip.duplicate(true)
	if image.is_inside_tree():
		image.set_equip(image.equip)


func _process(delta: float) -> void:
	super(delta)
	if not is_instance_valid(image):
		return
	_wear()
	level_label.text = "Тень · ур.%d" % level
	image.target = target
	if windup_t > 0.0:
		image.facing = lunge_dir
	elif moving:
		image.facing = position.direction_to(target)
	var glow := 2.4 if hit_t > 0.0 else (1.0 + 0.9 * (1.0 - windup_t / windup_dur) if windup_t > 0.0 else 1.0)
	image.modulate = Color(glow, glow, glow, clampf((DEATH_TIME - death_t) / DEATH_TIME, 0.0, 1.0) if dying else 0.92)


func lunge() -> void:
	var fresh := not released and not dying
	super()
	if fresh and is_instance_valid(image):
		image.swing(lunge_dir)


func _draw() -> void:
	var a := clampf((DEATH_TIME - death_t) / DEATH_TIME, 0.0, 1.0) if dying else 1.0
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 13.0, Color(0.16, 0.07, 0.3, 0.5 * a))
	draw_arc(Vector2.ZERO, 14.0 + sin(t * 4.0), 0, TAU, 24, Color(SMOKE, 0.7 * a), 1.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for i in 10:                                         # дым поднимается от ног; после смерти разлетается
		var k := fmod(t * 0.7 + i * 0.1, 1.0)
		var at := Vector2(sin(i * 2.3 + t * 1.6) * (9.0 + (30.0 * (1.0 - a))), -k * (34.0 + 30.0 * (1.0 - a)))
		draw_rect(Rect2(at.round(), Vector2.ONE * (3.0 if k < 0.4 else 2.0)), Color(SMOKE, 0.6 * (1.0 - k) * a))
