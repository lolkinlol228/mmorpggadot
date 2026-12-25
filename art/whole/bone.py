"""Воин сбоку: бег по скелету. Кости всегда одной длины, сустав - угол, фигура обведена целиком."""
import math,os
from PIL import Image,ImageDraw,ImageFont
from run import PAL,HEAD,HEADS,put,head,sword,G
TORSO=G('''
......KXUUUUUUXK..............
...KKKKUUUUUUUUXK.............
..KUUXUXXUUUUXXXK.............
.......AFFJJJJGA..............
.......AFJJJJJGA..............
.......AGJJJGGGA..............
........AGGGGGA...............
........OiijiiO...............
.......OVVVVRRRO..............
.......OVbbbhhRO..............
''')
# полный доспех: грудь, живот, пояс, набедренники
PLATE=G("""
.......AFFJJJJJGA.............
.......AFJJJJJJGA.............
.......AFJJJJJGGA.............
.......AGGGGGGGGA.............
........AJJJJGGA..............
........OiijjiiO..............
........AGGGGGGA..............
""")
def plate(c):
    """Грудь поворачивается навстречу шагу: дальний край то выходит вперёд, то прячется."""
    r=list(PLATE)
    if c>.5:r[:3]=[q[:12]+q[11]+q[12:-1] for q in r[:3]]
    if c<-.5:r[:3]=[q[:12]+q[13:]+'.' for q in r[:3]]
    return r
def pauldron(im,x,y):put(im,['..AAA..','.AFFJA.','AFFJJGA','AJJJGGA','AGGGGGA','.AAAAA.'],x,y)
FLAP=['.KKK..KXUUUUUUXK','.KUUKKKUUUUUUUUXK','..KXUUUXXUUUUXXXK']
THIGH=SHIN=6.5; UPPER,FORE=4.5,4.5
# фаза ноги: бедро и голень от вертикали (вперёд +), носок (вниз +)
LEG=[(42,14,-6),(34,-36,0),(-26,-46,28),(-32,-70,100),(2,-98,125),(38,-74,95),(60,-22,40),(56,10,6)]
HIP=[13.2,12.4,14.2,15.2]                                             # высота таза: касание, вес, толчок, полёт
def at(p,ang,r):a=math.radians(ang);return p[0]+math.sin(a)*r,p[1]+math.cos(a)*r
def near(q,a,b):
    vx,vy=b[0]-a[0],b[1]-a[1];L=vx*vx+vy*vy or 1;t=max(0,min(1,((q[0]-a[0])*vx+(q[1]-a[1])*vy)/L));return math.hypot(q[0]-a[0]-t*vx,q[1]-a[1]-t*vy)
def limb(im,parts,line):
    """parts: (a, b, радиус, (свет, основа, тень)). Контур один на всю конечность."""
    px={}
    for a,b,r,tone in parts:
        for y in range(64):
            for x in range(64):
                if near((x,y),a,b)<=r:px[x,y]=tone
    for x,y in px:
        for q in((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if q not in px:im.putpixel(q,PAL[line])
    for (x,y),t in px.items():im.putpixel((x,y),PAL[t[0] if (x-1,y) not in px else t[2] if (x+1,y) not in px else t[1]])
def leg(im,hip,ph,far):
    th,sh,ft=LEG[ph]; knee=at(hip,th,THIGH); ank=at(knee,sh,SHIN); toe=(ank[0]+math.cos(math.radians(ft))*3.0,ank[1]+math.sin(math.radians(ft))*3.0+.7)
    cloth=('p','p','N') if far else ('n','o','p'); boot=('S','S','I') if far else ('c','Y','S')
    limb(im,[(hip,knee,1.9,cloth),(knee,ank,1.45,cloth),(at(knee,sh,SHIN-1.5),ank,1.5,boot),((ank[0],ank[1]+.5),toe,1.05,boot)],'W')
    limb(im,[(at(hip,th,.6),at(hip,th,6.0),1.9,('G','R','M') if far else ('F','J','G'))],'A')   # набедренник ходит вместе с бедром
    return knee,ank
def arm(im,sh,a,far,bend):
    el=at(sh,a,UPPER); h=at(el,a+bend,FORE); t=('R','M','M') if far else ('V','V','R')
    limb(im,[(sh,el,1.35,t),(el,h,1.1 if far else 1.35,t if far else ('F','J','G'))],'O' if far else 'A')
    return round(h[0]),round(h[1])
def body(im,rows,x,t,lean):
    """Корпус подан вперёд: плечи дальше таза, голова дальше плеч."""
    for j,r in enumerate(rows):put(im,[r],x+round(lean*max(0,1-j/9)),t+j)
    put(im,['.LQQCL.'],x+8+lean,t-1); head(im,HEAD,x+3+lean,t-13,2)
def blade(im,x,y):
    s=Image.new('RGBA',im.size); sword(s,x,y); im.alpha_composite(s.crop((x,0,64,64)),(x,0))        # рукоять прячется под наручем
def fist(im,x,y):put(im,['.LL.','LZCL','LCQL','.LL.'],x-1,y-1)
def frame(i,info=None):
    im=Image.new('RGBA',(64,64)); g=52; hy=g-HIP[i%4]; hip=(27.0,hy); d=3; t=round(hy)-9; c=math.cos(i/8*math.tau); tw=-round(1.4*c)
    fs=(28.5+d-tw,t+5); ns=(23.5+d+tw,t+4)
    
    if c>.3:fist(im,*arm(im,fs,-12+36*c,True,45))
    f=leg(im,(hip[0]+.6,hip[1]),(i+4)%8,True); n=leg(im,(hip[0]-.6,hip[1]),i,False)
    body(im,(FLAP if i%4 in(1,2) else TORSO[:3])+plate(c),16,t,d+1)
    a=-10-24*c; el=at(ns,a,UPPER); hd=at(el,a+92,FORE+1); hx,hy2=round(hd[0]),round(hd[1])
    arm(im,ns,a,False,92); blade(im,hx,hy2); fist(im,hx,hy2)
    pauldron(im,20+d+tw,t+2)
    if info is not None:info.append((n,f,hip))
    return im
