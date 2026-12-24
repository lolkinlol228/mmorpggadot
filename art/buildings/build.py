"""Мельницы, дома города и руина башни: python art/buildings/build.py. Кадры и тени — в assets/custom/props."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from PIL import Image

from blocks import Scene, gable, render, roof, rx, ry, rz, shadow, wall, wheel

OUT = Path(__file__).resolve().parents[2] / "assets" / "custom" / "props"
def window(s,x,y,z,w=9,h=10,lit=True):
    s.box((x,y,z),(w+4,2.4,h+4),'wood');s.box((x,y-.8,z),(w,2.4,h),'glow' if lit else 'dark')
    s.box((x,y-1.7,z),(1.4,2,h),'wood');s.box((x,y-1.7,z),(w,2,1.4),'wood');s.box((x,y-2,z-h/2-2.4),(w+7,4,1.8),'plank')
def door(s,x,y):
    s.box((x,y,10),(15,3,21),'wood')
    for i in range(4):s.box((x-4.8+i*3.2,y-1.4,9.5),(2.8,2,18),'plank',lift=i%2)
    s.box((x+4,y-2.8,9),(1.6,1.6,1.6),'glow');s.box((x,y-4.4,1),(18,8,2.4),'stone')
def windmill(ph=0.0):
    """Ветряная: каменный низ, белёный верх, четыре крыла с парусиной."""
    s=Scene(7);r=s.rng;cy=22;n=16
    s.frustum((0,cy,0),20,14,74,'dark',n)
    for i in range(5):
        rad=22-i*.5
        for k in range(n):
            a=2*math.pi*(k+(.5 if i%2 else 0))/n
            s.box((rad*math.cos(a),cy+rad*math.sin(a),i*5.6+2.8),(4.4+r.choice([0,0,.7,1.3]),2*rad*math.sin(math.pi/n)+.5,5.6),r.choice(['stone','stone','stone2']),rz(a))
    s.frustum((0,cy,28),23,22,3,'wood',n);s.frustum((0,cy,31),20,14.5,42,'plaster',n)
    for k in range(8):
        a=2*math.pi*(k+.5)/8
        s.box((17.4*math.cos(a),cy+17.4*math.sin(a),51),(2.4,2.6,43),'wood',rz(a)@ry(-.13))
    s.frustum((0,cy,72),17.5,17.5,3,'wood',n)
    for i in range(5):                                   # шатёр из дранки
        q=18-i*3.7;m=12 if i<3 else 8
        for k in range(m):
            a=2*math.pi*(k+(.5 if i%2 else 0))/m
            s.box((q*math.cos(a),cy+q*math.sin(a),77+i*4),(6.4,2*q*math.sin(math.pi/m)+.9,1.8),r.choice(['tile','tile','tile','roof2']),rz(a)@ry(.80))
    s.frustum((0,cy,75),17,1,21,'dark',n);s.frustum((0,cy,95),2,.5,6,'wood',8)
    door(s,0,cy-22.5);window(s,0,cy-18.5,44,6,8)
    hub=(0,cy-22,70)
    s.box((0,cy-17,70),(4.5,14,4.5),'wood')
    for k in range(4):
        M=ry(ph+math.pi/2*k);at=lambda x,z:tuple(M[:,0]*x+M[:,2]*z+[hub[0],hub[1],hub[2]])
        s.box(at(0,21),(2.2,1.6,42),'wood',M)
        s.box(at(4.6,25),(7.4,.8,31),'sail',M)
        for z in range(10,42,6):s.box(at(4.4,z),(9.4,1.4,1.2),'plank',M)
        s.box(at(9,25.5),(1.2,1.4,32),'plank',M)
    s.frustum((0,hub[1],0),.1,.1,.1,'dark');s.box(hub,(6,4,6),'wood',ry(ph));s.box((0,hub[1]-2,70),(3,2,3),'stone',ry(ph))
    return s
def ruin():
    """Обвалившаяся башня: стена выше слева, внутри осыпь."""
    s=Scene(9);r=s.rng;n=14;R0=21;cy=22
    s.frustum((0,cy,0),R0-2,R0-3,9,'dark')
    for _ in range(60):
        a=r.random()*6.28;q=r.random()*16;k=r.choice([4,5,6,7]);s.box((q*math.cos(a),cy+q*math.sin(a),9+r.random()*5-q*.1),(k,k,k*.7),r.choice(['stone','stone2']),rz(r.random()*3)@rx(r.random()*.6))
    for i in range(11):
        rad=R0-i*.28
        for k in range(n):
            a=2*math.pi*(k+(.5 if i%2 else 0))/n
            if i>5+3.6*math.cos(a-2.5)+r.choice([-1,0,0,1]):continue
            s.box((rad*math.cos(a),cy+rad*math.sin(a),i*6+3),(5+r.choice([0,0,.8,1.6]),2*rad*math.sin(math.pi/n)+.4,6),r.choice(['stone','stone','stone2']),rz(a))
    s.box((0,.5,11),(14,4,22),'wood');s.box((0,-.6,10),(10,4,20),'dark');s.box((9,-4,9),(3,3,34),'wood',ry(.75))
    for x,y,q in((-27,4,5),(-20,-4,4),(26,0,6),(33,8,4),(19,-6,3.5),(-32,14,4)):s.box((x,y,q/2),(q*1.4,q,q),r.choice(['stone','stone2']),rz(r.random()*2)@rx(r.random()*.4))
    return s
# имя: модель, ширина, высота, ноль модели (x, y), мох, кадров, поворот за круг кадров
SPEC={"windmill":(windmill,112,132,52,124,.28,12,math.pi/2),"ruin_tower":(ruin,86,90,40,82,.42,1,0)}


def frame(job):
    name,k=job;make,w,h,ox,oy,moss,n,turn=SPEC[name];s=make(turn*k/n) if n>1 else make()
    return render(s,w,h,ox,oy,moss),(shadow(s,w+64,h,ox,oy) if k==0 else None)


if __name__=='__main__':
    names=sys.argv[1:] or list(SPEC);jobs=[(a,k) for a in names for k in range(SPEC[a][6])]
    with ProcessPoolExecutor(6) as pool:done=dict(zip(jobs,pool.map(frame,jobs)))
    for a in names:
        w,h,n=SPEC[a][1],SPEC[a][2],SPEC[a][6];sheet=Image.new('RGBA',(w*n,h))
        for k in range(n):sheet.paste(done[a,k][0],(w*k,0))
        sheet.save(OUT/f"{a}{'_anim' if n>1 else ''}.png",optimize=True);done[a,0][1].save(OUT/f"{a}_shadow.png",optimize=True)
