"""Хват длинного меча: 1 через грудь одной рукой, 2 двумя руками, 3 на плече. Клинок везде полной длины."""
from front import *
from gear import shield,ahead,ON
NM={1:'через грудь',2:'двумя руками',3:'на плече'}
def legsF(im,hy,i):
    for x,ph in sorted([(29.5,i),(34.5,(i+4)%8)],key=lambda q:FL[q[1]][2]!='k'):flegf(im,x,hy,ph)
def legsB(im,hy,i):
    for dx,ph in sorted([(2.5,i),(-2.5,(i+4)%8)],key=lambda q:BL[q[1]][2]=='s'):bleg(im,32+dx,hy,ph,1 if dx>0 else -1)
def start(i):hy=52-RH[i%4]; return Image.new('RGBA',(80,64)),hy,round(hy)-9,C(i)
STAMP=Image.new('RGBA',(80,64)); steel(STAMP,40,32,27)      # один рисунок меча на все кадры и стороны
def sword(im,x,y,flip=False):
    st=STAMP.transpose(Image.FLIP_LEFT_RIGHT) if flip else STAMP; q=Image.new('RGBA',im.size); q.paste(st,(x-(39 if flip else 40),y-32)); im.alpha_composite(q)
def pads(im,*s):
    for x,y,l in s:put(im,SH,round(x)-(3 if l else 2),round(y)-2)
def F_(i,m):
    im,hy,t,c=start(i); legsF(im,hy,i); r,l=(27,t+4-round(.7*c)),(37,t+4+round(.7*c)); f,b=max(0,c),max(0,-c)
    L=(l,(l[0]+1.6+.4*b,l[1]+3.6),(l[0]+1.4-2.6*f+.4*b,l[1]+6.6-2.2*f-.8*b))
    if m not in(2,5) and c<-.1:seg(im,*L)
    if m==3:steel(im,28,t+7,117)
    put(im,TF,25,t); head(im,HF,25,t-13,0)
    if m not in(2,5) and c>=-.1:seg(im,*L)
    pads(im,(*l,0),(*r,1)); y=t+8-.6*c; shield(im,'f',L[2][0],L[2][1]-1)
    if m==1:seg(im,r,(24.6,r[1]+3.8),(27,y)); pads(im,(*r,1)); sword(im,27,round(y)); fist(im,27,round(y))
    if m==2:steel(im,31,round(y),45); seg(im,l,(39,l[1]+3.8),(33,y+1)); seg(im,r,(24.8,r[1]+3.8),(30,y))
    if m==3:seg(im,r,(24.4,r[1]+3.6),(28,t+7))
    if m==5:steel(im,28,round(y)+2,27); seg(im,l,(39.4,l[1]+3.2),(35,y-1)); seg(im,r,(24.8,r[1]+4),(28,y+2))      # двуручное поперёк
    return im
def B_(i,m):
    im,hy,t,c=start(i); r,l=(37,t+4+round(.7*c)),(27,t+4-round(.7*c)); f,b=max(0,c),max(0,-c); y=t+8-.6*c; fl=i%4 in(1,2)
    L=(l,(l[0]-1.6-.6*b,l[1]+3.6-.6*b),(l[0]-1.5+1.2*f-.6*b,l[1]+6.6-3*f))
    if m==1:y=t+8; l=(27,t+4)
    if m==1:sword(im,36,y,True)      # плечо у клинка не ходит, иначе кончик то длиннее, то короче
    if ON[0]:im.paste((0,0,0,0),(0,0,25,64)); ahead(im,(27,t+4),t,c)      # клинок за щитом
    legsB(im,hy,i)
    if m==1:seg(im,r,(39.6,r[1]+3.8),(37.4,y))
    if m==2:steel(im,34,round(y),135); seg(im,r,(39.6,r[1]+3.8),(35,y)); seg(im,l,(24.4,l[1]+3.8),(30,y+1))
    if m==3:seg(im,r,(39.6,r[1]+3.4),(37,t+6))
    if m==5:steel(im,36,round(y)+2,153); seg(im,r,(39.4,r[1]+4),(36.4,y+2)); seg(im,l,(24.6,l[1]+3.2),(29,y-1))
    if m not in(2,5) and c>.1 and not ON[0]:seg(im,*L)
    rows=[q.ljust(15,'.') for q in TB]; rows[3:]=['..AFJJJJJJJGA..','..AFJJJJJJJGA..','..AFJJJJJJGGA..','..AGJJJJJGGGA..','...AGGGGGGGA...','...OiiiiiiiO...','...AFJJAJJGA...']
    put(im,rows,25,t); put(im,['KUUXK','KUUXK','.KUXK','.KUK.','..K..'] if fl else ['KUUXK','.KUXK','..KUXK','...KK.'],30+(0 if fl else -round(1.3*c)),t+2); head(im,HB,25,t-13,1)
    if m not in(2,5) and c<=.1 and not ON[0]:seg(im,*L)
    pads(im,(*l,1),(*r,0))
    if m==3:q=Image.new('RGBA',im.size); steel(q,36,t+7,63); im.alpha_composite(q.crop((0,0,80,t+3)),(0,0))
    return im
def S_(i,m):
    if m==3:return side(i,3)
    bone.LEG[:]=RUNL; im,hy,t,c=start(i); d=3; tw=-round(1.4*c); fs=(33.5+d-tw,t+5); ns=(28.5+d+tw,t+4); h=(37,t+8-.6*c)
    if m==1 and c>.3:fist(im,*arm(im,fs,-12+36*c,True,45))
    shield(im,'s',39.5,t+9); leg(im,(32.6,hy),(i+4)%8,True); leg(im,(31.4,hy),i,False)
    body(im,(FLAP if i%4 in(1,2) else TORSO[:3])+plate(c),21,t,d+1)
    if m==1:
        e=at(ns,-10-24*c,UPPER); w=at(e,82-24*c,FORE+1); x,y=round(w[0]),round(w[1])
        seg(im,ns,e,w); pauldron(im,round(ns[0])-4,t+2); sword(im,x,y); fist(im,x,y); return im
    if m==5:
        h=(33.5,t+9-.6*c); g=(h[0]+5,h[1]-2.5); seg(im,fs,(fs[0]+1.5,fs[1]+3),g,True); steel(im,round(h[0]),round(h[1]),27); fist(im,round(g[0]),round(g[1])); seg(im,ns,(ns[0]+.4,ns[1]+4.2),h); pauldron(im,round(ns[0])-4,t+2); return im
    seg(im,fs,(fs[0]+1.5,fs[1]+3),(h[0]+2,h[1]),True); steel(im,round(h[0])+2,round(h[1]),45); seg(im,ns,(ns[0]+.6,ns[1]+4.2),h); pauldron(im,round(ns[0])-4,t+2)
    return im
