"""Трясина Гнилых топей: где вязко, где топко и как это нарисовано.

mask() отдаёт одну и ту же форму игре (terrain.json) и рисунку: 1 — трясина, 2 — топь, где тонут."""
import numpy as np
from scipy import ndimage as nd

from atlas import bend, dist, hx, noise

MUD = [np.array(hx(c), np.float32) for c in ("272720", "323126", "3d3b2d", "474433")]      # от глубины к краю
SCUM = [np.array(hx(c), np.float32) for c in ("333b24", "46502b", "59633a")]              # ряска: тень, основа, свет
DEEP = [np.array(hx(c), np.float32) for c in ("17181a", "1e2021", "282a28")]
MOSS = [np.array(hx(c), np.float32) for c in ("272d1f", "46502e", "616b3b", "858a52")]    # кочка: тень, бок, верх, блик
BUBBLE = ["..oo..", ".o..l.", "o..l.o", "o....o", ".oooo."]


def _blob(h, w, rows, rng, rough=0.5):
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    f = np.full((h, w), 9.0, np.float32)
    for x, y, rx, ry in rows:
        f = np.minimum(f, np.hypot((X - x) / rx, (Y - y) / ry))
    return f + (noise(rng, h, w, 34) - 0.5) * rough + (noise(rng, h, w, 11) - 0.5) * rough * 0.3


def mask(spec, water, solid):
    h, w = water.shape
    rng = np.random.default_rng(spec["seed"] + 41)
    f = _blob(h, w, spec["mires"], rng)
    wild = noise(rng, h, w, 120) * 0.55 + noise(rng, h, w, 48) * 0.35 + noise(rng, h, w, 15) * 0.10     # жижа стоит почти везде, где низко
    Y, X = np.mgrid[0:h, 0:w]
    inner = np.minimum(np.minimum(X, w - X), np.minimum(Y, h - Y)) > 96 + noise(rng, h, w, 40) * 40
    out = ((f < 1) | (wild > spec["wet"]) & inner).astype(np.uint8)
    for road in spec["roads"]:
        out[dist(h, w, bend(road)) < 21 + noise(rng, h, w, 18) * 9] = 0
    for x, y, rx, ry in spec["dry"]:
        out[_blob(h, w, [(x, y, rx, ry)], rng, 0.3) < 1] = 0
    out[_blob(h, w, spec["deeps"], rng, 0.25) < 1] = 2
    for x, y, rx, ry in spec["islets"]:
        out[_blob(h, w, [(x, y, rx, ry)], rng, 0.2) < 1] = 0
    out[nd.binary_dilation(water, iterations=5) | nd.binary_dilation(solid, iterations=12)] = 0
    for flag, least in ((True, 2600), (False, 1500)):                                       # ни мелких луж, ни сухих крошек
        small, n = nd.label((out > 0) == flag)
        size = np.bincount(small.ravel(), minlength=n + 1)
        out[((size < least) & (np.arange(n + 1) > 0))[small] & ~water & ~solid] = 0 if flag else 1
    for x, y, r in spec["tussocks"]:
        out[max(0, y - r):y + r, max(0, x - r - 4):x + r + 4][_disk(h, w, x, y, r)] = 0
    return out


def _disk(h, w, x, y, r):
    ys = np.arange(max(0, y - r), min(h, y + r))[:, None] - y
    xs = np.arange(max(0, x - r - 4), min(w, x + r + 4))[None] - x
    return np.hypot(xs / (r + 4), ys / r) < 1


def soft(x, lo, hi, steps=6):
    t = ((x - lo) / (hi - lo)).clip(0, 1)
    return np.rint(t * t * (3 - 2 * t) * steps) / steps


