extends RefCounted
## Фазы нарисованных листов 8×3/4. Физика и длительности удара остаются у хоста.
const KINDS := ["slime","wolf","golem","boar","bear","bat","wasp","spider","undead","shell","ringer","warden"]
const FPS := {"slime":8.0,"wolf":12.0,"golem":5.0,"boar":10.0,"bear":8.0,"bat":12.0,"wasp":16.0,"spider":10.0,"undead":8.0,"shell":6.0,"ringer":8.0,"warden":5.0}

static func pose(kind: String, time: float, moving: bool, dying: bool, death_time: float,
		windup_left: float, windup_duration: float, lunge_left: float, hit_left: float,
		phase: String = "", phase_time: float = 0.0) -> Vector2i:
	if dying:
		return Vector2i(2+mini(5,int(death_time/0.11)),2)
	if windup_left > 0.0:
		return Vector2i(clampi(int((1.0-windup_left/maxf(0.001,windup_duration))*4.0),0,3),1)
	if lunge_left > 0.0:
		return Vector2i(4+clampi(int((1.0-lunge_left/0.16)*4.0),0,3),1)
	if hit_left > 0.0:
		return Vector2i(0 if hit_left > 0.07 else 1,2)
	if kind in ["ringer","warden"] and phase == "ring":
		return Vector2i(int(phase_time*10.0)%8,3)
	if kind == "shell" and phase == "open":
		return Vector2i(int(phase_time*8.0)%8,3)
	return Vector2i(int(time*float(FPS.get(kind,8.0)))%8 if moving or kind in ["slime","bat","wasp"] else 0,0)
