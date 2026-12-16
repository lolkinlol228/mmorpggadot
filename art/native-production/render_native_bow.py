"""Package drawn bow arms and their material masks without changing accepted sheets."""
from pathlib import Path
from PIL import Image
import json
from functools import lru_cache
R=Path(__file__).parent;OUT=R/'native-bow';OUT.mkdir(exist_ok=True)
POSE=json.loads((R/'bow-poses.json').read_text());SPEC=json.loads((R/'bow-views.json').read_text())
SKIN=set(json.loads((R/'human-skin-tones.json').read_text())['arm_skin_colors'])|{'b98b6d'}
BOOTS={'563d2d','7b573b','a37b53','3e322c','594633','796248'}
RAMPS={k:json.loads((R/f).read_text())['sleeve_ramp'] for k,f in [('base','base-tunic.json'),('jerkin','gear-jerkin.json'),('robe','gear-robe.json')]}
@lru_cache(None)
def read(p):return Image.open(p).convert('RGBA')
def hexcol(c):return '%02x%02x%02x'%c[:3]
def put(dst,src,at=(0,0)):dst.paste(src,at,src.getchannel('A').point(lambda a:255 if a else 0))
def cell(im,col,row,n=80):return im.crop((col*n,row*n,(col+1)*n,(row+1)*n))
def grid(part):
 im=Image.new('RGBA',(80,80));x0,y0=part['origin']
 for y,row in enumerate(part['rows']):
  for x,k in enumerate(row):
   if k!='.':im.putpixel((x0+x+16,y0+y+16),tuple(bytes.fromhex(POSE['palette'][k]))+(255,))
 return im
weapons={};sheet=Image.new('RGBA',(9*40,40));contact=Image.new('RGBA',(9*40,80),(35,62,51,255))
for i,(key,v) in enumerate(SPEC['views'].items()):
 tile=Image.new('RGBA',(36,36))
 for y,row in enumerate(v['rows']):
  for x,k in enumerate(row):
   if k!='.':tile.putpixel((x,y),tuple(bytes.fromhex(SPEC['palette'][k]))+(255,))
 weapons[key]=tile;tile.save(OUT/(key+'.png'));sheet.paste(tile,(i*40+2,2));contact.alpha_composite(tile,(i*40+2,2))
