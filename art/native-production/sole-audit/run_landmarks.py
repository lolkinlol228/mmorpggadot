from pathlib import Path
import json,sys
ART=Path(__file__).resolve().parents[1]
OUT=ART/'sole-audit/run-review';OUT.mkdir(exist_ok=True)
stage=sys.argv[1]
assert stage in ('before','after','after2')
previous=json.loads((OUT/f'{stage}-landmarks.json').read_text()) if (OUT/f'{stage}-landmarks.json').exists() else None
result={}
for race in ('human','elf'):
    for direction in ('down','up'):
        source=json.loads((ART/(('elf-' if race=='elf' else '')+f'run-{direction}.json')).read_text())
        points={'near':[],'far':[],'near_boot_above':[],'far_boot_above':[]}
        for phase in source['phases']:
            for part,outline in [('near','o'),('far','q')]:
                leg=phase[part+'_leg'];rows=leg['rows'];y=max(y for y,r in enumerate(rows) if outline in r)
                x=rows[y].index(outline)
                points[part].append([leg['origin'][0]+x+16,leg['origin'][1]+y+16])
                brown='TBK' if part=='near' else 'dDE'
                offset=next(i for i in range(1,min(7,y+1)) if rows[y-i][x] in brown)
                points[part+'_boot_above'].append(offset)
        result[f'{race}-{direction}']=points
if previous:
    for key in previous:
        for part in ('near','far'):assert previous[key][part]==result[key][part],'Do not change recorded points'
(OUT/f'{stage}-landmarks.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf8')
print('Run outsole corner definitions saved:',stage)
