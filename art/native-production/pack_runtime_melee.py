"""Fit the existing authored axe/dagger views to native human action grips."""
from pathlib import Path
from PIL import Image
import json
from functools import lru_cache
R=Path(__file__).parent;OUT=R.parents[1]/'assets/custom/native_human'
@lru_cache(None)
def spec(n):return json.loads((R/n).read_text())
def build():
 layout=json.loads((OUT/'layout.json').read_text());rear=spec('rear-slash-study/poses.json')
 count=0
 for sex in ('male','female'):
  for family,folder in [('axe','chop'),('dagger','stab')]:
   views=spec(f'{family}-views.json')['views'];atlas=Image.new('RGBA',(3840,240))
   tiles={key:Image.open(R/f'human-{folder}/weapons/{key}.png').convert('RGBA') for key in views}
   for row,direction in enumerate(('down','up','right')):
    for col in range(48):
     f=18 if col in (0,1) else col
     rear_key=(col-18 if col<24 else col-36) if row==1 and (18<=col<=23 or col>=42) else (0 if row==1 and col in (0,1) else None)
     view='down_left' if row==1 else 'down_right'
     if rear_key is not None:view=rear['frames'][rear_key]['weapon']
     else:
      for action,start,n in [('run',10,8),('slash',18,6),('chop',24,6),('stab',30,6),('block',40,2)]:
       if start<=f<start+n:
        view=spec(f'{action}-{direction}.json')['phases'][f-start]['weapon'];break
     grip=layout['grips'][f'{sex}:{row}:{col}'];tile=tiles[view];origin=[grip[i]-views[view]['grip'][i] for i in (0,1)]
     cell=Image.new('RGBA',(80,80));cell.paste(tile,tuple(origin))
     assert sum(cell.getchannel("A").histogram()[1:])==sum(tile.getchannel("A").histogram()[1:]),f'Clipped {family} {sex} {row} {col}'
     atlas.paste(cell,(col*80,row*80));count+=1
   atlas.save(OUT/f'{sex}-weapon-{family}.png')
 print(f'OK: {count} complete native axe/dagger bindings; authored grips; no rotation, resizing or clipped weapon pixels')
if __name__=='__main__':build()
