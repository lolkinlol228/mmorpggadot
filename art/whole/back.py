"""Бег от нас: опорная толкается, у поднятой пятка захлёстывает к зрителю и видна подошва."""
from fb import *
# фаза: колено и стопа ниже таза, вид ботинка (h пятка, s подошва), сдвиг к середине
BL=[(6,10.6,'h',.0),(6.4,11.6,'h',.5),(6.6,12.6,'h',.5),(5.8,6.4,'s',.2),(5.4,5.2,'s',0),(5,5,'s',0),(4.4,6.8,'h',0),(5.8,10.6,'h',0)]
BOOT={'h':['IcYYSI','IcYYSI','IYYSSI','IIIIII'],'s':['.IIII.','IcccYI','IeSSeI','IeSSeI','.IIII.']}
def bleg(im,hx,hy,ph,side):
    kn,ft,kind,inn=BL[ph]; x=hx-side*inn; K,A_=(x,hy+kn),(x,hy+ft)
    plate=lambda:limb(im,[((hx,hy+.4),(x,hy+kn-1),1.9,('F','J','G'))],'A')
    if kind=='s':      # голень к нам: ботинок поверх бедра
        plate(); put(im,BOOT['s'],round(x-2.5),round(A_[1])-1)
    else:
        limb(im,[(K,A_,1.45,('n','o','p'))],'W'); put(im,BOOT['h'],round(x-2.5),round(A_[1])-1); plate()
SH=['.AAAA.','AFFJGA','AFJJGA','AJGGGA','.AAAA.']
def back(i):
    im=Image.new('RGBA',(80,64)); hy=52-HIP[i%4]; t=round(hy)-9; c=math.cos(i/8*math.tau); tw=round(1.3*c)   # правое плечо идёт назад, когда правая нога впереди
    legs=[(2.5,i),(-2.5,(i+4)%8)]
    for dx,ph in sorted(legs,key=lambda q:BL[q[1]][2]=='s'):bleg(im,32+dx,hy,ph,1 if dx>0 else -1)
    def arm(side,sw,sword):
        """sw>0 рука впереди (от нас, выше и за телом), sw<0 локоть назад, к нам."""
        sh=(32+side*5,t+4-round(.9*sw)); f=max(0,sw); b=max(0,-sw)
        h=(sh[0]+side*(1.8-.3*f+.8*b+(1.4 if sword else 0)),sh[1]+(5.8 if sword else 6.8)-2.2*f-.8*b); l=math.dist(sh,h)*.53; el,h=ik(sh,h,l,l,1 if side<0 else -1); q=(round(h[0]),round(h[1]))
        if sword:steel(im,*q,GRIP[0])
        limb(im,[(sh,el,1.35,('V','V','R')),(el,h,1.3,('F','J','G'))],'A')
        fist(im,*q)
        return round(sh[0])-(3 if side<0 else 2),round(sh[1])-2
    A2=[(1,-.7*c,True),(-1,c,False)]; P=[]
    for a in sorted(A2,key=lambda q:-q[1]):
        if a[1]>.1:P.append(arm(*a))
    rows=list(TB); fl=i%4 in(1,2)
    rows[3:]=['..AFJJJJJJGA..','..AFJJJJJJGA..','..AFJJJJJGGA..','..AGJJJJGGGA..','...AGGGGGGGA...','...OiiiiiiiO...','...AFJJAJJGA...']
    rows=[q.ljust(15,'.') for q in rows]; rows[3:7]=['..AFJJJJJJJGA..','..AFJJJJJJJGA..','..AFJJJJJJGGA..','..AGJJJJJGGGA..']
    put(im,rows,25,t); put(im,HB,25,t-13)
    tail=['KUUXK','KUUXK','.KUXK','.KUK.','..K..'] if fl else ['KUUXK','.KUXK','..KUXK','...KK.']     # хвост платка бьёт по спине
    put(im,tail,30+(-tw if not fl else 0),t+2)
    for a in A2:
        if a[1]<=.1:P.append(arm(*a))
    for p in P:put(im,SH,*p)
    return im
