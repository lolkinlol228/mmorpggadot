"""Обитатели Стеклянных песков: скорпион, стеклянный двойник и Зеркальный. Лепка одним телом (sculpt.py), смотрят влево.

    python art/foes/glass.py      # пишет листы в assets/custom/actors
"""
import math

import numpy as np

from bandit import OUT, Man, fall, mix
from bog import pen
from kit import NEW, sheet
from sculpt import Body, hexes, noise
from toad import boss_rows

MATS = {
    "amber": hexes("f2c27a d29246 a5662f 754327 4e2c22 24140f"),
    "belly": hexes("ffe2ac e4b274 b98450 865a3a 5a3a2a 2a1a14"),
    "leg": hexes("c98a4a a0642f 774526 54301f 3a211a 1c110e"),
    "sand": hexes("f6dfae e6c68e cfa871 ac845a 86634a 5a4034"),
    "ga": hexes("e9fff4 a9ead2 66bfae 3b8b8a 27626c 123340"),
    "gb": hexes("c4f7e2 7ed0bc 489f99 2f7379 21505c 10303c"),
    "gc": hexes("9fe4d2 5bb0a6 3a8288 2a5f6b 1d424f 0e2a35"),
    "ice": hexes("ffffff dffcf4 a6e6dc 66b4b8 3f8290 174350"),
    "frame": hexes("ffe3a0 d9a254 a06d3c 70472f 4a2f29 1f1417")}
DIM = {"gb": 0.13, "gc": 0.27}
WHITE, INK = (255, 255, 250), (14, 30, 40)
SKEW = np.array([[0.62, 0.71, 0.33], [-0.55, 0.62, 0.56], [0.2, -0.4, 0.89]])


def facets(size=5.0):
    """Стекло не гладкое: тело разбито на грани, у каждой свой цвет. Грани привязаны к месту на части и едут с ней."""
    def tint(name, q, n, w):
        name = name.copy()
        name[name == "skin"] = "ga"
        c = np.floor(q @ SKEW.T / size + 0.37).astype(int)
        kind = (c[..., 0] * 5 + c[..., 1] * 3 + c[..., 2] * 7) % 4
        for m, k in (("ga", 0), ("gb", 1), ("gc", 2), ("gb", 3)):
            name[(np.isin(name, ("ga",))) & (kind == k)] = m if m != "ga" else "g0"
        name[name == "g0"] = "ga"
        return name
    return tint


# ---------- скорпион, 60 на 44: янтарный панцирь, прозрачное стеклянное жало
SW, SH = 60, 44


