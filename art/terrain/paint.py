"""Рисунок земли по пикселям: ровные тона с чётким рваным краем вместо размытия, травинки, цветы, камешки, трещины.

Зовётся из finish.py, когда уже известно, где трава, голая земля, зола и снег. Общий цвет места берётся с готовой земли."""
import numpy as np
from scipy import ndimage as nd

from atlas import hx, noise

SHADE = np.array([0.90, 0.93, 0.99], np.float32)          # на шаг темнее — чуть холоднее, на шаг светлее — теплее
LIGHT = np.array([1.12, 1.085, 1.0], np.float32)
# рисунки: буква -> множитель цвета места
GRASS = [["l..", "ml.", ".m."], ["l.l", "mlm"], ["..l", ".lm", ".m."], [".l.", "lm.", "m.."], ["l", "m"], ["l..l", "ml.m", ".mm."]]
TUFT = [["..l....", ".ll..l.", ".ml.ll.", "..mlml.", "dmmmmd.", ".ddddd."], [".l...l..", ".ll.ll..", "..mlm.l.", "..mmmll.", ".dmmmmd.", "..dddd.."],
        ["...l...", ".l.ll..", ".lmlm.l", "..mmmml", ".dmmmmd", "..dddd."], [".l..l", "lm.lm", "mmlm.", "dmmmd", ".ddd."]]
STONE = [[".hh.", "hssk", "sskk", ".oo."], [".h.", "hsk", ".oo"], [".hhh..", "hsssk.", "ssskkk", ".ooooo"], ["hs", "oo"]]
PIT = [["dd.", ".dd"], ["d..", ".dd", "...d"], ["dddd", ".ll."], ["..dd", "dd.."], ["d.", "dd", ".l"]]
FLOWER = [["pq", "qp", ".g"], [".p.", "pyq", ".q.", "g.."], ["p.", "q.", "g."], [".p", "pq", "g."]]
PETALS = {"meadow": ("f0e6c8", "e8c04c", "c8d6f0"), "town": ("f0e6c8", "e8c04c"), "lake": ("c8d6f0", "f0e6c8"), "forest": ("b9a6d8",), "grove": ("b48ad8", "7fd0c8"), "swamp": ("c9c08a",), "cross": ("f0d27a", "e6a05a", "f0e6c8"), "tract": ("f0d27a", "e6a05a", "f0e6c8"), "highlands": ("c8d6f0",)}
SHARE = {"l": (1.24, 1.20, 1.08), "m": (1.09, 1.08, 1.02), "d": (0.80, 0.83, 0.90)}
GREY = {"h": (1.38, 1.38, 1.40), "s": (1.14, 1.15, 1.18), "k": (0.86, 0.87, 0.92), "o": (0.66, 0.66, 0.70)}


def mean(img, mask, sigma):
    """Средний цвет своих точек вокруг; где своих рядом нет — средний по всей локации."""
    w = nd.gaussian_filter(mask.astype(np.float32), sigma, truncate=2.5) + 1e-3
    own = img[mask].mean(0) if mask.any() else img.mean((0, 1))
    return np.stack([nd.gaussian_filter(img[..., c] * mask, sigma, truncate=2.5) + own[c] * 1e-3 for c in range(3)], -1) / w[..., None]


