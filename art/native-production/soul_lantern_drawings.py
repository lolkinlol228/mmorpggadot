"""Existing Soul Lantern: eight native cage settings on the fitted wooden staff.
Shaft/grips remain literal; separately authored projected caps, ribs and glass.
"""
from pathlib import Path
import json
R=Path(__file__).parent
spec=json.loads((R/'staff-views.json').read_text());spec['item']='soul_lantern'
spec['palette'].update({'g':'414a55','G':'74808c','H':'b1bdc2','c':'514a68','C':'847697','M':'b6a3c2','I':'e4d5d3'})
# Native absolute patch coordinates. Cage ribs surround the violet inner light;
# there is no glow outside the cage and no new animated effect.
patches={
'up':(3,0,[
'....oo....','...oGGo...','..oGHGGo..','..gGGGGg..','..oGMMGo..',
'.oGIMcGGo.','.oGMCcGGo.','..oGCCGo..','..gGGGGg..','...oGGo...','....otbo..']),
'down':(3,25,[
'....oGGo..','...gGGGGg.','..oGHMGGo.','..oGIMcGo.','..oGMCcGo.',
'..oGCCcGo.','...oGCCo..','...gGGGg..','....oGGo..','.....oo...']),
'right':(25,2,[
'....oo....','...oGGo...','..oGHGGo..','..gGGGGg..','..oGMMGo..',
'.GGGIMcGo.','.GGGMCcGo.','..oGCCGo..','..gGGGGg..','...oGGo...','....oo....']),
'left':(0,2,[
'....oo....','...oGGo...','..oGHGGo..','..gGGGGg..','..oGMMGo..',
'..oGIMcGGG','..oGMCcGGG','..oGCCGo..','..gGGGGg..','...oGGo...','....oo....']),
'up_right':(24,0,[
'....oo....','...oGGo...','..oGHGGo..','..gGGGGg..','..oGMMGo..',
'.oGIMcGGo.','.oGMCcGGo.','..oGCCGo..','.gGGGGg...','otboGGo...']),
'up_left':(0,0,[
'....oo....','...oGGo...','..oGHGGo..','..gGGGGg..','..oGMMGo..',
'.oGIMcGGo.','.oGMCcGGo.','..oGCCGo..','...gGGGGg.','....GGotbo']),
'down_right':(24,25,[
'.oGGo.....','..gGGGGg..','..oGHMGGo.','..oGIMcGo.','..oGMCcGo.',
'..oGCCcGo.','...oGCCo..','...gGGGg..','....oGGo..','.....oo...']),
'down_left':(0,25,[
'.....oGGo.','..gGGGGg..','.oGHMGGo..','.oGIMcGo..','.oGMCcGo..',
'.oGCCcGo..','..oGCCo...','..gGGGg...','...oGGo...','....oo....'])}
for key,(x0,y0,rows) in patches.items():
 v=spec['views'][key];w,h=v['canvas'];grid=[['.']*w for _ in range(h)];ox,oy=v['origin']
 for y,row in enumerate(v['rows']):
  for x,k in enumerate(row):grid[oy+y][ox+x]=k
 for y in range(y0,y0+len(rows)):
  for x in range(x0,x0+max(map(len,rows))):
   if grid[y][x] not in 'tTbB':grid[y][x]='.'
 for y,row in enumerate(rows):
  for x,k in enumerate(row):
   if k!='.':grid[y0+y][x0+x]=k
 v['origin']=[0,0];v['rows']=[''.join(row) for row in grid]
 assert grid[v['grip'][1]][v['grip'][0]] in 'tTbB',key+' grip'
spec['light']='upper-left steel ribs; restrained violet light contained within glass cage; matte warm shaft'
(R/'soul-lantern-views.json').write_text(json.dumps(spec,separators=(',',':'))+'\n')
print('OK: eight native lantern cage patches; original wrapped shaft/grips preserved')
