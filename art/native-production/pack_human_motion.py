from pathlib import Path
import json
from PIL import Image
ROOT=Path(__file__).parent
OUT=ROOT/'human-motion'
OUT.mkdir(exist_ok=True)
source=json.loads((ROOT/'rear-slash-study/poses.json').read_text())
meta={'cell':80,'pivot':[40,54],'frames':48,'runtime_installed':False,'attacks':{}}
for row in range(3):
    meta['attacks'][f'slash:{row}']={'columns':list(range(18,24))+(list(range(42,48)) if row==1 else []),'frame_ms':source['frame_ms'] if row==1 else [20,80,20,40,40,40],'embedded_sweep':True}
for sexi,sex in enumerate(('male','female')):
    master=Image.open(ROOT/f'human-master/{sex}.png').convert('RGBA')
    rear=Image.open(ROOT/'rear-slash-study/attack.png').convert('RGBA')
    sheet=Image.new('RGBA',(48*80,3*80))
    # Exact source copy; no scaling, raster rotation or recolouring.
    for row in range(3):
        for col in range(42):
            sheet.paste(master.crop((col*64,row*64,(col+1)*64,(row+1)*64)),(col*80+8,row*80+8))
    for folder,file,first,count,cell in [('human-walk','equipped-walks.png',2,8,48),('human-run','equipped-run.png',10,8,64),('human-slash','slash.png',18,6,64),('human-block','block.png',40,2,64)]:
        pixels=Image.open(ROOT/folder/file).convert('RGBA');pad=(80-cell)//2
        for row in range(3):
            for f in range(count):
                dst=((first+f)*80,row*80,(first+f+1)*80,(row+1)*80)
                sheet.paste((0,0,0,0),dst)
                sheet.paste(pixels.crop((f*cell,(sexi*3+row)*cell,(f+1)*cell,(sexi*3+row+1)*cell)),((first+f)*80+pad,row*80+pad))
    for f,col in enumerate(meta['attacks']['slash:1']['columns']):
        sheet.paste(rear.crop((f*80,sexi*80,(f+1)*80,(sexi+1)*80)),(col*80,80))
    # Armed ready pose is the action's exact start/end, preventing foot/hand pops.
    for row in range(3):
        ready=sheet.crop((18*80,row*80,19*80,(row+1)*80))
        for col in (0,1):sheet.paste(ready,(col*80,row*80))
    sheet.save(OUT/f'{sex}.png')
(OUT/'animation.json').write_text(json.dumps(meta,indent=2)+'\n')
print('OK: two extended 48-column human atlases; exact source pixels, rear 12-key clip and armed stance/walk/run/block')
