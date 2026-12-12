"""Read production captures. Keep both poses and the immediate return to idle."""
import json
from pathlib import Path
from PIL import Image, ImageDraw
out = Path(__file__).parent / 'early-states'
for race in ['human','elf']:
    sheet = Image.new('RGB',(3*6*76,3*126),'#181b23')
    for i, action in enumerate(['parry','use','hurt']):
        tag = race + ('-guard-return' if not i else '')
        trace = json.loads((out/(tag+'-trace.json')).read_text())
        for slot in range(2):
            for row in range(3):
                seen = [r for r in trace if r['slot']==slot and r['row']==row]
                actual = [r for r in seen if r['state']==action]
                keys = list(dict.fromkeys(r['column'] for r in actual))
                end = seen[actual[-1]['tick']+1]
                assert len(keys)==2 and end['state']=='idle' and end['column'] in [0,1]
                for col,r in enumerate([next(r for r in actual if r['column']==k) for k in keys]+[end]):
                    x,y=270+row*70,60+slot*170
                    a,b=(i*6+slot*3+col)*76,row*126
                    shot = Image.open(out/(tag+'-frames')/('%03d.png'%r['tick']))
                    sheet.paste(shot.crop((x-19,y-45,x+19,y+8)).resize((76,106),Image.Resampling.NEAREST),(a,b+18))
                    ImageDraw.Draw(sheet).text((a+2,b+1),'%s %s'%(r['state'],r['column']),fill='white')
    sheet.save(out/(race+'-states.png'))
    print('OK',race)
