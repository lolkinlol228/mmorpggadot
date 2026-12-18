"""Draw the Burnt Quarter's cinder hound at 1:1. Run with Pillow 10+."""
from pathlib import Path
from PIL import Image, ImageDraw

HERE=Path(__file__).resolve().parent
DEST=HERE.parents[3]/'assets/custom/actors/ember_dog.png'
INK='#201b27'
SH='#302733'
BR='#493745'
MID='#514853'
ASH='#766a68'
HIGH='#a19382'
RED='#962f29'
COAL='#cf4223'
GOLD='#ff882f'
HOT='#ffe793'
TOOTH='#ebe2c0'

# Front coordinates are elbow, wrist and toe. Rear coordinates are
# knee, raised hock and toe. Toe Y sits one pixel above its contour.
def leg(d,root,L,back,near):
    x,y=root
    a,b,c,f,g,h=L
    # Solid masses of the haunch, forearm and pastern.
    col=BR if near else SH
    if back:
        d.polygon([(x-3,y-1),(x+1,y-2),(x+2,y),(x+2,y+2),(a+1,b+1),
                   (a-1,b+1),(a-1,b-2)],col)
    else:
        d.polygon([(x-2,y-2),(x+1,y-1),(a+1,b),(a-1,b+1),(a-2,b)],col)
    d.line([(a,b),(c,f)],col,2)
    d.line([(c,f),(g,h-1)],col,2)
    d.line([(g-2,h),(g,h)],SH)
    d.line([(g-2,h-1),(g,h-1)],col)
    if near:
        d.line([(x-1,y),(a-1,b-1)],MID,2)
        d.line([(a,b),(c,f),(g,h-1)],MID)
        d.line([(a-1,b),(c,f)],MID)
        d.line([(g-2,h-1),(g-1,h-1)],ASH)
        d.line([(g-1,h),(g,h)],MID)
        d.point((c,f),ASH)

# Tapers are specified as individual sets of pixels, not opacities on the coat.
def smoke(d,x,y,tail):
    for i in range(0,len(tail),2):
        a,b=tail[i:i+2]
        d.line([(x,y),(a,b)],BR if i==0 else MID,3 if i==0 else 2)
        if i==0:
            d.point((a-1,b),RED)
        if i>0:
            d.point((a,b-1),ASH)
        x,y=a,b
    if x+2<40 and y>=2:
        d.point((x+2,y-2),ASH)

def head(d,x,y,pose):
    # x,y = eye. The skull is shaded across different planes for each snarl.
    def poly(points,color):
        d.polygon([(a+x,b+y) for a,b in points],color)
    def line(points,color):
        d.line([(a+x,b+y) for a,b in points],color)
    def pix(a,b,color):
        d.point((x+a,y+b),color)
    down=pose in ('flat','dead')
    ear=pose in ('open','snap','dash','yelp','flat','dead')
    if not ear:
        poly([(-2,-2),(0,-5),(0,-3),(0,-2)],BR)
    poly([(-3,0),(-2,-2),(-1,-3),(2,-3),(4,-1),(4,2),(1,4),(-3,3)],SH)
    poly([(-3,0),(-2,-2),(0,-3),(2,-2),(1,1),(-1,2)],MID)
    line([(-2,-2),(0,-3),(1,-3)],ASH)
    if not ear:
        poly([(0,-2),(4,-5),(5,-5),(4,-2),(2,0)],MID)
        line([(0,-2),(4,-5),(5,-5)],ASH)
        line([(2,-2),(4,-4),(3,-3)],SH)
        pix(3,-2,RED)
    else:
        poly([(1,-2),(4,-4),(6,-4),(4,-1),(2,-1)],BR)
        line([(1,-2),(4,-4),(6,-4)],ASH)
    # Nose and lower jaw open on two different trajectories.
    if pose in ('open','snap','yelp'):
        poly([(-5,0),(-2,-1),(0,0),(0,2),(-4,1),(-5,1)],MID)
        line([(-5,0),(-3,-1),(-2,-1)],HIGH)
        pix(-5,0,INK)
        line([(-4,1),(-1,2)],INK)
        pix(-4,2,TOOTH)
        pix(-2,2,TOOTH)
        gap=7 if pose=='open' else 5
        poly([(-4,gap),(-1,3),(2,2),(1,4),(-3,gap)],BR)
        line([(-4,gap-1),(-1,3),(1,2)],COAL)
        pix(-3,gap-1,TOOTH)
    else:
        poly([(-5,1),(-2,0),(0,2),(-1,3),(-4,3),(-5,2)],BR)
        line([(-5,1),(-2,0)],ASH)
        line([(-5,2),(-3,2),(-2,1)],MID)
        if x>6:
            pix(-6,1,INK)
            pix(-6,2,INK)
        pix(-5,1,INK if x<=6 else HIGH)
        pix(-5,2,INK)
        line([(-4,3),(-1,2),(0,2)],INK)
        if not down:
            pix(-3,3,TOOTH)
            pix(-1,2,COAL)
    if pose not in ('dead','flat','yelp'):
        line([(-2,0),(-1,1),(2,-1)],INK)
        line([(-1,0),(1,-1)],GOLD)
        pix(-1,0,HOT)
        pix(2,1,RED)
        pix(1,2,COAL)
    else:
        line([(-2,0),(0,0)],INK)