def scorpion(d, p):
    row, c, h, w = p["row"], p["coil"], p["hit"], p["walk"]
    b = Body(SW, SH, 39, 32, yaw=30, pitch=20)
    b.base = 3
    fall(b, p)
    low = 2.5 * c if row == 1 else 0
    x0 = (-5 * h + 3 * c if row == 0 else -2 * h if row == 1 else 0) + 3 * p["hurt"]
    y0 = 0.5 * p["breath"] - low
    at = lambda x, y, z: (x + x0, y + y0, z)
    b.ell(at(-6, 6.6, 0), (7.4, 3.9, 6.6), "amber", 1.4)
    for n in range(4):                                                      # кольца брюшка
        b.ell(at(1 + n * 4.0, 6.8 - n * 0.1, 0), (3.4, 4.2 - n * 0.4, 6.8 - n * 1.0), "amber", 0.9)
    b.ell(at(-1, 4.2, 0), (11, 2.4, 5.4), "belly", 1.2)
    # хвост: шесть бусин дугой, на конце пузырь и жало
    rest = [(16.5, 7, 0), (21, 11, 0), (22.5, 17, 0), (20, 22.6, 0), (14.5, 25.6, 0), (8.5, 25.4, 0)]
    back = [(16, 7, 0), (20.5, 11, 0), (24, 16, 0), (25, 22, 0), (22, 26.8, 0), (16.5, 28.2, 0)]
    jab = [(14, 9, 0), (14, 15, 0), (10, 20.5, 0), (3, 22.6, 0), (-5, 21, 0), (-12.5, 17, 0)]
    tail = [mix(mix(a, e, c), f, h) for a, e, f in zip(rest, back, jab)] if row == 1 else [mix(a, e, 0.5 * max(c, h)) for a, e in zip(rest, back)]
    sway = math.sin(p["i"] * 0.8) * 0.5
    for n, q in enumerate(tail):
        b.ell(at(q[0], q[1] + sway * n * 0.3, q[2]), (3.4 - n * 0.16, 3.2 - n * 0.14, 3.2 - n * 0.16), "amber", 1.0)
    e, f = tail[-1], tail[-2]
    k = math.atan2(e[1] - f[1], e[0] - f[0]) + 0.35
    u = (math.cos(k), math.sin(k), 0)
    e = (e[0], e[1] + sway * 1.5, 0)
    b.ell(at(e[0] + u[0] * 4.4, e[1] + u[1] * 4.4, 0), (3.9, 3.7, 3.7), "ice", 0.5)
    v = (math.cos(k + 0.85), math.sin(k + 0.85), 0)
    s = (e[0] + u[0] * 6.4, e[1] + u[1] * 6.4, 0)
    b.limb([at(*s), at(s[0] + v[0] * 6.6, s[1] + v[1] * 6.6, 0)], [1.9, 0.35], "ice", 0.8)
    # восемь лап
    for side in (-1, 1):
        for n in range(4):
            ph = 0 if w is None else (w + n * 0.27 + (side > 0) * 0.5) * math.tau
            step = 0 if w is None else -math.cos(ph) * 2.6
            up = 0 if w is None else max(0, math.sin(ph)) * 2.6
            x = -6.5 + n * 4.3
            foot = x - 4 + n * 3.4 + step
            b.limb([at(x, 5.6, side * 5), at((x + foot) / 2 + 0.6, 9.0 + up * 0.6, side * 10.4), (foot + x0 * 0.3, 0.6 + up, side * 14.0)], [1.5, 1.25, 0.6], "leg", 0.7)
    # клешни
    for side in (-1, 1):
        reach = (h * 7 - c * 4) if row == 0 else 0
        lift = (3 * c + 2 * h) if row == 0 else 1.5 * c
        el = (-12.5 - reach * 0.4, 7.4 + lift, side * 10.6)
        pa = (-18.5 - reach, 6.6 + lift, side * (8.8 - 3.4 * h * (row == 0)))
        b.limb([at(-9, 6, side * 5), at(*el), at(*pa)], [2.0, 1.9, 2.0], "amber", 1.0)
        b.ell(at(pa[0] - 1.6, pa[1] + 0.2, pa[2]), (4.4, 3.4, 3.3), "amber", 1.0)
        gap = 1.9 + 1.7 * c - 1.7 * h
        for t in (-1, 1):
            b.limb([at(pa[0] - 4.2, pa[1] + t * 1.3, pa[2]), at(pa[0] - 7.4, pa[1] + t * gap, pa[2]), at(pa[0] - 9.6, pa[1] + t * gap * 0.35, pa[2])], [1.7, 1.4, 0.5], "belly" if t < 0 else "amber", 0.6)
    dive = max(c, h) if row == 2 else 0
    b.lift = -27 * dive
    d.a[:] = b.shade(MATS, lambda name, q, n, wd: stripe(name, q))
    put = pen(d, b)
    if p["fall"] < 0.4 and not p["blink"]:                                   # две пары глаз-бусин
        for z in (-1.7, 1.7):
            x, y, _ = b.spot(at(-11.2, 9.0, z))
            put(INK, (x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1))
            put(WHITE, (x, y))
    if dive > 0.05:                                                          # уходит в песок: ниже земли тела нет, вокруг бурун
        d.a[38:] = 0
        rnd = np.random.default_rng(int(p["i"]) + 3)
        for x in range(8, 54):
            s = math.sin((x - 8) / 46 * math.pi)
            top = 38 - s * (3 + 3 * math.sin(dive * math.pi)) - rnd.integers(0, 2)
            for y in range(int(top), 41 if 11 < x < 51 else 40):
                put(MATS["sand"][0 if y < top + 1 else 1 if (x + y * 3) % 7 else 2], (x, y))
            put(MATS["sand"][4], (x, 41 if 11 < x < 51 else 40))
            if rnd.random() < 0.28 * dive:
                put(MATS["sand"][1], (x, top - rnd.integers(2, 9)))


