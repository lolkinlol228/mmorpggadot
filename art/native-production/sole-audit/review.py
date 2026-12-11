"""Review actual game captures and registered outsole corners, not X=37 extrema."""
from pathlib import Path
from PIL import Image, ImageDraw
import json, sys

OUT = Path(__file__).parent
stage = sys.argv[1] if len(sys.argv)>1 else 'after'
trace = json.loads((OUT/f'{stage}-trace.json').read_text())
points = json.loads((OUT/f'{"before" if stage=="before" else "after"}-landmarks.json').read_text())
frames = [Image.open(p).convert('RGB') for p in sorted((OUT/f'{stage}-frames').glob('*.png'))]
assert len(frames)==96
results = {}
for race in ('human','elf'):
    for row, direction in enumerate(('down','up')):
        key = f'{race}-{direction}'
        samples = [s for s in trace if s['race']==race and s['row']==row]
        segments, current, checks, wraps, occlusions = [], [], 0, [], []
        for s in samples:
            col = max(0, min(7, s['column']-2))
            px, py = (s['landmark_local_x'],s['landmark_local_y']) if 'landmark_local_x' in s else points[key][col]
            s['landmark_x'] = s['actor_x']+px-40
            s['landmark_y'] = s['actor_y']+py-54
            if s['contact']:
                # In the ordinary game screenshot, identify the same authored corner
                # by its dark outsole edge and the brown boot immediately above it.
                x,y = round(s['landmark_x']-330),round(s['landmark_y']-920)
                im = frames[s['tick']]
                corner, beside, above = im.getpixel((x,y)),im.getpixel((x+1,y)),im.getpixel((x,y-1))
                visible = max(corner)<90 and max(beside)<90 and above[0]>above[2]+5
                s['landmark_visible_in_screenshot'] = visible
                if visible:
                    checks+=1
                else:
                    occlusions.append({'tick':s['tick'],'corner_rgb':corner,'beside_rgb':beside,'above_rgb':above})
                current.append(s)
            elif current:
                if len(current)==9 and all(c['landmark_visible_in_screenshot'] for c in current):
                    ys = [c['landmark_y'] for c in current]
                    segments.append({'ticks':[current[0]['tick'],current[-1]['tick']],
                                     'range_px':max(ys)-min(ys),'net_px':ys[-1]-ys[0]})
                current=[]
        for a,b in zip(samples,samples[1:]):
            if a['column']==9 and b['column']==2:
                wraps.append({'tick':b['tick'],'dx_px':b['landmark_x']-a['landmark_x'],'dy_px':b['landmark_y']-a['landmark_y']})
        assert len(segments)>=2, (stage,key,'Need two complete visibly verified support intervals')
        assert checks>=32, (stage,key,'Too many hidden or mismatched sole corners')
        results[key]={'complete_support_intervals':segments,'wrap_7_to_0':wraps,
                      'actual_screenshot_corner_checks':checks,
                      'excluded_screenshot_points':occlusions,
                      'landmark':'outer corner of authored sole edge, brown boot above; independent of fixed X=37 scan'}
        # Two complete support intervals, including the 7→0 seam.
        ticks=[28,29,31,33,35,37,46,47,49,51,53,55] if row==0 else [19,20,22,24,26,28,37,38,40,42,44,46]
        sheet=Image.new('RGB',(6*160,2*192),'#18201c');draw=ImageDraw.Draw(sheet)
        for i,tick in enumerate(ticks):
            s=samples[tick]; x=round(s['actor_x']-330);y=round(s['actor_y']-920)
            crop=frames[tick].crop((x-24,y-42,x+24,y+8)).resize((144,150),Image.Resampling.NEAREST)
            at=(i%6*160,i//6*192);sheet.paste(crop,at)
            cx=at[0]+round((s['landmark_x']-s['actor_x']+24)*3)
            cy=at[1]+round((s['landmark_y']-s['actor_y']+42)*3)
            draw.line((cx-4,cy,cx+4,cy),fill='#ff9877');draw.line((cx,cy-4,cx,cy+4),fill='#ff9877')
            draw.text((at[0]+2,at[1]+154),f't{tick} f{s["column"]-2}',fill='white')
            draw.text((at[0]+2,at[1]+168),f'floor Y={s["landmark_y"]:g}',fill='white')
        sheet.save(OUT/f'{key}-{stage}-landmarks.png')
        print(stage,key,'drift',[s['net_px'] for s in segments],'; screenshot corner checks',checks)
(OUT/f'{stage}-landmark-trace.json').write_text(json.dumps(trace,indent=2)+'\n',encoding='utf8')
(OUT/f'{stage}-landmark-measurements.json').write_text(json.dumps(results,indent=2)+'\n',encoding='utf8')
clock=[(round((i+1)*100/60)-round(i*100/60))*10 for i in range(96)]
frames[0].save(OUT/f'{stage}-playback.gif',save_all=True,append_images=frames[1:],duration=clock,loop=0,optimize=False,disposal=2)
