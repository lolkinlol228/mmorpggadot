"""Земля Парящих скал: гора ветряных мельниц, расколотая третьим ударом. Острова, их обрывы, тропы, поля, мостовые и подвесные мосты.

Место уходит в игру картинкой sky_height.png: 0 пустота, 40 обрыв, 80 земля. По ней scripts/sky.gd знает, где можно упасть."""
import numpy as np
from scipy import ndimage as nd

from atlas import hx, noise
from sunken import bricks, pal, pick

# имя: центр, полуоси. Остров «dock» не парит: это верхушка горы, что осталась на земле
ISLES = {"dock": (1200, 1112, 262, 112), "mill": (470, 980, 300, 152), "village": (1930, 980, 310, 152), "masons": (400, 520, 246, 126),
         "pasture": (1980, 540, 256, 126), "yard": (1200, 660, 266, 126), "nest": (1200, 250, 336, 168), "tower": (2130, 190, 166, 92)}
NECK = (1200, 1272, 130, 116)
# мосты: x0, y0, x1, y1 по настилу
SPANS = [(690, 1044, 1010, 1076), (1390, 1044, 1700, 1076), (414, 618, 446, 860), (1944, 638, 1976, 860)]
PLAT = (1200, 250, 236, 112)                         # каменный круг ветряной вышки: здесь ставили мачты
PATHS = [[(1200, 1300), (1200, 1150), (1020, 1060)], [(1200, 1150), (1390, 1060)], [(700, 1060), (560, 1040), (430, 1000), (430, 850)], [(560, 1040), (690, 935)],
         [(1700, 1060), (1840, 1050), (1960, 1010), (1960, 850)], [(1840, 1050), (1760, 960)], [(1960, 1010), (2120, 1030)], [(430, 630), (430, 560), (330, 520)],
         [(1960, 650), (1960, 580), (2060, 520)], [(1010, 700), (1120, 680), (1200, 600)], [(1120, 680), (1320, 720)], [(2010, 200), (2130, 214)]]
FIELDS = [(282, 940, 132, 80), (2060, 900, 118, 60)]   # ржаные полосы: центр x, y, ширина, высота

ROCK = pal("2a2632", "433c48", "5f5560", "7d7078", "9c8d8c", "c0b0a4")
EARTH = pal("3a2b2a", "573f36", "725543")
DIRT = pal("6d553f", "8a6e50", "a58763", "bd9f78")
PAVE = pal("565564", "6f6f7c", "878893", "a0a1a5", "babab6")
WOOD = pal("33262a", "55402f", "7a5b3e", "9c7a52", "bd9a6a")
ROPE = pal("54432f", "a98d5e", "d8bf88")
RYE = pal("6d5a2c", "9a7f3a", "c4a44c", "e4cc74")
LUCK = pal("c07a34", "f2b84e", "ffe9a0")


def land(shape):
    """Где стоят и насколько глубок обрыв под каждой точкой нижней кромки."""
    h, w = shape
    rng = np.random.default_rng(431)
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    ripple = (noise(rng, h, w, 52) - 0.5) * 34 + (noise(rng, h, w, 19) - 0.5) * 15 + (noise(rng, h, w, 7) - 0.5) * 5
    top, hang = np.zeros((h, w), bool), np.zeros((h, w), np.float32)
    for name, (cx, cy, rx, ry) in ISLES.items():
        f = (1 - np.hypot((X - cx) / rx, (Y - cy) / ry)) * min(rx, ry) + ripple
        top |= f > 0
        k = 1 - np.abs((X - cx) / (rx * 1.04)) ** 2
        near = np.hypot((X - cx) / rx, (Y - cy) / ry) < 1.5
        hang[near] = (18 + 78 * np.sqrt(k.clip(0, 1)))[near]
    cx, cy, rx, ry = NECK
    top |= (1 - np.hypot((X - cx) / rx, (Y - cy) / ry)) * ry + ripple * 0.6 > 0
    top = nd.binary_opening(top, iterations=5)
    ids, _ = nd.label(top)
    top = np.isin(ids, np.nonzero(np.bincount(ids.ravel()) > 9000)[0][1:]) & top              # без крошек в стороне
    return top, hang + (noise(rng, h, w, 15) - 0.5) * 34 + (noise(rng, h, w, 5) - 0.5) * 12


def spans(shape):
    m = np.zeros(shape, bool)
    for x0, y0, x1, y1 in SPANS:
        m[y0:y1, x0:x1] = True
    return m


def make(g):
    """Рельеф: ходят по островам и мостам, всё остальное пустота или обрыв."""
    g.isle, g.hang = land((g.h, g.w))
    deck = spans((g.h, g.w))
    g.ramps[:] = False
    g.paved |= deck
    g.solid[:] = ~(nd.binary_erosion(g.isle, iterations=5) | deck)


