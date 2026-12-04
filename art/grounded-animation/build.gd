extends SceneTree
## Art-only articulated animation study. Does not replace the runtime character baker.
const SOURCE="res://art/grounded-animation/source/approved-base.png"
const OUT="res://art/grounded-animation/native/"
const WALK=[[-24,24,0,20,20,-20,0,0],[-15,12,0,30,14,-14,1,0],[0,0,10,40,0,0,1,0],[15,-12,20,15,-14,14,0,0],[24,-24,20,0,-20,20,0,0],[12,-15,30,0,-14,14,1,0],[0,0,40,10,0,0,1,0],[-12,15,15,20,14,-14,0,0]]
const RUN=[[-40,40,5,55,35,-35,0,1],[-28,20,0,70,25,-25,-1,2],[0,-5,10,85,5,-5,-1,2],[25,-30,35,50,-25,25,0,1],[40,-40,55,5,-35,35,0,1],[20,-28,70,0,-25,25,-1,2],[-5,0,85,10,-5,5,-1,2],[-30,25,50,35,25,-25,0,1]]
const ATTACKS={
 "slash":[[-12,-85,-1],[-20,-110,-1],[45,55,1],[30,80,2],[12,45,1],[0,10,0]],
 "chop":[[-10,-135,-1],[-15,-155,-1],[20,-20,1],[25,20,2],[10,5,1],[0,0,0]],
 "stab":[[-5,-45,-1],[-15,-65,-1],[15,-90,2],[15,-85,2],[5,-45,1],[0,0,0]]}
var grips: Array=[]
var source: Image
var frames: Array=[]
func _initialize(): call_deferred("run")
func empty()->Image: return Image.create(48,48,false,Image.FORMAT_RGBA8)
func part(base: Image,kind: String,direction: int)->Image:
 var im=empty()
 for y in 48:
  for x in 48:
   var take=false
   match kind:
    "head": take=y<15
    "torso": take=y>=15 and y<28 and x>=20 and x<28
    "left_arm": take=y>=15 and y<28 and x<20
    "right_arm": take=y>=15 and y<28 and x>=28
    "left_leg": take=y>=28 and x<24
    "right_leg": take=y>=28 and x>=24
   if direction==2 and y>=15 and y<28:
    if kind=="torso": take=x>=20 and x<27
    elif kind=="right_arm": take=x>=25
    elif kind=="left_arm": take=false
   if take and base.get_pixel(x,y).a>=0.5:
    var color=base.get_pixel(x,y)
    if direction==2 and kind=="torso" and x>=25 and y>=19: color=base.get_pixel(24,y)
    im.set_pixel(x,y,color)
 return im
func stamp(dst: Image,src: Image,pivot: Vector2,angle: float,offset: Vector2,scale_y: float=1.0,clip: Vector2=Vector2(0,48)):
 var r=deg_to_rad(angle)
 # Inverse nearest-neighbour sampling keeps native clusters and avoids forward-map holes.
 for y in 48:
  for x in 48:
   var q=(Vector2(x,y)-pivot-offset).rotated(-r)
   q.y/=scale_y
   q+=pivot
   var at=Vector2i(roundi(q.x),roundi(q.y))
   if at.x<0 or at.y<0 or at.x>=48 or at.y>=48 or at.y<clip.x or at.y>=clip.y: continue
   var color=src.get_pixelv(at)
   if color.a>0.0: dst.set_pixel(x,y,color)
func limb(dst: Image,src: Image,pivot: Vector2,angle: float,bend: float,joint_y: float,offset: Vector2,scale_y: float=1.0):
 var joint=Vector2(pivot.x,joint_y)
 stamp(dst,src,pivot,angle,offset,scale_y,Vector2(0,joint_y+1))
 var lower=empty()
 for y in range(int(joint_y),48):
  for x in 48: lower.set_pixel(x,y,src.get_pixel(x,y))
 var posed_joint=pivot+Vector2(0,(joint_y-pivot.y)*scale_y).rotated(deg_to_rad(angle))+offset
 stamp(dst,lower,joint,angle+bend,posed_joint-joint,scale_y)
