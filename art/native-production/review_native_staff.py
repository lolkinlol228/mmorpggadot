from pathlib import Path
from PIL import Image
import sys
p=Path(__file__).parent/'native-staff'/('soul_lantern' if '--lantern' in sys.argv else '')
race='elf' if '--elf' in sys.argv else 'human';swap='--swap' in sys.argv
key=race+('-swap' if swap else '')
frames=[Image.open(f).convert('RGB') for f in sorted((p/(key+'-frames')).glob('*.png'))]
assert len(frames)==216
clock=[(round((i+1)*100/60)-round(i*100/60))*10 for i in range(len(frames))]
frames[0].save(p/(key+'-playback.gif'),save_all=True,append_images=frames[1:],duration=clock,loop=0,optimize=False,disposal=2)
frames[145].save(p/(key+'-in-game.png'))
print('OK: native staff ordinary-game GIF, 216 frames / 3600ms:',key)
