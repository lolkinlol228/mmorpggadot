"""Лист целого героя для игры: строки перед/спина/бок целиком, ниже те же строки без ног, последние три строки - бегущие ноги."""
import run as run_
from run import HEADS
import json, combo, combo2, strike, hold, act, bone, maul, arms
from combo2 import *
from hold import F_,B_,S_
OUT=os.path.normpath(A+'../../assets/custom/whole')+'/'; os.makedirs(OUT,exist_ok=True); R0=RH[0]
IF=[(14.2,0,0,(27,8),37,0,0,None),(13.4,0,0,(27,8),37,0,0,None)]; IB=[(14.2,0,0,(36,8),143,0,0,None),(13.4,0,0,(36,8),143,0,0,None)]      # стойка спереди и со спины
NO=lambda *a,**k:None
KEEP={(m,n):getattr(m,n) for m,n in((combo,'legik'),(combo,'leg'),(strike,'legs2'),(hold,'legsF'),(hold,'legsB'),(hold,'leg'))}
_one,_hit=combo.one,strike.hit
def legs(on):
    NOW[0]=gear.LEGS[0]=on
    """Без ног таз стоит на одной высоте и по центру: качание бега добавит игра."""
    for (m,n),f in KEEP.items():setattr(m,n,f if on else NO)
    o=_one if on else lambda k,i=None:_one((0,R0)+tuple(k[2:9]))
    h=_hit if on else lambda k,b=False,i=None:_hit((R0,)+tuple(k[1:8]),b)
    for m in(combo,combo2,maul):m.one,m.hit=o,h
    globals().update(one=o,hit=h)
S0=(34,0,0),(21,0,0)
from gear import ON,everywhere,HF_,HB_,HS_
import gear
HAND=[None]; GRIPS={}; BARE=MAUL=False; NOW=[True]
# умения и боль: (бок: таз, высота, наклон, плечи, кисть, угол), (от тела: высота, наклон, плечи, кисть, углы)
POSE=[('hurt',[((-1.5,13,-2,0,(3,7),27),(13,0,0,(5,8,0),(27,153))),((-.5,13.4,0,0,(4,7),27),(13.4,0,0,(5,8,0),(27,153)))],[90,110]),
 ('cast',[((-1,13,2,-2,(-4,6),153),(13,0,2,(7,6,-1),(153,27))),((0,13.4,1,-1,(-3,-3),117),(13.4,0,1,(8,0,0),(117,63))),((1,14.2,0,0,(-1,-7),117),(14.2,0,1,(8,-3,0),(117,63))),
   ((4,12.6,4,2,(9,1),0,(118,2)),(12.4,1,-2,((0,8),5,4),(270,90),(160,10))),((4,12.4,4,2,(9,1),0),(12.2,1,-2,((0,8),5,4),(270,90))),((2,13.6,2,1,(5,6),27),(13.5,0,0,(5,8,0),(27,153)))],[40]*6),
 ('roar',[((0,11.4,4,-1,(3,8),-27),(11.4,1,0,(6,9,0),(207,333))),((0,13,1,0,(-2,-3),117),(13,0,1,(8,-1,0),(117,63))),((0,14.8,-2,0,(-2,-7),117),(14.8,0,1,(8,-4,0),(117,63))),
   ((0,14.4,-2,0,(-2,-7),117),(14.4,0,1,(8,-4,0),(117,63))),((0,13.8,0,0,(-2,-4),117),(13.8,0,1,(8,0,0),(117,63))),((1,13.6,2,0,(4,7),27),(13.5,0,0,(5,8,0),(27,153)))],[40]*6),
 ('slam',[((-1,10.6,3,-1,(-4,5),153),(10.8,0,2,(8,5,-1),(153,27))),((0,13.4,1,-1,(-3,-6),117),(13.4,0,1,(8,-3,0),(117,63))),((2,13.2,2,0,(-1,-7),117),(13.4,0,1,(8,-3,0),(117,63))),
   ((5,11,5,2,(9,3),-27,(118,-24)),(9.8,1,-2,((0,8),5,4),(270,90),(160,10))),((5,10,6,2,(8,6),-45),(9.2,1,-2,((0,8),5,4),(270,90))),((2,13,2,1,(5,6),27),(13.5,0,0,(5,8,0),(27,153)))],[40]*6)]
