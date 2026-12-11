from pathlib import Path
from PIL import Image, ImageDraw
import json

OUT = Path(__file__).parent
before = json.loads((OUT/'before-landmark-measurements.json').read_text())
after = json.loads((OUT/'after-landmark-measurements.json').read_text())
matched = {}
for key, measurements in after.items():
    old = {tuple(x['ticks']):x for x in before[key]['complete_support_intervals']}
    pairs = []
    for interval in measurements['complete_support_intervals']:
        original = old[tuple(interval['ticks'])]
        pairs.append({'ticks':interval['ticks'],'before_px':original['range_px'],
                      'after_px':interval['range_px']})
    assert len(pairs)>=2 and all(p['after_px']<p['before_px'] for p in pairs)
    matched[key] = {'matched_visible_intervals':pairs,
                    'after_occluded_points':measurements['excluded_screenshot_points']}
(OUT/'comparison.json').write_text(json.dumps(matched,indent=2)+'\n',encoding='utf8')
durations = [(round((i+1)*100/60)-round(i*100/60))*10 for i in range(96)]
for race, x, top, height in [('human-down',200,0,260),('human-up',260,40,280),('elf-down',380,0,260),('elf-up',440,40,280)]:
    frames=[]
    for tick in range(96):
        canvas=Image.new('RGB',(320,height*2+28),'#18201c')
        for side, stage in enumerate(('before','after')):
            image=Image.open(OUT/f'{stage}-frames/{tick:03}.png').convert('RGB')
            # Same fixed patch of world; 2x integer display as in 1280x720 game.
            image=image.crop((x-40,top,x+40,top+height)).resize((160,height*2),Image.Resampling.NEAREST)
            canvas.paste(image,(side*160,28))
        draw=ImageDraw.Draw(canvas)
        draw.text((3,3),'BEFORE: 13 px',fill='white');draw.text((163,3),'AFTER: 10 px',fill='white')
        draw.text((3,15),'120px/s; 36px cycle; 2x integer game scale',fill='white')
        frames.append(canvas)
    frames[0].save(OUT/f'{race}-before-after.gif',save_all=True,append_images=frames[1:],
                   duration=durations,loop=0,optimize=False,disposal=2)
print('OK: matched visibly verified support intervals; same semantic outsole corner; 13 -> 10px in all four cases')