def paint(torso,eye,front,farf,rear,farr,tail,pose='watch',heat=0):
    # shoulder, peak of back, croup and underside, authored per cel
    s,t,j,k,r,q,v=torso
    im=Image.new('RGBA',(40,26))
    d=ImageDraw.Draw(im)
    x,y=eye

    leg(d,(r,q+2),farr,True,False)
    leg(d,(s,t+2),farf,False,False)
    # arched spine and tucked waist
    d.polygon([(s-3,t),(s-1,t-4),(j,k),(r,q-3),(r+2,q-2),(r+2,q+2),(r,q+3),
               (j+2,v-1),(s+2,v+1),(s-1,v+1),(s-4,v-1)],SH)
    d.polygon([(s-3,t),(s-1,t-4),(j,k),(r,q-3),(r+2,q-2),(r+2,q),(j+1,v-3),
               (s+2,v-2),(s-2,v-1)],BR)
    d.polygon([(s,t-3),(j,k),(r,q-3),(r+1,q-2),(j+1,k+2),(s+2,t-1)],MID)
    d.line([(s-1,t-4),(j,k),(r,q-3)],ASH)
    # windward neck ruff, broken ridge
    d.polygon([(x+1,y+2),(x+1,y-1),(s-2,t-5),(s+2,t-5),(s,t-3),
               (s+4,t-3),(s+2,t),(s+2,v-1),(s-3,v),(s-3,t+3)],MID)
    d.line([(x+2,y-2),(s-2,t-5),(s+1,t-5)],ASH)
    d.line([(x+2,y+1),(s-3,t+3),(s-1,t+5)],SH)
    d.line([(s-2,t-4),(s-1,t-5)],HIGH)
    leg(d,(r,q+1),rear,True,True)
    leg(d,(s,t+1),front,False,True)
    d.polygon([(s-2,t-1),(s+1,t-1),(s+2,t+1),(s+1,t+3),(s-1,t+3),(s-2,t+1)],BR)
    d.line([(s-2,t),(s-1,t-1),(s,t-1)],ASH)
    d.line([(r-2,q),(r-1,q-1),(r+1,q)],ASH)
    # branch of hot coals on the shoulder and two visible ribs
    d.line([(s+1,t-3),(s-1,t),(s,t+1),(s-2,t+3)],RED,2)
    d.line([(s+1,t-3),(s-1,t),(s,t+1),(s-2,t+3)],GOLD if heat else COAL)
    d.point((s-1,t),HOT if heat>1 else GOLD)
    d.line([(s,t+1),(s+2,t)],COAL)
    for a in (j-1,j+2):
        d.line([(a,k+2),(a-1,k+3),(a,k+5)],RED)
        d.point((a-1,k+3),GOLD if heat>0 else COAL)
        if heat>1:
            d.point((a,k+4),GOLD)
    if heat:
        d.line([(r,q-2),(r-1,q),(r,q+1)],COAL)
        d.point((r-1,q),GOLD)
    head(d,x,y,pose)
    # single pixel contour; no smoothing
    pic=im.copy()
    rim=ImageDraw.Draw(pic)
    for xx,yy in [(u,w) for w in range(26) for u in range(40) if im.getpixel((u,w))[3]]:
        for i,l in [(xx-1,yy),(xx+1,yy),(xx,yy+1),(xx,yy-1)]:
            if 0<=i<40 and 0<=l<26 and not im.getpixel((i,l))[3]:
                rim.point((i,l),INK)
    # Draw the soft-edged plume last, outside the fur contour.
    smoke(rim,r+2,q,tail)
    for u,w in [(2,1),(3,1),(2,0),(1,-2),(2,-1)]:
        i,l=tail[-2]+u, tail[-1]+w
        if i<40 and l>=0:
            rim.point((i,l),(114,102,106,145))
    return pic


