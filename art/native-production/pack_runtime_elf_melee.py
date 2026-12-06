"""Fit existing native axe/dagger drawings to the elf's own authored grips."""
from pathlib import Path
from PIL import Image
from functools import lru_cache
import json
R=Path(__file__).parent;OUT=R.parents[1]/'assets/custom/native_elf'
@lru_cache(None)
def spec(n):return json.loads((R/n).read_text())
def build():
 layout=json.loads((OUT/'layout.json').read_text());count=0
 for sex in ('male','female'):
  for family,folder in [('axe','chop'),('dagger','stab')]:
   views=spec(f'{family}-views.json')['views'];tiles={key:Image.open(R/f'human-{folder}/weapons/{key}.png').convert('RGBA') for key in views}
   atlas=Image.new('RGBA',(3360,240))
   for row,direction in enumerate(('down','up','right')):
    for col in range(42):
     f=18 if col<2 else col;view='down_left' if row==1 else 'down_right'
     for action,start,n in [('run',10,8),('slash',18,6),('chop',24,6),('stab',30,6),('block',40,2)]:
      if start<=f<start+n:
       meta=spec(f'{"" if action=="run" else "elf-"}{action}-{direction}.json')
       view=meta['phases'][f-start]['weapon'];break
     grip=layout['grips'][f'{sex}:{row}:{col}'];tile=tiles[view]
     origin=tuple(grip[i]-views[view]['grip'][i] for i in (0,1));cell=Image.new('RGBA',(80,80));cell.paste(tile,origin)
     assert sum(cell.getchannel('A').histogram()[1:])==sum(tile.getchannel('A').histogram()[1:]),f'Clipped elf {family}: {sex}/{row}/{col}'
     atlas.paste(cell,(col*80,row*80));count+=1
   atlas.save(OUT/f'{sex}-weapon-{family}.png')
 print(f'OK: {count} elf axe/dagger bindings; own grips, complete native weapon pixels, no image transforms')
if __name__=='__main__':build()