def comb(field, rng, tall):
    """Край кустиками: пучки в 3–6 точек шириной подняты на разную высоту, внутри пучка травинки чуть неровные."""
    h, w = field.shape
    rows = h // 9 + 2
    lift = np.zeros((rows, w), np.int32)
    cut = np.cumsum(rng.integers(3, 7, w))
    cut = cut[cut < w]
    clump = np.zeros(w, np.int32)
    clump[cut] = 1
    clump = np.cumsum(clump)
    lift = rng.integers(0, tall + 1, (rows, clump[-1] + 1))[:, clump] + (rng.random((rows, w)) < 0.28)
    Y, X = np.mgrid[0:h, 0:w]
    return field[np.minimum(Y + lift[(Y + clump[None] * 4 % 9) // 9, X], h - 1), X]


def tones(rng, shape, mask, cuts, scale, tall=0):
    """Пятна тонов: номер 0..len(cuts), край чёткий и рваный."""
    n = noise(rng, *shape, scale) * 0.62 + noise(rng, *shape, scale // 3) * 0.26 + noise(rng, *shape, 7) * 0.12
    if tall:
        n = comb(n, rng, tall)
    return np.digitize(n, np.quantile(n[mask][::7], cuts))


def spread(rng, shape, step, chance):
    """Точки по сетке со сдвигом: без куч и без рядов."""
    h, w = shape
    y, x = np.mgrid[6:h - 10:step, 6:w - 12:step]
    y, x = y + rng.integers(0, step, y.shape), x + rng.integers(0, step, x.shape)
    y, x = y.ravel().clip(0, h - 1), x.ravel().clip(0, w - 1)
    keep = rng.random(len(y)) < (chance[y, x] if isinstance(chance, np.ndarray) else chance)
    return y[keep], x[keep]


def stamp(img, ok, rng, points, arts, share, solid=None):
    """Рисунки целиком: если хоть уголок не помещается, рисунка нет."""
    y, x = points
    kind = rng.integers(0, len(arts), len(y))
    h, w = ok.shape
    for i, art in enumerate(arts):
        yy, xx = y[kind == i], x[kind == i]
        fit = np.ones(len(yy), bool)
        for dy, dx in ((0, -1), (0, len(art[0])), (len(art), 0), (len(art), len(art[0]) - 1), (-1, 0)):
            fit &= ok[(yy + dy).clip(0, h - 1), (xx + dx).clip(0, w - 1)]
        yy, xx = yy[fit].clip(0, h - 9), xx[fit].clip(0, w - 9)
        for j, row in enumerate(art):
            for k, ch in enumerate(row):
                if ch == ".":
                    continue
                if solid and ch in solid:
                    img[yy + j, xx + k] = solid[ch]
                else:
                    img[yy + j, xx + k] *= np.array(share[ch], np.float32)


def halves(old, cinder, rng):
    """Пещера: пол и скала вокруг — две разные земли с чёткой границей, по ней видно, где можно ходить."""
    floor = cinder & (nd.gaussian_filter((old[..., 2] > old[..., 0]).astype(np.float32), 3) + (noise(rng, *cinder.shape, 8) - 0.5) * 0.2 > 0.5)
    return [floor, cinder & ~floor]


def rubble(img, old, ash, cinder, rng):
    """Зола, щебень, камень: тона ровные, под верхним краем пятна тень, сверху крошка и трещины."""
    shape = cinder.shape
    base = mean(old, ash, 30)
    t = tones(rng, shape, cinder, (0.22, 0.52, 0.82), 34)
    col = base * np.array([(0.76, 0.77, 0.82), (0.92, 0.92, 0.95), (1.07, 1.07, 1.07), (1.22, 1.21, 1.20)], np.float32)[t]
    img[cinder] = col[cinder]
    drop = cinder & (t < np.roll(t, 1, 0))
    img[drop] *= 0.90
    inner = nd.binary_erosion(cinder, iterations=2)
    stamp(img, inner, rng, spread(rng, shape, 12, 0.34), PIT, {"d": (0.80, 0.80, 0.84), "l": (1.16, 1.15, 1.13)})
    stamp(img, inner, rng, spread(rng, shape, 21, 0.26), STONE, GREY)


def ground(img, rid, lawn, soil, ash, snow, rng):
    """Перерисовывает траву, голую землю, золу и снег на месте."""
    shape = lawn.shape
    every = lawn | soil | ash | snow
    old = img.copy()
    # границы: сглаженная форма и рваный край, у травы — зубчиками
    raw = {k: nd.gaussian_filter(m.astype(np.float32), 2.2) for k, m in (("soil", soil), ("ash", ash), ("snow", snow), ("lawn", lawn))}
    rough = (noise(rng, *shape, 9) - 0.5) * 0.42 + (noise(rng, *shape, 4) - 0.5) * 0.16
    dirt = every & comb(raw["soil"] + rough, rng, 3).__gt__(0.5)
    white = every & ~dirt & (raw["snow"] + rough * 0.8 > 0.5)
    cinder = every & ~dirt & ~white & (comb(raw["ash"] - raw["lawn"] + rough * 2, rng, 2) > 0)
    turf = every & ~dirt & ~white & ~cinder
    if turf.mean() > 0.01:
        base = mean(old, lawn if lawn.any() else turf, 40)
        t = tones(rng, shape, turf, (0.16, 0.46, 0.80), 58, 4)
        col = base * np.array([SHADE * 0.97, (1, 1, 1), (1.055, 1.045, 1.0), LIGHT], np.float32)[t]
        img[turf] = col[turf]
        lush = noise(rng, *shape, 46) * 0.7 + noise(rng, *shape, 18) * 0.3
        inner = nd.binary_erosion(turf, iterations=2)
        stamp(img, inner, rng, spread(rng, shape, 8, ((lush - 0.24) * 1.8).clip(0.10, 0.85)), GRASS, {"l": (1.24, 1.20, 1.06), "m": (0.84, 0.87, 0.93)})
        stamp(img, inner, rng, spread(rng, shape, 13, ((lush - 0.52) * 2.6).clip(0.015, 0.5)), TUFT, SHARE)
        stamp(img, inner, rng, spread(rng, shape, 30, 0.10), STONE, GREY)
        for i, petal in enumerate(PETALS.get(rid, ())):
            bed = ((noise(rng, *shape, 44) - 0.72) * 5).clip(0, 0.42)
            stamp(img, inner, rng, spread(rng, shape, 12, bed), FLOWER, {"g": SHARE["l"]}, {"p": np.array(hx(petal)) * 0.74, "q": np.array(hx(petal)) * 0.56, "y": np.array(hx("c98a3a"))})
    if dirt.any():
        base = mean(old, soil, 14)
        deep = nd.distance_transform_edt(dirt)
        t = tones(rng, shape, dirt, (0.30, 0.74), 26) + (deep > 9) * 1
        col = base * np.array([(0.88, 0.88, 0.92), (0.97, 0.97, 0.98), (1.05, 1.04, 1.02), (1.12, 1.10, 1.05)], np.float32)[t]
        img[dirt] = col[dirt]
        inner = nd.binary_erosion(dirt, iterations=4)
        stamp(img, inner, rng, spread(rng, shape, 11, 0.42), PIT, {"d": (0.86, 0.86, 0.89), "l": (1.10, 1.09, 1.05)})
        stamp(img, inner, rng, spread(rng, shape, 19, 0.30), STONE, GREY)
        rest = every & ~dirt
        under = dirt & (np.roll(rest, 1, 0) | np.roll(rest, 2, 0))        # трава выше тропы: под ней тень
        img[under] *= np.array([0.76, 0.76, 0.82], np.float32)
        lip = rest & (np.roll(dirt, -1, 0) | np.roll(dirt, 1, 1) | np.roll(dirt, -1, 1))
        img[lip] *= np.array([0.80, 0.83, 0.90], np.float32)
        top = rest & np.roll(dirt, 1, 0)
        img[top] *= np.array([1.16, 1.14, 1.04], np.float32)
    for part in halves(old, cinder, rng) if rid == "cave" else [cinder]:
        if part.any():
            rubble(img, old, ash & part if rid == "cave" else ash, part, rng)
    if white.any():
        base = mean(old, snow, 14)
        lit = np.maximum(base, np.array([150, 168, 176], np.float32))
        t = tones(rng, shape, white, (0.4,), 16)
        img[white] = (lit * np.array([(0.94, 0.96, 1.0), (1.06, 1.05, 1.03)], np.float32)[t])[white]
        img[white & ~np.roll(white, -1, 0)] *= np.array([0.78, 0.83, 0.92], np.float32)
        fall = every & ~white & np.roll(white, 1, 0)
        img[fall] *= 0.76
    np.clip(img, 0, 255, out=img)
