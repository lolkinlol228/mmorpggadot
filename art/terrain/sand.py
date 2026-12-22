"""Земля Стеклянных песков: барханы, рябь, наезженная дорога, листы сплавленного стекла и крутые дюны по краю.

glass() отдаёт одну и ту же форму игре (sands_glass.png, отражения в scripts/sands_glass.gd) и рисунку."""
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree

from atlas import bend, dist, hx, noise

SAND = [np.array(hx(c), np.float32) for c in ("94734d", "ab8755", "ba955f", "c7a56b", "d6b97e")]      # тень, скат, ровное, свет, гребень
TRACK = [np.array(hx(c), np.float32) for c in ("6f5640", "846849", "957753")]
GLASS = [np.array(hx(c), np.float32) for c in ("4a6f66", "6d9684", "86ad95", "a2c4a6", "c6dcb8", "f2f8dc")]
BURN = [np.array(hx(c), np.float32) for c in ("5a4234", "7a5a40")]                                      # спёкшаяся кромка вокруг стекла


def _field(h, w, rows, rng, rough=0.42):
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    f = np.full((h, w), 9.0, np.float32)
    for x, y, rx, ry in rows:
        f = np.minimum(f, np.hypot((X - x) / rx, (Y - y) / ry))
    return f + (noise(rng, h, w, 46) - 0.5) * rough + (noise(rng, h, w, 15) - 0.5) * rough * 0.4


def dunes(spec, h, w):
    """Крутые дюны по краю: рыхлый песок, наверх не подняться. Проходы оставлены там, где дорога."""
    rng = np.random.default_rng(spec["seed"] + 3)
    Y, X = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(X, w - 1 - X), np.minimum(Y, h - 1 - Y))
    out = edge < 34 + (noise(rng, h, w, 90) - 0.3) * 46 + (noise(rng, h, w, 24) - 0.5) * 10
    for road in spec["roads"][:1]:
        out &= dist(h, w, road) > 46 + noise(rng, h, w, 30) * 10
    return out


def plates(h, w, seed, cell=34):
    """Стекло лопается прямыми трещинами: номер плиты и расстояние до шва."""
    rng = np.random.default_rng(seed)
    gh, gw = int(h / (cell * 0.72)) + 3, w // cell + 3
    py, px = np.mgrid[0:gh, 0:gw].astype(np.float32)
    px, py = (px - 0.5 + rng.random((gh, gw)) * 0.95) * cell, (py - 0.5 + rng.random((gh, gw)) * 0.95) * cell * 0.72
    tree = cKDTree(np.stack([px.ravel(), py.ravel() / 0.72], 1))
    Y, X = np.mgrid[0:h, 0:w]
    d, i = tree.query(np.stack([X.ravel(), Y.ravel() / 0.72], 1), k=2)
    return i[:, 0].reshape(h, w), (d[:, 1] - d[:, 0]).reshape(h, w)


def glass(spec, blocked):
    h, w = blocked.shape
    rng = np.random.default_rng(spec["seed"] + 19)
    pid, _ = plates(h, w, spec["seed"] + 23)
    f = _field(h, w, spec["sheets"], rng, 0.2)
    share = np.bincount(pid.ravel(), f.ravel()) / np.maximum(1, np.bincount(pid.ravel()))
    m = share[pid] < 0.97                                                            # целыми плитами: край ломаный, а не как у лужи
    for road in spec["roads"][:2]:
        m &= dist(h, w, bend(road)) > 27
    m &= ~nd.binary_dilation(blocked, iterations=5)
    m = nd.binary_opening(m, iterations=4)
    ids, n = nd.label(m)
    size = np.bincount(ids.ravel(), minlength=n + 1)
    return m & (size[ids] > 900)


def _steps(x, cuts):
    return np.digitize(x, cuts)


def _ramp(pal, t):
    return np.array(pal, np.float32)[t.clip(0, len(pal) - 1)]


