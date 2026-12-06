from pathlib import Path
from PIL import Image
import json,sys
R=Path(__file__).parent;lantern='--lantern' in sys.argv;item='soul_lantern' if lantern else 'staff'
OUT=R/'native-staff'/('soul_lantern' if lantern else '');OUT.mkdir(exist_ok=True)
spec=json.loads((R/('soul-lantern-views.json' if lantern else 'staff-views.json')).read_text());icons=R.parents[1]/'assets/custom/redesign/items'
accents=['b2b9b8','85a078','7393b0','9a80af','c2a46a','bd8199'];tint={spec['palette'][k] for k in 'gGHcCMI'}
sheet=Image.new('RGBA',(320,40));review=Image.new('RGBA',(320,80),(35,62,51,255))
for i,(key,v) in enumerate(spec['views'].items()):
 tile=Image.new('RGBA',tuple(v['canvas']))
 for y,row in enumerate(v['rows']):
  for x,k in enumerate(row):
   if k!='.':tile.putpixel((v['origin'][0]+x,v['origin'][1]+y),tuple(bytes.fromhex(spec['palette'][k]))+(255,))
 unseen={(x,y) for y in range(tile.height) for x in range(tile.width) if tile.getpixel((x,y))[3]};components=[]
 while unseen:
  stack=[unseen.pop()];part=list(stack)
  while stack:
   x,y=stack.pop()
   for q in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
    if q in unseen:unseen.remove(q);stack.append(q);part.append(q)
  components.append(part)
 assert len(components)==1,(key,'detached clusters',[(len(c),c if len(c)<4 else '') for c in components])
 tile.save(OUT/(key+'.png'));at=(i*40+(40-tile.width)//2,(40-tile.height)//2)
 sheet.paste(tile,at);review.alpha_composite(tile,at)
 if key=='up_right':
  art=tile.crop(tile.getbbox());assert art.width<=32 and art.height<=32,'Icon must fit natively without shrinking'
  for grade in range(6):
   icon=Image.new('RGBA',(32,32));icon.paste(art,((32-art.width)//2,(32-art.height)//2));accent=tuple(bytes.fromhex(accents[grade]))
   for y in range(32):
    for x in range(32):
     c=icon.getpixel((x,y))
     if grade and not lantern and c[3] and ('%02x%02x%02x'%c[:3]) in tint:icon.putpixel((x,y),tuple(round(c[j]*.8+accent[j]*.2) for j in range(3))+(c[3],))
   icon.save(icons/f'{item}_r{grade}.png')
   if grade==0:icon.save(icons/(item+'.png'))
   review.alpha_composite(icon,(grade*40+4,44))
sheet.save(OUT/'views.png');review.resize((1280,320),Image.Resampling.NEAREST).save(OUT/'review.png')
print('OK:',item,'eight connected silhouettes; six native icon paths, no resizing; fixed relic colors' if lantern else 'eight views / six rarity accents; unchanged wood')
