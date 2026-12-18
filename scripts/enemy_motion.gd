extends RefCounted
## Фазы нарисованных листов 8×3/4. Физика и длительности удара остаются у хоста.
const KINDS := ["slime","wolf","golem","boar","bear","bat","wasp","spider","undead","shell","ringer","warden","looter","ember_dog","crab","water_snake"]
const FPS := {"slime":8.0,"wolf":12.0,"golem":5.0,"boar":10.0,"bear":8.0,"bat":12.0,"wasp":16.0,"spider":10.0,"undead":8.0,"shell":6.0,"ringer":8.0,"warden":5.0,"looter":9.0,"ember_dog":12.0,"crab":10.0,"water_snake":11.0}

const WEIGHTY=["golem","warden","shell","bear"]
const QUICK=["wolf","bat","wasp","spider","slime","ember_dog","water_snake"]

static func key(t:float,times:Array)->int:
	for i in times.size():
		if t<times[i]:return i
	return 3

static func pose(kind: String, time: float, moving: bool, dying: bool, death_time: float,
		windup_left: float, windup_duration: float, lunge_left: float, hit_left: float,
		phase: String = "", phase_time: float = 0.0) -> Vector2i:
	if dying:
		return Vector2i(2+mini(5,int(death_time/0.11)),2)
	if windup_left > 0.0:
		var t:=1.0-windup_left/maxf(0.001,windup_duration)
		if kind=="slime":
			return Vector2i(0 if t<0.12 else (1 if t<0.30 else (2 if t<0.48 or t>0.84 else 3)),1)
		var prepare:=[0.18,0.41,0.64] if kind in WEIGHTY else ([0.26,0.56,0.84] if kind in QUICK else [0.21,0.49,0.75])
		return Vector2i(key(t,prepare),1)
	if lunge_left > 0.0:
		var release:=[0.34,0.61,0.78] if kind in WEIGHTY else ([0.15,0.39,0.66] if kind in QUICK else [0.21,0.48,0.75])
		return Vector2i(4+key(1.0-lunge_left/0.16,release),1)
	if kind in ["ringer","warden"] and phase == "ring":
		return Vector2i(int(phase_time*10.0)%8,3)
	if kind == "shell" and phase == "open":
		return Vector2i(int(phase_time*8.0)%8,3)
	if kind == "warden" and phase == "open":
		var stage:=0
		for boundary in [0.20,0.28,0.39,0.56,0.85,1.30,1.42]:
			if phase_time>=boundary:stage+=1
		return Vector2i(stage,4)
	if hit_left > 0.0:
		return Vector2i(0 if hit_left > 0.07 else 1,2)
	return Vector2i(int(time*float(FPS.get(kind,8.0)))%8 if moving or kind in ["slime","bat","wasp"] else 0,0)