def paint(img, spec, protect, slabs):
    h, w = protect.shape
    rng = np.random.default_rng(spec["seed"] + 77)
    ring = dunes(spec, h, w)
    out = img.astype(np.float32).copy()
    free = ~protect | ring
    # барханы: свет слева сверху, склон от света темнее
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = X * 0.94 + Y * 0.34, Y * 0.94 - X * 0.34                                  # ветер дует с северо-запада: гряды тянутся поперёк
    wave = v / 118 + (noise(rng, h, w, 210) - 0.5) * 2.4 + (noise(rng, h, w, 74) - 0.5) * 0.7 + (noise(rng, h, w, 19) - 0.5) * 0.08
    f = wave % 1.0                                                                  # гребень на 0: пологий светлый скат, за гребнем короткая тень
    fade = noise(rng, h, w, 130) + (noise(rng, h, w, 16) - 0.5) * 0.10
    t = np.full((h, w), 2)
    k = ((fade - 0.36) * 3.2).clip(0, 1)                                              # гряда сходит на нет, а не обрывается
    t[f > 1 - 0.34 * k] = 3
    t[f > 1 - 0.09 * (k - 0.25).clip(0)] = 4
    t[f < 0.12 * k] = 1
    t[f < 0.05 * (k - 0.45).clip(0)] = 0
    # рябь ветра: тонкие волнистые гребешки пятнами, поперёк ветра
    phase = (Y + X * 0.22 + (noise(rng, h, w, 40) - 0.5) * 44 + (noise(rng, h, w, 13) - 0.5) * 7) % 8
    where = noise(rng, h, w, 70) * 0.7 + noise(rng, h, w, 18) * 0.3
    broken = noise(rng, h, w, 7) > 0.34
    col = _ramp(SAND, t)
    rip = (where > 0.42) & broken
    col[rip & (phase < 1)] = _ramp(SAND, t + 1)[rip & (phase < 1)]
    low = rip & (phase >= 1) & (phase < 2.0)
    col[low] = (_ramp(SAND, t) * 0.5 + _ramp(SAND, t - 1) * 0.5)[low]
    out[free] = col[free]
    grain = rng.random((h, w))
    out[free & (grain > 0.9965)] = SAND[4]
    out[free & (grain < 0.0030)] = SAND[1] * 0.92
    _roads(out, spec, free & ~ring, rng)
    sheet = glass(spec, protect)
    _yards(out, spec, free & ~ring, rng)
    _sheets(out, sheet, free & ~ring, rng, spec["seed"] + 23)
    _strata(out, slabs & ~ring, free, rng)
    _ring(out, ring, t, rng)
    # под скалами и постройками тень остаётся от рельефа: берём её с исходника
    foot = nd.binary_dilation(slabs & ~ring, iterations=7) & free & ~slabs
    shade = np.roll(slabs & ~ring, (5, 3), (0, 1)) & foot
    out[shade] *= 0.80
    return out.clip(0, 255).astype(np.uint8), sheet


