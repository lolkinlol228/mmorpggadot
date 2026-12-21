
"""Native-pixel finishing for the ford fields and the golem court."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree

from atlas import noise
from farm import BEDS

FIELD_BOXES = ((38, 288), (38, 500))
CROP = {
    "wheat": (("..H..", ".HM..", "..M.H", ".MMHM", "MMMDM", ".MBDD", "..DD."),
              ("...H.", ".H.MM", ".MHMM", ".MMDD", "..BDB", ".BDDD", "..DD.")),
    "cabbage": (("..HH...", ".HMHH..", "HMMHMMD", ".MMMBDD", "..BBDD.", "...DD.."),),
    "pumpkin": (("..g....", ".ggHH..", ".HMMHMB", "HMMMMBD", ".MBMBDD", "..BBDD."),),
}
COLORS = {
    "wheat": dict(H=(163,136,78), M=(137,110,65), B=(116,89,53), D=(67,55,41)),
    "cabbage": dict(H=(117,143,82), M=(86,113,62), B=(67,92,51), D=(54,66,43)),
    "pumpkin": dict(H=(191,124,67), M=(153,91,49), B=(118,69,43), D=(80,54,37), g=(80,103,56)),
}


def ford(img):
    """Open soil between thicker, deliberately connected masses of crops."""
    for idx, (ox, oy) in enumerate(FIELD_BOXES):
        for bed, (bx,by,w,h,kind) in enumerate(BEDS['town',idx]):
            x, y = ox+bx, oy+by
            local = np.random.default_rng(123+idx*9+bed)
            patch = img[y:y+h,x:x+w]
            yy, xx = np.mgrid[0:h, 0:w]
            # Match the footprint of the rounded beds; retain a 1-pixel lip of soil.
            bx0, by0 = np.abs(xx-(w-1)/2)-(w/2-12), np.abs(yy-(h-1)/2)-(h/2-11)
            dist = np.hypot(bx0.clip(0),by0.clip(0))+np.minimum(np.maximum(bx0,by0),0)-10
            rip = np.rint((noise(local,h,w,29)-.5)*3)
            core = dist+rip < 0
            bend = np.rint((noise(local,h,w,43)-.5)*8)
            pitch=9 if kind=='wheat' else 15
            furrow=(yy+bend)%pitch
            tone=np.digitize(noise(local,h,w,27),(.32,.68))-1
            tile=np.array([84,65,48],np.int16)+tone[...,None]*[5,4,3]
            tile[furrow<=1]-=[10,7,4]
            tile[furrow==2]+=[4,3,2]
            patch[core]=tile[core]
            if kind=='bare':
                continue
            step = 5 if kind=='wheat' else (17 if kind=='cabbage' else 20)
            for row in range(8,h-3,pitch):
                for col in range(6+((row//pitch)%2)*3,w-4,step):
                    if kind=='wheat':
                        # Keep wheat in adjoining stands, not individually scattered dots.
                        if ((col//21)+(row//24)*5+idx)%5==0 or local.random()<.08: continue
                    elif local.random()<.12: continue
                    ax,ay=col+int(local.integers(-2,3)),row+int(bend[row,col])+int(local.integers(-1,2))
                    shape=CROP[kind][int(local.integers(len(CROP[kind])))]
                    shift=int(local.integers(-7,7))
                    flip=bool(local.integers(2))
                    for j,line in enumerate(shape):
                        for i,k in enumerate(line[::-1] if flip else line):
                            tx,ty=ax+i-len(line)//2,ay+j-len(shape)+1
                            if k!='.' and 0<=tx<w and 0<=ty<h and core[ty,tx]:
                                patch[ty,tx]=np.array(COLORS[kind][k])+shift
    return img


def scatter_stone(h,w):
    """Irregular slabs with narrow seams and broken highlights from the upper left."""
    rng=np.random.default_rng(241)
    yy,xx=np.mgrid[0:h,0:w]
    gy,gx=np.mgrid[-21:h+25:19,-32:w+30:27]
    jx=rng.integers(-11,12,gx.shape)
    jy=rng.integers(-7,8,gy.shape)
    centers=np.column_stack(((gx+jx+(gy//19%2)*9).ravel(),(gy+jy).ravel()))
    coords=np.column_stack((xx.ravel(),yy.ravel()))
    distances, ids=cKDTree(centers).query(coords,k=2)
    p=centers[ids[:,0]]
    q=centers[ids[:,1]]
    d=(distances[:,1]**2-distances[:,0]**2)/np.maximum(2*np.linalg.norm(q-p,axis=1),1)
    seam=d.reshape(h,w)
    stone=ids[:,0].reshape(h,w)
    base=np.array([95,94,100],np.int16)
    face=base + rng.integers(-9,10,len(centers))[stone][...,None]
    smooth=noise(rng,h,w,66)
    face+=np.digitize(smooth,[.36,.64])[...,None]*2
    light=((q[:,0]-p[:,0])*.7+q[:,1]-p[:,1]).reshape(h,w)
    lip=(seam>=.66)&(seam<1.8)
    face[lip&(light<0)]+=(11,11,10)
    face[lip&(light>=0)]-=(9,8,8)
    face[seam<.66]=np.array([68,67,72])
    art=Image.fromarray(face.astype(np.uint8))
    draw=ImageDraw.Draw(art)
    for j,(x,y) in enumerate(centers):
        if rng.random()<.11 and 12<x<w-12 and 12<y<h-12:
            line=[(int(x+2),int(y-5)),(int(x+3),int(y-2)),(int(x+1),int(y)),(int(x+2),int(y+2))]
            if all(stone[v,u]==j for u,v in line):
                col=tuple(int(z)-10 for z in face[int(y),int(x)])
                draw.line(line,fill=col)
    return np.array(art)


def court(img):
    """Large chipped slabs inside the existing boundary; keep the purple circle intact."""
    h,w=img.shape[:2]
    y,x=np.mgrid[:h,:w]
    r=np.hypot((x-400)/229,(y-330)/201)
    stone=scatter_stone(h,w).astype(np.int16)
    # Keep the final edge stones/grass and the tile silhouette exactly as they were.
    inset=r<.981
    band=((r>.938)&(r<.946))|((r>.961)&(r<.966))
    stone[band]-=(6,6,5)
    mark=(img[...,2].astype(np.int16)-img[...,1].astype(np.int16)>11)
    mark &= (r>.46)&(r<.79)
    protected=nd.binary_dilation(mark,iterations=1)
    img[inset&~protected]=stone[inset&~protected].astype(np.uint8)
    return img


def finish_forms(rid,img):
    if rid=='town':
        return ford(img)
    if rid=='arena':
        return court(img)
    return img
