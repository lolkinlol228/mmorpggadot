from pathlib import Path
from PIL import Image
import sys
p=Path(__file__).parent/'correction-audit'
race='elf' if '--elf' in sys.argv else 'human';swap='--swap' in sys.argv
weapon=next((a.split('=',1)[1] for a in sys.argv if a.startswith('--weapon=')),'sword')
key='attack-'+weapon+'-'+race+('-swap' if swap else '')
frames=[Image.open(f).convert('RGB') for f in sorted((p/(key+'-frames')).glob('*.png'))]
assert len(frames)==240
clock=[(round((i+1)*100/60)-round(i*100/60))*10 for i in range(len(frames))]
frames[0].save(p/(key+'-playback.gif'),save_all=True,append_images=frames[1:],duration=clock,loop=0,optimize=False,disposal=2)
frames[200].save(p/(key+'-in-game.png'))
print('OK: early attack ordinary-game GIF, 240 frames / 4000ms:',key)
