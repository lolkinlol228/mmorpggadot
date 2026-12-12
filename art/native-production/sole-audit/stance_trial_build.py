"""One isolated, explicitly drawn 16-pose front walk. Never installs art."""
from pathlib import Path
from PIL import Image, ImageChops
from collections import Counter, defaultdict
import json

ART=Path(__file__).resolve().parents[1]
OUT=ART/'sole-audit/stance-trial'
data=json.loads((ART/'walk-down.json').read_text())
palette={k:tuple(bytes.fromhex(v))+(255,) for k,v in data['palette'].items()}
# New whole-leg drawings between the eight approved keys. No pixel tween,
# resampling, limb translation or rotation; key positions and hip stay fixed.
between=[
 ['.opPPo.','.pPPPo.','.pPPPo.','.opPPo.','.oTTTo.','.TKBTo.','.TKBTo.','.TKBTo.','.TBBTo.','oTBBTo.','.oooo..'],
 ['.opPPo.','.pPPPo.','.opPPo.','.oTTTo.','.TKBTo.','.TKBTo.','.TBBTo.','oTBBTo.','.oooo..'],
 ['.opPPo.','.pPPPo.','.opPPo.','.oTTTo.','.TKBTo.','oTBBTo.','.oooo..'],
 ['.opPPo.','.pPPPo.','.opPPo.','.oTTTo.','oTBBTo.','.oooo..'],
 ['.opPPo.','.pPPPo.','.opPPo.','.pPPPo.','..oTTo.','..TKBo.','..TBBo.','...oo..'],
 ['.opPPo.','.pPPPo.','.pPPPo.','.opPPo.','.opPPo.','.oTTTo.','.TKBTo.','.TKBTo.','.TBBTo.','..ooo..'],
 ['.opPPo.','.pPPPo.','.pPPPo.','.pPPPo.','.opPPo.','.oTTTo.','.TKBTo.','.TKBTo.','.TKBTo.','.TKBTo.','.TBBTo.','..ooo..'],
 ['.opPPo.','.pPPPo.','.pPPPo.','.pPPPo.','.opPPo.','.oTTTo.','.TKBTo.','.TKBTo.','.TKBTo.','.TBBTo.','.TKBTo.','..ooo..'],
]
drawings=[]
for key in range(8):
    drawings.extend([data['left_legs'][key],between[key]+['.......']*(12-len(between[key]))])
far_map=str.maketrans(dict(zip('opPTBK','quvdDE')))

def grid(rows, far=False):
    image=Image.new('RGBA',(80,80))
    for y,row in enumerate(rows):
        for x,k in enumerate(row):
            if k!='.':image.putpixel((x+(41 if far else 34),y+42),palette[k])
    return image
def layer(name,key):
    source=Image.open(ART/f'human-master/layers/male-{name}.png').convert('RGBA')
    image=Image.new('RGBA',(80,80));image.paste(source.crop(((key+2)*64,0,(key+3)*64,64)),(8,8))
    return image

reference=Image.open(OUT/'reference-sheet.png').convert('RGBA')
colors=defaultdict(Counter)
for key in range(8):
    cell=reference.crop(((key+2)*80,0,(key+3)*80,80))
    hand=[layer(p,key) for p in ('off_arm','main_arm')]
    torso=layer('torso',key)
    for part in ('near_leg','far_leg'):
        old=layer(part,key)
        for y in range(42,80):
            for x in range(80):
                c=old.getpixel((x,y))
                if c[3] and not any(p.getpixel((x,y))[3] for p in hand) and not (part=='far_leg' and torso.getpixel((x,y))[3]):
                    colors[c][cell.getpixel((x,y))]+=1
mapping={color:values.most_common(1)[0][0] for color,values in colors.items()}
bank=Image.new('RGBA',(18*80,240))
for row in range(3):
    for col in range(2):bank.paste(reference.crop((col*80,row*80,(col+1)*80,(row+1)*80)),(col*80,row*80))
points=[]
for index,rows in enumerate(drawings):
    key=index//2
    original=reference.crop(((key+2)*80,0,(key+3)*80,80))
    cell=original.copy();torso=layer('torso',key)
    hands=[layer(p,key) for p in ('off_arm','main_arm')]
    for part in ('far_leg','near_leg'):
        old=layer(part,key)
        fresh=grid([r.translate(far_map) for r in drawings[(index+8)%16]] if part=='far_leg' else rows,part=='far_leg')
        for y in range(42,80):
            for x in range(80):
                if any(p.getpixel((x,y))[3] for p in hands):continue
                if part=='far_leg' and torso.getpixel((x,y))[3]:continue
                if old.getpixel((x,y))[3]:cell.putpixel((x,y),(0,0,0,0))
                c=fresh.getpixel((x,y))
                if c[3]:cell.putpixel((x,y),mapping.get(c,c))
    assert cell.crop((0,0,80,42)).tobytes()==original.crop((0,0,80,42)).tobytes(),'Face/upper body altered'
    if index%2==0:
        diff=ImageChops.difference(cell,original)
        assert not any(c.getbbox() for c in diff.split()),('Approved key changed',index)
    bank.paste(cell,((index+2)*80,0))
    y=max(y for y,r in enumerate(rows) if 'o' in r)
    points.append([34+rows[y].index('o'),42+y])
bank.save(OUT/'trial-sheet.png')
contact=Image.new('RGBA',(8*160,2*160),'#30473b')
for i in range(16):
    cell=bank.crop(((i+2)*80,0,(i+3)*80,80)).resize((160,160),Image.Resampling.NEAREST)
    contact.alpha_composite(cell,((i%8)*160,(i//8)*160))
contact.convert('RGB').save(OUT/'native-keys.png')
(OUT/'poses.json').write_text(json.dumps({'installed':False,'base':'a6db294','cycle_px':36,'speed':120,
    'count':16,'near_origin':[18,26],'near_leg':drawings,'outsole_corners':points,
    'contact_phase':[0,0.5],'added_drawings':8,'upper_body':'exact old keys, not new body poses'},indent=2)+'\n',encoding='utf8')
print('OK: eight new native inbetweens; all eight a6db294 full keys remain pixel-identical; face/height/width unchanged; draft only')
