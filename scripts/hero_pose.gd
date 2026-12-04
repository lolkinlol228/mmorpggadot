extends RefCounted
## Общие точки тела и оружия. Новые слои запекаются на одинаковых 42 позах.
const COUNT := 42
const CELL := 48
const WALK := 2
const RUN := 10
const SLASH := 18
const CHOP := 24
const STAB := 30
const USE := 36
const HURT := 38
const BLOCK := 40
const HOLD := [72.0,100.0,38.0]
const FACING := [90.0,-90.0,0.0]
const ANGLES := {
	"slash":[[-150.0,-70.0,45.0],[-55.0,-100.0,-155.0],[-115.0,-40.0,35.0]],
	"chop":[[-95.0,-70.0,80.0],[-85.0,-95.0,-100.0],[-100.0,-60.0,60.0]],
	"stab":[[90.0,90.0,90.0],[-90.0,-90.0,-90.0],[8.0,0.0,4.0]]}

static func _curve(values: Array, phase: float) -> float:
	var t := clampf(phase,0.0,1.0)*2.0
	return lerpf(float(values[0]),float(values[1]),t) if t <= 1.0 else lerpf(float(values[1]),float(values[2]),t-1.0)

static func pose(direction: int, frame: int, sex: String) -> Dictionary:
	var walk := frame >= WALK and frame < RUN
	var run := frame >= RUN and frame < SLASH
	var hurt := frame >= HURT and frame < BLOCK
	var use := frame >= USE and frame < HURT
	var block := frame >= BLOCK
	var phase := (frame-(RUN if run else WALK))*TAU/8.0
	var step := sin(phase)*(2.0 if run else 1.0) if walk or run else 0.0
	var bob := absf(sin(phase))*(1.4 if run else 0.7) if walk or run else (0.5 if frame == 1 else 0.0)
	var style := "slash" if frame >= SLASH and frame < CHOP else ("chop" if frame >= CHOP and frame < STAB else ("stab" if frame >= STAB and frame < USE else ""))
	var attack_phase := float(frame-(SLASH if style == "slash" else (CHOP if style == "chop" else STAB)))/5.0
	var lean := (1.5 if run else 0.5) if direction == 2 and (walk or run) else 0.0
	if style == "stab" and direction == 2: lean = _curve([0.0,2.0,1.0],attack_phase)
	if style == "chop" and direction == 2: lean = _curve([-1.0,0.0,1.0],attack_phase)
	if hurt: lean -= 1.0
	var head := Vector2(24.0+lean,14.0+bob)
	var torso := Vector2(24.0+lean*0.5,20.0+bob)
	var shoulders: Array[Vector2] = []
	var legs: Array[Vector2] = []
	var feet: Array[Vector2] = []
	var hand_back := Vector2.ZERO
	var hand := Vector2.ZERO
	if direction == 2:
		shoulders.assign([Vector2(23.0+step*1.8,21.0+bob),Vector2(25.0+lean*0.5-step*1.8,21.0+bob)])
		legs.assign([Vector2(23,29),Vector2(25,29)])
		feet.assign([Vector2(23-step*2.2,37-maxf(0.0,-step)),Vector2(25+step*2.2,37-maxf(0.0,step))])
	else:
		var inset := 0.6 if sex == "f" else 0.0
		shoulders.assign([Vector2(18.0+inset,21.0+bob),Vector2(30.0-inset,21.0+bob)])
		legs.assign([Vector2(21.5,29),Vector2(26.5,29)])
		feet.assign([Vector2(21.5,37-maxf(0.0,-step)*1.7),Vector2(26.5,37-maxf(0.0,step)*1.7)])
	hand_back = shoulders[0]+Vector2(0,5.5+step)
	hand = shoulders[1]+Vector2(0,5.5-step)
	var angle := float(HOLD[direction])+step*(10.0 if run else 8.0)
	if style != "":
		angle = _curve(ANGLES[style][direction],attack_phase)
		var reach := _curve([3.5,6.0,4.0],attack_phase) if style == "stab" else 4.5
		hand = shoulders[1]+Vector2(0,1)+Vector2.from_angle(deg_to_rad(angle))*reach
	elif use:
		hand = shoulders[1]+Vector2(0,1)+Vector2.from_angle(deg_to_rad(FACING[direction]))*4.5
	elif block:
		angle = float(ANGLES.chop[direction][0])
		hand = shoulders[1]+Vector2(0,1)+Vector2.from_angle(deg_to_rad(angle))*4.5
	return {"head":head,"torso":torso,"shoulders":shoulders,"legs":legs,"feet":feet,"hand":hand,"hand_back":hand_back,"angle":angle,"dir":direction,"frame":frame,"bob":bob}