def stripe(name, q):
    """По краю каждого кольца тёмный шов."""
    name = name.copy()
    name[(name == "amber") & (q[..., 0] > 2.3) & (np.abs(q[..., 2]) < 5.4)] = "leg"
    return name


# ---------- стеклянный двойник, 48 на 48: силуэт героя, гладкая грань вместо лица
def double(d, p):
    row, c, h, w = p["row"], p["coil"], p["hit"], p["walk"]
    b = Body(48, 48, 45, 25, yaw=42, pitch=15)
    b.base = 2
    m = Man(b, p)
    fall(b, p)
    m.legs("ga", "ga", 3.8)
    b.ell(m.at(0.4, 12.6, 0), (5.8, 4.2, 6.6), "ga", 1.2)
    b.ell(m.at(0, 19.4, 0), (6.2, 7.0, 7.8), "ga", 1.6)
    b.ell(m.at(0, 24.6, 0), (5.6, 2.8, 6.4), "ga", 1.0)
    b.ell(m.at(-0.6, 31, 0), (6.7, 7.0, 6.7), "ga", 0.6)
    for x, y, z in ((3.5, 37.5, -3), (5.8, 35.5, 2), (1, 38.6, 2.4), (-3.2, 37.6, 1)):    # пряди - острые сколы
        b.limb([m.at(x * 0.6, y - 4, z), m.at(x * 1.5 + 0.6, y + 2.2, z * 1.3)], [3.2, 0.5], "ga", 0.7)
    swing = m.dx[1] * 0.5
    hand, tip = (-8 + swing, 14.5, 9.6), (-25 + swing, 11.0, 8.0)
    if row in (0, 2):
        k = 1.0 if row == 0 else 0.4
        hand, tip = mix(mix(hand, (4, 30, 8), c * k), (-14, 16, 4), h * k), mix(mix(tip, (13, 40, 6), c * k), (-28, 12, 2), h * k)
    guard = max(c, h) if row == 1 else 0                                     # выставляет ладони: отбить снаряд
    hand, tip = mix(hand, (-9, 21, 7), guard), mix(tip, (-9.5, 35, 5), guard)
    m.arm(1, mix((1, 17, 9.8), (3, 25, 9.6), max(c, h * 0.4) if row == 0 else guard * 0.4), hand, "ga")
    m.arm(-1, (3, 17, -9.6), mix((-3 - swing, 13.5, -9.6), (-10, 23, -5), guard), "ga")
    b.ell(m.at(*hand), (2.5, 2.5, 2.5), "ga", 0.6)
    b.limb([m.at(*mix(hand, tip, -0.12)), m.at(*mix(hand, tip, 0.3)), m.at(*tip)], [1.1, 1.8, 0.5], "ice", 0.3)
    burst = max(c, h) if row == 2 else 0
    d.a[:] = b.shade(MATS, facets(5.4), DIM, (0.96, 0.78, 0.58, 0.36))
    put = pen(d, b)
    u, v, _ = b.spot(m.at(-6.6, 32, 0.4))                                    # блик на пустом лице
    put(WHITE, (u - 2, v - 2), (u - 1, v - 3), (u - 2, v - 1), (u - 1, v - 2), (u, v - 3), (u + 1, v - 4))
    put(MATS["ice"][2], (u + 2, v + 3), (u + 3, v + 2), (u + 1, v + 4))
    if burst > 0.05:
        scatter(d.a, burst, 24, 24, 5.5 + 5 * h)


