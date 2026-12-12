from pathlib import Path
from PIL import Image,ImageChops,ImageDraw
import subprocess,io,json
ROOT=Path(__file__).resolve().parents[3];R=ROOT/'art/native-production'
base='10935d7';count=0
for race in ['human','elf']:
 for f in (ROOT/f'assets/custom/native_{race}').glob('*.png'):
  n=f.relative_to(ROOT).as_posix()
  try:old=Image.open(io.BytesIO(subprocess.check_output(['git','show',base+':'+n],cwd=ROOT,stderr=subprocess.DEVNULL))).convert('RGBA')
  except subprocess.CalledProcessError:continue
  new=Image.open(f).convert('RGBA');diff=ImageChops.difference(old,new);allowed=Image.new('L',new.size);draw=ImageDraw.Draw(allowed);hip=42 if race=='human' else 41
  if '-armed' in f.name or '-bare' in f.name:
   # Front/back walking and the later separately measured run-support revision.
   for row in [0,1]:draw.rectangle((160,row*80+hip,1439,row*80+79),fill=255)
   if '-bare' in f.name:draw.rectangle((0,160+hip,159,239),fill=255)
   for col in [11,12,15,16]:draw.rectangle((col*80,160+hip,(col+1)*80-1,239),fill=255)
  diff.paste((0,0,0,0),(0,0),allowed)
  assert not any(b.getbbox() for b in diff.split()),'Unexpected change to preserved anatomy/appearance/weapon: '+n
  count+=1
print('OK:',count,'runtime PNGs: only specified lower-leg cells differ from',base)
exports=0
for race in ['human','elf']:
 for clip in ['walk','run','idle','master']:
  folder=R/(race+'-'+clip);size=48 if race=='human' and clip=='walk' else 64
  ids=['male','female']+(['male-sword','female-sword'] if clip=='run' else [])
  for name in ids:
   sex=0 if name.startswith('male') else 1
   source_name={'walk':'walks.png' if race=='human' else 'walk.png','run':'equipped-run.png' if '-sword' in name else 'run.png','idle':'idle.png' if race=='human' else 'bodies.png','master':name+'.png'}[clip]
   source=Image.open(folder/source_name).convert('RGBA');export=Image.open(folder/(name+'-roundtrip.png')).convert('RGBA');meta=json.loads((folder/(name+'-roundtrip.json')).read_text(encoding='utf8'))
   n={'walk':8,'run':8,'idle':2,'master':42}[clip];assert len(meta['frames'])==n
   assert len(meta['meta'].get('frameTags',[]))==(9 if clip=='master' else 1),'Editable clip tags lost'
   for frame in range(n):
    for row in range(3):
     yrow=row if clip=='master' else row+sex*3
     a=source.crop((frame*size,yrow*size,(frame+1)*size,(yrow+1)*size));b=export.crop(((frame*3+row)*size,0,(frame*3+row+1)*size,size))
     for pa,pb in zip(a.get_flattened_data() if hasattr(a,"get_flattened_data") else a.getdata(),b.get_flattened_data() if hasattr(b,"get_flattened_data") else b.getdata()):
      assert abs(pa[3]-pb[3])<=2,(clip,name,frame,row,'alpha')
      if pa[3]>127:assert max(abs(pa[i]-pb[i]) for i in range(3))<=2,(clip,name,frame,row,'visible RGB')
   exports+=1
print('OK:',exports,'editable-source PNG/JSON roundtrips, visible RGB and alpha within established composition tolerance')
controller=(ROOT/'scripts/player_view.gd').read_bytes();original=subprocess.check_output(['git','show',base+':scripts/player_view.gd'],cwd=ROOT)
assert controller==original,'Movement controller changed while correcting art'
print('OK: movement controller unchanged byte-for-byte; 36/60 stride and normal speed preserved')
