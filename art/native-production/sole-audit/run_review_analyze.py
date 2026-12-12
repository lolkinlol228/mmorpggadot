from pathlib import Path
from PIL import Image,ImageDraw
import json,sys
OUT=Path(__file__).parent/'run-review'
stage=sys.argv[1]
trace=json.loads((OUT/f'{stage}-trace.json').read_text())
landmarks=json.loads((OUT/f'{stage}-landmarks.json').read_text())
frames=[Image.open(f).convert('RGB') for f in sorted((OUT/f'{stage}-frames').glob('*.png'))]
assert len(frames)==72
result={}
for race in ('human','elf'):
    for row,direction in enumerate(('down','up')):
        key=f'{race}-{direction}';result[key]={}
        for foot,phases in [('near',{0,1,2}),('far',{4,5,6})]:
            samples=[s for s in trace if s['key']==key and s['foot']==foot]
            current=[];segments=[];occlusions=[]
            def finish():
                if current and current[0]['tick']>12 and {s['pose'] for s in current}==phases and all(s['visible'] for s in current):
                    ys=[s['sole_y'] for s in current]
                    segments.append({'ticks':[current[0]['tick'],current[-1]['tick']],
                                     'samples':len(current),'range_px':max(ys)-min(ys),'net_px':ys[-1]-ys[0]})
                current.clear()
            for s in samples:
                if not s['contact']:
                    finish();continue
                x,y=round(s['sole_x']-330),round(s['sole_y']-920)
                offset=landmarks[key][foot+'_boot_above'][s['pose']]
                c=frames[s['tick']].getpixel((x,y));r=frames[s['tick']].getpixel((x+1,y));a=frames[s['tick']].getpixel((x,y-offset))
                s['visible']=max(c)<90 and max(r)<90 and a[0]>a[2]+5
                if not s['visible']:occlusions.append({'tick':s['tick'],'rgb':c,'right_rgb':r,'above_rgb':a})
                current.append(s)
            finish()
            assert len(segments)>=2,(stage,key,foot,'Need two fully visible support sequences',occlusions)
            result[key][foot]={'segments':segments,'occluded_points':occlusions}
            print(stage,key,foot,[s['net_px'] for s in segments])
        sheet=Image.new('RGB',(8*112,2*128),'#18201c');draw=ImageDraw.Draw(sheet)
        samples=[s for s in trace if s['key']==key and s['foot']=='near']
        for cycle in range(2):
            for pose in range(8):
                s=next(s for s in samples if 31+cycle*20<=s['tick']<51+cycle*20 and s['pose']==pose)
                x,y=round(s['actor_x']-330),round(s['actor_y']-920)
                sheet.paste(frames[s['tick']].crop((x-24,y-42,x+24,y+8)).resize((96,100),Image.Resampling.NEAREST),(pose*112,cycle*128))
                draw.text((pose*112+2,cycle*128+102),f'f{pose} t{s["tick"]}',fill='white')
        sheet.save(OUT/f'{key}-{stage}-two-cycles.png')
(OUT/f'{stage}-measurements.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf8')
if stage.startswith('after'):
    original=json.loads((OUT/'before-measurements.json').read_text());matched={}
    for key in result:
        matched[key]={}
        for foot in result[key]:
            old={tuple(s['ticks']):s for s in original[key][foot]['segments']}
            pairs=[{'ticks':s['ticks'],'before_px':old[tuple(s['ticks'])]['range_px'],'after_px':s['range_px']}
                   for s in result[key][foot]['segments'] if tuple(s['ticks']) in old]
            assert len(pairs)>=2 and all(s['after_px']<s['before_px'] for s in pairs),(key,foot,pairs)
            matched[key][foot]=pairs
    (OUT/'comparison.json').write_text(json.dumps(matched,indent=2)+'\n',encoding='utf8')
    old_frames=[Image.open(f).convert('RGB') for f in sorted((OUT/'before-frames').glob('*.png'))]
    durations=[(round((i+1)*100/60)-round(i*100/60))*10 for i in range(72)]
    for key,x,top,height in [('human-down',270,0,270),('human-up',310,40,280),('elf-down',380,0,270),('elf-up',420,40,280)]:
        playback=[]
        for i in range(72):
            canvas=Image.new('RGB',(320,height*2+28),'#18201c')
            for slot,image in enumerate((old_frames[i],frames[i])):
                canvas.paste(image.crop((x-40,top,x+40,top+height)).resize((160,height*2),Image.Resampling.NEAREST),(slot*160,28))
            draw=ImageDraw.Draw(canvas);draw.text((3,3),'BEFORE a6db294',fill='white');draw.text((163,3),'AFTER run poses',fill='white')
            draw.text((3,15),'180px/s; 60px cycle; unchanged timing',fill='white');playback.append(canvas)
        playback[0].save(OUT/f'{key}-comparison.gif',save_all=True,append_images=playback[1:],duration=durations,loop=0,optimize=False,disposal=2)
    print('OK: both feet improved in all four cases on matching visibly verified contact intervals')