def scatter(a, k, cx, cy, far):
    """Тело расходится по граням: каждый осколок сдвинут от середины."""
    src = a.copy()
    a[:] = 0
    hh, ww = a.shape[:2]
    ys, xs = np.nonzero(src[..., 3])
    cell = (np.floor((xs * 0.8 + ys * 0.6) / 7) * 31 + np.floor((ys * 0.8 - xs * 0.6) / 7)).astype(int)
    for v in np.unique(cell):
        m = cell == v
        x, y = xs[m], ys[m]
        mx, my = x.mean() - cx, y.mean() - cy
        n = max(1.0, math.hypot(mx, my))
        s = far * k * (0.6 + (v * 37 % 10) / 12)
        X, Y = x + round(mx / n * s), y + round(my / n * s)
        ok = (X >= 0) & (X < ww) & (Y >= 0) & (Y < hh)
        a[Y[ok], X[ok]] = src[y[ok], x[ok]]


# ---------- Зеркальный, 96 на 96: высокая фигура из острых осколков, вместо головы пустая рама зеркала
BW, BH = 96, 96
YAW = 40
SIDE = (math.cos(math.radians(YAW + 14)), math.sin(math.radians(YAW + 14)))        # рама повёрнута к зрителю


def mirror(d, p):
    row, c, h, back, roar, w = p["row"], p["coil"], p["hit"], p["back"], 1.0 if p["special"] else 0.0, p["walk"]
    b = Body(BW, BH, 92, 49, yaw=YAW, pitch=14)
    b.base = 1
    fall(b, p)
    pull = max(c, h)
    lean = (h * 8 - c * 5) if row == 0 else (3 * h - 2 * c if row == 2 else 0) - p["hurt"] * 6 + (2 if w is not None else 0)
    b.lift = (1.2 + 1.2 * math.sin(p["i"] * 0.8)) * (1 - p["fall"])
    b.shift += p["hurt"] * 2
    air = 0.6 * p["breath"]
    at = lambda x, y, z: (x - lean * max(0, y - 14) / 40, y + air * (y > 26), z)
    tone = ("ga", "gb", "gc")
    # подол: два круга клиньев остриями вниз, между ними просветы
    for ring, (count, top, r0, r1, low) in enumerate(((5, 41, 3.0, 5.0, 3), (8, 36, 6.0, 13.5, 0.5))):
        for n in range(count):
            a = (n + 0.5 * ring) / count * math.tau + 0.35
            x, z = math.cos(a), math.sin(a)
            flow = 0 if w is None else 3.2 + 1.2 * math.sin(p["i"] * 1.3 + n * 2)
            tip = low + 3.6 * ((n * 2 + ring) % 3) + 0.8 * math.sin(p["i"] * 0.9 + n)
            b.shard(at(x * r0, top, z * r0 * 1.2), at(x * r1 + flow, tip, z * r1 * 1.15), 5.6 if ring else 6.2, tone[(n + ring) % 3], 0.2, 0.5, 0.42, 25 + n * 40)
    # стан: крупные пластины ёлочкой, грудь вперёд
    b.shard(at(1.5, 27, 0), at(1.5, 60, 0), 8.6, "gc", 0.2, 0.8, 0.6, 45)
    for side in (-1, 1):
        b.shard(at(-2.5, 28, side * 1.5), at(-1, 55, side * 11), 7.0, "ga" if side > 0 else "gb", 0.2, 0.55, 0.66, 30)
        for x, y, z, r, m in ((2, 63, 23, 5.4, "gb"), (6, 58, 25, 4.2, "gc"), (-3, 57, 24, 4.4, "ga")):     # плечи: три скола веером
            b.shard(at(1, 45, side * 7), at(x, y + 3 * pull * (row == 1), side * z), r, m, 0.2, 0.55, 0.45, 10 + side * 20)
    b.shard(at(-8.5, 54, 0.5), at(-7.0, 30, 0.5), 4.6, "ice", 0.2, 0.7, 0.3, 45)
    # руки: предплечье и длинный клинок, между ними воздух
    sway = 0 if w is None else math.sin(w * math.tau) * 2
    near = [(1 + sway, 42, 20), (-3 + sway, 29, 21), (-11 + sway, 6, 19)]
    far = [(1 - sway, 42, -19), (-3 - sway, 30, -20), (-11 - sway, 8, -19)]
    to = lambda arm, one, two: [mix(mix(v, o, c), t, h) for v, o, t in zip(arm, one, two)]
    if row == 0:
        near = to(near, [(3, 50, 19), (9, 60, 15), (24, 78, 12)], [(-3, 44, 18), (-16, 36, 11), (-43, 22, 5)])
    elif row == 1:
        up = [(0, 50, 21), (-4, 60, 20), (-9, 83, 17)]
        near, far = to(near, up, up), to(far, [(x, y, -z) for x, y, z in up], [(x, y, -z) for x, y, z in up])
    elif row == 2:
        up = [(-3, 46, 19), (-13, 48, 15), (-27, 60, 9)]
        near, far = to(near, up, up), to(far, [(x, y, -z) for x, y, z in up], [(x, y, -z) for x, y, z in up])
    else:
        up = [(-4, 43, 16), (-12, 42, 8), (-9, 62, -7)]
        near, far = to(near, up, up), to(far, [(x, y, -z) for x, y, z in up], [(x, y, -z) for x, y, z in up])
    for side, (el, fist, tip) in ((1, near), (-1, far)):
        b.shard(at(1, 50, side * 13), at(*mix(el, fist, 0.35)), 4.4, "gb", 0.2, 0.7, 0.4)
        b.shard(at(*el), at(*mix(el, fist, 1.25)), 4.0, "ga", 0.2, 0.7, 0.5)
        b.shard(at(*fist), at(*tip), 3.8, "ice", 0.2, 0.55, 0.22, 60)
    # рама: внутри пусто, видно насквозь
    hy = 72 + roar * 1.5
    on = lambda a, k=1.0: at(-1 + SIDE[0] * math.sin(a) * 8.6 * k, hy + math.cos(a) * 11.0 * k, SIDE[1] * math.sin(a) * 8.6 * k)
    b.limb([on(k / 18 * math.tau) for k in range(19)], [1.7] * 19, "frame", 0.6)
    for a, r in ((0.0, 2.5), (math.pi / 2, 2.1), (-math.pi / 2, 2.1), (math.pi, 2.5)):           # литые завитки
        b.ell(on(a, 1.08), (r, r, r), "frame", 0.6)
    b.shard(on(0, 1.0), on(0, 1.62), 2.2, "frame", 0.4)
    for a, k in ((1.9, 0.42), (2.6, 0.5), (3.7, 0.3), (4.4, 0.55), (5.6, 0.6)):                     # остатки зеркала торчат из рамы
        b.shard(on(a, 1.05), on(a, k), 2.5, "ice", 0.2, 0.3, 0.3)
    d.a[:] = b.shade(MATS, None, DIM, (0.9, 0.7, 0.5, 0.31))
    put = pen(d, b)
    glow = max(roar, pull if row == 2 else 0)
    x, y = (round(v) for v in b.spot(at(-1, hy, 0))[:2])
    if glow > 0.3 and p["fall"] == 0:                                                               # луч собирается в раме
        for v in range(-9, 10):
            for u in range(-7, 8):
                k = (u / 7.0) ** 2 + (v / 9.4) ** 2
                if k < glow and 0 <= y + v < BH and d.a[int(y + v), int(x + u), 3] == 0:
                    put(WHITE if k < 0.3 * glow else (255, 240, 176) if k < 0.65 * glow else (255, 208, 112), (x + u, y + v))
    if row == 3 and h > 0.05:
        scatter(d.a, h, 48, 52, 15 if not back else 8)


if __name__ == "__main__":
    import sys
    for name, draw, w, h, rows in (("scorpion", scorpion, SW, SH, NEW), ("glass_double", double, 48, 48, NEW), ("boss_mirror", mirror, BW, BH, boss_rows())):
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            sheet(draw, w, h, rows).save(OUT / (name + ".png"))
