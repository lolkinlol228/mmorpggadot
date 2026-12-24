extends Camera2D
## Камера своего героя. Держит бой на виду: у края локации выходит за край на ширину панелей,
## поэтому враг в углу не прячется за мини-картой, а в бою сдвигается к врагу.

const PAD := {"left": 120, "top": 104, "right": 156, "bottom": 84}   # место под портрет, карту и умения
const LEAD := Vector2(64, 40)        # насколько камера сдвигается к врагу
const SIGHT := 190.0
const BOSS_SIGHT := 280.0
const BOSSES := preload("res://scripts/boss_kinds.gd").STAGED

var game
var lead := Vector2.ZERO


func follow(delta: float) -> void:
	var here: Vector2 = game.my_pos
	var bounds: Rect2 = World.region_rect(here).grow_individual(PAD.left, PAD.top, PAD.right, PAD.bottom)
	# область уже экрана — центрируем её, иначе камера прижимается к левому краю и герой уходит за правый
	var view: Vector2 = game.get_viewport().get_visible_rect().size / zoom
	if bounds.size.x < view.x:
		bounds.position.x = bounds.get_center().x - view.x * 0.5
		bounds.size.x = view.x
	if bounds.size.y < view.y:
		bounds.position.y = bounds.get_center().y - view.y * 0.5
		bounds.size.y = view.y
	limit_left = int(bounds.position.x)
	limit_top = int(bounds.position.y)
	limit_right = int(bounds.end.x)
	limit_bottom = int(bounds.end.y)
	lead = lead.lerp(_toward_fight(here), 1.0 - exp(-delta * 3.0))
	position = here + lead.round()


## Куда смотреть в бою: к боссу, а без него — к середине ближних врагов.
func _toward_fight(here: Vector2) -> Vector2:
	var sum := Vector2.ZERO
	var count := 0
	for v in fighters(game, here):
		if v.kind in BOSSES:
			return ((v.position - here) * 0.4).clamp(-LEAD, LEAD)
		sum += v.position - here
		count += 1
	return (sum / count * 0.3).clamp(-LEAD, LEAD) if count > 0 else Vector2.ZERO


## Живые враги рядом с героем в его локации; боссы идут первыми и видны дальше.
static func fighters(game, here: Vector2) -> Array:
	var bosses := []
	var others := []
	for v in game.enemy_views.values():
		if not is_instance_valid(v) or v.dying:
			continue
		var d: float = v.position.distance_to(here)
		if d >= maxf(BOSS_SIGHT, SIGHT) or World.region_at(v.position) != World.region_at(here):
			continue
		if v.kind in BOSSES and d < BOSS_SIGHT:
			bosses.append(v)
		elif d < SIGHT and (v.hp < v.max_hp or v.windup_t > 0.0):
			others.append(v)
	return bosses + others