# Arrays record contact & flight landmarks in the 40 × 26 cell, facing left.
F=(16,19,14,23,14,24)
FF=(13,18,11,21,10,23)
R=(25,18,29,20,28,24)
RR=(24,18,25,20,23,23)
A=(15,14,21,10,27,13,17)
low=(14,17,20,12,27,14,20)
T=(32,12,35,10,34,8,36,7)
U=(32,13,35,11,37,10)
V=(32,14,35,14,37,12)
watch=[
(A,(9,12),F,FF,R,RR,T),
((15,13,21,10,27,13,16),(9,11),(15,18,14,23,14,24),FF,R,RR,(32,12,34,10,35,8,37,6)),
((15,13,21,9,27,13,16),(9,11),(15,18,14,23,14,24),FF,R,RR,(32,12,34,10,34,8,36,5),'watch',1),
(A,(9,12),F,FF,R,RR,(32,12,34,9,33,7,35,5))]
run=[
# Flight, leading forepaw touches, fore loading, passing.
((14,12,21,9,27,12,15),(8,12),(12,15,7,16,5,17),(15,16,12,18,10,19),(27,16,32,16,36,17),(26,16,29,18,32,20),(32,11,35,10,37,11),'dash'),
((14,14,21,10,27,12,17),(8,14),(14,18,9,22,8,24),(16,18,16,22,15,23),(27,16,31,17,34,20),(24,16,29,19,28,21),(32,10,35,10,36,8),'dash'),
((14,16,21,10,26,12,19),(8,15),(15,20,14,23,14,24),(16,19,21,21,22,22),(25,16,30,18,29,21),(21,15,25,18,23,21),(30,9,34,8,35,6),'dash'),
((15,15,21,9,26,13,18),(9,14),(17,19,21,23,21,24),(16,17,20,18,18,20),(22,17,27,20,24,22),(20,16,21,19,17,21),(31,9,32,6,35,5),'dash'),
# Gathered suspension, rear loading, launch, push off.
((16,13,21,8,25,13,16),(10,12),(17,17,21,18,20,20),(15,17,14,20,12,20),(22,16,24,20,20,22),(20,16,20,19,16,21),(29,11,32,7,34,6),'dash'),
((16,12,21,9,26,15,16),(10,10),(16,16,17,19,14,19),(13,16,9,17,8,19),(22,19,27,21,23,24),(23,19,24,22,19,23),(31,14,34,11,35,9),'dash'),
((15,12,21,10,27,15,16),(9,10),(14,16,11,18,10,20),(11,15,7,15,5,16),(24,19,30,20,29,24),(25,19,32,20,32,22),(32,15,35,12,37,11),'dash'),
((14,11,21,9,27,13,15),(8,10),(11,15,8,14,6,15),(12,16,9,17,7,18),(28,17,32,19,35,22),(27,17,31,17,34,19),(32,13,36,13,37,11),'dash')]
bite=[
((16,15,22,11,27,14,18),(10,14),(17,20,14,22,14,24),FF,R,RR,U,'snap'),
((17,16,22,11,27,15,19),(11,15),(18,21,15,23,14,24),(14,20,11,22,10,23),(24,19,29,21,28,24),RR,V,'snap',1),
((17,14,22,10,27,15,18),(11,11),(17,19,14,23,14,24),(13,18,11,20,10,21),(23,19,29,21,28,24),RR,V,'open',1),
((12,13,20,10,26,14,17),(6,11),(13,18,10,21,9,22),(13,17,9,18,7,19),(26,19,31,20,32,24),(25,18,29,21,29,23),U,'open',2),
((12,16,20,12,26,14,19),(6,16),(13,21,10,22,9,24),(10,20,9,21,7,23),(26,19,31,20,32,24),(25,18,29,21,29,23),T,'dash',1),
((14,15,21,11,26,14,18),(8,14),(14,19,13,23,12,24),(11,19,10,21,9,23),(25,18,30,20,30,24),RR,T,'snap')]
trail=[
((16,16,22,11,27,13,19),(10,15),(17,20,15,23,14,24),FF,R,RR,T,'dash'),
((16,18,22,12,27,14,21),(10,18),(18,22,13,23,12,24),(14,21,9,22,8,23),(24,18,29,20,28,24),RR,(31,10,33,7,35,5),'dash',1),
((14,13,21,10,27,14,17),(8,12),(14,18,12,20,10,20),(12,16,8,17,6,18),(26,18,31,19,33,23),(26,17,31,18,34,20),V,'dash',2),
((13,11,21,8,28,12,14),(7,11),(10,14,6,15,4,16),(12,16,9,17,7,18),(29,16,34,16,37,17),(27,16,31,18,35,20),(33,11,36,10,37,11),'dash',2),
((13,17,21,12,27,13,20),(7,17),(14,22,9,23,8,24),(12,21,8,21,6,23),(25,17,30,18,32,20),(23,17,27,19,27,22),T,'dash',1),
(low,(8,16),(16,21,12,22,11,24),(12,20,10,22,9,23),(24,19,29,21,28,24),RR,T,'dash')]
fall=[
((17,13,22,10,27,14,16),(12,9),(17,18,15,21,14,22),FF,R,RR,V,'yelp'),
((17,16,22,12,27,15,19),(11,14),(18,21,15,22,14,24),FF,(24,20,30,22,29,24),RR,U,'yelp'),
((15,19,21,14,27,15,22),(9,18),(16,22,12,23,11,24),(13,21,9,22,7,23),(24,19,30,22,29,24),RR,T,'flat'),
((14,20,21,16,27,18,22),(8,20),(15,22,12,23,9,24),(12,21,9,21,6,23),(24,21,29,22,26,24),(24,20,26,22,22,23),(32,18,35,16,36,13),'flat'),
((14,21,21,17,27,20,23),(8,21),(15,22,12,23,9,24),(12,21,9,21,6,23),(24,22,29,23,26,24),(24,21,26,22,22,23),(32,20,34,19,36,16),'dead')]