def paint(img, spec, water, solid):
    """Жижа темнеет к середине, сверху плёнки ряски, край сходит в траву тонами; кочки выше жижи."""
    m = mask(spec, water, solid)
    h, w = m.shape
    rng = np.random.default_rng(spec["seed"] + 77)
    out = img.astype(np.float32)
    bad, deep = m > 0, m == 2
    murk = np.array([0.62, 0.86, 0.84], np.float32)                                          # чёрная торфяная вода, а не озеро
    lum = out.mean(-1, keepdims=True)
    out[water] = ((out * 0.3 + lum * 0.7) * murk * 0.86)[water]
    shine = water & (noise(rng, h, w, 60) > 0.52)
    ys, xs = np.nonzero(shine)
    for i in rng.integers(0, max(1, len(ys)), len(ys) // 150):                               # отсветы неба на чёрной воде
        y, x, n = ys[i], xs[i], int(rng.integers(4, 12))
        if x + n < w and shine[y, x:x + n].all():
            out[y, x:x + n] = out[y, x:x + n] * 1.35 + 5
    d = nd.distance_transform_edt(bad)
    away = nd.distance_transform_edt(~bad)
    k = d + (noise(rng, h, w, 26) - 0.5) * 18 + (noise(rng, h, w, 7) - 0.5) * 4
    t = np.interp(k, (0, 9, 22, 46), (3, 2, 1, 0))
    t = np.rint(t * 3) / 3
    col = np.stack([np.interp(t, np.arange(4), [c[i] for c in MUD]) for i in range(3)], -1)
    dry = ~bad & ~water & ~solid
    wet = (1 - soft(away + (noise(rng, h, w, 11) - 0.5) * 5, 0.5, 11)) * 0.75                 # мокрая земля вокруг
    out[dry] = (out * (1 - wet[..., None]) + MUD[2] * 0.80 * wet[..., None])[dry]
    out[bad] = col[bad]
    film = noise(rng, h, w, 44) * 0.55 + noise(rng, h, w, 14) * 0.30 + noise(rng, h, w, 5) * 0.15
    share = soft(film, 0.53, 0.66, 4) * soft(d, 2, 9, 3) * 0.85
    share[deep] = 0
    tint = np.where((noise(rng, h, w, 6) > 0.60)[..., None], SCUM[2], SCUM[1])
    out[bad] = (out * (1 - share[..., None]) + tint * share[..., None])[bad]
    green = share > 0.3
    dd = nd.distance_transform_edt(deep)
    t = soft(dd + (noise(rng, h, w, 15) - 0.5) * 8, 0, 18)
    near = np.array(DEEP[2]) * (1 - t[..., None]) + np.array(DEEP[0]) * t[..., None]
    out[deep] = near[deep]
    lace = deep & (np.abs(np.sin(dd * 0.33 + noise(rng, h, w, 30) * 7)) < 0.07) & (noise(rng, h, w, 20) > 0.45)      # медленные круги над топью
    out[lace] = DEEP[2] * 1.25
    streak = bad & ~green & ~deep & (d > 5)                                                  # влажный блеск короткими чертами
    ys, xs = np.nonzero(streak)
    for i in rng.integers(0, max(1, len(ys)), len(ys) // 330):
        y, x, n = ys[i], xs[i], int(rng.integers(3, 9))
        if x + n < w and streak[y, x:x + n].all():
            out[y, x:x + n] = out[y, x:x + n] * 1.22 + 5
    for i in rng.integers(0, max(1, len(ys)), len(ys) // 2600):
        y, x = ys[i], xs[i]
        if y + 5 < h and x + 6 < w and streak[y:y + 5, x:x + 6].all():
            for j, row in enumerate(BUBBLE):
                for c, v in enumerate(row):
                    if v != ".":
                        out[y + j, x + c] = MUD[3] * (1.4 if v == "l" else 1.08)
    for x, y, r in spec["tussocks"]:
        _tussock(out, x, y, r, rng)
    return out.clip(0, 255).astype(np.uint8)


def _tussock(out, x, y, r, rng):
    """Кочка: травяная шапка торчком, края из стеблей, внизу мокрая тень."""
    h, w = out.shape[:2]
    Y, X = np.mgrid[max(0, y - r - 6):min(h, y + r + 6), max(0, x - r - 8):min(w, x + r + 8)]
    part = out[Y[0, 0]:Y[-1, 0] + 1, X[0, 0]:X[0, -1] + 1]
    low = np.hypot((X - x) / (r + 4.0), (Y - y - 3) / (r * 0.78)) + (noise(rng, *Y.shape, 6) - 0.5) * 0.2 < 1
    part[low] = part[low] * 0.5
    body = np.hypot((X - x) / (r + 1.0), (Y - y) / (r * 0.66)) + (noise(rng, *Y.shape, 6) - 0.5) * 0.3 < 1
    part[body] = MOSS[0]
    blades = []
    for _ in range(r * 9):
        a, q = rng.random() * 6.283, rng.random() ** 0.5
        blades.append((y + np.sin(a) * q * r * 0.62, x + np.cos(a) * q * r))
    for gy, gx in sorted(blades):
        gy, gx, tall = int(gy), int(gx), int(rng.integers(4, 8))
        if not (tall < gy < h and 2 < gx < w - 3):
            continue
        lean = int(np.sign(gx - x)) if rng.random() < 0.5 else 0
        tone = 1 + (rng.random() < 0.45)
        for k in range(tall):
            out[gy - k, gx + (lean if k > tall // 2 else 0)] = MOSS[0] if k == 0 else MOSS[tone] * (0.85 + 0.05 * k)
        if rng.random() < 0.35:
            out[gy - tall, gx + lean] = MOSS[3]
