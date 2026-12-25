"""Бег прямо на нас и прямо от нас. Ноги строго под телом, голова та же, что сбоку."""
from act import *
import bone
from bone import frame as run
HF=G('''
.....EEEEE.....
...EEHHBBEEE...
..EHHHBBBBBBE..
.EHHBBBBBBBBDE.
.EHBBBHBBBBBDE.
.EHBBHBBBDBBDE.
.EBBDBBDDBDBDE.
.EBDDDCCCDDDDE.
.EDCqrCCCrqCDE.
.EDCqrCCCrqCDE.
.LQCCCCQCCCCQL.
..LQCCCCCCCQL..
...LLQCCCQLL...
''')
HB=G('''
.....EEEEE.....
...EEHHBBEEE...
..EHHHBBBBBBE..
.EHHBBBBBBBBDE.
.EHBBBHBBBBBDE.
.EHBBHBBBDBBDE.
.EHBBHBBBDBBDE.
.EBBBHBBBDBDDE.
.EBBBBBBDBBDDE.
.EDBBDBBDBBDDE.
.EDDBDBBDBDDDE.
..EDDDBDDDDDE..
...EEDDDDDEE...
''')
TF=G('''
...KUUUUUUUK...
..KUXUUUUUXUK..
..AKXXUUUXXKA..
..AFJJKXKJJGA..
..AFJJJFJJJGA..
..AFJJJFJJGGA..
..AGJJJFJJGGA..
...AGGGGGGGA...
...OiiijiiiO...
...AFJJAJJGA...
''')
TB=G('''
...KUUUUUUUK...
..KUXUUUUUXUK..
..AKXXUUUXXKA..
..AFJJKUXKJGA..
..AFJJKUXKJGA..
..AFJJKUXKGGA..
..AGJJKXKJGGA..
...AGGGKGGGA...
...OiiiiiiiO...
...AFJJAJJGA...
''')
def fleg(im,hx,hy,ph,f,light):
    """Нога в плоскости взгляда: вперёд - ниже (на нас) или выше (от нас), вбок не ходит."""
    r=math.radians; th,sh,ft=bone.LEG[ph]; v=.24*f
    k=(math.sin(r(th))*THIGH,math.cos(r(th))*THIGH); a=(k[0]+math.sin(r(sh))*SHIN,k[1]+math.cos(r(sh))*SHIN)
    P=lambda p:(hx,hy+p[1]+v*p[0]); H,Kn,An=(hx,hy),P(k),P(a); lift=2.5 if ph in(5,6) else -3.4 if ph==2 and f>0 else 0; Kn=(hx,Kn[1]-lift*.6); An=(hx,round(max(An[1]-lift,Kn[1]+2.2))); up=ph in(3,4,5)      # вынос: колено вверх, стопа над землёй
    limb(im,[(Kn,An,1.45,('n','o','p'))],'W'); mid=lambda p,q,u:(p[0],p[1]+(q[1]-p[1])*u)
    # поднятая нога сзади: видна подошва (от нас) или короткий носок (на нас)
    put(im,['IYYSSI','IYSSSI','.IIII.'] if up else ['IcYYSI','IcYYSI','IcYYSI','IIIIII'],round(hx-2.5),An[1]-1)
    limb(im,[(mid(H,Kn,.1),mid(H,Kn,.95),1.9,light)],'A')
def fb(i,f):
    im=Image.new('RGBA',(80,64)); hy=52-HIP[i%4]; t=round(hy)-9; c=math.cos(i/8*math.tau); s=-f       # меч в правой руке: на нас - слева
    L=[(s*2.5,i),(-s*2.5,(i+4)%8)]
    for dx,ph in sorted(L,key=lambda q:f*math.sin(math.radians(bone.LEG[q[1]][0]))):fleg(im,32+dx,hy,ph,f,('F','J','G'))
    def hand(side,sw,sword):
        y=t+4.5; sh=(32+side*5.2,y+round(.6*f*sw)); h=(sh[0]+side*(1.6-1.8*max(0,sw)+(1.4 if sword else 0)),sh[1]+(6 if sword else 7)-2.6*max(0,sw)-1.2*max(0,-sw)); l=math.dist(sh,h)*.53; el,h=ik(sh,h,l,l,1 if side<0 else -1); q=(round(h[0]),round(h[1]))
        if sword:steel(im,*q,180-GRIP[0] if side<0 else GRIP[0])
        limb(im,[(sh,el,1.35,('V','V','R')),(el,h,1.3,('F','J','G'))],'A')
        fist(im,*q); put(im,['.AAAA.','AFFJGA','AFJJGA','AJGGGA','.AAAA.'],round(sh[0])-(3 if side<0 else 2),round(sh[1])-2)
    arms=[(s,-.55*c,True),(-s,c,False)]
    body_=lambda:(put(im,TF if f>0 else TB,25,t),put(im,HF if f>0 else HB,25,t-13))
    if f<0:
        for a in arms:hand(*a)
        body_()
        for a in arms:put(im,['.AAAA.','AFFJGA','AFJJGA','AJGGGA','.AAAA.'],round(32+a[0]*5.2)-(3 if a[0]<0 else 2),round(t+4.5)+round(.6*f*a[1])-2)
    else:
        body_()
        for a in arms:hand(*a)
    if f<0 and i%4 in(1,2):put(im,['KUK','.K.'],30,t+7)
    return im