def height(g):
    z = np.zeros((g.h, g.w), np.float32)
    z[_drop(g.isle, g.hang)[0]] = 0.5
    z[g.isle | spans(g.isle.shape)] = 1.0
    g.spec["_isle"] = (g.isle, g.hang)
    return z


def _drop(top, hang):
    """Обрыв под островом: насколько точка ниже кромки, и сама маска скалы."""
    h, w = top.shape
    down, deep = np.zeros((h, w), np.float32), np.zeros((h, w), np.float32)
    for y in range(1, h):
        go = ~top[y]
        down[y] = np.where(go & (top[y - 1] | (down[y - 1] > 0)), down[y - 1] + 1, 0)
        deep[y] = np.where(top[y - 1], hang[y - 1], deep[y - 1])
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    n = noise(np.random.default_rng(12), h, w, 26) * 46 + noise(np.random.default_rng(13), h, w, 8) * 14
    side = np.abs(X - 1200)
    foot = ~top & (Y > 1085) & (side < 205 + (Y - 1085) * 0.72 + n) & ~((down == 0) & (Y < 1150))      # у подъёмника скала уходит вниз, до самой земли
    down = np.where(foot & (down == 0), Y - 1085, down)
    deep = np.where(foot, 260, deep)
    return foot | (down > 0) & (down < deep), down, deep


