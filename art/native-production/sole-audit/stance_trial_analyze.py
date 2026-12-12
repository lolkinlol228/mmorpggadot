"""Separate visible hold drift from the underlying anchor-path mismatch."""
from pathlib import Path
from PIL import Image, ImageDraw
import json

OUT=Path(__file__).parent/'stance-trial'
records=json.loads((OUT/'trace.json').read_text())
frames=[Image.open(f).convert('RGB') for f in sorted((OUT/'playback-frames').glob('*.png'))]
assert len(frames)==96
result={}
for variant in ('a6db294','trial16'):
    result[variant]={}
    for foot in range(2):
        samples=[s for s in records if s['variant']==variant and s['foot']==foot]
        segments=[];active=[];occluded=[]
        def finish():
            if len(active)==9 and all(s['visible'] for s in active):
                held=switched=0.0
                for a,b in zip(active,active[1:]):
                    dy=b['sole_y']-a['sole_y']
                    if a['pose']==b['pose']:held+=dy
                    else:switched+=dy
                # Continuous interpolation of the SAME a6db294 support keys,
                # holding the final stance anchor until toe-off, not shrinking
                # the contact window to improve the reported number.
                ideal=[];lag=[]
                for s in active:
                    phase=s['phase']-(0.5 if foot else 0.0)
                    y=53.0-2.0*min(phase*8.0,3.0)
                    ideal.append(s['actor_y']+y-54)
                    lag.append(s['local_y']-y)
                segments.append({'ticks':[active[0]['tick'],active[-1]['tick']],
                    'drift_px':active[-1]['sole_y']-active[0]['sole_y'],
                    'observed_during_same_pose_px':held,
                    'observed_on_pose_changes_px':switched,
                    'continuous_same_key_path_drift_px':ideal[-1]-ideal[0],
                    'max_hold_lag_vs_continuous_key_path_px':max(lag)})
            active.clear()
        for s in samples:
            if not s['contact']:
                finish();continue
            x,y=round(s['sole_x']-330),round(s['sole_y']-920)
            im=frames[s['tick']];c=im.getpixel((x,y));right=im.getpixel((x+1,y));above=im.getpixel((x,y-1))
            s['visible']=max(c)<90 and max(right)<90 and above[0]>above[2]+5
            if not s['visible']:occluded.append(s['tick'])
            active.append(s)
        finish()
        assert len(segments)>=2,(variant,foot,'Need two complete visible contact intervals')
        result[variant][str(foot)]={'segments':segments,'occluded_ticks':occluded}
        print(variant,'near' if foot==0 else 'far','drift',[s['drift_px'] for s in segments],
              'hold/change',[(s['observed_during_same_pose_px'],s['observed_on_pose_changes_px']) for s in segments],
              'peak quantization',round(max(s['max_hold_lag_vs_continuous_key_path_px'] for s in segments),3))
(OUT/'measurements.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf8')
durations=[(round((i+1)*100/60)-round(i*100/60))*10 for i in range(96)]
comparison=[]
for frame in frames:
    canvas=Image.new('RGB',(320,548),'#18201c')
    for slot,x in enumerate((270,380)):
        canvas.paste(frame.crop((x-40,0,x+40,260)).resize((160,520),Image.Resampling.NEAREST),(slot*160,28))
    draw=ImageDraw.Draw(canvas);draw.text((3,3),'a6db294: 8 poses',fill='white');draw.text((163,3),'TRIAL: 16 poses',fill='white')
    draw.text((3,15),'120 px/s; 36 px cycle; NOT INSTALLED',fill='white');comparison.append(canvas)
comparison[0].save(OUT/'comparison.gif',save_all=True,append_images=comparison[1:],duration=durations,loop=0,optimize=False,disposal=2)
# Every key of two complete cycles, from the actual game output, not source cels.
for variant,slot,count in [('reference',0,8),('trial',1,16)]:
    sheet=Image.new('RGB',(8*112,(2 if count==8 else 4)*128),'#18201c');draw=ImageDraw.Draw(sheet)
    for cycle in range(2):
        start=47+cycle*18
        for pose in range(count):
            s=next(s for s in records if s['slot']==slot and s['foot']==0 and start<=s['tick']<start+18 and s['pose']==pose)
            x,y=round(s['actor_x']-330),round(s['actor_y']-920)
            at=(pose%8*112,(cycle*(count//8)+pose//8)*128)
            sheet.paste(frames[s['tick']].crop((x-24,y-42,x+24,y+8)).resize((96,100),Image.Resampling.NEAREST),at)
            draw.text((at[0]+2,at[1]+102),f'f{pose} t{s["tick"]}',fill='white')
    sheet.save(OUT/f'{variant}-two-cycles.png')
print('OK: full-cycle ordinary-speed comparison, both feet, all keys over two cycles; no production art changed')
