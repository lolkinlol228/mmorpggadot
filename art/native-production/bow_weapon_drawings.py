"""Explicit native bow wood clusters and string pixel paths, no rotation/tweening."""
from pathlib import Path
import json
R=Path(__file__).parent
palette={'o':'35383d','t':'3b302e','T':'614a3d','b':'89684c','B':'b38d61','s':'9a9b88','a':'d0c8a7'}
right_rest="""
..............oo
.............otBo
.............otBo
..............otBo
..............otBo
...............otBo
...............otBo
................otBo
................otBo
.................otBo
.................otBo
..................otBo
..................otBo
..................oTbo
..................oTbo
..................oTbo
..................oTbo
..................oTbo
..................otbo
..................otbo
.................otbo
.................otbo
................otbo
................otbo
...............otbo
...............otbo
..............otbo
..............otbo
.............otbo
.............otbo
..............oo"""
right_draw="""
...........oo
..........otBo
..........otBo
...........otBo
...........otBo
............otBo
............otBo
.............otBo
.............otBo
..............otBo
...............otBo
................otBo
.................otBo
.................oTbo
..................oTbo
..................oTbo
..................oTbo
..................oTbo
.................otbo
.................otbo
................otbo
...............otbo
..............otbo
.............otbo
.............otbo
............otbo
............otbo
...........otbo
...........otbo
..........otbo
...........oo"""
def raster(rows):return [[x,y,text] for y,text in enumerate(rows.strip('\n').splitlines()) for x in [0]]
# Screen-light highlights are deliberately authored separately for each view.
up=[(15,2,'ootBBBBtoo'),(11,3,'ootBBtoo'),(23,3,'otbbtoo'),(8,4,'ootBBtoo'),(17,4,'otbo'),(29,4,'otbbo'),(5,5,'ootBtoo'),(31,5,'otbo'),(3,6,'otBtoo'),(32,6,'oto'),(2,7,'oBtoo'),(33,7,'oo'),(2,8,'oto')]
down=[(2,8,'oto'),(33,8,'oo'),(5,9,'ootBtoo'),(28,9,'otbbtoo'),(10,10,'ootBBBtoo'),(21,10,'otbbbtoo'),(15,11,'otBBBBbbtoo'),(17,11,'oTbo')]
# Literal per-row string coordinates; not interpolated limb positions.
right_tense=[(12,0),(12,1),(11,2),(11,3),(10,4),(10,5),(9,6),(9,7),(8,8),(8,9),(7,10),(7,11),(6,12),(6,13),(6,14),(6,15),(6,16),(6,17),(6,18),(6,19),(7,20),(7,21),(8,22),(8,23),(9,24),(9,25),(10,26),(10,27),(11,28),(11,29),(12,30)]
right_spring=[(15,0),(15,1),(15,2),(15,3),(16,4),(16,5),(16,6),(16,7),(17,8),(17,9),(17,10),(17,11),(18,12),(18,13),(18,14),(18,15),(18,16),(18,17),(18,18),(18,19),(17,20),(17,21),(17,22),(17,23),(16,24),(16,25),(16,26),(16,27),(15,28),(15,29),(15,30)]
up_tense=[(3,8),(4,9),(5,9),(6,10),(7,11),(8,11),(9,12),(10,13),(11,13),(12,14),(13,15),(14,15),(15,16),(16,17),(17,17),(18,18),(19,17),(20,17),(21,16),(22,15),(23,15),(24,14),(25,13),(26,13),(27,12),(28,11),(29,11),(30,10),(31,9),(32,9),(33,8)]
down_tense=[(3,8),(4,8),(5,8),(6,7),(7,7),(8,7),(9,7),(10,6),(11,6),(12,6),(13,6),(14,5),(15,5),(16,5),(17,5),(18,5),(19,5),(20,5),(21,5),(22,6),(23,6),(24,6),(25,6),(26,7),(27,7),(28,7),(29,7),(30,8),(31,8),(32,8),(33,8)]
views={}
for direction,wood,grip,tense,rest in [
 ('right',raster(right_rest),[19,16],right_tense,[(15,y) for y in range(31)]),
 ('up',up,[18,4],up_tense,[(x,8) for x in range(3,34)]),
 ('down',down,[18,11],down_tense,[(x,8) for x in range(3,34)])]:
 for state in ['draw','spring','rest']:
  grid=[['.']*36 for _ in range(36)]
  line=tense if state=='draw' else (right_spring if direction=='right' and state=='spring' else rest)
  for x,y in line:grid[y][x]='s'
  clusters=raster(right_draw) if direction=='right' and state=='draw' else wood
  for x0,y,row in clusters:
   for x,k in enumerate(row):
    if k!='.':grid[y][x0+x]=k
  assert grid[grip[1]][grip[0]] in 'tTbB',(direction,state,'grip')
  views[direction+'-'+state]={'canvas':[36,36],'origin':[0,0],'grip':grip,'rows':[''.join(row) for row in grid]}
(R/'bow-views.json').write_text(json.dumps({'item':'bow','palette':palette,'views':views},separators=(',',':'))+'\n')
print('OK: nine native view/tension drawings; wooden riser grips and explicit string paths')
