"""Последний проход по земле: глубина воды, мягкий берег, живая трава, края троп без обводки.

Вызывается из terrain.py для каждой локации. Меняет только цвета: стены, подъёмы и очертания воды остаются прежними."""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

from atlas import hx, noise

WATER = [hx(c) for c in ("5b877f", "437581", "356479", "2c556e", "274a63", "234159")]   # от берега к глубине
DEPTH = (3, 9, 20, 40, 72)                                                             # где меняется тон
DEPTH_STEP = 2            # единиц маски на пиксель глубины: их читает shaders/water.gdshader
# берег: мокрая земля, основа, свет, обрыв
BANKS = {"sand": ("665d47", "877757", "a3916b", "4a3f33"), "mud": ("3f3a30", "554a3a", "6b5d48", "2e2a26"), "cold": ("4b5357", "666d70", "858b8b", "363c42")}
STYLE = {"forest": "mud", "grove": "mud", "highlands": "cold"}


def blur(img, mask, sigma):
    """Размытие только по своим пикселям: чужой цвет не подмешивается. Заполняет и соседние дыры."""
    w = nd.gaussian_filter(mask.astype(np.float32), sigma)
    out = np.stack([nd.gaussian_filter(img[..., c] * mask, sigma) for c in range(3)], -1)
    return out / np.maximum(w, 1e-4)[..., None], w > 1e-3


def up(m, n):
    """Сдвиг маски вверх (n > 0) или вниз (n < 0)."""
    out = np.zeros_like(m)
    if n > 0:
        out[:-n] = m[n:]
    else:
        out[-n:] = m[:n]
    return out


