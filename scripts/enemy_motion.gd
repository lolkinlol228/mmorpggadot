extends RefCounted
## Фазы нарисованных листов 8×3. Физика и длительности удара остаются у хоста.
const KINDS := ["slime", "wolf"]

static func pose(kind: String, time: float, moving: bool, dying: bool, death_time: float,
		windup_left: float, windup_duration: float, lunge_left: float, hit_left: float) -> Vector2i:
	if dying:
		return Vector2i(2+mini(5,int(death_time/0.11)),2)
	if windup_left > 0.0:
		return Vector2i(clampi(int((1.0-windup_left/maxf(0.001,windup_duration))*4.0),0,3),1)
	if lunge_left > 0.0:
		return Vector2i(4+clampi(int((1.0-lunge_left/0.16)*4.0),0,3),1)
	if hit_left > 0.0:
		return Vector2i(0 if hit_left > 0.07 else 1,2)
	return Vector2i(int(time*(10.0 if kind == "slime" else 12.0))%8 if moving or kind == "slime" else 0,0)