sheet.save(OUT/'views.png')
accents=['b2b9b8','85a078','7393b0','9a80af','c2a46a','bd8199']
for grade in range(6):
 art=weapons['right-rest'].crop(weapons['right-rest'].getbbox());assert art.width<=32 and art.height<=32
 icon=Image.new('RGBA',(32,32));icon.paste(art,((32-art.width)//2,(32-art.height)//2))
 if grade:
  for y in range(32):
   for x in range(32):
    c=icon.getpixel((x,y))
    if c[3] and hexcol(c)=='614a3d':icon.putpixel((x,y),tuple(round(c[j]*.8+bytes.fromhex(accents[grade])[j]*.2) for j in range(3))+(255,))
 icons=OUT/'draft-runtime/assets/custom/redesign/items';icons.mkdir(parents=True,exist_ok=True);icon.save(icons/f'bow_r{grade}.png')
 if grade==0:icon.save(icons/'bow.png')
 contact.alpha_composite(icon,(grade*40+4,44))
contact.resize((1440,320),Image.Resampling.NEAREST).save(OUT/'weapons-review.png')
count=0
for race in ['human','elf']:
 sourcefolder=R.parents[1]/f'assets/custom/native_{race}';folder=OUT/f'draft-runtime/assets/custom/native_{race}';folder.mkdir(parents=True,exist_ok=True);layout=json.loads((sourcefolder/'layout.json').read_text());n=layout['frames'];grips={}
 for sexi,sex in enumerate(['male','female']):
  master={p:read(R/f'{race}-master/layers/{sex}-{p}.png') for p in ['torso','near_leg','far_leg']}
  fingers=read(sourcefolder/f'{sex}-fingers.png').copy();weapon=Image.new('RGBA',(n*80,240));reviews=[]
  for outfit in ['base','armor','jerkin','robe']:
   name=f'{sex}-{outfit}-armed';bodyatlas=read(sourcefolder/(name+'.png')).copy();maskatlas=read(sourcefolder/(name+'-mask.png')).copy()
   for row,direction in enumerate(['down','up','right']):
    keys=POSE['phases'][direction]
    for f,phase in enumerate(keys):
     layers={};flags={};hand=Image.new('RGBA',(80,80));grip=[v+16 for v in phase['grip']]
     for part in ['off_arm','far_leg','torso','near_leg','main_arm']:
      if part in ['off_arm','main_arm']:im=grid(phase[part])
      else:
       source=master[part]
       if race=='human' and outfit!='armor':
        sub='human-materials' if outfit=='base' else 'human-'+outfit
        source=read(R/f'{sub}/layers/{sex}-base-{part}.png')
       im=Image.new('RGBA',(80,80));put(im,cell(source,0,row,64),(8,8))
      flag=Image.new('RGBA',(80,80))
      for y in range(80):
       for x in range(80):
        c=im.getpixel((x,y));h=hexcol(c)
        if not c[3]:continue
        skin=h in SKIN and part in ['main_arm','off_arm','torso'];boot=h in BOOTS and part in ['near_leg','far_leg']
        material=part in ['torso','main_arm','off_arm'] and (h in RAMPS['base'] or (race=='human' and outfit!='armor' and h in RAMPS[outfit].values())) and (part!='torso' or y<40)
        flag.putpixel((x,y),(255,0,0,255) if skin else ((0,255,0,255) if boot else ((0,0,255,255) if material else (0,0,0,0))))
        if skin and part in ['main_arm','off_arm']:hand.putpixel((x,y),c)
        if outfit!='armor' and material and (race=='elf' or part in ['main_arm','off_arm']):im.putpixel((x,y),tuple(bytes.fromhex(RAMPS[outfit].get(h,h)))+(c[3],))
      layers[part]=im;flags[part]=flag
     assert hexcol(layers['off_arm'].getpixel(tuple(grip))) in SKIN,(direction,f,'bow grip outside drawn hand')
     body=Image.new('RGBA',(80,80));mask=body.copy()
     for part in ['off_arm','far_leg','torso','near_leg','main_arm']:
      put(body,layers[part]);opaque=layers[part].getchannel('A').point(lambda a:255 if a else 0);mask.paste(flags[part],(0,0),opaque)
      if part=='near_leg' and outfit=='robe':
       hem=cell(read(R/f'human-robe/layers/{sex}-skirt.png'),0,row,64);put(body,hem,(8,8));mask.paste(Image.new('RGBA',(64,64),(0,0,255,255)),(8,8),hem.getchannel('A').point(lambda a:255 if a else 0))
     col=30+f;bodyatlas.paste(body,(col*80,row*80));maskatlas.paste(mask,(col*80,row*80))
     if outfit=='armor':
      fingers.paste(hand,(col*80,row*80));grips[f'{sex}:{row}:{col}']=grip
      k=direction+'-'+('draw' if f==0 else ('spring' if f==1 else 'rest'));tile=weapons[k];w=Image.new('RGBA',(80,80));v=SPEC['views'][k]
      w.paste(tile,tuple(grip[i]-v['grip'][i] for i in [0,1]));assert sum(w.getchannel('A').histogram()[1:])==sum(tile.getchannel('A').histogram()[1:]),'Clipped bow'
      weapon.paste(w,(col*80,row*80))
      frame=body.copy();put(frame,w);put(frame,hand)
      head=read(R/f'human-walk/layers/r{sexi*3+row}-f0-head.png') if race=='human' else read(R/f'elf-idle/layers/r{sexi*3+row}-f0-head.png')
      put(frame,head,(16,16) if race=='human' else (8,8));reviews.append((row,f,frame))
     if f==5:
      for idle in [0,1]:bodyatlas.paste(body,(idle*80,row*80));maskatlas.paste(mask,(idle*80,row*80))
   bodyatlas.save(folder/(name+'-bow.png'));maskatlas.save(folder/(name+'-bow-mask.png'))
  for row,direction in enumerate(['down','up','right']):
   for col in range(n):
    if not 30<=col<36:
     sourcecol=35 if col<2 else col;grip=grips[f'{sex}:{row}:35'] if col<2 else layout['grips'][f'{sex}:{row}:{col}']
     if col<2:
      fingers.paste(cell(fingers,35,row),(col*80,row*80));weapon.paste(cell(weapon,35,row),(col*80,row*80))
     else:
      tile=weapons[direction+'-rest'];v=SPEC['views'][direction+'-rest'];w=Image.new('RGBA',(80,80));w.paste(tile,tuple(grip[i]-v['grip'][i] for i in [0,1]))
      assert sum(w.getchannel('A').histogram()[1:])==sum(tile.getchannel('A').histogram()[1:]),'Clipped carried bow'
      weapon.paste(w,(col*80,row*80))
    count+=1
  fingers.save(folder/f'{sex}-fingers-bow.png');weapon.save(folder/f'{sex}-weapon-bow.png')
  preview=Image.new('RGBA',(480,240),(35,62,51,255));raw=Image.new('RGBA',(480,240))
  for row,f,im in reviews:put(preview,im,(f*80,row*80));raw.paste(im,(f*80,row*80))
  raw.save(OUT/f'{race}-{sex}-poses.png');preview.resize((1440,720),Image.Resampling.NEAREST).save(OUT/f'{race}-{sex}-contact.png')
  sequence=[]
  for f in [5,0,1,2,3,4,5]:
   frame=Image.new('RGBA',(80,80),(35,62,51,255));put(frame,cell(raw,f,2));sequence.append(frame.resize((240,240),Image.Resampling.NEAREST))
  sequence[0].save(OUT/f'{race}-{sex}-side.gif',save_all=True,append_images=sequence[1:],duration=[500]+POSE['frame_ms'],loop=0,disposal=2)
 (folder/'bow-layout.json').write_text(json.dumps({'frame_ms':POSE['frame_ms'],'grips':grips},separators=(',',':'))+'\n')
print('OK:',count,'DRAFT bow bindings outside production; new two-arm keys, fixed per-race support; outfit/skin/boot masks')
