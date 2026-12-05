extends RefCounted
## Timing for the authored 64px sheets. The 48px legacy renderer keeps its timing.
const COUNT=42
const CELL=64
const PIVOT=Vector2(32,46)
const ATTACKS={"slash":[50,40,20,30,40,60],"chop":[80,70,30,50,50,60],"stab":[30,20,20,20,30,40]}
static func cell_size(sheet: Texture2D)->int:
 return int(sheet.get_width()/COUNT) if sheet!=null else 48
static func authored(sheet: Texture2D)->bool:
 return sheet!=null and sheet.get_width()==COUNT*CELL and sheet.get_height()==3*CELL
static func key_at(durations: Array,progress: float)->int:
 var total=0.0
 for ms in durations:total+=float(ms)
 var at=clampf(progress,0.0,1.0)*total
 var elapsed=0.0
 for f in durations.size():
  elapsed+=float(durations[f])
  if at<elapsed:return f
 return durations.size()-1
static func timings(style: String,race: String="human")->Array:
 return [20,80,20,40,40,40] if style=="slash" and race=="elf" else ATTACKS.get(style,ATTACKS.stab)
static func attack(style: String,progress: float,race: String="human")->int:
 # Existing ranged actions use the authored thrust body until their own sheets are ready.
 return key_at(timings(style,race),progress)
static func body_rect(cell: int)->Rect2:
 return Rect2(-cell/2.0,-cell/2.0-14.0,cell,cell)
static func portrait_region(sheet: Texture2D)->Rect2:
 var padding=(cell_size(sheet)-48)/2
 return Rect2(16+padding,9+padding,16,16)
