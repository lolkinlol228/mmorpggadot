"""Постройки из трёхмерных блоков сразу в пиксели игры: косая проекция, фасад без искажений, видны верх и правый бок.
Свет слева сверху и палитра — как у домов города. Модели — в build.py."""
import numpy as np, math, random
from PIL import Image
A,B=0.28,0.55                                  # сдвиг глубины вправо и вверх
D=np.array([-A,1.0,-B])
L=np.array([-0.55,-0.5,0.85]);L/=np.linalg.norm(L)
hx=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))
R={ # от света к тени
 'stone':['a7a396','82818a','62616b','494752','34343e'],
 'stone2':['87908c','626f73','62616b','494752','34343e'],
 'wood':['a17b50','79573b','624b36','453c2a','2b2a24'],
 'plank':['8a6544','755249','624b36','453c2a','2b2a24'],
 'roof':['626f73','414f57','36464e','2c414b','222b2b'],
 'roof2':['82818a','62616b','494752','34343e','222b2b'],
 'plaster':['d0c3a0','b3a284','8f8069','6b5f52','453c2a'],
 'dark':['2a2630','221f29','1c1a23','17151d','121118'],
 'glow':['ffe9a0','f7c65c','e59a3c','b96a30','7a4428'],
 'moss':['7f9160','62774b','4b6040','384c36','25332a'],
 'tile':['b07a5a','955f48','774a3d','553630','33262a'],
 'sail':['e0d6b8','cabd9c','a89a7e','7f735f','544a40'],
 'water':['d4f0f4','93cfe0','5fa5c4','3f7ca3','2e5c82']}
class Scene:
    def __init__(s,seed=1): s.P=[];s.rng=random.Random(seed)
    def add(s,N,d,mat,lift=0): s.P.append((np.array(N,float),np.array(d,float),mat,lift))
    def box(s,c,size,mat,rot=None,lift=0):
        M=np.eye(3) if rot is None else rot;N=[];d=[]
        for i in range(3):
            for sg in(1,-1):
                n=M[:,i]*sg;N.append(n);d.append(n@np.array(c,float)+size[i]/2)
        s.add(N,d,mat,lift)
    def frustum(s,c,r0,r1,h,mat,n=16,axis='z'):
        N=[];d=[];sl=(r0-r1)/h
        for k in range(n):
            a=2*math.pi*(k+.5)/n;v=np.array([math.cos(a),math.sin(a),sl]);q=np.linalg.norm(v)
            N.append(v/q);d.append((r0*math.cos(math.pi/n)+v@np.array(c,float))/q)
        N+=[[0,0,1],[0,0,-1]];d+=[c[2]+h,-c[2]];N=np.array(N);
        s.add(N,d,mat)
def rx(a):c,q=math.cos(a),math.sin(a);return np.array([[1,0,0],[0,c,-q],[0,q,c]])
def ry(a):c,q=math.cos(a),math.sin(a);return np.array([[c,0,q],[0,1,0],[-q,0,c]])
def rz(a):c,q=math.cos(a),math.sin(a);return np.array([[c,-q,0],[q,c,0],[0,0,1]])
def trace(P,O,Dv):
    n=len(O);best=np.full(n,1e9);idx=np.full(n,-1);nor=np.zeros((n,3))
    for i,(N,d,m,l) in enumerate(P):
        den=N@Dv;num=d[:,None]-N@O.T
        with np.errstate(divide='ignore',invalid='ignore'):t=num/den[:,None]
        ent=np.where(den[:,None]<-1e-9,t,-1e9);k=ent.argmax(0);t0=ent.max(0)
        t1=np.where(den[:,None]>1e-9,t,1e9).min(0)
        par=((np.abs(den)[:,None]<=1e-9)&(num<0)).any(0)
        hit=(t0<t1)&~par&(t1>1e-4)&(t0<best)&(t0>-1e8)
        best[hit]=t0[hit];idx[hit]=i;nor[hit]=N[k[hit]]
    return best,idx,nor