def coal(stage):
    """Carry the folded silhouette through ignition, split into charcoal."""
    corpse=paint(*fall[-1])
    d=ImageDraw.Draw(corpse)
    for x in range(31,40):
        for y in range(26):
            if x>=34-stage or y<19:
                d.point((x,y),(0,0,0,0))
    if stage<3:
        seams=[[(9,20),(12,20),(14,18),(17,21),(19,20)],
               [(23,19),(25,21),(27,19),(29,20)],
               [(12,23),(14,21),(16,22)],
               [(19,20),(21,18),(23,19)]]
        for path in seams[:stage+2]:
            d.line(path,[COAL,GOLD,HOT][stage])
        if stage:
            d.line([(13,17),(17,20),(17,22)],GOLD if stage==1 else HOT)
            d.point((26,22),GOLD)
            d.point((7,21),GOLD)
        return corpse
    rubble=Image.new('RGBA',(40,26))
    d=ImageDraw.Draw(rubble)
    if stage==3:
        chunks=[(4,23,2),(9,22,3),(13,23,3),(16,20,3),(20,22,2),(24,21,3),(28,23,3),(32,21,2)]
    elif stage==4:
        chunks=[(3,24,1),(8,23,2),(13,24,2),(16,22,2),(20,24,2),(25,23,2),(29,24,2),(33,23,1)]
    else:
        chunks=[(4,24,1),(8,24,1),(12,24,1),(15,23,2),(21,24,1),(26,24,1),(29,24,1),(34,24,1)]
    for x,y,r in chunks:
        d.polygon([(x-r,y),(x-r+1,y-r),(x+1,y-r),(x+r,y),(x+1,y+1),(x-1,y+1)],INK)
        d.line([(x-r+1,y-1),(x,y-r),(x+1,y-r)],MID)
        if r>1:
            d.line([(x-1,y-1),(x+1,y-2)],GOLD if stage==3 else (COAL if stage==4 else RED))
    return rubble

def export(rows):
    sheet=Image.new('RGBA',(320,156))
    for j,row in enumerate(rows):
        for i,frame in enumerate(row):
            sheet.paste(frame,(i*40,j*26))
    bg=Image.new('RGB',sheet.size,'#93745b')
    bg.paste(sheet,mask=sheet.getchannel('A'))
    bg.resize((1280,624),Image.Resampling.NEAREST).save(HERE/'inspect.png')
    sheet.save(DEST)

rows=[[paint(*spec) for spec in action] for action in [watch,run,bite,trail,[],fall]]
rows[4]=[coal(i) for i in range(6)]

def preview(actions):
    # Native scale, then 4x integer copy. Centiseconds match the game at
    # full speed; the second pass is twice as long for pose inspection.
    clip = [(0,[330,340,330,330]), (1,[50]*8), (1,[50]*8),
            (2,[130,120,130,140,140,140]), (0,[330]),
            (3,[180,190,180,140,140,140]), (0,[330]),
            (5,[140,150,150,150,150]), (4,[130,140,130,130,140,130])]
    frames=[]
    times=[]
    for factor in (1,2):
        for row,holds in clip:
            for cel,delay in enumerate(holds):
                block=Image.new('RGB',(54,36),'#736256')
                d=ImageDraw.Draw(block)
                d.ellipse((10,25,42,34),'#4b3c39')
                pose=actions[row][cel]
                block.paste(pose,(7,5),pose)
                frame=Image.new('RGB',(270,144),'#736256')
                frame.paste(block,(0,90))
                frame.paste(block.resize((216,144),Image.Resampling.NEAREST),(54,0))
                frames.append(frame)
                times.append(delay*factor)
    frames[0].save(HERE/'hound.gif',save_all=True,append_images=frames[1:],duration=times,loop=0)

if __name__ == '__main__':
    assert [len(row) for row in rows] == [4,8,6,6,6,5]
    export(rows)
    preview(rows)

