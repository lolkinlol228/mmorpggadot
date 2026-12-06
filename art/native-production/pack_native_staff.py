from pathlib import Path
from PIL import Image
from functools import lru_cache
import json
R=Path(__file__).parent
@lru_cache(None)
def spec(n):return json.loads((R/n).read_text())
def build(races=('human','elf'),item='staff'):
 views=spec('soul-lantern-views.json' if item=='soul_lantern' else 'staff-views.json')['views']
 folder=R/'native-staff'/('soul_lantern' if item=='soul_lantern' else '')
 tiles={k:Image.open(folder/f'{k}.png').convert('RGBA') for k in views};count=0
 for race in races:
  out=R.parents[1]/f'assets/custom/native_{race}';layout=json.loads((out/'layout.json').read_text());n=layout['frames']
  for sex in ('male','female'):
   atlas=Image.new('RGBA',(n*80,240))
   for row,direction in enumerate(('down','up','right')):
    for col in range(n):
     f=35 if col<2 else col;view='down_left' if row==1 else 'down_right'
     rear=(col-18 if col<24 else col-36) if race=='human' and row==1 and (18<=col<=23 or col>=42) else None
     if rear is not None:view=spec('rear-slash-study/poses.json')['frames'][rear]['weapon']
     else:
      for action,start,num in [('run',10,8),('slash',18,6),('chop',24,6),('stab',30,6),('block',40,2)]:
       if start<=f<start+num:
        prefix='elf-' if race=='elf' and action!='run' else ''
        view=spec(f'{prefix}{action}-{direction}.json')['phases'][f-start]['weapon'];break
     # Ready uses exactly the existing pointing recovery hand, like the live baker.
     source_col=35 if col<2 else col
     grip=layout['grips'][f'{sex}:{row}:{source_col}'];tile=tiles[view];cell=Image.new('RGBA',(80,80))
     cell.paste(tile,tuple(grip[i]-views[view]['grip'][i] for i in (0,1)))
     assert sum(cell.getchannel('A').histogram()[1:])==sum(tile.getchannel('A').histogram()[1:]),f'Clipped staff {race}/{sex}/{row}/{col}'
     atlas.paste(cell,(col*80,row*80));count+=1
   atlas.save(out/f'{sex}-weapon-{item}.png')
 print(f'OK: {count} complete staff bindings at existing pointing/carry grips; no character pose edits')
if __name__=='__main__':build()