def _rock(out, top, hang, rng):
    h, w = top.shape
    face, down, deep = _drop(top, hang)
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    k = (down / np.maximum(deep, 1)).clip(0, 1)
    warp = (noise(rng, h, w, 30) - 0.5) * 16 + (noise(rng, h, w, 9) - 0.5) * 5
    # глыбы: вертикальные столбы со сколами, внизу темнее
    col = np.floor((X + warp) / 13).astype(int)
    row = np.floor((down + (np.random.default_rng(3).random(400) * 26)[col % 400] + warp * 0.6) / 19).astype(int)
    r = np.random.default_rng(9).random((64, 64))[row % 64, col % 64]
    u = ((X + warp) / 13) % 1
    tone = 2 + (r > 0.62) - (r < 0.25) + (u < 0.24) - (u > 0.80) - (k > 0.5) - (k > 0.82)
    out[face] = pick(ROCK, tone)[face]
    seam = face & ((col != np.roll(col, 1, 1)) | (row != np.roll(row, 1, 0)))
    out[seam] = pick(ROCK, tone - 1)[seam]
    lit = face & (row != np.roll(row, 1, 0)) & (u < 0.7)
    out[np.roll(lit, 1, 0) & face] = pick(ROCK, tone + 1)[np.roll(lit, 1, 0) & face]
    soil = face & (down < 11 + (noise(rng, h, w, 6) - 0.5) * 9)                           # под дёрном слой земли с корнями
    out[soil] = pick(EARTH, (noise(rng, h, w, 5) * 3).astype(int))[soil]
    vein = np.zeros((h, w), bool)                                                         # жилы удачи: они и держат остров
    ys, xs = np.nonzero(face & (np.abs(k - 0.3) < 0.02) & (Y < 1060))
    for i in rng.integers(0, len(ys), 64):
        twigs = [(float(ys[i]), float(xs[i]), int(rng.integers(16, 44)))]
        while twigs:
            y, x, n = twigs.pop()
            lean = rng.uniform(-0.7, 0.7)
            for j in range(n):
                if j % 6 == 0:
                    lean = rng.uniform(-1.1, 1.1)
                y, x = y + 1, x + lean
                if y >= h or not 1 < x < w - 2 or not face[int(y), int(x)]:
                    break
                vein[int(y), int(x)] = True
                if n > 14 and rng.random() < 0.06:
                    twigs.append((y, x, n // 2))
    out[nd.binary_dilation(vein) & face] = (out * 0.55 + LUCK[0] * 0.45)[nd.binary_dilation(vein) & face]
    out[vein] = LUCK[1]
    out[vein & (noise(rng, h, w, 4) > 0.6)] = LUCK[2]
    edge = face & ~nd.binary_erosion(face | top, iterations=1)
    out[edge] = ROCK[0]
    ys, xs = np.nonzero(face & (down == 2))
    for i in rng.integers(0, len(ys), len(ys) // 9):                                      # корни и плети травы свисают
        n, x = int(rng.integers(6, 24)), int(xs[i])
        for j in range(n):
            y = int(ys[i]) + j
            xx = x + int(np.sin(j * 0.45 + i) * 1.4)
            if y < h and 0 <= xx < w and face[y, xx]:
                out[y, xx] = EARTH[2] if i % 3 else hx("4f7a4c")
    return face


def _path(out, m, d, half, rng):
    h, w = m.shape
    d = d + (noise(rng, h, w, 18) - 0.5) * 8 + (noise(rng, h, w, 6) - 0.5) * 4
    p = m & (d < half)
    out[p] = pick(DIRT, 1 + (noise(rng, h, w, 9) > 0.44).astype(int) + (noise(rng, h, w, 4) > 0.86))[p]
    out[p & (d > half - 2)] = DIRT[0]
    return p


def _field(out, m, x, y, w, h, rng):
    """Рожь на делянке: ряды поперёк ветра, край обложен камнями с этого же поля."""
    H, W = m.shape
    box = np.zeros((H, W), bool)
    box[y - h // 2:y + h // 2, x - w // 2:x + w // 2] = True
    box &= nd.binary_erosion(m, iterations=16)
    out[box] = pick(EARTH, 1 + (noise(rng, H, W, 5) > 0.6))[box]
    for yy in range(y - h // 2 + 6, y + h // 2, 7):
        for xx in range(x - w // 2 + 3, x + w // 2 - 1, 3):
            if yy < H and box[yy, xx] and box[yy - 6, xx] and rng.random() > 0.06:
                n = int(rng.integers(5, 9))
                lean = 1 if (yy // 7) % 2 else 0
                for j in range(n):
                    out[yy - j, min(W - 1, xx + (lean if j > n - 3 else 0))] = RYE[min(3, 1 + (j > 2) + (j > n - 2))]
                out[yy, xx:xx + 2] = RYE[0]
    rim = box & ~nd.binary_erosion(box, iterations=3)
    ids, seam, lit = bricks(H, W, 5, 8, 71)
    out[rim] = pick(PAVE, 1 + ids % 3)[rim]
    out[rim & seam] = PAVE[0]
    return box


def _stone(out, m, seed, ch=11, cw=17):
    h, w = m.shape
    ids, seam, lit = bricks(h, w, ch, cw, seed)
    tone = np.random.default_rng(seed).choice([1, 2, 2, 2, 3], ids.max() + 1)[ids]
    out[m] = pick(PAVE, tone)[m]
    out[m & lit] = pick(PAVE, tone + 1)[m & lit]
    out[m & seam] = PAVE[0]


def _platform(out, m, rng):
    """Круг ветряной вышки: кольца плит, на них высечены стороны света."""
    h, w = m.shape
    cx, cy, rx, ry = PLAT
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = (X - cx) / rx, (Y - cy) / ry
    r, a = np.hypot(u, v), np.arctan2(v, u) / (2 * np.pi) + 0.5
    m = m & (r + (noise(rng, h, w, 12) - 0.5) * 0.05 < 1)
    ring = (r * 8).astype(int)
    n = 6 + ring * 7
    part = a * n + ring * 0.37
    k = part.astype(int) + ring * 97
    tone = np.random.default_rng(5).choice([1, 2, 2, 3], 1400)[k % 1400]
    out[m] = pick(PAVE, tone)[m]
    seam = m & (((r * 8) % 1 < 0.10) | ((part % 1) * r * rx * 2 * np.pi / n < 1.2))
    out[seam] = PAVE[0]
    rose = m & (r > 0.24) & (r < 0.62) & (np.abs(np.sin(2 * np.pi * a * 2)) * r < 0.16 * (0.66 - r) / 0.42)     # роза ветров
    out[rose] = hx("3f5f7c")
    out[rose & np.roll(~rose, 1, 0)] = hx("7fb0c8")
    burn = m & (noise(rng, h, w, 38) * 0.55 + noise(rng, h, w, 13) * 0.3 + noise(rng, h, w, 5) * 0.15 > 0.63)                                               # следы молний
    out[burn] *= 0.72
    for _ in range(9):
        x, y, t = cx + rng.uniform(-0.8, 0.8) * rx, cy + rng.uniform(-0.7, 0.7) * ry, rng.random() * 6.28
        for _ in range(int(rng.integers(20, 46))):
            t += rng.uniform(-0.7, 0.7)
            x, y = x + np.cos(t) * 1.6, y + np.sin(t)
            if m[int(y), int(x)]:
                out[int(y), int(x):int(x) + 2] = hx("2b2a38")


def _bridge(out, x0, y0, x1, y1, rng):
    """Подвесной мост: доски поперёк, два каната по бокам, на концах вбиты столбы."""
    flat = x1 - x0 > y1 - y0
    long = x1 - x0 if flat else y1 - y0
    for i in range(0, long, 7):
        t = int(rng.integers(1, 4))
        cut = int(rng.integers(0, 3))
        a, b = (0 if rng.random() > 0.1 else 3) + cut // 2, 32 - cut
        s = (slice(y0 + a, y0 + b), slice(x0 + i, x0 + min(long, i + 6))) if flat else (slice(y0 + i, y0 + min(long, i + 6)), slice(x0 + a, x0 + b))
        out[s] = WOOD[t]
        if flat:
            out[y0 + a:y0 + b, x0 + i] = WOOD[min(4, t + 1)]
            out[y0 + b - 1:y0 + b + 2, x0 + i:x0 + min(long, i + 6)] = WOOD[0]
            out[y0:y1, x0 + min(long - 1, i + 6)] = WOOD[0]
        else:
            out[y0 + i, x0 + a:x0 + b] = WOOD[min(4, t + 1)]
            out[y0 + min(long - 1, i + 6), x0:x1] = WOOD[0]
        for e in (5, 26):
            out[(y0 + e, x0 + i + 2) if flat else (y0 + i + 2, x0 + e)] = WOOD[0]
    for side in (0, 1):
        for i in range(long):
            sag = int(5 * (1 - (2 * i / long - 1) ** 2))
            if flat:
                y, x = (y0 - 11 + sag if not side else y1 - 6 + sag), x0 + i
                out[y:y + 2, x] = ROPE[1 + (i % 4 == 0)]
                out[y + 2, x] = ROPE[0]
                if i % 28 == 14:
                    out[y + 2:(y0 + 2 if not side else y1), x] = ROPE[0]
            else:
                y, x = y0 + i, (x0 - 2 if not side else x1)
                out[y, x:x + 2] = ROPE[1 + (i % 4 == 0)]


def paint(img, solid, ramps, z, spec):
    top, hang = spec.pop("_isle")
    h, w = top.shape
    rng = np.random.default_rng(433)
    out = img.astype(np.float32).copy()
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    dry = (noise(rng, h, w, 64) * 0.7 + noise(rng, h, w, 14) * 0.3)[..., None]             # на ветру трава выгорает и ложится
    out = out * np.where(dry > 0.56, np.array([1.24, 1.08, 0.86], np.float32), 1.0)
    comb = top & ((X + Y * 2 + noise(rng, h, w, 26) * 60) % 23 < 2) & (noise(rng, h, w, 11) > 0.55)
    out[comb] *= 1.16
    bald = top & (noise(rng, h, w, 40) * 0.7 + noise(rng, h, w, 9) * 0.3 > 0.69)           # лысины: голый камень
    ids, seam, lit = bricks(h, w, 15, 21, 77, 0.9)
    out[bald] = pick(ROCK, 3 + ids % 2)[bald]
    out[bald & (noise(rng, h, w, 5) > 0.74)] = ROCK[2]
    out[bald & ~np.roll(bald, 1, 0)] = ROCK[5]
    out[top & ~bald & np.roll(bald, 1, 0)] *= 0.7
    from atlas import bend, dist
    d = np.minimum.reduce([dist(h, w, bend(p, 2)) for p in PATHS])
    way = _path(out, top, d, 13, rng)
    mason = top & (np.hypot((X - 330) / 120, (Y - 508) / 62) + (noise(rng, h, w, 14) - 0.5) * 0.3 < 1)
    yard = top & (np.hypot((X - 1200) / 170, (Y - 664) / 74) + (noise(rng, h, w, 14) - 0.5) * 0.25 < 1)
    home = top & (np.hypot((X - 2130) / 92, (Y - 206) / 44) + (noise(rng, h, w, 14) - 0.5) * 0.3 < 1)
    _stone(out, mason | home, 81, 12, 20)
    for y in range(0, h, 9):                                                               # мачтовый двор застелен досками: на них кроят паруса
        s = yard[y:y + 9]
        c = np.random.default_rng(y).integers(1, 4, w // 46 + 2)[(np.arange(w) + y * 13) // 46 % (w // 46 + 2)]
        out[y:y + 9][s] = pick(WOOD, np.broadcast_to(c, s.shape))[s]
        out[y:y + 1][yard[y:y + 1]] = WOOD[0]
        out[y + 1:y + 2][yard[y + 1:y + 2]] = pick(WOOD, np.broadcast_to(c + 1, (1, w)))[yard[y + 1:y + 2]]
    out[yard & ((X + (Y // 9) * 13 % 46) % 46 < 1)] = WOOD[0]
    for m in (mason | home, yard):
        out[top & ~m & np.roll(m, 2, 0)] *= 0.66
    _platform(out, top, rng)
    for f in FIELDS:
        _field(out, top, *f, rng)
    face = _rock(out, top, hang, rng)
    lip = top & ~nd.binary_erosion(top, iterations=5)                                      # край дёрна светлый, с зазубринами
    out[lip] *= 1.10
    out[top & ~nd.binary_erosion(top, iterations=1)] *= 0.55
    hangs = face & np.roll(top, int(3), 0) & (noise(rng, h, w, 4) > 0.42)
    out[hangs] = np.roll(out, 5, 0)[hangs] * 0.86
    void = ~(top | face)
    out[void] = hx("5f86ae")
    for s in SPANS:
        _bridge(out, *s, rng)
    return out.clip(0, 255).astype(np.uint8)