def blocked(P,O,Dv):
    out=np.zeros(len(O),bool)
    for N,d,m,l in P:
        den=N@Dv;num=d[:,None]-N@O.T
        with np.errstate(divide='ignore',invalid='ignore'):t=num/den[:,None]
        t0=np.where(den[:,None]<-1e-9,t,-1e9).max(0);t1=np.where(den[:,None]>1e-9,t,1e9).min(0)
        out|=(t0<t1)&(t0>0.6)
    return out
def lump(H,size,seed):
    """Плавный шум в объёме: мох и потёртости ложатся пятнами, а не квадратами."""
    q=H/size;i=np.floor(q).astype(int);f=q-i;f=f*f*(3-2*f);out=0
    for c in range(8):
        o=np.array([c&1,c>>1&1,c>>2&1]);j=i+o;n=(j[:,0]*374761393+j[:,1]*668265263+j[:,2]*2147483647+seed*974711)&0xffffffff
        n=((n^(n>>13))*1274126177)&0xffffffff;out=out+(n%1000)/1000*np.prod(np.where(o,f,1-f),1)
    return out
def shadow(sc,w,h,ox,oy):
    """Тень на земле тем же светом."""
    X,Y=np.meshgrid(np.arange(w),np.arange(h));y=((oy-Y-.5)/B).ravel();x=(X+.5-ox).ravel()-A*y
    dark=blocked(sc.P,np.stack([x,y,np.full(len(x),.05)],1),L).reshape(h,w)
    img=np.zeros((h,w,4),np.uint8);img[dark]=(8,10,20,95);return Image.fromarray(img,'RGBA')
def render(sc,w,h,ox,oy,moss=0.0):
    """ox — пиксель x=0, oy — нижняя строка z=0,y=0."""
    X,Y=np.meshgrid(np.arange(w),np.arange(h));u=(X+.5-ox).ravel();v=(oy-Y-.5).ravel()
    O=np.stack([u,np.zeros_like(u),v],1)-D*400
    t,idx,nor=trace(sc.P,O,D);hit=idx>=0
    H=O+D*t[:,None];sh=np.zeros(len(u),bool);sh[hit]=blocked(sc.P,H[hit]+nor[hit]*.05,L)
    lam=(nor@L);img=np.zeros((h*w,4),np.uint8)
    grow=np.zeros(len(u));grow[hit]=lump(H[hit],9,3)+(nor[hit,2]>.3)*.06
    mats=np.full(len(u),'',object)
    for p in np.where(hit)[0]:
        _,_,m,l=sc.P[idx[p]];q=lam[p]
        if moss and m in('stone','stone2','roof','roof2') and grow[p]>1-moss:m='moss'
        mats[p]=m
        k=0 if q>.86 else 1 if q>.45 else 2 if q>.1 else 3
        if sh[p] and m!='glow':k=min(4,max(k+1,3))
        if m=='glow':k=0 if q>.3 else 1
        img[p]=hx(R[m][min(4,max(0,k+l))])+(255,)
    mats=mats.reshape(h,w);I=idx.reshape(h,w);T=t.reshape(h,w);img=img.reshape(h,w,4);base=img.copy()
    # выборочный контур: силуэт и стыки по глубине, на тон темнее
    for y in range(h):
        for x in range(w):
            if I[y,x]<0:continue
            m=mats[y,x];cols=[hx(c) for c in R[m]];c=tuple(base[y,x,:3]);k=cols.index(tuple(int(z) for z in c)) if tuple(int(z) for z in c) in cols else 2
            edge=any(not(0<=y+b<h and 0<=x+a<w) or I[y+b,x+a]<0 for a,b in((1,0),(-1,0),(0,1),(0,-1)))
            if edge: img[y,x,:3]=cols[4]
            else:
                for a,b in((1,0),(0,1)):
                    j=I[y+b,x+a]
                    if j!=I[y,x] and T[y+b,x+a]>T[y,x]-1.5:
                        img[y,x,:3]=cols[min(4,k+1)];break
    return Image.fromarray(img,'RGBA')
