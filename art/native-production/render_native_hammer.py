from pathlib import Path
from PIL import Image,ImageDraw
import json
R=Path(__file__).parent;OUT=R/'native-hammer';OUT.mkdir(exist_ok=True)
spec=json.loads((R/'hammer-views.json').read_text());icons=R.parents[1]/'assets/custom/redesign/items';accents=['b2b9b8','85a078','7393b0','9a80af','c2a46a','bd8199']
sheet=Image.new('RGBA',(256,32));review=Image.new('RGBA',(256,64),(35,62,51,255))
for i,(key,view) in enumerate(spec['views'].items()):
 tile=Image.new('RGBA',tuple(view['canvas']))
 for y,row in enumerate(view['rows']):
  for x,k in enumerate(row):
   if k!='.':tile.putpixel((view['origin'][0]+x,view['origin'][1]+y),tuple(bytes.fromhex(spec['palette'][k]))+(255,))
 tile.save(OUT/(key+'.png'));sheet.paste(tile,(i*32,0));review.alpha_composite(tile,(i*32,0))
 if key=='up_right':
  for grade in range(6):
   icon=Image.new('RGBA',(32,32));icon.paste(tile,(0,0));accent=tuple(bytes.fromhex(accents[grade]))
   for y in range(32):
    for x in range(32):
     c=icon.getpixel((x,y))
     if grade and c[3] and ('%02x%02x%02x'%c[:3]) in [spec["palette"][k] for k in "osSAMHI"]:icon.putpixel((x,y),tuple(round(c[j]*.8+accent[j]*.2) for j in range(3))+(c[3],))
   icon.save(icons/f'hammer_r{grade}.png')
   if grade==0:icon.save(icons/'hammer.png')
   review.alpha_composite(icon,(grade*32,32))
sheet.save(OUT/'views.png');review.resize((1024,256),Image.Resampling.NEAREST).save(OUT/'review.png')
print('OK: native hammer views, six inventory rarity variants; exact glyph pixels')
