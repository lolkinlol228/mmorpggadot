"""Другое оружие в тех же руках: один жёсткий рисунок на 0, 27 и 45 градусов, остальные углы - отражения."""
import math,act
from run import PAL
PAL.update({k:tuple(int(v[i:i+2],16) for i in(0,2,4))+(255,) for k,v in {'1':'ecc87e','2':'d2a055','3':'a87840','4':'7c5634','5':'9c979e','6':'78747f','7':'575462','8':'60d6e2'}.items()})      # латунь, камень, руны
def _raster(shape,ang):
    a=math.radians(ang); c,s=math.cos(a),math.sin(a); px={}
    for y in range(-26,27):
        for x in range(-26,27):
            v=shape(x*c-y*s,x*s+y*c)
            if v:px[x,y]=v
    out={}
    for (x,y),v in px.items():
        for q in((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if q not in px:out[q]='I' if v in 'cYij1234' and out.get(q)!='A' else 'A'
    out.update(px); return out
def hammer(u,v):
    """Боевой молот: тяжёлая железная голова, латунный обод посередине, ясеневая рукоять."""
    if 10.5<=u<=17.5 and abs(v)<=5.2:
        if abs(v)>3.9:return 'F' if v<0 else 'G'                 # бойки
        if u>16.4:return 'J'
        if 12.9<=u<=15 and abs(v)<=3.9:return 'j' if v<1.3 else 'c'
        return 'h' if v<1.5 else 'n'
    if -5.4<=u<10.5 and abs(v)<=.8:return 'j' if u<-4.2 else 'Y' if -1.6<=u<1.6 else 'c'
def haft(u,v,top):
    if -5.4<=u<top and abs(v)<=.8:return 'j' if u<-4.2 else 'Y' if -1.6<=u<1.6 else 'c'
def bell_hammer(u,v):
    """Молот глубин: литой бронзовый колокол вместо головы, устье к врагу, на другом конце тупой боёк."""
    x=u-14
    if -6.2<=v<=6.4:
        r=2.6 if v<-4.6 else 3.6 if v<-1 else 4.1 if v<3 else 4.6 if v<4.8 else 5.4
        if abs(x)<=r:
            if v<-4.6 or v>=4.8:return '3' if x>1.5 else '2'
            if abs(v+1.6)<.6:return '4'
            return '1' if x<-1.4 else '2' if x<1.8 else '3'
    return haft(u,v,10)
def mountain_hammer(u,v):
    """Молот Каменной Горы: тёсаная глыба со сбитыми углами и тремя рунами."""
    w=abs(v)
    if 9.6<=u<=18.4 and w<=6 and not(w>4.8 and(u<10.8 or u>17.2)):
        if 13.4<=u<14.6 and(w<.7 or 2.6<=w<3.7):return '8'
        return '5' if v<-3.2 or u<11 else '7' if v>3.4 or u>17.2 else '6'
    return haft(u,v,9.6)
SHAPES={'hammer':hammer,'bell_hammer':bell_hammer,'mountain_hammer':mountain_hammer}
STEEL={'hammer':'FJhnG','bell_hammer':'1234','mountain_hammer':'567'}      # что красит редкость
FLIP={'F':'G','G':'F','h':'n','n':'h','1':'3','3':'1','5':'7','7':'5'}
def table(shape):
    draw=lambda f:{0:_raster(f,0),27:_raster(f,math.degrees(math.atan(.5))),45:_raster(f,45)}
    base=draw(shape); odd=draw(lambda u,v:shape(u,-v)) if shape is bell_hammer else None; T={}      # у колокола устье всегда на своей стороне
    for ang in act.CLEAN:
        q=ang%360; up=q if q<=180 else 360-q; left=up>90; b=180-up if left else up; tr=b>45; b=90-b if tr else b
        d=(odd if odd and tr^left^(q>180) else base)[min(base,key=lambda k:abs(k-b))]; o={}
        for (x,y),v in d.items():
            if tr:x,y=-y,-x
            if left:x=-x
            if q>180:y=-y
            o[x,y]=v
        if not odd and (q>180)!=tr and not(tr and left):o={p:FLIP.get(v,v) for p,v in o.items()}
        T[ang]=o
    return T
def use(shape):act.SW.clear(); act.SW.update(table(shape))
