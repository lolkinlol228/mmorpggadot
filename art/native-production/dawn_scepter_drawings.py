"""Native crowned amber setting, separately drawn in eight orientations.
The shared wrapped shaft/grip stays literal; no raster transformation.
"""
from pathlib import Path
import json
R=Path(__file__).parent
spec=json.loads((R/'wand-views.json').read_text())
spec['item']='dawn_scepter'
spec['palette'].update({'g':'72523a','G':'b88a49','H':'e2bc72','c':'a36037','C':'cf8b49','M':'e9ba69','I':'f4df9b'})
# Absolute native-canvas coordinates. Each setting has a crown/ray silhouette,
# amber facet and broad gold socket; shared wood is left intact below the socket.
patches={
'up':(4,1,[
'...Ho..','..oIMo.','.GoIMGo','oGHMCGo','.oGCCo.','..gGGg.','..oGGo.']),
'down':(4,15,[
'..oGGo.','..gGGg.','.oIMGo.','oGHMCGo','.GoCCGo','..oCCo.','...Ho..']),
'right':(14,3,[
'...Ho..','..oIMo.','gGHIMGo','GGHMCGH','GGGCCGo','gGGCCo.','.ggHo..']),
'left':(1,3,[
'...Ho..','..oIMo.','.GoIMHG','oGHMCGG','.GoCCGG','..oCCGG','...Hogg']),
'up_right':(16,1,[
'..Ho...','.oIMo..','GoIMHG.','GHMCHGo','.oCCGo.','gGGgo..']),
'up_left':(1,1,[
'...Ho..','..oIMo.','.GoIMHG','oGHMCGo','.GoCCo.','..ogGGg']),
'down_right':(13,14,[
'.gGGgo.','..oIMo.','.GoIMHG','oGHMCGo','.GoCCo.','..oCCo.','...Ho..']),
'down_left':(5,14,[
'..ogGGg','..oIMo.','.GoIMHG','oGHMCGo','.GoCCo.','..oCCo.','...Ho..'])}
for key,(x0,y0,rows) in patches.items():
 v=spec['views'][key];w,h=v['canvas'];grid=[['.']*w for _ in range(h)]
 ox,oy=v['origin']
 for y,row in enumerate(v['rows']):
  for x,k in enumerate(row):grid[oy+y][ox+x]=k
 # Replace only the setting rectangle; preserve the wooden shaft and butt cap.
 for y in range(y0,y0+len(rows)):
  for x in range(x0,x0+max(map(len,rows))):
   if grid[y][x] not in 'tTbB':grid[y][x]='.'
 for y,row in enumerate(rows):
  for x,k in enumerate(row):
   if k!='.':grid[y0+y][x0+x]=k
 v['origin']=[0,0];v['rows']=[''.join(row) for row in grid]
 assert grid[v['grip'][1]][v['grip'][0]] in 'tTbB',key
spec['light']='upper-left; crowned gold setting, amber facets; no bloom'
(R/'dawn-scepter-views.json').write_text(json.dumps(spec,separators=(',',':'))+'\n')
print('OK: eight authored crowned amber settings, preserved literal wood/grips')
