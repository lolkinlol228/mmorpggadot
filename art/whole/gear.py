"""Шлем и щит на те же места, что голова и свободная рука."""
import sys
from PIL import Image
from run import G,put
HF_=G('''
.....AAAAA.....
...AAFFJJAAA...
..AFFJJJJJJGA..
.AFFJJJJJJJGGA.
.AFJJJJJJJJGGA.
.AbbbbbbbbbbbA.
.AFJAAAJAAAGGA.
.AFJADDJDDAGGA.
.AFCqrCJCrqCGA.
.AFCqrCJCrqCGA.
.AJACCCQCCCAGA.
..AGACCCCCAGA..
...LLQCCCQLL...
''')
HB_=G('''
.....AAAAA.....
...AAFFJJAAA...
..AFFJJJJJJGA..
.AFFJJJJJJJGGA.
.AFJJJJJJJJGGA.
.AbbbbbbbbbbbA.
.AFJJJJJJJJGGA.
.AFJJJJJJJJGGA.
.AJJJJJJJJGGGA.
.AJJJJJJJJGGGA.
.AAGGGGGGGGAAA.
..AJJJJJJGGGA..
...AAAAAAAAA...
''')
HS_=G('''
.......AAAA....
....AAAFFJJA...
...AFFFJJJJGA..
..AFFJJJJJJJGA.
..AFJJJJJJJJGA.
.AbbbbbbbbbbbA.
.AFJJJJGADDDDL.
.AFJJJJGACCCQL.
.AFJJJJGACqrQL.
.AJJJJJGACqrQL.
.AJJJJJGACCCCQL
..AGGGGGGACCQL.
...AAAAAAAQQL..
''')
SF=['....IIIII....','..IIjjjjjII..','.IjjcccccccI.','.IjcccYccccI.','IjccccYcccccI','IjcccAAAcccYI','IjccAFJJAccYI','IjccAJJGAccYI','IjccAJGGAccYI','IjcccAAAcccYI','.IjcccYcccYI.','.IjcccYcccYI.','..IjccYccYI..','...IIYYYII...','.....III.....']
SB=['....IIIII....','..IIjjjjjII..','.IjccYccYcjI.','.IjccYccYcjI.','IjcccYccYccjI','IjcccYccYccjI','IjKKKKKKKKKjI','IjKsKKKKKsKjI','IjcccYccYccjI','IjcccYccYccjI','.IjccYccYcjI.','.IjccYccYcjI.','..IjcYccYjI..','...IIjjjII...','.....III.....']      # изнанка: доски, обод и ремень
SS=['..IIII..','.IjjccI.','IjjcccYI','IjccccYI','IjcccAYI','IjccAJAI','IjccAJAI','IjccAGAI','IjccAGAI','IjcccAYI','IjccccYI','IjccccYI','.IjccYI.','.IjcYYI.','..IIII..']
POS=[None]
AHEAD=[-2,4]      # щит со спины: где его середина от плеча и верха корпуса
LEGS=[True]
TWO=[False]      # вторая рука тоже на рукояти
def along(sh,q,ang,far):
    """Место второй руки на рукояти: рука скользит по ней туда, куда достаёт."""
    import math
    a=math.radians(ang); P=[(q[0]+d*math.cos(a),q[1]-d*math.sin(a)) for d in(6,5,4,3,-3,-4)]
    return next((p for p in P if math.dist(p,sh)<=far),None)
ON=[False,None]          # щит надет, поправка места в блоке (dx, dy, поверх всего)
def shield(im,kind,x,y,last=False):
    if not ON[0] or (ON[1] is not None)!=last:return
    if last:x+=ON[1][0]; y+=ON[1][1]
    g={'f':SF,'b':SB,'s':SS}[kind]; POS[0]=(round(x),round(y),g); put(im,g,round(x)-len(g[0])//2,round(y)-len(g)//2)
def everywhere(**kw):
    for m in list(sys.modules.values()):
        for n,v in kw.items():
            if hasattr(m,'__file__') and (m.__file__ or '').replace('\\','/').rsplit('/',1)[0].endswith('whole') and n in vars(m):setattr(m,n,v)

def ahead(im,l,t,c=0):
    """Со спины щит впереди героя: корпус и ноги его заслоняют, рука согнута и уходит к нему вперёд."""
    from carry import seg
    q=Image.new('RGBA',im.size); x,y=l[0]+AHEAD[0]-round(.9*c),round(t+AHEAD[1]-1.9*c); shield(q,'b',x,y)
    seg(q,(l[0],l[1]-.8*c),(l[0]-3-1.1*c,l[1]+2.8-1.2*c),(l[0]-2.4-.9*c,y+1.4))      # c - мах бега: вперёд рука выносит щит выше
    if not LEGS[0]:q.paste((0,0,0,0),(27,round(t)+9,80,64))      # ноги игра рисует раньше, на них щит не ложится
    im.alpha_composite(q)
