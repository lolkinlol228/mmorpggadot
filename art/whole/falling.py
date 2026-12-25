"""Падение по суставам: корпус, голова, колени, локти гнутся отдельно. Углы ног и рук - от вертикали вниз, вправо плюс."""
import combo, bone, gear
from combo2 import *
from collections import Counter
from carry import seg
def turn(im,piv,ang,to):
    """Поворот по часовой вокруг сустава. Пиксель берёт самый частый цвет, поэтому краёв-каши нет."""
    if ang%90==0 or HEADS[0]=='mark':pick=[(0,0)]
    else:pick=[(a/4,b/4) for a in(-1,0,1) for b in(-1,0,1)]
    o=Image.new('RGBA',(80,64)); r=math.radians(ang); c,s=math.cos(r),math.sin(r)
    for y in range(64):
        for x in range(80):
            v=Counter()
            for a,b in pick:
                dx,dy=x+a-to[0],y+b-to[1]; u,w=round(piv[0]+dx*c+dy*s),round(piv[1]-dx*s+dy*c)
                v[im.getpixel((u,w)) if 0<=u<80 and 0<=w<64 else (0,0,0,0)]+=1
            q=v.most_common(1)[0][0]
            if q[3]:o.putpixel((x,y),q)
    return o
def rp(p,piv,ang,to):
    r=math.radians(ang); dx,dy=p[0]-piv[0],p[1]-piv[1]; return to[0]+dx*math.cos(r)-dy*math.sin(r),to[1]+dx*math.sin(r)+dy*math.cos(r)
HAND=[None]
def doll(hip,tilt,nod,nleg,fleg,narm,farm,shut):
    P=(32,40); im=Image.new('RGBA',(80,64)); H=list(combo.bone.HEAD if hasattr(combo,'bone') else bone.HEAD)
    if shut:H[8]=H[8].replace('qr','CC'); H[9]=H[9].replace('qr','DD')
    neck=rp((32.5,30),P,tilt,hip); ns,fs=rp((30,35),P,tilt,hip),rp((34,36),P,tilt,hip); keep=bone.LEG[0]
    def arm_(s,a,far):
        el=at(s,a[0],UPPER); h=at(el,a[1],FORE); seg(im,s,el,h,far)
    arm_(fs,farm,True); el=at(ns,narm[0],UPPER); HAND[0]=[round(q) for q in at(el,narm[1],FORE)]
    bone.LEG[0]=fleg; bone.leg(im,(hip[0]+.6,hip[1]),0,True); bone.LEG[0]=nleg; bone.leg(im,(hip[0]-.6,hip[1]),0,False); bone.LEG[0]=keep
    b=Image.new('RGBA',(80,64))
    for j,r in enumerate(TORSO[:3]+plate(0)):put(b,[r],21,31+j)
    h=Image.new('RGBA',(80,64)); put(h,['.LQQCL.'],29,30); head(h,H,24,18,2,shut)
    im.alpha_composite(turn(b,P,tilt,hip)); im.alpha_composite(turn(h,(32.5,30),tilt+nod,neck))
    sh=Image.new('RGBA',(80,64)); bone.pauldron(sh,26,33); im.alpha_composite(turn(sh,P,tilt,hip)); arm_(ns,narm,False)
    return im
SL=[gear.SF[i] for i in(0,1,3,5,7,10,12,14)]      # щит плашмя
#      таз        корпус голова ближняя нога     дальняя          ближняя рука дальняя рука глаза
KEYS=[((31,38.5),-12, -8,(20,-8,0),    (-16,-34,14),  (30,75),    (-40,-15),  False),   # отшатнулся
      ((30,43.5), 14, 14,(72,2,0),     (-8,-86,100),  (25,62),    (-20,10),   False),   # упал на одно колено
      ((28,43.8), 40, 14,(6,-88,95),   (-6,-92,100),  (14,8),     (24,20),    True),    # на оба, упёрся рукой
      ((27,46.5), 66, 10,(-20,-88,95), (-34,-92,110), (30,62),    (70,85),    True),    # рука подогнулась, валится
      ((25,49),   90,-10,(-54,-104,150),(-84,-112,160),(20,60),    (96,84),    True),    # ударился, голову подбросило
      ((25,49.5), 90,  6,(-60,-114,150),(-88,-84,120), (4,52),     (100,92),   True)]    # обмяк
SWORD=[('h',-27),('h',-45),(46,51,-27),(46,54,-27),(46,58,0),(46,58,0)]; SHIELD=[None,(17,45),(12,48),(11,50),(9,51),(9,51)]
MS=[110,110,170,80,70,300]
def falls(bare,shield):
    out=[]
    for i,k in enumerate(KEYS):
        im=Image.new('RGBA',(80,64))
        if shield and SHIELD[i]:put(im,gear.SF if i<3 else SL,SHIELD[i][0]-6,SHIELD[i][1]-(7 if i<3 else 4))
        f=doll(*k); im.alpha_composite(f)
        if not bare:
            w=SWORD[i]
            if w[0]=='h':combo.steel(im,*HAND[0],w[1]); combo.fist(im,*HAND[0])
            else:combo.steel(im,*w)
        out.append(im)
    return out
