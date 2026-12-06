from pathlib import Path
from PIL import Image
from functools import lru_cache
import json
R=Path(__file__).parent
@lru_cache(None)
def spec(n):return json.loads((R/n).read_text())
def build(races=('human','elf'),variants=('hammer','bell_hammer','mountain_hammer')):
 views=spec('hammer-views.json')['views']
 count=0
 for race in races:
  out=R.parents[1]/f'assets/custom/native_{race}';layout=json.loads((out/'layout.json').read_text());n=layout['frames']
  for variant in variants:
   folder=R/'native-hammer' if variant=='hammer' else R/'native-hammer'/variant
   tiles={key:Image.open(folder/f'{key}.png').convert('RGBA') for key in views}
   for sex in ('male','female'):
    atlas=Image.new('RGBA',(n*80,240))
    for row,direction in enumerate(('down','up','right')):
     for col in range(n):
      f=18 if col<2 else col;view='down_left' if row==1 else 'down_right'
      rear=(col-18 if col<24 else col-36) if race=='human' and row==1 and (18<=col<=23 or col>=42) else (0 if race=='human' and row==1 and col<2 else None)
      if rear is not None:view=spec('rear-slash-study/poses.json')['frames'][rear]['weapon']
      else:
       for action,start,num in [('run',10,8),('slash',18,6),('chop',24,6),('stab',30,6),('block',40,2)]:
        if start<=f<start+num:
         prefix='elf-' if race=='elf' and action!='run' else ''
         view=spec(f'{prefix}{action}-{direction}.json')['phases'][f-start]['weapon'];break
      grip=layout['grips'][f'{sex}:{row}:{col}'];tile=tiles[view];cell=Image.new('RGBA',(80,80))
      cell.paste(tile,tuple(grip[i]-views[view]['grip'][i] for i in (0,1)))
      assert sum(cell.getchannel('A').histogram()[1:])==sum(tile.getchannel('A').histogram()[1:]),f'Clipped {race} hammer {row}/{col}'
      atlas.paste(cell,(col*80,row*80));count+=1
    atlas.save(out/f'{sex}-weapon-{variant}.png')
 print(f'OK: {count} complete hammer bindings at existing human/elf grips; body poses untouched')
if __name__=='__main__':build()