def wall(sc,x0,x1,y,z0,z1,mat,face='y',row=5,ln=8):
    """Кладка: отдельные камни, чуть утопленные или выступающие."""
    r=sc.rng;z=z0;odd=0
    while z<z1-.5:
        hh=min(row,z1-z);x=x0-(ln/2 if odd else 0)
        while x<x1:
            l=ln+r.choice([-2,-1,0,1,2]);a,b=max(x,x0),min(x+l,x1)
            if b-a>1:
                out=r.choice([0,0,.5,1]);m=r.choice([mat,mat,mat+'2'])
                c=((a+b)/2,y-out/2,z+hh/2);s=(b-a,2+out,hh)
                if face=='x':c=(y+out/2,(a+b)/2,z+hh/2);s=(2+out,b-a,hh)
                sc.box(c,s,m)
            x+=l
        z+=hh;odd^=1
def roof(sc,x0,x1,yf,yb,z,rise,miss=0,sag=1.6,mats=('roof','roof','roof','roof2','roof2')):
    """Двускатная крыша, конёк вдоль x; черепица отдельными плашками."""
    r=sc.rng;ym=(yf+yb)/2;run=ym-yf;sl=math.hypot(run,rise);ang=math.atan2(rise,run);n=max(3,round(sl/6))
    for side in(0,1):
        a=ang if side==0 else -ang
        M=rx(a)
        for i in range(n):
            f=(i+.5)/n;yy=(yf+run*f) if side==0 else (yb-run*f);zz=z+rise*f
            x=x0-(3 if i%2 else 0)
            while x<x1:
                l=r.choice([4,6,7,9,10]);aa,bb=max(x,x0),min(x+l,x1);x+=l
                if bb-aa<1.5 or r.random()<miss:continue
                sc.box(((aa+bb)/2,yy,zz+.7+r.choice([0,0,.7,1.1])-sag*math.sin(math.pi*(aa-x0)/(x1-x0))),(bb-aa,sl/n+1.6+r.choice([0,0,1,2]),1.6),r.choice(mats),M@rx(.08 if side==0 else -.08)@rz(r.choice([0,0,0,.07,-.07])))
    x=x0
    while x<x1:
        l=min(r.choice([7,9,11]),x1-x);sc.box((x+l/2,ym,z+rise+1-sag*math.sin(math.pi*(x-x0)/(x1-x0))),(l,3.4,2.6),r.choice(mats[-2:]));x+=l
def gable(sc,x,yf,yb,z,rise,mat,th=2):
    ym=(yf+yb)/2;run=ym-yf;q=math.hypot(run,rise)
    sc.add([[1,0,0],[-1,0,0],[0,0,-1],[0,-rise/q,run/q],[0,rise/q,run/q]],[x+th/2,-(x-th/2),-z,(-rise*yf+run*z)/q,(rise*yb+run*z)/q],mat)
def wheel(sc,c,r,w,ph,n=12):
    c=np.array(c,float);e=lambda a:np.array([math.cos(a),0,math.sin(a)])
    sc.frustum((0,0,0),1,1,.01,'dark')
    for k in range(n):
        a=ph+2*math.pi*k/n;a2=a+math.pi/n;seg=2*(r-1)*math.sin(math.pi/n)+1.2
        sc.box(c+e(a2)*(r-1)*math.cos(math.pi/n),(3.4,1.8,seg),'wood',ry(-a2))
        sc.box(c+e(a)*(r+1.2)+[0,w/2,0],(5,w,1.8),'plank',ry(-a))
    for k in range(3):sc.box(c+[0,.4,0],(2*r-3,1.4,2.2),'wood',ry(-(ph+math.pi*k/3)))
    sc.box(c+np.array([0,-1.2,0]),(5.4,3,5.4),'stone')
