from pathlib import Path
from PIL import Image,ImageDraw
ROOT=Path(__file__).parent/'human-motion'
frames=[Image.open(f).convert('RGB') for f in sorted((ROOT/'controller-frames').glob('*.png'))]
assert len(frames)==156
durations=[(round((i+1)*100/60)-round(i*100/60))*10 for i in range(len(frames))]
assert sum(durations)==2600
frames[0].save(ROOT/'controller-playback.gif',save_all=True,append_images=frames[1:],duration=durations,loop=0,optimize=False,disposal=2)
frames[24].save(ROOT/'controller-in-game.png')
keys=[18,21,24,27,31,34,40,52,60,64]
sheet=Image.new('RGB',(10*144,170),(35,62,51))
for i,key in enumerate(keys):
    crop=frames[key].crop((288,154,352,222)).resize((128,136),Image.Resampling.NEAREST)
    sheet.paste(crop,(i*144,0))
    ImageDraw.Draw(sheet).text((i*144+6,144),str(key),fill='white')
sheet.save(ROOT/'controller-rear-keys.png')
im=Image.open(ROOT/'male.png')
sheet=Image.new('RGBA',(6*160,2*180),(35,62,51,255))
for row,srcrow in enumerate((0,2)):
    for f in range(6):
        cell=im.crop(((18+f)*80,srcrow*80,(19+f)*80,(srcrow+1)*80)).resize((160,160),Image.Resampling.NEAREST)
        sheet.alpha_composite(cell,(f*160,row*180))
sheet.convert('RGB').save(ROOT/'front-side-keys.png')
print('OK: controller GIF, 156 frames / 2600ms; nearest-neighbour keys; no frame interpolation')