def blades(rng, shape):
    """Высота травинки в каждом столбце: соседние разные, полосы по высоте не повторяются."""
    h, w = shape
    row = rng.integers(0, 5, (h // 9 + 1, w))
    return np.repeat(row, 9, 0)[:h]


def stamp(img, ok, rng, count, where, glyph):
    """Мелкий рисунок много раз: glyph — [(dx, dy, множитель цвета)]."""
    h, w = ok.shape
    y, x = rng.integers(6, h - 4, count), rng.integers(4, w - 6, count)
    keep = ok[y, x] & (rng.random(count) < where[y, x])
    y, x = y[keep], x[keep]
    for dx, dy, k in glyph:
        yy, xx = y + dy, x + dx
        fit = ok[yy, xx]
        img[yy[fit], xx[fit]] = (img[yy[fit], xx[fit]] * np.array(k, np.float32)).clip(0, 255)


LIGHT, DARK = (1.20, 1.15, 0.98), (0.80, 0.85, 0.90)
GRASS = [[(0, 0, DARK), (0, -1, LIGHT), (2, 0, DARK), (2, -1, LIGHT), (2, -2, LIGHT)],
         [(0, 0, LIGHT), (1, 1, DARK), (2, 0, LIGHT)],
         [(0, 0, DARK), (0, -1, LIGHT), (1, 0, DARK), (-1, -2, LIGHT)],
         [(0, 0, LIGHT), (1, 0, LIGHT), (0, 1, DARK), (1, 1, DARK)]]


def grass(img, g, rng, lush):
    """Вместо сетки точек — крупные пятна тёплого и холодного тона и пучки травинок."""
    h, w = g.shape
    base, _ = blur(img, g, 7)
    own = np.abs(img - base).max(-1) > 17                        # цветы и травинки, нарисованные раньше, остаются
    flat = g & ~own
    img[flat] = (base * 0.86 + img * 0.14)[flat]
    n = noise(rng, h, w, 150) * 0.5 + noise(rng, h, w, 44) * 0.32 + noise(rng, h, w, 12) * 0.12 + noise(rng, h, w, 4) * 0.06
    lo, hi = np.quantile(n[g], (0.03, 0.97))
    step = np.rint(((n - lo) / (hi - lo)).clip(0, 1) * 5) / 5 - 0.5      # шесть тонов с рваными границами
    img[g] = (img * (1 + step[..., None] * np.array([0.30, 0.20, -0.02], np.float32) * lush))[g]
    thick = (noise(rng, h, w, 30) * 0.65 + noise(rng, h, w, 9) * 0.35)
    thick = ((thick - 0.42) * 4).clip(0.06, 1)
    for k, glyph in enumerate(GRASS):
        stamp(img, g, rng, int(h * w / 60 * lush), thick if k < 3 else 1.06 - thick, glyph)


def edges(img, g, d, rng):
    """Трава и голая земля: вместо обводки — редеющая трава, крошки земли и травинки, нависшие над тропой."""
    h, w = g.shape
    turf, close = blur(img, g, 5)
    soil, near = blur(img, d, 5)
    rim = d & (nd.distance_transform_edt(d) < 3)                          # прежняя тёмная кромка
    img[rim] = (soil * 0.97)[rim]
    far = nd.distance_transform_edt(~d)
    halo = g & near & (far < 7)
    fine, mid = noise(rng, h, w, 3), noise(rng, h, w, 11)
    dry = halo & (far < 2 + mid * 6)
    img[dry] = (turf * 0.58 + soil * 0.42)[dry]
    crumbs = halo & (fine > 0.60 + far * 0.035)
    img[crumbs] = (soil * 0.92 + turf * 0.08)[crumbs]
    inside = nd.distance_transform_edt(d)
    tongue = d & close & (inside < 1 + mid * 5) & (fine > 0.56)
    img[tongue] = (turf * 0.80 + soil * 0.20)[tongue]
    tall = blades(rng, g.shape)
    for i in range(1, 5):
        m = up(g, i) & d & (tall >= i)
        img[m] = (turf * (1.16 if i >= 3 else 0.92))[m]


def bank(img, water, free, dry, rng, pal):
    """Берег: выше воды земля обрывается, ниже — полого сходит к воде."""
    h, w = water.shape
    wet, base, lit, cliff = [hx(c) for c in pal]
    out = nd.distance_transform_edt(~water)
    fine, mid = noise(rng, h, w, 3), noise(rng, h, w, 19)
    wide = 2 + mid * 6.5
    turf = img.copy()
    soft = free & (out < wide + 2)
    img[soft & (fine > 0.5)] = (turf * 0.6 + base * 0.4)[soft & (fine > 0.5)]
    m = free & (out < wide)
    img[m] = np.where((noise(rng, h, w, 7) > 0.62)[..., None], lit, base)[m]
    img[m & (fine > 0.80)] = base * 0.82
    img[free & (out < 1.6 + mid * 2.2)] = wet
    tall = blades(rng, water.shape)                                       # трава заходит на песок снизу и сбоку
    lawn = free & (out >= wide)
    for i in range(1, 5):
        t = up(lawn, i) & m & (tall >= i)
        img[t] = (nd.shift(turf, (-i, 0, 0), order=0, mode="nearest") * (1.12 if i > 2 else 0.9))[t]
    drop = np.zeros_like(water)
    for i in range(1, 4):
        drop |= up(~water & dry, -i) & water
    return drop, cliff


def sea(img, water, depth, rng, cold):
    """Вода: у берега светлая, дальше темнеет неровными полосами; рябь короткими штрихами."""
    h, w = water.shape
    k, far = (depth / 9).clip(0, 1), (depth / 45).clip(0, 1)                # у берега кромка ровнее, вдали размыта сильнее
    d = depth + far * (noise(rng, h, w, 58) - 0.5) * 44 + k * ((noise(rng, h, w, 17) - 0.5) * 9 + (noise(rng, h, w, 3) - 0.5) * (4 + far * 16))
    idx = np.searchsorted(DEPTH, d.ravel()).reshape(h, w)
    pal = np.array(WATER) * (np.array([0.94, 0.97, 1.04]) if cold else 1.0)
    img[water] = pal[idx][water]
    weed = water & (depth > 3) & (depth < 24) & (noise(rng, h, w, 13) * 0.6 + noise(rng, h, w, 4) * 0.4 > 0.66)
    img[weed] = (img * np.array([0.84, 0.93, 0.86]))[weed]
    calm = ((noise(rng, h, w, 50) - 0.40) * 3).clip(0.03, 0.8)
    for size, share in ((3, 0.5), (6, 0.3), (9, 0.2)):
        glyph = [(i, 0, (1.20, 1.15, 1.10)) for i in range(size)] + [(i, 1, (0.92, 0.94, 0.96)) for i in range(1, size)]
        pad = water & (depth > 2)
        count = int(h * w / 110 * share)
        y, x = rng.integers(4, h - 4, count), rng.integers(2, w - 12, count)
        keep = pad[y, x] & (rng.random(count) < calm[y, x])
        y, x = y[keep], x[keep]
        for dx, dy, m in glyph:
            fit = pad[y + dy, x + dx]
            img[y[fit] + dy, x[fit] + dx] *= np.array(m, np.float32)


def whole(water):
    """Без точек суши в пару пикселей посреди воды: острова остаются."""
    land = nd.binary_fill_holes(water) & ~water
    return water | (land & ~nd.binary_opening(land, iterations=6))


def classes(img, water, protect):
    """Что где лежит: трава, голая земля."""
    r, g, b = img[..., 0], img[..., 1], img[..., 2]
    free = ~water & ~protect
    soil = free & (r > g * 1.07) & (r > b * 1.22)
    soil = nd.binary_opening(nd.binary_closing(soil, iterations=2), iterations=3) & free
    lawn = free & ~soil & (g > r * 1.03) & (g > b * 1.0)
    lawn = nd.binary_closing(lawn, iterations=1) & free & ~soil
    return lawn, soil


def finish(rid, img, water, protect):
    """img — готовая земля локации, water — маска воды, protect — камень, доски, ступени: их не трогаем."""
    out = img.astype(np.float32).copy()
    rng = np.random.default_rng(sum(map(ord, rid)) * 31)
    style = STYLE.get(rid, "sand")
    water = whole(water)
    lawn, soil = classes(out, water, protect)
    if lawn.mean() > 0.04:
        lush = {"grove": 1.15, "highlands": 0.7, "burnt": 0.6}.get(rid, 1.0)
        grass(out, lawn, rng, lush)
        if soil.any():
            edges(out, lawn, soil, rng)
    if rid == "burnt":                                                   # зола вместо травы: тропа уходит в неё без чёрной линии
        ash = ~water & ~protect & ~soil & (out.max(-1) < 92)
        seam = ash & nd.binary_dilation(soil, iterations=4) & (out.max(-1) < 48)
        ash &= ~seam
        dust, _ = blur(out, ash, 4)
        out[seam] = dust[seam]
        edges(out, ash | seam, soil, rng)
    if water.any():
        depth = nd.distance_transform_edt(water)
        free = ~water & ~protect
        drop, cliff = bank(out, water, free, ~protect, rng, BANKS[style])
        sea(out, water, depth, rng, style == "cold")
        out[drop] = cliff
        lip = up(drop, -2) & water & ~drop
        out[lip] *= 0.74
    return out.clip(0, 255).astype(np.uint8)


def mask(water):
    """Маска воды для игры: 0 — суша, от 140 — вода, дальше глубина. Порог игры (половина) прежний."""
    water = whole(water)
    d = nd.distance_transform_edt(water)
    return np.where(water, 140 + np.minimum(d * DEPTH_STEP, 115), 0).astype(np.uint8)
