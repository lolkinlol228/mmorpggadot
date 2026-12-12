"""New run revision vs a6db294: only registered frontal leg poses may change."""
from pathlib import Path
from PIL import Image,ImageChops,ImageDraw
import subprocess,io,json
ROOT=Path(__file__).resolve().parents[3]
count=0
for race in ('human','elf'):
    for path in (ROOT/f'assets/custom/native_{race}').glob('*.png'):
        name=path.relative_to(ROOT).as_posix()
        old=Image.open(io.BytesIO(subprocess.check_output(['git','show',f'a6db294:{name}'],cwd=ROOT))).convert('RGBA')
        new=Image.open(path).convert('RGBA');assert old.size==new.size
        allowed=Image.new('L',new.size);draw=ImageDraw.Draw(allowed)
        if '-armed' in path.name or '-bare' in path.name:
            for row in (0,1):
                for col in ((10,11,12,14,15,16) if row==0 else range(10,18)):
                    draw.rectangle((col*80,row*80+(42 if race=='human' else 41),(col+1)*80-1,row*80+79),fill=255)
        diff=ImageChops.difference(old,new);diff.paste((0,0,0,0),(0,0),allowed)
        assert not any(c.getbbox() for c in diff.split()),name
        count+=1
    for direction in ('down','up','right'):
        for action in ('walk','run'):
            filename=('elf-' if race=='elf' else '')+f'{action}-{direction}.json'
            name=f'art/native-production/{filename}';path=ROOT/name
            # The human side walk source is in the original approved folder.
            if not path.exists():continue
            raw=subprocess.check_output(['git','show',f'a6db294:{name}'],cwd=ROOT)
            if action=='walk' or direction=='right':
                assert path.read_bytes()==raw,name
                continue
            old=json.loads(raw);new=json.loads(path.read_text())
            for f in (0,1,2,4,5,6):
                part='near_leg' if f<4 else 'far_leg'
                old['phases'][f][part]['rows']=new['phases'][f][part]['rows']
            if direction=='up':
                for f,part in ((3,'far_leg'),(7,'near_leg')):
                    old['phases'][f][part]['rows']=new['phases'][f][part]['rows']
            assert old==new,name
assert (ROOT/'scripts/player_view.gd').read_bytes()==subprocess.check_output(['git','show','a6db294:scripts/player_view.gd'],cwd=ROOT)
print('OK:',count,'runtime PNGs: only frontal run legs differ from a6db294; walk, side run, down-flight, attacks, faces, gear and controller preserved')
