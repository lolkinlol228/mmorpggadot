"""Apply explicit native pose drawings; never warp a standing limb.

The conservative revision keeps the maximum leg reach and hip widths. During
stance the knee flexes earlier; during recovery it unfolds before the next
heel contact. The rejected full-lock study is not used.
"""
from pathlib import Path
import json, re, subprocess, sys

ROOT = Path(__file__).resolve().parents[3]
ART = ROOT / 'art/native-production'
OUT = ART / 'sole-audit'
DOWN = [
 ['.opPPo.', '.pPPPo.', '.pPPPo.', '.pPPPo.', '.opPPo.', '.oTTTo.', '.TKBTo.', '.TKBTo.', '.TKBTo.', '.TBBTo.', 'oTBBTo.', '.oooo..'],
 ['.opPPo.', '.pPPPo.', '.opPPo.', '.oTTTo.', '.TKBTo.', '.TKBTo.', '.TKBTo.', '.TBBTo.', 'oTBBTo.', '.oooo..'],
 ['.opPPo.', '.pPPPo.', '.opPPo.', '.oTTTo.', '.TKBTo.', '.TKBTo.', 'oTBBTo.', '.oooo..'],
 ['.opPPo.', '.pPPPo.', '.oTTTo.', '.TKBTo.', 'oTBBTo.', '.oooo..'],
 ['.opPPo.', '.pPPPo.', '.opPPo.', '..oTTo.', '..TKBo.', '..TBBo.', '...oo..'],
 ['.opPPo.', '.pPPPo.', '.pPPPo.', '.opPPo.', '..oTTo.', '..TKBo.', '..TKBo.', '..TBBo.', '...oo..'],
 ['.opPPo.', '.pPPPo.', '.pPPPo.', '.pPPPo.', '.opPPo.', '.oTTTo.', '.TKBTo.', '.TKBTo.', '.TKBTo.', '.TBBTo.', '..ooo..'],
 ['.opPPo.', '.pPPPo.', '.pPPPo.', '.pPPPo.', '.opPPo.', '.oTTTo.', '.TKBTo.', '.TKBTo.', '.TKBTo.', '.TBBTo.', '.TBBTo.', '..ooo..'],
]
# Rear view: lifted heel in recovery, broad heel edge only after contact.
UP = [
 ['.opPPo.', '.pPPPo.', '.pPPPo.', '.opPPo.', '.oTTTo.', '.TKBTo.', '.TKBTo.', '.TKBTo.', '.TBBTo.', '.TBBTo.', '..ooo..'],
 ['.opPPo.', '.pPPPo.', '.pPPPo.', '.pPPPo.', '.opPPo.', '..oTTo.', '..TKBo.', '..TKBo.', '..TBBo.', '...oo..'],
 ['.opPPo.', '.pPPPo.', '.pPPPo.', '.opPPo.', '..oTTo.', '..TKBo.', '..TBBo.', '...oo..'],
 ['.opPPo.', '.pPPPo.', '..oTTo.', '..TKBo.', '..TBBo.', '...oo..'],
 ['.opPPo.', '.pPPPo.', '.oTTTo.', '.TKBTo.', '.TBBTo.', '.oooo..'],
 ['.opPPo.', '.pPPPo.', '.opPPo.', '.oTTTo.', '.TKBTo.', '.TKBTo.', '.TBBTo.', '.oooo..'],
 ['.opPPo.', '.pPPPo.', '.pPPPo.', '.opPPo.', '.oTTTo.', '.TKBTo.', '.TKBTo.', '.TKBTo.', '.TBBTo.', '.oooo..'],
 ['.opPPo.', '.pPPPo.', '.pPPPo.', '.pPPPo.', '.opPPo.', '.oTTTo.', '.TKBTo.', '.TKBTo.', '.TKBTo.', '.TBBTo.', '.TBBTo.', '.oooo..'],
]
FAR = str.maketrans(dict(zip('opPTBK', 'quvdDE')))

