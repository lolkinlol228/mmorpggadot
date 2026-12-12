"""Combined early leg audit; run-only preservation is checked separately."""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw
import io, subprocess, json

ROOT = Path(__file__).resolve().parents[3]
count = 0
for race in ('human','elf'):
    for path in (ROOT/f'assets/custom/native_{race}').glob('*.png'):
        relative = path.relative_to(ROOT).as_posix()
        old = Image.open(io.BytesIO(subprocess.check_output(['git','show',f'c783e09:{relative}'],cwd=ROOT))).convert('RGBA')
        new = Image.open(path).convert('RGBA')
        assert new.size==old.size, relative
        diff = ImageChops.difference(old,new)
        allowed = Image.new('L',new.size)
        if '-armed' in path.name or '-bare' in path.name:
            draw = ImageDraw.Draw(allowed)
            for row in (0,1):
                draw.rectangle((160,row*80+(42 if race=='human' else 41),1439,row*80+79),fill=255)
        diff.paste((0,0,0,0),(0,0),allowed)
        assert not any(channel.getbbox() for channel in diff.split()), relative
        count += 1
controller = 'scripts/player_view.gd'
assert (ROOT/controller).read_bytes()==subprocess.check_output(['git','show',f'c783e09:{controller}'],cwd=ROOT)
for race in ('human','elf'):
    for direction in ('down','up'):
        file = ('elf-' if race=='elf' else '')+f'walk-{direction}.json'
        relative = f'art/native-production/{file}'
        original = json.loads(subprocess.check_output(['git','show',f'c783e09:{relative}'],cwd=ROOT))
        current = json.loads((ROOT/relative).read_text())
        keys = ('left_legs','right_legs') if race=='human' else ('near_leg','far_leg')
        for key in keys:
            assert len(current[key])==8
            for pose in current[key]:
                assert len(pose)==(12 if race=='human' else 13)
                assert all(len(row)==7 for row in pose)
        for key in keys:
            original.pop(key);current.pop(key)
        assert original==current, relative
print(f'OK: {count} runtime PNGs vs c783e09: only down/up walk/run leg regions changed; side walk/run, all attacks, faces and equipment unchanged')
print('OK: 4 native JSONs: only leg drawings changed; movement controller byte-identical, 36/60px strides retained')
