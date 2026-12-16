import sys
from PIL import Image
import walk
from look import Look, RACES
out = sys.argv[1]; Z = 4
views = ['front', 'back', 'side']
looks = [Look(r) for r in RACES]
cw = walk.W * Z
frames = []
for f in range(8):
    sh = Image.new('RGBA', (cw * 3 * 4, walk.H * Z * 2), (96, 120, 88, 255))
    for i, lk in enumerate(looks):
        bx = (i % 4) * cw * 3; by = (i // 4) * walk.H * Z
        for j, v in enumerate(views):
            sh.alpha_composite(walk.frame(v, f, True, lk).resize((cw, walk.H * Z), Image.NEAREST), (bx + j * cw, by))
    frames.append(sh)
idle = Image.new('RGBA', frames[0].size, (96, 120, 88, 255))
for i, lk in enumerate(looks):
    bx = (i % 4) * cw * 3; by = (i // 4) * walk.H * Z
    for j, v in enumerate(views):
        idle.alpha_composite(walk.frame(v, 0, False, lk).resize((cw, walk.H * Z), Image.NEAREST), (bx + j * cw, by))
idle.save(out + '_idle.png')
frames[0].save(out + '.gif', save_all=True, append_images=frames[1:], duration=120, loop=0, disposal=2)