def write_json(path, data):
    raw = path.read_bytes() if path.exists() else b''
    newline = '\r\n' if b'\r\n' in raw else '\n'
    text = json.dumps(data, indent=2, ensure_ascii=False)
    # Preserve the established compact one-row-per-native-grid format.
    text = re.sub(r'\[\s*((?:"[^"\n]*"(?:,\s*)?)+)\s*\]',
                  lambda m: '[' + re.sub(r'\s+', ' ', m[1]).strip() + ']', text)
    path.write_bytes((text+'\n').replace('\n', newline).encode('utf8'))

def landmarks(data, race):
    key = 'left_legs' if race == 'human' else 'near_leg'
    origin = [18,26] if race == 'human' else data['near_origin']
    points = []
    for pose in data[key]:
        y = max(y for y, row in enumerate(pose) if 'o' in row)
        x = pose[y].index('o')
        points.append([origin[0]+x+16, origin[1]+y+16])
    return points

def write_pose_json(path, data, keys):
    # Replace only the two grid values; retain all other bytes/EOL from HEAD.
    original = subprocess.check_output(['git','show',f'c783e09:{path.relative_to(ROOT).as_posix()}'], cwd=ROOT)
    baseline = json.loads(original)
    assert {k:v for k,v in data.items() if k not in keys} == {k:v for k,v in baseline.items() if k not in keys}
    text = original.decode('utf8').replace('\r\n','\n')
    for key in keys:
        at = re.search(r'"'+key+r'":\s*', text).end()
        _, size = json.JSONDecoder().raw_decode(text[at:])
        value = '[\n'+',\n'.join('    '+json.dumps(row) for row in data[key])+'\n  ]'
        text = text[:at]+value+text[at+size:]
    newline = '\r\n' if b'\r\n' in original else '\n'
    path.write_bytes(text.replace('\n',newline).encode('utf8'))

targets = sys.argv[1:] or ['human-down']
before_path = OUT/'before-landmarks.json'
if not before_path.exists():
    before = {}
    for race in ('human', 'elf'):
        for direction in ('down', 'up'):
            name = f'{race}-{direction}'
            file = ('elf-' if race == 'elf' else '') + f'walk-{direction}.json'
            original = json.loads(subprocess.check_output(
                ['git','show',f'c783e09:art/native-production/{file}'], cwd=ROOT))
            before[name] = landmarks(original, race)
    write_json(before_path, before)
for target in targets:
    race, direction = target.split('-')
    assert race in ('human','elf') and direction in ('down','up')
    path = ART/(('elf-' if race == 'elf' else '')+f'walk-{direction}.json')
    data = json.loads(path.read_text())
    near = []
    for drawing in DOWN if direction == 'down' else UP:
        rows = list(drawing)
        if race == 'elf':
            # Preserve the elf's narrower native upper thigh and own extra row.
            rows = ['.opPo..'] + [r.replace('.opPPo.', '.opPo..').replace('.pPPPo.', '.pPPo..') for r in rows]
        rows += ['.......'] * ((12 if race == 'human' else 13)-len(rows))
        near.append(rows)
    far = [[row.translate(FAR) for row in near[(f+4)%8]] for f in range(8)]
    data['left_legs' if race == 'human' else 'near_leg'] = near
    data['right_legs' if race == 'human' else 'far_leg'] = far
    write_pose_json(path, data, ['left_legs','right_legs'] if race=='human' else ['near_leg','far_leg'])
    print('Native drawings revised:', target)
after = {}
for race in ('human','elf'):
    for direction in ('down','up'):
        file = ('elf-' if race == 'elf' else '')+f'walk-{direction}.json'
        after[f'{race}-{direction}'] = landmarks(json.loads((ART/file).read_text()), race)
write_json(OUT/'after-landmarks.json', after)
