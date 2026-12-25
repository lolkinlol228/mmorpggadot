"""Бег на нас с мечом перед собой. Поднятая сзади нога прячется за бедром, вынос - коленом к нам."""
from carry import *
# колено, стопа, вид: t носок к нам, k нога сзади (за бедром)
FL=[(6.4,11.8,'t'),(6.2,11.6,'t'),(5.8,11.2,'t'),(5.6,8.4,'k'),(5.4,6.4,'k'),(5,6.2,'k'),(4,7.6,'t'),(5.4,9.8,'t')]
TOE={'t':['IcYYSI','IcYYSI','IcccYI','IIIIII'],'k':['IYSSSI','ISSSSI','.IIII.']}
def flegf(im,x,hy,ph):
    kn,ft,k=FL[ph]; K,A_=(x,hy+kn),(x,hy+ft); b=lambda:put(im,TOE[k],round(x-2.5),round(A_[1])-1)
    if ft-kn>2:limb(im,[(K,A_,1.45,('n','o','p'))],'W')
    b(); limb(im,[((x,hy+.4),(x,hy+kn-1),1.9,('F','J','G'))],'A')
    if ph==6:put(im,['.AA.','AFFA','.AA.'],round(x-1.5),round(hy+kn)-1)      # наколенник: колено идёт на нас
TOWARD=(-117,13)      # на нас: остриё к зрителю и вниз
def front(i):
    im=Image.new('RGBA',(80,64)); hy=52-RH[i%4]; t=round(hy)-9; c=C(i)
    for x,ph in sorted([(29.5,i),(34.5,(i+4)%8)],key=lambda q:FL[q[1]][2]!='k'):flegf(im,x,hy,ph)
    # свободная рука: вперёд - кисть к груди, назад - вниз и за корпус
    sh=(37,t+4+round(.9*c)); f,b=max(0,c),max(0,-c); L=(sh,(sh[0]+1.6+.4*b,sh[1]+3.6),(sh[0]+1.4-2.6*f+.4*b,sh[1]+6.6-2.2*f-.8*b))
    if c<-.1:seg(im,*L)
    put(im,TF,25,t); put(im,HF,25,t-13)
    if c>=-.1:seg(im,*L)
    S=(27,t+4-round(.7*c)); h=(26.5,t+8-.8*c); R=(S,(24.8,S[1]+3.8),h)
    steel(im,round(h[0]),round(h[1]),*TOWARD); seg(im,*R); put(im,SH,round(sh[0])-2,round(sh[1])-2); put(im,SH,round(S[0])-3,round(S[1])-2)
    q=Image.new('RGBA',im.size); steel(q,round(h[0]),round(h[1]),*TOWARD); im.alpha_composite(q.crop((0,round(h[1])+2,80,64)),(0,round(h[1])+2))      # клинок ближе к нам, чем плечо
    return im
