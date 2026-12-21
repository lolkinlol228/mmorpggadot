extends RefCounted
## Timing for the authored 64px sheets. The 48px legacy renderer keeps its timing.
const COUNT=42
const CELL=64
const PIVOT=Vector2(32,46)
const ATTACKS={"slash":[20,80,20,40,40,40],"chop":[80,70,30,50,50,60],"stab":[30,20,20,20,30,40]}
## Пружинка корпуса по кадрам (как у Slynyrd): на выдохе и после касания ногой земли верх тела,
## голова и оружие опускаются на пиксель, в полёте бега — поднимаются. Ноги стоят на земле.
## Ходьба: касание в кадрах 0 и 4 (ноги шире всего), бег: полёт в кадрах 2 и 6.
const BOB_IDLE=[0,1]
const BOB_WALK=[0,1,0,-1,0,1,0,-1]
const BOB_RUN=[1,1,-1,0,1,1,-1,0]
static func bob(col: int)->int:
 if col<2:return BOB_IDLE[col]
 if col<10:return BOB_WALK[col-2]
 if col<18:return BOB_RUN[col-10]
 return 0
## Волосы сзади отстают на кадр — подпрыгивают после тела.
static func bob_lag(col: int)->int:
 if col<2:return bob(1-col)
 if col<10:return bob(2+(col-2+7)%8)
 if col<18:return bob(10+(col-10+7)%8)
 return 0
## Сдвигает верх тела (выше бёдер) на dy, ноги остаются: dy=1 — присел, dy=-1 — подпрыгнул.
static func bob_body(body: Image,dy: int,fixed:=-1)->Image:
 if dy==0:return body
 var used=body.get_used_rect()
 if used.size==Vector2i.ZERO:return body
 var hip=used.end.y-10 if fixed<0 else fixed       # ноги — нижние ~10 px фигуры
 var out=body.duplicate()
 for y in range(used.position.y-1,hip):
  for x in range(used.position.x,used.end.x):
   var src_y=y-dy
   var c=body.get_pixel(x,src_y) if src_y>=used.position.y and src_y<hip else Color(0,0,0,0)
   if dy<0 and y==hip-1:c=body.get_pixel(x,y)      # подпрыгнул — нижний ряд торса растягивается, без щели
   if y>=0:out.set_pixel(x,y,c)
 return out
## Точки хвата из раскладки — вслед за пружинкой корпуса (рука с инструментом сдвинулась вместе с телом).
static func bob_grips(layout: Dictionary)->Dictionary:
 var out=layout.duplicate(true)
 for key in out.get("grips",{}):
  var col=int(str(key).get_slice(":",2))
  var g=out.grips[key];out.grips[key]=[g[0],int(g[1])+bob(col)]
 return out
static func cell_size(sheet: Texture2D)->int:
 return int(sheet.get_height()/3) if sheet!=null else 48
static func authored(sheet: Texture2D)->bool:
 return sheet!=null and ((sheet.get_width()==COUNT*CELL and sheet.get_height()==3*CELL) or sheet.has_meta("native_layout"))
static func key_at(durations: Array,progress: float)->int:
 var total=0.0
 for ms in durations:total+=float(ms)
 var at=clampf(progress,0.0,1.0)*total
 var elapsed=0.0
 for f in durations.size():
  elapsed+=float(durations[f])
  if at<elapsed:return f
 return durations.size()-1
static func timings(style: String,_race: String="human")->Array:
 return ATTACKS.get(style,ATTACKS.stab)
static func attack(style: String,progress: float,race: String="human")->int:
 # Existing ranged actions use the authored thrust body until their own sheets are ready.
 return key_at(timings(style,race),progress)
static func body_rect(cell: int)->Rect2:
 return Rect2(-cell/2.0,-cell/2.0-14.0,cell,cell)
static func portrait_region(sheet: Texture2D)->Rect2:
 var padding=(cell_size(sheet)-48)/2
 var lower=int(sheet.get_meta("kin").lower)-7 if sheet!=null and sheet.has_meta("kin") else 0   # гоблин ниже, орк выше
 return Rect2(16+padding,9+padding+lower,16,16)

## Explicit layout supports extended clips without reinterpreting legacy columns.
static func bind_layout(sheet: Texture2D,layout: Dictionary)->Texture2D:
 var cell=int(layout.get("cell",0));var frames=int(layout.get("frames",0))
 assert(cell>=48 and frames>=COUNT)
 assert(sheet.get_width()==cell*frames and sheet.get_height()==cell*3)
 for clip in layout.get("attacks",{}).values():
  assert(clip.columns.size()==clip.frame_ms.size() and not clip.columns.is_empty())
  for column in clip.columns:assert(int(column)>=0 and int(column)<frames)
  for ms in clip.frame_ms:assert(float(ms)>0)
 sheet.set_meta("native_layout",layout.duplicate(true))
 return sheet
static func clip_for(sheet: Texture2D,style: String,row: int)->Dictionary:
 if sheet==null or not sheet.has_meta("native_layout"):return {}
 return sheet.get_meta("native_layout").get("attacks",{}).get("%s:%d"%[style,row],{})
static func attack_column(sheet: Texture2D,style: String,row: int,progress: float,race: String="human")->int:
 var clip=clip_for(sheet,style,row)
 if not clip.is_empty():return int(clip.columns[key_at(clip.frame_ms,progress)])
 return {"slash":18,"chop":24,"stab":30,"bolt":30,"shot":30}.get(style,30)+attack(style,progress,race)
static func has_sweep(sheet: Texture2D,style: String,row: int)->bool:
 if style=="slash" and sheet!=null and sheet.has_meta("compact_slash"):return true
 return bool(clip_for(sheet,style,row).get("embedded_sweep",false))
