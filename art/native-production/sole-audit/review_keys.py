"""All eight actual game keys over two consecutive cycles, at 2x integer scale."""
from pathlib import Path
from PIL import Image, ImageDraw
import json

OUT=Path(__file__).parent
trace=json.loads((OUT/'after-trace.json').read_text())
for race in ('human','elf'):
    for row,direction in enumerate(('down','up')):
        records=[s for s in trace if s['race']==race and s['row']==row]
        sheet=Image.new('RGB',(8*112,2*128),'#18201c')
        draw=ImageDraw.Draw(sheet)
        for cycle in range(2):
            start=47+cycle*18
            for phase in range(8):
                s=next(s for s in records if start<=s['tick']<start+18 and s['column']==phase+2)
                x,y=round(s['actor_x']-330),round(s['actor_y']-920)
                image=Image.open(OUT/f'after-frames/{s["tick"]:03}.png').convert('RGB')
                crop=image.crop((x-24,y-42,x+24,y+8)).resize((96,100),Image.Resampling.NEAREST)
                sheet.paste(crop,(phase*112,cycle*128))
                draw.text((phase*112+2,cycle*128+102),f'f{phase} t{s["tick"]}',fill='white')
        sheet.save(OUT/f'{race}-{direction}-two-cycles.png')
print('OK: 4 actual game key sequences, all eight keys over two consecutive 36px cycles')
