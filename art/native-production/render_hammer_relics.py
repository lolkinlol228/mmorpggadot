from pathlib import Path
from PIL import Image
import json
R=Path(__file__).parent;OUT=R/'native-hammer';basic=json.loads((R/'hammer-views.json').read_text());variants=json.loads((R/'hammer-relics.json').read_text())['variants']
metalkeys='osSAMHI';icons=R.parents[1]/'assets/custom/redesign/items'
review=Image.new('RGBA',(256,64),(35,62,51,255))
for vi,(key,data) in enumerate(variants.items()):
 folder=OUT/key;folder.mkdir(exist_ok=True);palette=dict(basic['palette']);palette.update(dict(zip(metalkeys,data['metal'])));palette.update({'r':data['r'],'R':data['R']})
 sheet=Image.new('RGBA',(256,32))
 for i,(name,view) in enumerate(basic['views'].items()):
  tile=Image.new('RGBA',tuple(view['canvas']))
  for y,row in enumerate(view['rows']):
   for x,k in enumerate(row):
    if k!='.':tile.putpixel((view['origin'][0]+x,view['origin'][1]+y),tuple(bytes.fromhex(palette[k]))+(255,))
  cx,cy=data['centers'][name]
  for dx,dy,c in data['motif']:
   assert tile.getpixel((cx+dx,cy+dy))[3]>0,(key,name,'floating motif')
   tile.putpixel((cx+dx,cy+dy),tuple(bytes.fromhex(palette[c]))+(255,))
  for x,y in data['rims'].get(name,[]):tile.putpixel((x,y),tuple(bytes.fromhex(palette['A']))+(255,))
  unseen={(x,y) for y in range(tile.height) for x in range(tile.width) if tile.getpixel((x,y))[3]}
  components=[]
  while unseen:
   seed=unseen.pop();stack=[seed];size=1
   while stack:
    x,y=stack.pop()
    for point in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
     if point in unseen:unseen.remove(point);stack.append(point);size+=1
   components.append(size)
  assert len(components)==1,(key,name,'detached pixel cluster',components)
  tile.save(folder/(name+'.png'));sheet.paste(tile,(i*32,0));review.alpha_composite(tile,(i*32,vi*32))
  if name=='up_right':
   icon=Image.new('RGBA',(32,32));icon.paste(tile,(0,0));icon.save(icons/(key+'.png'))
 sheet.save(folder/'views.png')
review.resize((1024,256),Image.Resampling.NEAREST).save(OUT/'relic-review.png')
print('OK: existing bell/mountain relic hammer variants, native material/engraving/rim details and live ID icons')