# работа всегда боком, инструмент кладёт игра
WORK=[('overhead',[(0,13.4,1,0,(7,3),0),(-2,14,-1,-2,(-3,-7),0),(3,12.6,3,0,(8,-3),0),(4,11.8,5,2,(9,2),0),(4,11.6,5,2,(9,3),0),(2,13,2,1,(7,4),0)],[40]*6),
 ('stab',[(0,12.6,3,0,(5,5),0),(-1,12.2,3,-1,(3,9),0),(3,11.4,5,1,(7,5),0),(4,10.8,6,2,(9,6),0),(4,10.8,6,2,(9,6),0),(1,12.2,4,0,(6,6),0)],[40]*6),
 ('rod',[(0,13.6,1,0,(7,4),0),(-1,13.4,-1,-1,(6,1),0)],[40]*2)]
def fall(s):
    import falling
    fr=falling.falls(BARE,ON[0])
    if s<2:fr[0]=hit(view((12.8,0,0,(6,9,0),(207,333),1,-1,None),s==1),s==1)      # первый миг ещё лицом туда, куда смотрел
    return fr
STAR={0:[(0,0),(1,0),(-1,0),(0,1),(0,-1)],1:[(2,0),(-2,0),(0,2),(0,-2),(1,1),(-1,1),(1,-1),(-1,-1)],2:[(3,0),(-3,0),(0,3),(0,-3),(4,0),(0,-4),(0,4),(3,-3),(-3,-3),(3,3),(-3,3)]}
def guard(s,q):
    """Блок: рывок щитом навстречу, упор, блик по железу. Отбил: искра в месте удара, отдача, снова упор."""
    b=s==1; sh=ON[0]
    #        бок: таз, высота, наклон, плечи, кисть, угол     от тела                                   щит (бок, перед, спина)
    if sh:P=[((-1,13.6,0,-1,(-3,5),153),(13.6,0,0,(7,6,0),(153,27)),(-3,1)),
             ((3,11.4,4,1,(-5,3),153),(11.6,0,1,(8,4,0),(153,27)),(2,-3)),
             ((2,11.8,3,1,(-5,4),153),(11.9,0,1,(8,5,0),(153,27)),(1,-2)),
             ((-2,11.4,0,-1,(-5,5),180),(11.4,0,2,(8,5,-1),(180,0)),(-3,-1)),
             ((-1,11.8,2,0,(-5,4),153),(11.8,0,1,(8,5,0),(153,27)),(-1,-1))]
    elif MAUL:P=maul.BLOCK
    else:P=[((-1,13.6,0,0,(5,4),45),(13.6,0,0,((5,8),6,2),(27,45)),(0,0)),
            ((2,11.8,2,1,(9,2),63),(11.8,0,-1,((3,9),0,3),(0,63)),(0,0)),
            ((1.5,12.2,2,1,(9,3),63),(12.1,0,-1,((3,9),1,3),(0,63)),(0,0)),
            ((-2,11.8,-1,0,(9,1),90),(11.6,0,0,((4,9),4,1),(27,90)),(0,0)),
            ((0,12.2,1,0,(9,3),63),(12,0,-1,((3,9),1,3),(0,63)),(0,0))]
    def draw(i,shine=None,star=None):
        sd,v,o=P[i]; ON[1]=o if s==2 else (0,o[1]*1.6); im=hit(view((v[0]-2.4,)+v[1:5]+(3,-2,None),True),True) if b and sh else q(sd,v); ON[1]=None; hx,hy=HAND[0]      # со спины приседает за щит
        a=math.radians(sd[5] if s==2 else v[4][b]); at=lambda d:(round(hx+d*math.cos(a)),round(hy-d*math.sin(a)))
        if sh:
            cx,cy,g=gear.POS[0]
            if shine is not None and not b:      # блик бежит по щиту наискосок
                for y,r in enumerate(g):
                    for x,c in enumerate(r):
                        if c not in'.IA' and x+y-(2+shine*4) in(0,1):im.putpixel((cx-len(r)//2+x,cy-len(g)//2+y),(236,238,232,255) if x+y-(2+shine*4)==0 else PAL['q'])
            p=(cx+(3 if s==2 else 0),cy-(5 if b else 0))
        else:
            if shine is not None and not BARE:
                for d in(5+shine*4,6+shine*4):
                    x,y=at(d); im.putpixel((x,y),(248,248,242,255))
            p=at(5 if MAUL else 10)
        if star is not None:
            for k,pts in STAR.items():
                if k<=star:
                    for dx,dy in pts:
                        if 0<=p[0]+dx<80 and 0<=p[1]+dy<64:im.putpixel((p[0]+dx,p[1]+dy),[(255,252,236,255),(250,214,120,255),(226,150,62,255)][k])
        return im
    return [('block',[draw(0),draw(1),draw(1,0),draw(2,1),draw(2,2),draw(2)],[30,40,40,40,40,110]),('parried',[draw(1,None,2),draw(3,None,1),draw(3),draw(4)],[50,40,80,90])]
def clips(s):
    """[(имя, кадры, мс)] для стороны s: 0 перед, 1 спина, 2 бок."""
    b=s==1; q=lambda side,v:one(side[:6]+S0+(side[6] if side[6:] else None,)) if s==2 else hit(view(v[:5]+(1,-1,v[5] if v[5:] else None),b),b)
    idle=[one((0,h,1,0,(1,9) if BARE else (4,7),27,N_,F_0,None)) for h in(14.4,13.6)] if s==2 else [hit(k[:3]+((25 if not b else 39,10),) +k[4:],b) for k in(IB if b else IF)] if BARE else [hit(k[:4]+((153 if b else 27),)+k[5:],b) for k in(IB if b else IF)]
    if MAUL:
        L=[('idle',[maul.shot(k,s) for k in maul.IDLE_],[500,500]),('run',[(F_,B_,S_)[s](i,5) for i in range(8)],[60]*8)]+[(c,)+maul.play(c,s)[:2] for c in maul.BOOK_]
        return L+[(n,[maul.shot(k,s) for k in ks],m) for n,ks,m in maul.POSE_]+guard(s,q)+[('fall',fall(s),[110,110,170,80,70,300])]
    L=[('idle',idle,[500,500]),('run',[(F_,B_,S_)[s](i,1) for i in range(8)],[60]*8)]
    L+=[(n,combo2.base(c,(s+1)%3),m) for n,c,m in(('К','1',[30,70,20,40,50,30]),('КК','2',[20,70,22,40,50,30]),('Д','Д',[30,90,22,50,70,40]))]
    L+=[(c,)+tuple(frames(c) if s==2 else combo2.frames2(c,b)) for c in BOOK]
    L+=[(n,[q(sd,v) for sd,v in ks],m) for n,ks,m in POSE]; L+=guard(s,q)
    L+=[('fall',fall(s),[110,110,170,80,70,300])]
    if BARE:
        for n,ks,m in WORK:
            fr=[]
            for j,k in enumerate(ks):
                f=one(k+S0+(None,)); p=HAND[0]
                if s==0:GRIPS[f'{n}:{j}']=[p[0]-32,p[1]-52]
                u=Image.new('RGBA',(80,64)); X=32+k[0]; t=round(52-(k[1] if NOW[0] else R0))-9; sh=(X+4+k[2],t+5)
                if n!='stab':seg(u,sh,ik(sh,p,UPPER,FORE+1,1)[0],p,True)
                u.alpha_composite(f); fr.append(u)
            L.append((n,fr,m))
    return L
def runleg(s,i):
    im=Image.new('RGBA',(80,64)); hy=52-RH[i%4]
    if s==0:hold.legsF(im,hy,i)
    elif s==1:hold.legsB(im,hy,i)
    else:bone.LEG[:]=RUNL; leg(im,(32.6,hy),(i+4)%8,True); leg(im,(31.4,hy),i,False)
    return im
HIT={'К':3,'КК':3,'Д':3,'ККК':1,'ККД':3,'ККЗ':1,'КДК':3,'КДД':3,'КДЗ':3,'ДКК':1,'ДКД':3,'ДКЗ':3,'ДДК':3,'ДДД':4,'ДДЗ':4}
import sys, subprocess
SETS=['human_m_armor_'+w+s for w in('sword','bare') for s in('','_shield')]+['human_m_armor_'+w for w in arms.SHAPES]
if len(sys.argv)<2:      # без имени - головы и все наборы, каждый своим процессом
    import heads
    N=heads.sheet(OUT+'human_m_heads.png'); json.dump({'layers':N,'size':[heads.CW,heads.CH],'at':[heads.OX,heads.OY],'letters':{k:PAL[k][:3] for k in 'HBDECQLZrFJGbd'}},open(OUT+'human_m_heads.json','w'))
    sys.exit(max(p.wait() for p in[subprocess.Popen([sys.executable,'-W','ignore',__file__,n]) for n in SETS]))
NAME=sys.argv[1]; BARE='bare' in NAME; ON[0]='shield' in NAME; KIND=NAME[14:]; MAUL=KIND in arms.SHAPES
_f=combo.fist
def fist_(im,x,y):HAND[0]=(x,y); _f(im,x,y)
combo.fist=strike.fist=fist_
if MAUL:maul.start(KIND); HIT={c:v[2] for c,v in maul.BOOK_.items()}; HIT['ДДД']=6
if BARE:
    everywhere(steel=NO,sword=NO,smear=NO,arc=NO,ring=NO); _one0,_hit0=_one,_hit
    _one=lambda k,i=None:_one0(tuple(k)[:8]+(None,)+tuple(k[9:]),i); _hit=lambda k,b=False,i=None:_hit0(tuple(k)[:7]+(None,)+tuple(k[8:]),b,i); legs(True)
# вещи помечены последним битом цвета: по нему игра красит меч и щит по их редкости
def tagged(f,bit):
    def do(*a):
        old=dict(PAL)
        for k,c in old.items():PAL[k]=c[:2]+(c[2]&~3|bit,255)
        try:f(*a)
        finally:PAL.update(old)
    return do
for k,c in list(PAL.items()):PAL[k]=c[:2]+(c[2]&~3,255)
_steel,_put=act.steel,run_.put
everywhere(steel=NO if BARE else tagged(_steel,1))
hold.STAMP.paste((0,0,0,0),(0,0,80,64)); hold.steel(hold.STAMP,40,32,27)
def put_(im,g_,x,y):(tagged(_put,2) if g_ in(gear.SF,gear.SB,gear.SS) else _put)(im,g_,x,y)
gear.put=put_
MARK={tuple((250+k,u*3+60,v*3+60)):(k,u,v) for k in range(6) for u in range(25) for v in range(34)}
def render(mode):
    HEADS[0]=mode; a=[clips(s) for s in range(3)]; legs(False); b=[clips(s) for s in range(3)]; legs(True); HEADS[0]='draw'; return a+b
off,mark=render('off'),render('mark'); full=off[:3]
size=[max(len(full[s][j][1]) for s in range(3)) for j in range(len(full[0]))]; W=sum(size)
o=Image.new('RGBA',((W+8)*80,6*64)); top=o.copy(); D={'columns':W,'clips':{},'grips':GRIPS,'bob':[round(52-RH[i%4])-round(52-R0) for i in range(4)],'heads':[]}
if MAUL:D['thrust']='ДДК'      # колющий удар умений - таран
def place(f,m,name,a,h,n):
    """Где голова: [вид, x, y, отражение, волна] или для падения список пиксель - место на голове."""
    P=[(x,y)+MARK[m.getpixel((x,y))[:3]] for y in range(64) for x in range(80) if m.getpixel((x,y))[:3] in MARK]
    if not P:return []
    k=P[0][2]; w=(1 if a%4 in(1,2) else 2) if name=='run' else 1 if h and h-1<=a<=h+1 and a<n-1 else 0
    if name=='fall' and len({(x-u,y-v) for x,y,_,u,v in P})>1:return [k,[y*80+x for x,y,*_ in P],[v*25+u for *_,u,v in P]]
    x0={x-u for x,y,_,u,v in P}; flip=len(x0)>1; x0=min(x+u for x,y,_,u,v in P)-24 if flip else min(x0); return [k,x0,P[0][1]-P[0][4],int(flip),w]
for r in range(6):
    x=0; s=r%3; D['heads'].append([])
    for j,n in enumerate(size):
        name,fr,ms=off[r][j]; mk=mark[r][j][1]; assert len(fr)==len(ms)==len(mk),name
        ms=list(ms); h=HIT.get(name)
        if h:      # урон игра считает сразу, поэтому касание не позже 0,18 с
            w=sum(ms[:h]); ms=[round(m*min(1,180/w)) if a<h else m for a,m in enumerate(ms)]
        if r<3:c=D['clips'].setdefault(name,{'at':x,'hit':h or 0,'ms':[]}); c['ms'].append(ms)
        for a in range(n):
            if a>=len(fr):D['heads'][-1].append([]); continue
            e=place(fr[a],mk[a],name,a,h,len(fr)); D['heads'][-1].append(e); o.paste(fr[a],((x+a)*80,r*64))
            if e and len(e)==5:
                for yy in range(max(0,e[2]),min(64,e[2]+34)):
                    for xx in range(max(0,e[1]),min(80,e[1]+25)):
                        p=mk[a].getpixel((xx,yy))
                        if p[3] and p[:3] not in MARK:top.putpixel(((x+a)*80+xx,r*64+yy),p)
        x+=n
    if r<3:
        for i in range(8):o.paste(runleg(s,i),((W+i)*80,r*64))
# что красить: группа -> сдвиги пикселей, упакованы разностями
def pack(im):
    import base64,zlib,array
    A_=lambda k,b=0:PAL[k][:2]+(PAL[k][2]|b,255)
    G_={'C':[A_('C')],'Q':[A_('Q')],'Z':[A_('Z')],'L':[A_('L')],'body':[A_(k) for k in 'FJG'],'weapon':[A_(k,1) for k in(arms.STEEL[KIND] if MAUL else 'FJq')],'shield':[A_(k,2) for k in 'FJG'],'wtrim':[A_(k,1) for k in('j' if MAUL else 'jc')],'strim':[A_('j',2)]}
    R={c:g for g,l in G_.items() for c in l}; L={g:array.array('i') for g in G_}
    for i,p in enumerate(im.getdata()):
        if p[3] and p in R:L[R[p]].append(i)
    return {g:[len(l),base64.b64encode(zlib.compress(array.array('i',[q-(l[n-1] if n else 0) for n,q in enumerate(l)]).tobytes(),9)).decode()] for g,l in L.items() if l}
D['paint'],D['paint_over']=pack(o),pack(top)
o.save(OUT+NAME+'.png'); top.save(OUT+NAME+'_over.png'); json.dump(D,open(OUT+NAME+'.json','w',encoding='utf8'),ensure_ascii=False,separators=(',',':'))
print(NAME,o.size,W,flush=True)
