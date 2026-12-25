"""Удар спереди и сзади: замах вбок, дуга в сторону врага, проводка, возврат в стойку через грудь."""
from hold import *
from gear import shield,ahead,ON
import gear
def ring(im,cy,rx,ry,a0,a1,front):
    """Плоская дуга вокруг тела: a в градусах, 270 к нам. front - рисовать ближнюю половину."""
    for y in range(64):
        for x in range(80):
            u,v=(x-33)/rx,(y-cy)/ry; d=math.hypot(u,v); a=math.degrees(math.atan2(-v,u))%360
            if (y>=cy)!=front:continue
            k=((a-a0)%360)/((a1-a0)%360 or 360)
            if .1<k<=1 and 1-.34*k<=d<=1:im.putpixel((x,y),PAL['q' if d>1-.17*k else 'g'])
def arc(im,c,r,a0,a1):
    """След от a0 к a1 (острый хвост у a0)."""
    s=1 if a1>a0 else -1
    for y in range(64):
        for x in range(80):
            d=math.hypot(x-c[0],y-c[1]); a=math.degrees(math.atan2(c[1]-y,x-c[0])); k=((a-a0)*s%360)/abs(a1-a0)
            if k<=1 and r-1-7.5*k<=d<=r:im.putpixel((x,y),PAL['q' if d>r-1-3.2*k else 'g'])
GUARD=[(30,-7)]; DUCK=[4]
def plunge(im,x,y):
    """След отвесного укола: струи по бокам клинка, хвосты вверх."""
    for dx,a,b in((-3,-7,9),(3,-4,13)):
        for n in range(a,b):
            if 0<=y+n<64:im.putpixel((x+dx,y+n),PAL['q' if n>a+5 else 'g'])
# высота таза, наклон головы, сдвиг плеч x, кисть (x,y от плеч t), угол, стопы ближняя/дальняя от земли, хвост следа
KF=[(13.6,0,-1,(24,8),190,0,0,None),
    (13.2,0,-2,(20,5),158,1,0,None),
    (12.8,1,0,(22,10),215,-1,-1,140),
    (11.8,1,2,(32,9),270,2,-2,186),
    (11.6,1,3,(38,9),333,2,-2,None),
    (13.4,0,1,(32,9),12,1,-1,None)]
KB=[(13.6,0,1,(41,8),-10,0,0,None),
    (13.2,0,2,(44,5),22,1,0,None),
    (13.8,0,0,(44,1),48,-1,1,-28),
    (14.6,0,-2,(30,-2),120,-3,0,28),
    (14.4,0,-3,(26,5),153,-3,0,None),
    (13.8,0,-1,(33,7),146,-1,0,None)]
def legs2(im,k,hy,i,back):
    if i is not None:return (legsB if back else legsF)(im,hy,i)
    for x,g in((34.5,k[6]),(29.5,k[5])) if not back else((29.5,k[6]),(34.5,k[5])):
        ft=52+g-1.4-hy; T_=BL if back else FL; o=T_[0]; T_[0]=(ft*.53,ft,'h',0) if back else (ft*.53,ft,'t')
        (bleg(im,x,hy,0,1 if x>32 else -1) if back else flegf(im,x,hy,0)); T_[0]=o
