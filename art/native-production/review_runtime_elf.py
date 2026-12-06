from pathlib import Path
from PIL import Image
import sys
ROOT=Path(__file__).parent/'runtime-elf'
melee='--melee' in sys.argv
swap='--swap' in sys.argv
frames=[Image.open(p).convert('RGB') for p in sorted((ROOT/(('melee-swap-frames' if swap else 'melee-frames') if melee else ('swap-frames' if swap else 'controller-frames'))).glob('*.png'))]
assert len(frames)==216
clock=[(round((i+1)*100/60)-round(i*100/60))*10 for i in range(len(frames))]
assert sum(clock)==3600
name=('melee-swapped' if swap else 'melee') if melee else ('swapped' if swap else 'production')
frames[0].save(ROOT/(name+'-playback.gif'),save_all=True,append_images=frames[1:],duration=clock,loop=0,optimize=False,disposal=2)
frames[145].save(ROOT/(name+'-in-game.png'))
# Real render keys; nearest-neighbour only. First row walking/running, second attack/return.
keys=[21,33,45,69,80,100,129,133,137,141,149,180]
out=Image.new('RGB',(6*320,2*180))
for i,key in enumerate(keys):
    crop=frames[key].crop((160,0,480,180))
    out.paste(crop,((i%6)*320,(i//6)*180))
out.save(ROOT/(name+'-keys.png'))
print('OK: actual-controller GIF, 216 frames / 3600ms; original pixel grid and integer key review')