def _roads(out, spec, free, rng):
    h, w = free.shape
    rag = (noise(rng, h, w, 16) - 0.5) * 9 + (noise(rng, h, w, 5) - 0.5) * 4
    blown = noise(rng, h, w, 60) * 0.7 + noise(rng, h, w, 14) * 0.3                 # где ветер занёс колею песком
    for i, road in enumerate(spec["roads"]):
        wide = 19 if i == 0 else 12
        d = dist(h, w, bend(road))
        m = free & (d + rag < wide) & (blown < (0.70 if i == 0 else 0.62))
        tone = _steps(noise(rng, h, w, 20), (0.36, 0.7))
        out[m] = _ramp(TRACK, tone)[m]
        lip = m & ~np.roll(m, 1, 0)
        out[lip] = TRACK[0] * 0.92
        sill = free & ~m & np.roll(m, 1, 0)
        out[sill] = SAND[3]
        for side in (0.42,):
            rut = m & (np.abs(d - wide * side) < 1.0) & (noise(rng, h, w, 11) > 0.30)
            out[rut] = TRACK[0] * 0.9
            glow = m & np.roll(rut, 1, 0) & ~rut
            out[glow] = TRACK[2] * 1.06
        ys, xs = np.nonzero(m)
        for k in rng.integers(0, max(1, len(ys)), len(ys) // 260):                    # следы копыт и камешки
            y, x = ys[k], xs[k]
            if y + 2 < h and x + 3 < w and m[y:y + 2, x:x + 3].all():
                out[y, x:x + 2] = TRACK[0] * 0.86
                out[y + 1, x:x + 2] = TRACK[2]


def _yards(out, spec, free, rng):
    """Утоптанные дворы: где люди жили и работали, песок сбит в твёрдую корку."""
    h, w = free.shape
    m = free & (_field(h, w, spec["yards"], rng, 0.3) < 1)
    pal = [TRACK[1], TRACK[2], TRACK[2] * 1.12]
    out[m] = _ramp(pal, _steps(noise(rng, h, w, 34) * 0.8 + noise(rng, h, w, 9) * 0.2, (0.34, 0.66)))[m]
    out[m & ~np.roll(m, 1, 0)] = TRACK[0]
    out[free & ~m & np.roll(m, 1, 0)] = SAND[3]
    ys, xs = np.nonzero(m)
    for k in rng.integers(0, max(1, len(ys)), len(ys) // 240):
        y, x = ys[k], xs[k]
        if y + 2 < h and x + 3 < w:
            out[y, x:x + 2], out[y + 1, x:x + 2] = TRACK[2] * 1.2, TRACK[0]


def _sheets(out, m, free, rng, seed):
    """Лист стекла: у края тёплая спёкшаяся корка, внутри глубина, длинные отсветы неба, трещины и наносы песка."""
    if not m.any():
        return
    h, w = m.shape
    away = nd.distance_transform_edt(~m)
    crust = free & ~m & (away + (noise(rng, h, w, 9) - 0.5) * 5 < 5)
    out[crust] = BURN[1]
    out[crust & (away < 2.4)] = BURN[0]
    d = nd.distance_transform_edt(m)
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    pid, seam = plates(h, w, seed)
    tone = np.random.default_rng(seed + 1).choice([1, 1, 2, 2, 2, 3], pid.max() + 1)[pid]
    tilt = np.random.default_rng(seed + 2).integers(0, 97, pid.max() + 1)[pid]        # каждая плита чуть наклонена и ловит небо по-своему
    out[m] = _ramp(GLASS, tone)[m]
    q = (X * 0.86 - Y + tilt) % 97
    lit = m & (((q < 15) | (q > 21) & (q < 24)) & (noise(rng, h, w, 50) > 0.36))
    out[lit] = _ramp(GLASS, tone + 1)[lit]
    line = m & (seam < 1.5) & (noise(rng, h, w, 26) > 0.30)
    out[line] = GLASS[0]
    out[m & ~line & np.roll(line, 1, 0)] = GLASS[4]
    top = m & ~(np.roll(m, 1, 0) & np.roll(m, 2, 0))                                  # лист толстый: сверху его закрывает песок, снизу виден светлый скол
    out[top] = GLASS[0] * 0.86
    foot = m & ~(np.roll(m, -1, 0) & np.roll(m, -2, 0) & np.roll(m, -3, 0))
    out[foot] = GLASS[4]
    out[m & ~np.roll(m, -1, 0)] = GLASS[0] * 0.8
    side = m & ~foot & (~np.roll(m, 1, 1) | ~np.roll(m, -1, 1))
    out[side] = GLASS[3]
    drift = m & (noise(rng, h, w, 34) * 0.65 + noise(rng, h, w, 8) * 0.35 + (d < 14) * (14 - d) / 60 > 0.76)
    out[drift] = SAND[2]
    out[drift & ~np.roll(drift, 1, 0)] = SAND[3]
    out[m & ~drift & np.roll(drift, 1, 0)] = GLASS[0]
    ys, xs = np.nonzero(m & ~drift & (d > 5))
    for k in rng.integers(0, max(1, len(ys)), len(ys) // 1500):                       # искры
        y, x = ys[k], xs[k]
        out[y, x] = GLASS[5]
        if k % 3 == 0:
            out[y - 1:y + 2, x] = GLASS[4]
            out[y, x - 1:x + 2] = GLASS[4]
            out[y, x] = GLASS[5]


def _strata(out, solid, free, rng):
    """Срез застывшей дюны: пласты песка с тонкими прожилками стекла, сверху светлая кромка, снизу тень."""
    if not solid.any():
        return
    h, w = solid.shape
    down = np.zeros((h, w), np.int32)
    for y in range(1, h):
        down[y] = np.where(solid[y], down[y - 1] + 1, 0)
    up = np.zeros((h, w), np.int32)
    for y in range(h - 2, -1, -1):
        up[y] = np.where(solid[y], up[y + 1] + 1, 0)
    Y, X = np.mgrid[0:h, 0:w]
    z = down + (noise(rng, h, w, 60) - 0.5) * 9 + (noise(rng, h, w, 14) - 0.5) * 2.5
    band = (z // 7).astype(int)
    pal = [np.array(hx(c), np.float32) for c in ("4a3a30", "77593f", "957049", "b08b58", "cdaa6e", "e8d096")]
    tone = np.array([3, 2, 3, 1, 2, 3, 2, 1, 2])[band % 9]
    joint = ((X + band * 13 + (noise(rng, h, w, 22) - 0.5) * 7) % 29 < 1) & (z % 7 > 1)
    col = _ramp(pal, tone)
    col[(z % 7) < 1] = _ramp(pal, tone - 1)[(z % 7) < 1]
    lip = ((z % 7) >= 1) & ((z % 7) < 2)
    col[lip] = _ramp(pal, tone + 1)[lip]
    col[joint] = _ramp(pal, tone - 1)[joint]
    vein = (band % 9 == 4) & (noise(rng, h, w, 30) > 0.42)
    col[vein] = GLASS[2]
    col[vein & ((z % 7) < 2)] = GLASS[4]
    out[solid] = col[solid]
    cap = solid & (down <= 5)
    out[cap] = pal[4]
    out[solid & (down <= 2)] = pal[5]
    out[solid & (down == 6)] = pal[1]
    out[solid & (up <= 5)] *= 0.80
    edge = solid & ~nd.binary_erosion(solid)
    out[edge & (up <= 1)] = pal[0]
    out[edge & (down > 3) & (up > 1)] = pal[1]


def _ring(out, ring, t, rng):
    """Крутая дюна: острый светлый гребень и тёмный осыпной скат к проходу."""
    h, w = ring.shape
    d = nd.distance_transform_edt(ring)
    k = d + (noise(rng, h, w, 24) - 0.5) * 9
    col = _ramp(SAND, np.where(k < 11, 0, np.where(k < 20, 1, t)))
    out[ring] = col[ring]
    crest = ring & (np.abs(k - 21) < 1.4)
    out[crest] = SAND[4]
    slide = ring & (k < 18) & ((np.mgrid[0:h, 0:w][1] + (noise(rng, h, w, 12) - 0.5) * 16) % 11 < 1) & (noise(rng, h, w, 9) > 0.45)
    out[slide] = SAND[1] * 1.04
    out[ring & (d < 1.5)] = SAND[0] * 0.80
    foot = ~ring & np.roll(ring, 4, 0)
    out[foot] *= 0.88