def tip(k,t,sh):a=math.radians(k[4]); x,y=k[3][0]+18*math.cos(a),t+k[3][1]-18*math.sin(a); return math.degrees(math.atan2(sh[1]-y,x-sh[0])),math.dist(sh,(x,y))
def hit(k,back=False,i=None):
    k=tuple(k)+(0,)*(9-len(k)); sm=k[7]; up=k[8]
    im=Image.new('RGBA',(80,64)); hy=52-(k[0] if i is None else RH[i%4])-up; t=round(hy)-9; n,tw=k[1],k[2]; 
    if isinstance(sm,tuple) and sm[0]=='o':ring(im,t+sm[1],*sm[2:],False)
    front=back and ON[0] and ON[1] is None
    legs2(im,k[:5]+(k[5]-up,k[6]-up),hy,i,back)
    h=(k[3][0],t+k[3][1]); r=((37 if back else 27)+tw,t+4+n); l=((27 if back else 37)+round(tw*.4),t+4)
    d=1 if not back else -1; free=(l,(l[0]+1.8*d,l[1]+3.4),(l[0]+.6*d,l[1]+6.4))
    if gear.TWO[0]:
        w=ik(r,h,UPPER+.6,FORE+1.6,d if (h[0]-r[0])*d>0 else -d)[1]; g=gear.along(l,w,k[4],UPPER+FORE+2.2)
        if g:free=(l,ik(l,g,UPPER+.6,FORE+1.6,-d if (g[0]-l[0])*d<0 else d)[0],g)
        if back:seg(im,*free)
    def blade():
        if type(sm) in(int,float):
            a1,R=tip(k,t,(32,t+4)); a1=a1%360 if not back else a1; arc(im,(32,t+4),R+.4,sm,a1)
        e,w=ik(r,h,UPPER+.6,FORE+1.6,d if (h[0]-r[0])*d>0 else -d); o_=max(r[0]*-d,w[0]*-d)+1.8; e=(min(e[0]*-d,o_)*-d,e[1]); q=(round(w[0]),round(w[1]))
        if isinstance(sm,tuple) and sm[0]=='v':plunge(im,*q)
        if isinstance(sm,tuple) and sm[0]=='t':      # укол: струи вдоль клинка
            d_=-1 if back else 1
            for dx,a,b in((-3,2,15),(3,5,18)):
                for n_ in range(a,b):
                    if 0<=q[1]+n_*d_<64:im.putpixel((q[0]+dx,q[1]+n_*d_),PAL['q' if n_>a+4 else 'g'])
        if back:seg(im,r,e,w); steel(im,*q,k[4]); fist(im,*q)
        else:seg(im,r,e,w); pads(im,(*r,1)); steel(im,*q,k[4]); gear.TWO[0] and seg(im,*free); fist(im,*q)
    duck=0; far=back and k[3][0]<41      # со спины рука и меч уходят за тело
    rest=front and k[4]==153 and k[3][0]>=34 and not sm      # стойка: клинок за щитом
    if front:
        low=im; im=Image.new('RGBA',(80,64))
        if rest:blade(); im.paste((0,0,0,0),(0,0,25,64))
        ahead(im,l,t); im.alpha_composite(low)
    if far and not rest:blade()
    if back and ON[0] and not front:
        # блок: щит перед ним, тело его заслоняет
        x,y=GUARD[0]; y+=t+round(ON[1][1]*.6); free=(l,(l[0]-3.4,t+.6),(x-4,y+5)); shield(im,'b',x,y-ON[1][1],True); seg(im,*free); duck=DUCK[0]
    if back:
        put(im,TBK,25+round(tw*.3),t); put(im,['KUUXK','KUUXK','.KUXK','.KUK.','..K..'],30+round(tw*.4),t+2+n); head(im,HB,25+round(tw*.4),t-13+n+duck,1)
    else:put(im,TF,25+round(tw*.3),t); head(im,HF,25+round(tw*.4),t-13+n,0)
    if not duck and not front and not gear.TWO[0]:seg(im,*free)
    pads(im,(*l,back))
    if not back:shield(im,'f',l[0]+1.5,t+9)
    if back and not far:blade()
    if back:pads(im,(*r,0))
    if not back:blade(); shield(im,'f',34,t+7,True)
    if isinstance(sm,tuple) and sm[0]=='o':ring(im,t+sm[1],*sm[2:],True)
    return im
TBK=[q.ljust(15,'.') for q in TB]; TBK[3:]=['..AFJJJJJJJGA..','..AFJJJJJJJGA..','..AFJJJJJJGGA..','..AGJJJJJGGGA..','...AGGGGGGGA...','...OiiiiiiiO...','...AFJJAJJGA...']
