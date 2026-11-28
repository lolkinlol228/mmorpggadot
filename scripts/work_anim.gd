extends RefCounted
## Анимация работы героя (добыча, разделка, рыбалка, ремесло): инструмент в руке, удары по источнику
## с частицами и звуком, полоска прогресса над головой. Состояние — в player_view (work_*),
## начало и конец присылает хост (c_work).

## инструмент, интервал удара (с), цвет частиц, звук удара
const KINDS := {
	"wood": ["axe", 0.55, Color(0.62, 0.45, 0.26), "hit"],
	"ore": ["pick", 0.6, Color(0.75, 0.72, 0.68), "hit_stone"],
	"hide": ["knife", 0.4, Color(0.55, 0.12, 0.12), "hit"],
	"fish": ["rod", 1.4, Color(0.55, 0.75, 0.95), "drop"],
	"cloth": ["sickle", 0.5, Color(0.72, 0.8, 0.45), "swing"],
	"herb": ["sickle", 0.5, Color(0.45, 0.8, 0.4), "swing"],
	"craft": ["hammer", 0.5, Color(1.0, 0.7, 0.3), "hit_stone"],
}
const NAMES := {"wood": "рубка", "ore": "добыча руды", "hide": "разделка", "fish": "рыбалка",
	"cloth": "сбор волокна", "herb": "сбор трав", "craft": "ковка"}
const WOOD := Color(0.45, 0.31, 0.19)
const METAL := Color(0.72, 0.74, 0.78)


## Каждый кадр: следующий удар — частицы у источника и звук.
static func tick(v, delta: float) -> void:
	if v.work_kind == "":
		return
	v.work_t += delta
	var k: Array = KINDS.get(v.work_kind, KINDS.wood)
	var beat := int(v.work_t / float(k[1]))
	if beat != v.work_beat:
		v.work_beat = beat
		var at: Vector2 = v.work_at if v.work_at != Vector2.ZERO else v.position + v.facing * 14.0
		var hit := at + Vector2(randf_range(-4, 4), randf_range(-10, -2))
		var game = v.get_tree().current_scene
		if game != null and game.get("fx") != null:
			game.fx.burst(hit, k[2], 6 if v.work_kind != "fish" else 4, false)
		if game != null and (v.is_me or v._near_me()):
			Sfx.play_at(k[3], v.position, game.my_pos, randf_range(0.9, 1.1))


## Кадр листа: замах-удар в такт работе (рыбалка — стоит с удочкой).
static func frame(v) -> int:
	var k: Array = KINDS.get(v.work_kind, KINDS.wood)
	if v.work_kind == "fish":
		return 19
	var phase := fmod(v.work_t, float(k[1])) / float(k[1])
	return 13 + mini(2, int(phase * 3.0))


## Инструмент поверх героя: поворот за фазой удара, рыбалка — леска с поплавком.
static func draw(v) -> void:
	if v.work_kind == "":
		return
	var k: Array = KINDS.get(v.work_kind, KINDS.wood)
	var side := 1.0 if v.facing.x >= 0.0 else -1.0
	var hand := Vector2(5.0 * side, -13.0)
	if k[0] == "rod":
		var tip := hand + Vector2(18.0 * side, -12.0)
		v.draw_line(hand, tip, WOOD, 1.5)
		var bob: Vector2 = (v.work_at - v.position) if v.work_at != Vector2.ZERO else Vector2(30.0 * side, 6.0)
		bob += Vector2(0, sin(v.work_t * 3.0) * 1.5)
		v.draw_line(tip, bob, Color(0.9, 0.9, 0.9, 0.6), 1.0)
		v.draw_circle(bob, 2.0, Color(0.95, 0.3, 0.25))
		v.draw_arc(bob + Vector2(0, 2), 3.0 + fmod(v.work_t * 4.0, 4.0), 0, TAU, 12, Color(0.8, 0.9, 1.0, 0.5), 1.0)
		return
	var phase := fmod(v.work_t, float(k[1])) / float(k[1])
	var swing := lerpf(-2.2, 0.5, smoothstep(0.0, 0.55, phase)) if phase < 0.55 else lerpf(0.5, -0.4, (phase - 0.55) / 0.45)
	var a := (swing if side > 0 else PI - swing)
	var dir := Vector2.from_angle(a)
	var length := {"axe": 13.0, "pick": 13.0, "knife": 7.0, "sickle": 9.0, "hammer": 11.0}.get(k[0], 10.0)
	var head := hand + dir * length
	v.draw_line(hand, head, WOOD if k[0] != "knife" else METAL, 2.0)
	var across := dir.orthogonal() * side
	match k[0]:
		"axe":
			v.draw_colored_polygon(PackedVector2Array([head, head - dir * 4.0 + across * 4.0, head - dir * 5.0 - across * 1.0]), METAL)
		"pick":
			v.draw_line(head + across * 5.0, head - across * 5.0, METAL, 2.0)
		"sickle":
			v.draw_arc(head + across * 3.0, 4.0, a - 1.6, a + 1.4, 8, METAL, 1.5)
		"hammer":
			v.draw_rect(Rect2(head - Vector2(3, 3), Vector2(6, 6)), Color(0.4, 0.4, 0.45))
		"knife":
			v.draw_line(head, head + dir * 3.0, Color(0.9, 0.9, 0.95), 1.0)


## Полоска прогресса над головой (рисуется на слое имени, поверх деревьев).
static func draw_bar(v, canvas: CanvasItem) -> void:
	if v.work_kind == "" or v.work_total <= 0.0:
		return
	var ratio := clampf(v.work_t / v.work_total, 0.0, 1.0)
	canvas.draw_rect(Rect2(-12, -42, 24, 4), Color(0, 0, 0, 0.75))
	canvas.draw_rect(Rect2(-11, -41, 22 * ratio, 2), Color(1.0, 0.82, 0.35))
