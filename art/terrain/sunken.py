"""Земля Утонувшего города: три уступа к гавани, мостовые, певческий пол, плотина и стены.

Высота места уходит в игру картинкой sunken_height.png (80 на уступ): по ней scripts/sunken.gd решает, где сейчас вода."""
import numpy as np
from scipy import ndimage as nd

from atlas import hx, noise

UP, MID, LOW = 272, 600, 1000                       # кромки уступов
FACE = (40, 44, 28)                                 # высота подпорных стен
HALL = (150, 644, 656, 1000)                        # Певческий дом: внешние стены
DOOR = (800, 868)                                   # проём в восточной стене
SING = (404, 690)                                   # откуда пел хор: вокруг идут нотные дуги
SQUARE = (1100, 470, 118, 82)
DAM = 2064


def pal(*rows):
    return [np.array(hx(c), np.float32) for c in rows]


DRY = pal("4b4540", "6b645c", "7f776c", "938a7c", "a89f8d")
WET = pal("3a4244", "566163", "68756f", "7b887e", "93a08f")
DEEP = pal("2f383e", "46535a", "576669", "697a78", "82948c")
WALLS = pal("2b2c33", "474b50", "5f6463", "777b75", "969889", "b3b3a0")
SILT = pal("4b4a3e", "615c49", "766e56", "8a8166")
WEED = pal("26402f", "355a3d", "4c774a", "6b935a")
MUSSEL = pal("23262f", "3b4250", "66727e")
FLOOR = pal("2d2b36", "413e4c", "514d5b", "625e69")
BRASS = pal("5f4a30", "927040", "bd9a58", "dcc487")


def pick(p, t):
    return np.array(p, np.float32)[np.clip(t, 0, len(p) - 1).astype(int)]