func pose(base: Image,parts: Dictionary,direction: int,index: int)->Dictionary:
 var body=empty()
 var q=[0,0,0,0,0,0,0,0]
 var style=""
 var phase=0
 if index>=2 and index<10: q=WALK[index-2].duplicate()
 elif index>=10 and index<18: q=RUN[index-10].duplicate()
 elif index>=18 and index<36:
  style=["slash","chop","stab"][(index-18)/6]
  phase=(index-18)%6
  var beat=ATTACKS[style][phase]
  q=[-4,4,0,0,beat[0],beat[1],0,beat[2]]
 elif index>=36 and index<38: q=[0,0,0,0,-30,-65 if index==36 else -35,0,0]
 elif index>=38 and index<40: q=[-6,6,0,0,-20,25,0,-2 if index==38 else -1]
 elif index>=40: q=[-4,4,0,0,45,90 if index==40 else 95,0,-1]
 if index<2:
  body.blit_rect(base,Rect2i(0,0,48,48),Vector2i.ZERO)
  return {"body":body,"hand":Vector2(30,26),"style":style,"phase":phase}
 var side=direction==2
 var moving=index>=2 and index<18
 var offset=Vector2(q[7] if side else 0,q[6])
 var arm_scale=1.0 if side or not moving else 0.45
 var leg_scale=1.0 if side else 0.18
 var left_scale=1.0 if side or not moving else 1.0-maxf(0,float(q[0]))/140.0
 var right_scale=1.0 if side or not moving else 1.0-maxf(0,float(q[1]))/140.0
 limb(body,parts.left_leg,Vector2(21,28),q[0]*leg_scale,q[2] if side else 0,33,Vector2.ZERO,left_scale)
 limb(body,parts.right_leg,Vector2(26,28),q[1]*leg_scale,q[3] if side else 0,33,Vector2.ZERO,right_scale)
 limb(body,parts.left_arm,Vector2(19,17),q[4]*arm_scale,0,22,offset)
 stamp(body,parts.torso,Vector2(24,25),0,offset)
 limb(body,parts.right_arm,Vector2(26 if side else 29,17),q[5]*arm_scale,-10 if moving and side else 0,22,offset)
 # The chosen face is copied intact. No reskinning, eye edits or rotation of the head.
 stamp(body,parts.head,Vector2(24,14),0,offset)
 var hand=Vector2(26 if side else 29,17)+Vector2(1,9).rotated(deg_to_rad(q[5]*arm_scale))+offset
 return {"body":body,"hand":hand,"style":style,"phase":phase}
func run():
 source=Image.load_from_file(SOURCE)
 var atlas=Image.create(42*48,6*48,false,Image.FORMAT_RGBA8)
 var metadata={"canvas":[48,48],"pivot":[24,38],"directions":["down","up","right"],"sex":["m","f"],"frames":42,"source":SOURCE,"runtime_installed":false,"clips":[{"name":"idle","from":0,"to":1,"ms":500,"loop":true},{"name":"walk","from":2,"to":9,"ms":100,"loop":true},{"name":"run","from":10,"to":17,"ms":65,"loop":true},{"name":"slash","from":18,"to":23,"ms":[95,70,35,45,65,90],"loop":false},{"name":"chop","from":24,"to":29,"ms":[110,90,40,65,80,100],"loop":false},{"name":"stab","from":30,"to":35,"ms":[65,55,30,35,55,75],"loop":false},{"name":"use","from":36,"to":37,"ms":180,"loop":true},{"name":"hurt","from":38,"to":39,"ms":110,"loop":false},{"name":"block","from":40,"to":41,"ms":160,"loop":false}]}
 for sex in 2:
  for direction in 3:
   var row_grips: Array=[]
   var base=source.get_region(Rect2i(direction*48,sex*48,48,48))
   var parts={}
   for name in ["head","torso","left_arm","right_arm","left_leg","right_leg"]: parts[name]=part(base,name,direction)
   for index in 42:
    var result=pose(base,parts,direction,index)
    row_grips.append([result.hand.x,result.hand.y])
    atlas.blit_rect(result.body,Rect2i(0,0,48,48),Vector2i(index*48,(sex*3+direction)*48))
   grips.append(row_grips)
 metadata["grips"]=grips
 atlas.save_png(OUT+"heroes.png")
 var file=FileAccess.open(OUT+"animation.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(metadata)+"\n")
 print("[art] 2 characters x 3 directions x 42 frames exported; selected heads preserved")
 quit()
