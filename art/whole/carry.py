"""Четыре способа нести меч на бегу. 1 перед собой, 2 внизу с махом руки, 3 на плече, 4 за спиной."""
from back import *
import bone
RUNL=[(42,14,-6),(34,-36,0),(-26,-46,28),(-32,-70,100),(2,-98,125),(38,-74,95),(60,-22,40),(56,10,6)]; RH=[13.2,12.4,14.2,15.2]
C=lambda i:math.cos(i/8*math.tau)
def seg(im,sh,el,h,far=False):
    limb(im,[(sh,el,1.35,('R','R','M') if far else ('V','V','R')),(el,h,1.3,('J','G','R') if far else ('F','J','G'))],'A'); fist(im,round(h[0]),round(h[1]))
def sheath(im,x,y,a):
    q=Image.new('RGBA',im.size); steel(q,x,y,a); m={PAL[k]:PAL[v] for k,v in dict(F='c',J='Y',G='S',A='I').items()}
    q.putdata([m.get(p,p) for p in q.getdata()]); im.alpha_composite(q)
def spine(i,m):
    im=Image.new('RGBA',(80,64)); hy=52-RH[i%4]; t=round(hy)-9; c=C(i); lag=C(i-1); tw=round(1.3*c); fl=i%4 in(1,2)
    for dx,ph in sorted([(2.5,i),(-2.5,(i+4)%8)],key=lambda q:BL[q[1]][2]=='s'):bleg(im,32+dx,hy,ph,1 if dx>0 else -1)
    def swing(side,sw):
        """обычный мах: вперёд - кисть вверх и за корпус, назад - локоть к нам"""
        sh=(32+side*5,t+4-round(.9*sw)); f,b=max(0,sw),max(0,-sw); el=(sh[0]+side*(1.6+.6*b),sh[1]+3.6-.6*b); return sh,el,(sh[0]+side*(1.5-1.2*f+.6*b),sh[1]+6.6-3*f)
    L=swing(-1,c); R=swing(1,-c); S=(37,t+4+round(.6*c))
    if m==1:R=(S,(39,t+8),(37.5,t+7+.8*c)); steel(im,38,round(t+7+.8*c),*AWAY); seg(im,*R)
    if m==3:R=(S,(39.6,t+7.4),(37.5,t+6))
    if m==3:seg(im,*R)
    if c>.1:seg(im,*L)
    if m==4 and c<-.1:seg(im,*R)
    rows=[q.ljust(15,'.') for q in TB]; rows[3:]=['..AFJJJJJJJGA..','..AFJJJJJJJGA..','..AFJJJJJJGGA..','..AGJJJJJGGGA..','...AGGGGGGGA...','...OiiiiiiiO...','...AFJJAJJGA...']
    put(im,rows,25,t); put(im,HB,25,t-13); put(im,['KUUXK','KUUXK','.KUXK','.KUK.','..K..'] if fl else ['KUUXK','.KUXK','..KUXK','...KK.'],30+(0 if fl else -tw),t+2)
    if m==4:sheath(im,38,t+1,-117)
    if c<=.1:seg(im,*L)
    if m==4 and c>=-.1:seg(im,*R)
    if m==2:
        sh,el,h=R; h=(h[0]+1.2,h[1]-.4); steel(im,round(h[0]),round(h[1]),-58+16*lag); seg(im,sh,el,h)
    put(im,SH,round(L[0][0])-3,round(L[0][1])-2); put(im,SH,round(R[0][0])-2,round(R[0][1])-2)
    if m==3:       # клинок лежит на наплечнике и смотрит назад, к нам
        q=Image.new('RGBA',im.size); steel(q,36,t+7,63); im.alpha_composite(q.crop((0,0,80,t+3)),(0,0))
    return im
def side(i,m):
    bone.LEG[:]=RUNL
    im=Image.new('RGBA',(80,64)); hy=52-RH[i%4]; hip=(32.,hy); d=3; t=round(hy)-9; c=C(i); lag=C(i-1); tw=-round(1.4*c); fs=(33.5+d-tw,t+5); ns=(28.5+d+tw,t+4)
    def fold(s,a,b,l=FORE):e=at(s,a,UPPER); return s,e,at(e,a+b,l)
    if c>.3:fist(im,*arm(im,fs,-12+36*c,True,45))
    if m==4:sheath(im,round(ns[0])-3,t+1,-108)
    leg(im,(32.6,hy),(i+4)%8,True); leg(im,(31.4,hy),i,False)
    body(im,(FLAP if i%4 in(1,2) else TORSO[:3])+plate(c),21,t,d+1)
    if m==1:P=fold(ns,-10-24*c,92,FORE+1); steel(im,round(P[2][0]),round(P[2][1]),27); seg(im,*P)
    if m==2:P=fold(ns,-14-34*c,38,FORE+.5); steel(im,round(P[2][0]),round(P[2][1]),205+14*lag); seg(im,*P)
    if m==3:
        P=(ns,(ns[0]+2.6,ns[1]+3.6),(ns[0]+5.6,ns[1]+1.2)); q=Image.new('RGBA',im.size); steel(q,round(P[2][0]),round(P[2][1]),153); im.alpha_composite(q); seg(im,*P)
    if m==4:seg(im,*fold(ns,-8-40*c,80))
    pauldron(im,round(ns[0])-4,t+2)
    if m==3:q2=q.crop((0,0,round(ns[0])+1,64)); im.alpha_composite(q2,(0,0))
    return im
AWAY=(63,13)      # от нас: клинок уходит вперёд, вдоль бега, и чуть короче на вид
NM={1:'перед собой',2:'внизу, с махом',3:'на плече',4:'за спиной'}
