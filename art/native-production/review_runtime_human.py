from pathlib import Path
import sys
from PIL import Image,ImageDraw
ROOT=Path(__file__).parent/'runtime-human'
melee='--melee' in sys.argv
frames=[Image.open(f).convert('RGB') for f in sorted((ROOT/('melee-frames' if melee else 'controller-frames')).glob('*.png'))]
assert len(frames)==156
durations=[(round((i+1)*100/60)-round(i*100/60))*10 for i in range(len(frames))]
assert sum(durations)==2600
frames[0].save(ROOT/('melee-playback.gif' if melee else 'production-playback.gif'),save_all=True,append_images=frames[1:],duration=durations,loop=0,optimize=False,disposal=2)
if melee:
    frames[24].save(ROOT/'melee-in-game.png')
    print('OK: melee actual-controller GIF, 156 frames / 2600ms')
    sys.exit(0)
frames[24].save(ROOT/'controller-in-game.png')
frames[24].save(ROOT/'production-in-game.png')
keys=[18,24,31,40,52,64]
sheet=Image.new('RGB',(12*128,128),(35,62,51))
for sex in range(2):
    for j,key in enumerate(keys):
        cy=200+sex*48
        crop=frames[key].crop((168,cy-54,232,cy+10)).resize((128,128),Image.Resampling.NEAREST)
        sheet.paste(crop,((sex*6+j)*128,0))
sheet.save(ROOT/'rear-equipment-keys.png')
print('OK: actual production-baker playback GIF and integer key review')
