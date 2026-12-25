"""Удар мечом и стойка сбоку. Клинок всегда одной длины и ширины, крутится вокруг кисти."""
import math,os
from PIL import Image,ImageDraw,ImageFont
from bone import *
BG=(84,116,76,255); A=os.path.dirname(os.path.abspath(__file__))+'/'
def _draw(ang,far=18):
    """Меч одним рисунком для 0, 27 и 45 градусов: {(dx,dy): буква}, кисть в (0,0)."""
    a=math.radians(ang); c,s=math.cos(a),math.sin(a); px={}
    for y in range(-24,25):
        for x in range(-24,25):
            u=x*c-y*s; v=x*s+y*c
            if 2.5<=u<=far and abs(v)<=min(1.45,(far-u)*.3+.25):px[x,y]='q' if v<-.4 else 'J' if v>.4 else 'F'
            elif 1.4<=u<2.5 and abs(v)<=3.3:px[x,y]='j' if v<1.6 else 'c'
            elif -2.6<=u<1.4 and abs(v)<=.55:px[x,y]='i'
            elif -3.8<=u<-2.6 and abs(v)<=.75:px[x,y]='j'
    out={}
    for (x,y),v in px.items():
        for q in((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if q not in px:out[q]='S' if v in 'ijc' or out.get(q)=='S' else 'A'
    out.update(px); return out
_B={0:_draw(0),27:_draw(math.degrees(math.atan(.5))),45:_draw(45)}
def _turn(ang):
    """Остальные 13 положений: точные отражения трёх рисунков, свет всегда на верхней грани."""
    q=ang%360; up=q if q<=180 else 360-q; left=up>90; b=180-up if left else up; tr=b>45; b=90-b if tr else b
    d=_B[min(_B,key=lambda k:abs(k-b))]; o={}
    for (x,y),v in d.items():
        if tr:x,y=-y,-x
        if left:x=-x
        if q>180:y=-y
        o[x,y]=v
    if (q>180)!=tr and not(tr and left):o={p:{'q':'J','J':'q'}.get(v,v) for p,v in o.items()}
    return o
CLEAN=[0,27,45,63,90,117,135,153,180,207,225,243,270,297,315,333]; SW={a:_turn(a) for a in CLEAN}
def steel(im,hx,hy,ang):
    for (x,y),v in SW[min(CLEAN,key=lambda q:abs((q-ang+180)%360-180))].items():
        if 0<=hx+x<80 and 0<=hy+y<64:im.putpixel((hx+x,hy+y),PAL[v])
GRIP=[-45]      # меч продолжает предплечье: наружу и вниз
def smear(im,cx,cy,r,a0,a1):
    """След: острый хвост у a0, полный у клинка a1."""
    for y in range(64):
        for x in range(80):
            d=math.hypot(x-cx,y-cy); a=math.degrees(math.atan2(cy-y,x-cx)); k=(a0-a)/(a0-a1)
            if 0<=k<=1 and r-1-7*k<=d<=r:im.putpixel((x,y),PAL['q' if d>r-1-3*k else 'g'])
def ik(a,b,l1,l2,s):
    dx,dy=b[0]-a[0],b[1]-a[1]; d=max(.1,math.hypot(dx,dy)); e=min(d,l1+l2-.01); b=(a[0]+dx/d*e,a[1]+dy/d*e)
    q=(l1*l1-l2*l2+e*e)/(2*e); h=math.sqrt(max(0,l1*l1-q*q)); return (a[0]+dx/d*q-dy/d*h*s,a[1]+dy/d*q+dx/d*h*s),b
def legik(im,hip,foot,ft,far):
    knee,ank=ik(hip,foot,THIGH,SHIN,-1); toe=(ank[0]+math.cos(math.radians(ft))*3,ank[1]+math.sin(math.radians(ft))*3+.7); mid=lambda a,b,k:(a[0]+(b[0]-a[0])*k,a[1]+(b[1]-a[1])*k)
    cloth=('p','p','N') if far else ('n','o','p'); boot=('S','S','I') if far else ('c','Y','S')
    limb(im,[(hip,knee,1.9,cloth),(knee,ank,1.45,cloth),(mid(ank,knee,.23),ank,1.5,boot),((ank[0],ank[1]+.5),toe,1.05,boot)],'W')
    limb(im,[(mid(hip,knee,.1),mid(hip,knee,.92),1.9,('G','R','M') if far else ('F','J','G'))],'A')
def armik(im,sh,hand):
    el,h=ik(sh,hand,UPPER,FORE+1,-1 if hand[0]<sh[0] else 1); limb(im,[(sh,el,1.35,('V','V','R')),(el,h,1.35,('F','J','G'))],'A'); return round(h[0]),round(h[1])
def torso(im,hx,t,lean,c,flap=False):
    body(im,(FLAP if flap else TORSO[:3])+plate(c),round(hx)-11,t,lean)
# таз x, высота, наклон, поворот плеч, кисть от плеча, угол клинка, ближняя стопа (x,подъём,носок), дальняя, след
K=[(-.5,13.8,1,-1,(-2,7),207,(30,0,0),(22,0,0),None),
   (-1.5,13.2,0,-2,(-6,2),153,(29,1,0),(21,0,0),None),
   (2.5,13.6,3,1,(9,-2),63,(35,1,-12),(21,0,8),(135,58)),
   (5,12.6,4,2,(9,1),0,(38,0,0),(22,.5,24),(80,0)),
   (5,12.4,4,2,(9,3),-27,(38,0,0),(22,.5,24),None),
   (2,13.8,2,1,(5,6),27,(34,0,0),(22,0,8),None)]
IDLE=[(0,14.4,1,0,(4,7),37,(30,0,0),(22,0,0),None),(0,13.6,1,0,(4,7),37,(30,0,0),(22,0,0),None)]
def pose(k,legs=None,dy=0):
    x,h,lean,tw,hd,ang,nf,ff,sm=k; im=Image.new('RGBA',(80,64)); X=32+x if legs is None else 32; hy=(52-h if legs is None else 52-legs[0]); t=round(hy)-9
    if legs is None:
        o=5
        legik(im,(X+.6,hy),(ff[0]+o,50.4-ff[1]),ff[2],True); legik(im,(X-.6,hy),(nf[0]+o,50.4-nf[1]),nf[2],False)
    else:leg(im,(X+.6,hy),(legs[1]+4)%8,True); leg(im,(X-.6,hy),legs[1],False)
    ns=(X-2.5+lean+tw,t+4); hand=(ns[0]+hd[0],ns[1]+hd[1]); back=hd[0]<0
    torso(im,X,t,lean,-tw,legs is not None or sm is not None)
    if sm:smear(im,ns[0],ns[1],math.hypot(*hd)+17,*sm)
    e=ik(ns,hand,UPPER,FORE+1,1)[1]; steel(im,round(e[0]),round(e[1]),ang); hx,hy2=armik(im,ns,hand); fist(im,hx,hy2); pauldron(im,round(ns[0])-4,t+2)
    return im
MSS=[30,70,20,40,50,30]
