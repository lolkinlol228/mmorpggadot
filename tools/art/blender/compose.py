"""Сборка пиксельных кадров из проходов render.py: id-цвет → материал, свет → тон палитры, контур.

python compose.py <render_dir> <out_base> [anim ...]
  <out_base>.png  — лист: строки = анимация×направление, увеличение ×4 (для просмотра);
  <out_base>.gif  — все направления по кругу, ×4.
"""
import json, os, re, sys
from PIL import Image

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'hero2'))
from parts import PAL  # палитра рисованного героя — та же гамма
PAL = dict(PAL, G='d6dcdc', g='8f9aa0')  # сталь клинка

IDS = {
    'skin': (255, 0, 0), 'hair': (0, 255, 0), 'shirt': (0, 0, 255), 'vest': (255, 255, 0),
    'pants': (0, 255, 255), 'boots': (255, 0, 255), 'eyes': (0, 0, 0), 'belt': (255, 255, 255),
    'blade': (255, 188, 0),
}
RAMP = {'skin': 'SSS', 'hair': 'Hhj', 'shirt': 'Llm', 'vest': 'Vvu', 'pants': 'Ppq',
        'boots': 'Kkn', 'eyes': 'EEE', 'belt': 'BBb', 'blade': 'GgG'}
DIRS = ['s', 'sw', 'w', 'nw', 'n', 'ne', 'e', 'se']
LIGHT = (0.60, 0.42)   # яркость выше → светлый тон, выше второго → средний, иначе тень


def hexrgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


EYES = {}


def load_eyes(src):
    f = os.path.join(src, 'eyes.json')
    if src not in EYES:
        EYES[src] = json.load(open(f)) if os.path.exists(f) else {}


def nearest(c):
    return min(IDS, key=lambda k: sum((a - b) ** 2 for a, b in zip(IDS[k], c)))


def frame(src, name, ss=4):
    """Кадр рендерится в ss раз крупнее: блок ss×ss → пиксель (покрытие, материал большинством,
    глаза — приоритетно, свет — средний по материалу)."""
    load_eyes(src)
    ids = Image.open(os.path.join(src, 'id_' + name)).convert('RGBA')
    lit = Image.open(os.path.join(src, 'light_' + name)).convert('RGBA')
    w, h = ids.size[0] // ss, ids.size[1] // ss
    out = Image.new('RGBA', (w, h))
    px, lp, op = ids.load(), lit.load(), out.load()
    solid = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            mats = {}
            for v in range(ss):
                for u in range(ss):
                    q = (x * ss + u, y * ss + v)
                    if px[q][3] > 127:
                        mats.setdefault(nearest(px[q][:3]), []).append(lp[q][0] / 255)
            cover = sum(len(v) for v in mats.values())
            if cover < ss * ss * 0.4:
                continue
            m = 'eyes' if len(mats.get('eyes', [])) >= 2 else max(mats, key=lambda k: len(mats[k]))
            l = sum(mats[m]) / len(mats[m])
            t = 0 if l >= LIGHT[0] else (1 if l >= LIGHT[1] else 2)
            op[x, y] = hexrgb(PAL[RAMP[m][t]]) + (255,)
            solid[y][x] = True
    # глаза — рисованные 2D: тёмный зрачок 1×2 там, где у 3D-головы глаз смотрит в камеру
    eyes = EYES.get(src, {}).get(name, [])
    for ex, ey, side in eyes:
        if side < 0.25:
            continue
        x, y = int(ex), int(round(ey - 1))
        for yy in (y, y + 1):
            if 0 <= x < w and 0 <= yy < h and solid[yy][x]:
                op[x, yy] = hexrgb(PAL['E']) + (255,)
    o = hexrgb(PAL['o']) + (255,)
    for y in range(h):
        for x in range(w):
            if solid[y][x]:
                continue
            if any(0 <= x + dx < w and 0 <= y + dy < h and solid[y + dy][x + dx]
                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                op[x, y] = o
    return out


def main():
    src, base = sys.argv[1], sys.argv[2]
    names = os.listdir(src)
    anims = sys.argv[3:] or sorted({re.match(r'id_(.+)_[a-z]+_\d+\.png', n).group(1)
                                     for n in names if n.startswith('id_')})
    rows, gif_rows = [], []
    for a in anims:
        for d in DIRS:
            fs = sorted((n[3:] for n in names if re.fullmatch(r'id_%s_%s_\d+\.png' % (a, d), n)),
                        key=lambda n: int(n.rsplit('_', 1)[1][:-4]))
            if fs:
                rows.append([frame(src, f) for f in fs])
    W, H, Z = 32, 56, 4
    cols = max(len(r) for r in rows)
    sheet = Image.new('RGBA', (cols * W, len(rows) * H), (60, 66, 58, 255))
    for j, r in enumerate(rows):
        for i, f in enumerate(r):
            sheet.alpha_composite(f, (i * W, j * H))
    sheet.resize((sheet.width * Z, sheet.height * Z), Image.NEAREST).save(base + '.png')
    # gif: все строки одной анимации в ряд, кадры синхронно
    frames = []
    per = len(DIRS)
    n = max(len(r) for r in rows)
    groups = [rows[k:k + per] for k in range(0, len(rows), per)]
    for i in range(n):
        img = Image.new('RGBA', (per * W, len(groups) * H), (60, 66, 58, 255))
        for g, grp in enumerate(groups):
            for d, r in enumerate(grp):
                img.alpha_composite(r[i % len(r)], (d * W, g * H))
        frames.append(img.resize((img.width * Z, img.height * Z), Image.NEAREST).convert('RGB'))
    frames[0].save(base + '.gif', save_all=True, append_images=frames[1:], duration=110, loop=0)
    print('ok', len(rows), 'rows')


if __name__ == '__main__':
    main()