def bricks(h, w, ch, cw, seed, wide=0.45):
    """Прямоугольные плиты рядами со сдвигом: номер, шов, светлая и тёмная грань."""
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), np.int32)
    seam, lit = np.zeros((h, w), bool), np.zeros((h, w), bool)
    k = 1
    for row in range(h // ch + 1):
        y0, y1 = row * ch, min(h, row * ch + ch)
        x = -int(rng.integers(0, cw))
        while x < w:
            n = int(cw * (1 - wide / 2 + rng.random() * wide))
            a, b = max(0, x), min(w, x + n)
            if b > a:
                out[y0:y1, a:b] = k
                seam[y0:y1, max(a, b - 1):b] = True
                lit[y0:y1, a:a + 1] = True
            x += n
            k += 1
        seam[max(0, y1 - 1):y1] = True
        lit[y0:y0 + 1] = True
    return out, seam, lit & ~seam


def lay(out, m, p, ch, cw, seed, wear=0.0):
    h, w = m.shape
    ids, seam, lit = bricks(h, w, ch, cw, seed)
    rng = np.random.default_rng(seed + 1)
    tone = rng.choice([1, 2, 2, 2, 3], ids.max() + 1)[ids]
    out[m] = pick(p, tone)[m]
    out[m & lit] = pick(p, tone + 1)[m & lit]
    out[m & seam] = p[0] if wear == 0 else (p[0] * 0.6 + p[1] * 0.4)
    chip = m & (noise(rng, h, w, 6) > 0.80) & (noise(rng, h, w, 40) > 0.45)      # сколы
    out[chip] = pick(p, tone - 1)[chip]
    lost = rng.random(ids.max() + 1)[ids] < wear
    return m & lost


def walls(g):
    """Что в городе твёрдое, кроме подпорных стен: стена города, плотина, мол и стены Певческого дома."""
    X, Y = g.X, g.Y
    x0, y0, x1, y1 = HALL
    city = (Y < 46) & ~((X > 1064) & (X < 1136)) | (X < 56) & (Y < LOW + 20) | (X > 2144) & (Y < UP + 40)
    dam = (X > DAM) & (Y > UP + 34)
    mole = (Y > 1232) | (X < 40)
    hall = (X >= x0) & (X < x1) & (Y >= y0) & (Y < y1) & ~((X >= x0 + 16) & (X < x1 - 16) & (Y < y1 - 14))
    hall &= ~((X >= x1 - 16) & (Y >= DOOR[0]) & (Y < DOOR[1]))
    return city, dam, mole, hall


def height(g):
    """Высота в уступах: 3 верх, 2 улицы, 1 набережная, 0 дно гавани; на лестницах плавно."""
    z = g.level.astype(np.float32).copy()
    r = g.ramps
    for k, (e, f) in enumerate(zip((UP, MID, LOW), FACE)):
        m = r & (np.abs(g.Y - e - f / 2) < 70)
        z[m] = (3 - k - ((g.Y - e + 6) / (f + 16)).clip(0, 1))[m]
    city, dam, mole, hall = walls(g)
    for k, (e, f) in enumerate(zip((UP, MID, LOW), FACE)):                           # по стене вода поднимается от подножия
        up = np.zeros(z.shape, np.float32)
        face = g.solid & ~city & ~dam & ~hall & (np.abs(g.Y - e - f / 2) < 60)
        for y in range(z.shape[0] - 2, -1, -1):
            up[y] = np.where(face[y], up[y + 1] + 1, 0)
        z[face] = (2 - k + up / f).clip(0, 3 - k)[face]
    z[mole] = 0.9
    z[hall] = 1.95                                                                   # крыши нет: верх стен торчит, когда нижний уступ затоплен
    z[city | dam] = 3
    return z


def _face(out, solid, free, rng, algae):
    """Тёсаный камень: ряды кладки, светлый парапет, снизу тина и ракушки до прежней воды."""
    h, w = solid.shape
    down = np.zeros((h, w), np.int32)
    for y in range(1, h):
        down[y] = np.where(solid[y], down[y - 1] + 1, 0)
    up = np.zeros((h, w), np.int32)
    for y in range(h - 2, -1, -1):
        up[y] = np.where(solid[y], up[y + 1] + 1, 0)
    ids, seam, lit = bricks(h, w, 10, 23, 611)
    tone = rng.choice([1, 2, 2, 3], ids.max() + 1)[ids]
    out[solid] = pick(WALLS, tone)[solid]
    out[solid & lit] = pick(WALLS, tone + 1)[solid & lit]
    out[solid & seam] = WALLS[0]
    slime = solid & algae & (up < 30 + (noise(rng, h, w, 13) - 0.5) * 16)
    out[slime] = (out * 0.35 + pick(WEED, (noise(rng, h, w, 5) * 3.4).astype(int)) * 0.65)[slime]
    drip = solid & algae & (noise(rng, h, w, 7) > 0.66) & (noise(rng, h, w, 40) > 0.5)
    out[drip] = (out * 0.6 + WEED[0] * 0.4)[drip]
    cap = solid & (down <= 9)                                                       # парапет из длинных плит
    cid, cs, _ = bricks(h, w, 400, 31, 613)
    out[cap] = pick(WALLS, 3 + (cid % 2))[cap]
    out[cap & cs] = WALLS[1]
    out[solid & (down <= 1)] = WALLS[5]
    out[solid & ((down == 10) | (down == 11))] = WALLS[0]
    edge = solid & ~nd.binary_erosion(solid)
    out[edge & (down > 1)] = WALLS[0]
    foot = free & np.roll(solid, 5, 0)
    out[foot] *= 0.66
    foot = free & np.roll(solid, (10, 5), (0, 1)) & ~foot
    out[foot] *= 0.84
    for y, x in _spots(solid & algae & (up > 2) & (up < 14), rng, 130):              # гроздья мидий у бывшей воды
        for _ in range(int(rng.integers(3, 8))):
            a, b = y + int(rng.integers(-4, 5)), x + int(rng.integers(-6, 7))
            if 1 < a < h - 2 and 1 < b < w - 3 and solid[a, b]:
                out[a, b:b + 2] = MUSSEL[1]
                out[a + 1, b:b + 2] = MUSSEL[0]
                out[a, b] = MUSSEL[2]


def _spots(m, rng, every):
    ys, xs = np.nonzero(m)
    for k in rng.integers(0, max(1, len(ys)), len(ys) // every):
        yield int(ys[k]), int(xs[k])


def _silt(out, m, share, rng):
    """Нанесённый ил: пологие языки с рябью, у края плиты просвечивают."""
    h, w = m.shape
    f = noise(rng, h, w, 74) * 0.62 + noise(rng, h, w, 21) * 0.28 + noise(rng, h, w, 6) * 0.10
    lim = np.quantile(f[m], 1 - share)
    s = m & (f > lim)
    t = 1 + (f > lim + 0.06) + (f > lim + 0.15)
    Y, X = np.mgrid[0:h, 0:w]
    rip = (Y + X * 0.3 + noise(rng, h, w, 30) * 40) % 7 < 1
    out[s] = pick(SILT, t)[s]
    out[s & rip & (f > lim + 0.05)] = pick(SILT, t + 1)[s & rip & (f > lim + 0.05)]
    lip = m & ~s & np.roll(s, 1, 0)
    out[lip] *= 0.72
    return s


def _weed(out, m, rng, every):
    """Водоросли и ракушки: лежат, как их оставила вода, по ходу течения к шлюзу."""
    h, w = m.shape
    where = m & (noise(rng, h, w, 60) > 0.42)
    for y, x in _spots(where, rng, every):
        n, c = int(rng.integers(7, 17)), int(rng.integers(1, 3))
        for s in range(int(rng.integers(2, 5))):
            a, b, v = float(y + s * 2), float(x + rng.integers(-3, 4)), rng.random() * 0.5
            for i in range(n):
                q, r = int(a + np.sin(i * 0.7 + s) * 1.3 + i * v * 0.2), int(b - i)
                if 0 < q < h - 1 and 0 < r < w and m[q, r]:
                    out[q, r] = WEED[c + (i % 5 == 0)]
                    if m[q + 1, r]:
                        out[q + 1, r] = WEED[0]
    for y, x in _spots(m, rng, every * 3):
        if y + 2 < h and x + 3 < w:
            out[y, x:x + 2] = SILT[3] * 1.25
            out[y + 1, x:x + 3] = SILT[3]
            out[y + 2, x:x + 2] = SILT[0]


def _hall(out, free, rng):
    """Певческий дом: пол выложен нотным станом, пять латунных линий дугами вокруг хора, на них ноты."""
    h, w = free.shape
    x0, y0, x1, y1 = HALL
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    m = free & (X >= x0 + 16) & (X < x1) & (Y >= y0) & (Y < y1 - 14)
    lay(out, m, FLOOR, 12, 24, 701)
    r = np.hypot(X - SING[0], (Y - SING[1]) * 1.35)
    for group in (150, 262):
        for i in range(5):
            line = m & (np.abs(r - group - i * 13) < 1.0) & (noise(rng, h, w, 14) > 0.24)
            out[line] = BRASS[1]
            out[line & (np.roll(line, 1, 0) == 0)] = BRASS[2]
        for a in np.linspace(0.25, 2.9, 9 if group < 200 else 13):
            q = group + 6.5 * int(rng.integers(0, 9))
            cx, cy = SING[0] + np.cos(a) * q, SING[1] + np.sin(a) * q / 1.35
            note = m & (np.hypot((X - cx) / 5.4, (Y - cy) / 3.8) < 1)
            out[note] = BRASS[2]
            out[note & ~np.roll(note, 1, 0)] = BRASS[3]
            stem = m & (np.abs(X - cx - 4) < 1) & (Y < cy) & (Y > cy - 15)
            out[stem] = BRASS[1]
    steps = m & (np.abs(X - SING[0]) < 128) & (Y < y0 + 46)                            # три ступени, где стоял хор
    for k in range(3):
        s = steps & (np.abs(X - SING[0]) < 128 - k * 12) & (Y < y0 + 46 - k * 14)
        out[s] = WET[2 + (k > 0)]
        out[s & ~np.roll(s, -1, 0)] = WET[0]
        out[s & ~np.roll(s, -3, 0) & np.roll(s, -1, 0)] = WET[4]
    return m


def _square(out, free, rng):
    """Площадь: кольца клиньев вокруг фонтана."""
    h, w = free.shape
    cx, cy, rx, ry = SQUARE
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = (X - cx) / rx, (Y - cy) / ry
    r, a = np.hypot(u, v), np.arctan2(v, u)
    m = free & (r < 1)
    ring = (r * 7).astype(int)
    n = 8 + ring * 7
    part = ((a / (2 * np.pi) + 0.5) * n + ring * 0.37)
    k = part.astype(int) + ring * 97
    tone = np.random.default_rng(5).choice([1, 2, 2, 3], 1200)[k % 1200] + (ring % 3 == 2)
    out[m] = pick(WET, tone)[m]
    seam = m & (((r * 7) % 1 < 0.10) | ((part % 1) * r * rx * 2 * np.pi / n < 1.1))
    out[seam] = WET[0]
    return m


def _breach(out, rng):
    """Пролом в плотине: сюда ударил третий звон. Рваный край, внутри темно, у подножия обломки кладки."""
    h, w = out.shape[:2]
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    n = (noise(rng, h, w, 16) - 0.5) * 34 + (noise(rng, h, w, 6) - 0.5) * 10
    m = (X > DAM - 2) & (np.abs(Y - 452) + n < 34 + (X - DAM) * 0.10)
    rim = nd.binary_dilation(m, iterations=4) & ~m & (X > DAM - 2)
    out[rim] = WALLS[1]
    out[rim & np.roll(m, -1, 0)] = WALLS[4]
    out[m] = pick(pal("17303a", "1f4350", "2b5a66"), (noise(rng, h, w, 14) * 3).astype(int))[m]
    for _ in range(16):
        x, y, a, b = int(rng.integers(DAM - 84, DAM - 6)), int(rng.integers(404, 512)), int(rng.integers(12, 24)), int(rng.integers(8, 13))
        out[y:y + b, x:x + a] = WALLS[2 + int(rng.integers(0, 2))]
        out[y, x:x + a] = WALLS[4]
        out[y + b - 1:y + b + 1, x:x + a] = WALLS[0]


def paint(img, solid, ramps, z, _spec=None):
    h, w = solid.shape
    rng = np.random.default_rng(907)
    out = img.astype(np.float32).copy()
    free = ~solid & ~ramps
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    grassy = out.copy()
    up, mid, low, sea = free & (z > 2.5), free & (z > 1.5) & (z <= 2.5), free & (z > 0.5) & (z <= 1.5), free & (z <= 0.5)
    lost = lay(out, up, DRY, 11, 19, 31, 0.10)
    turf = up & (lost | (noise(rng, h, w, 58) * 0.7 + noise(rng, h, w, 12) * 0.3 > 0.57)) & ~(np.abs(Y - 190) < 26) & ~(np.abs(X - 1100) < 24)
    out[turf] = (grassy * np.array([1.06, 0.93, 0.86], np.float32))[turf]
    out[up & ~turf & np.roll(turf, 1, 0)] *= 0.74
    lost = lay(out, mid, WET, 10, 16, 33, 0.05)
    street = mid & ((np.abs(Y - 540) < 24) | (np.abs(X - 760) < 25) | (np.abs(X - 1560) < 25))
    lay(out, street, WET, 14, 27, 35)
    out[lost & ~street] = SILT[1]
    lay(out, low, DEEP, 16, 34, 37)
    road = low & ((np.abs(Y - 834) < 26) | (np.abs(X - 1560) < 27))
    lay(out, road, WET, 12, 22, 39)
    for x in (1548, 1571):                                                           # рельсы, по которым колокола везли к крану
        rail = (mid | low) & (np.abs(X - x) < 1.5) & (noise(rng, h, w, 18) > 0.16)
        out[rail] = MUSSEL[1]
        out[rail & (X < x - 0.4)] = MUSSEL[2]
    _square(out, mid, rng)
    hall = _hall(out, low, rng)
    out[sea] = pick(SILT, 1 + (noise(rng, h, w, 26) > 0.62))[sea]
    _silt(out, sea, 0.5, rng)
    _silt(out, mid, 0.16, rng)
    _silt(out, low & ~hall, 0.25, rng)
    _silt(out, hall, 0.07, rng)
    _weed(out, mid, rng, 1500)
    _weed(out, low & ~hall, rng, 900)
    _weed(out, sea, rng, 420)
    _face(out, solid, free | ramps, rng, Y > UP + 20)
    _breach(out, rng)
    wet = ramps & (Y > UP + 60)                                                      # на ступенях, бывших под водой, тина
    slime = wet & (noise(rng, h, w, 9) > 0.62)
    out[slime] = (out * 0.6 + WEED[1] * 0.4)[slime]
    return out.clip(0, 255).astype(np.uint8)
