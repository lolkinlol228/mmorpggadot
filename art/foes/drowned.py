"""Обитатели Утонувшего города: утопец, медуза и Хор утопленных. Лепка одним телом (sculpt.py), смотрят влево.

    python art/foes/drowned.py      # пишет листы в assets/custom/actors
"""
import math
from concurrent.futures import ProcessPoolExecutor

import numpy as np

from bandit import OUT, Man, fall, mix
from bog import pen
from kit import NEW, sheet
from sculpt import Body, hexes, noise
from toad import boss_rows

MATS = {
    "skin": hexes("d8ecc8 a9c9a6 7b9f8b 587a75 3f585e 1c2a33"),
    "pale": hexes("eef4dc c6d8c2 97b0a6 6d8886 4b6269 1f2c36"),
    "coat": hexes("5f7f94 46627a 344b62 27384d 1d293b 0f1622"),
    "coat2": hexes("8a7a8c 685c72 4d4459 393244 2a2534 14121c"),
    "vest": hexes("a8704e 85523f 643c36 482b2c 332024 180f14"),
    "pants": hexes("6b6a62 504f4c 3b3b3e 2b2c32 1f2027 0f1015"),
    "boot": hexes("5a4a44 41343a 2f272e 231d25 19151b 0c0a0f"),
    "weed": hexes("a8c462 739646 4c7240 35543a 243d31 121f1c"),
    "hair": hexes("5d7a58 40594a 2e433f 223234 19252a 0c1318"),
    "net": hexes("e6d9ac bba77a 8f7c5c 685a49 4b4139 221e1e"),
    "brass": hexes("ffe49c dfb35c ac7f3f 77552f 523a29 251a16"),
    "dome": hexes("ffe6ee f2bcd4 c99ad0 9484c4 6670ac 343c68"),
    "rim": hexes("fff4f0 ffd0d8 e8a0c0 b07cb8 7a64a0 3c3462"),
    "core": hexes("fffbd8 ffe9a0 ffc878 f09a70 c87080 5c3454"),
    "frill": hexes("eef0ff c4d4f8 98b0e4 7088c4 5068a0 283458"),
    "robe": hexes("a3c2c4 7899a2 577582 405868 2f4152 141e2b"),
    "robe2": hexes("8cacb6 658593 4a6476 364c5e 273849 121a27"),
    "hem": hexes("7f9c9a 5b7a7e 425e68 314853 243641 101a22"),
    "wax": hexes("fffbe6 f4e2b4 d2b488 a28468 745c54 32262a"),
    "mouth": hexes("5a2c40 442036 32182c 241224 1a0d1c 0e0712")}
INK, WHITE, FIRE, HOT, GLOW = (16, 24, 32), (250, 250, 236), (255, 214, 116), (255, 246, 208), (244, 150, 74)


# ---------- утопец, 64 на 52: распухший горожанин в сюртуке, через плечо сеть
def drowned(d, p):
    row, c, h = p["row"], p["coil"], p["hit"]
    b = Body(64, 52, 49, 33, yaw=44, pitch=15)
    b.base = 2
    m = Man(b, p, 1.06, 0.8)
    fall(b, p)
    if row == 1:
        m.down = 5 * max(c, h)
        m.lean += 7 * h
    puff = (c if row == 2 else 0) * (1 - h)
    m.legs("pants", "boot", 4.4)
    b.ell(m.at(-1.4, 14.6, 0), (8.0 + puff, 6.4, 8.8), "vest", 2.2)                       # раздутый живот
    b.ell(m.at(1.4, 18.0, 0), (7.4, 8.0, 9.2), "coat", 2.6)
    for side in (-1, 1):                                                                  # полы сюртука расходятся на животе
        b.ell(m.at(-2.4, 14.8, side * 6.4), (6.2, 7.6, 3.6), "coat", 1.4)
        b.limb([m.at(2, 12, side * 6), m.at(4 - m.dx[0] * 0.2 * side, 5.4, side * 6.6)], [3.8, 2.6], "coat", 1.6)
    b.ell(m.at(-3.0, 24.6, 0), (4.4, 2.5, 5.4), "pale", 1.0)                                # размокший воротник
    b.ell(m.at(-1.4, 30.6, 0), (7.2, 7.0, 7.4), "skin", 1.2)
    b.ell(m.at(-4.4 - puff * 1.6, 28.2, 0), (4.4 + puff, 3.8 + puff, 6.6 + puff * 1.2), "skin", 1.6)   # обвисшие щёки
    b.ell(m.at(1.6, 34.0, 0), (6.6, 4.8, 7.4), "hair", 0.8)
    for x, y, z, q in ((-3.0, 35.4, 4.0, 7), (3.6, 34, 5.8, 13), (5.8, 33, 0, 15), (-2.4, 35.8, -3.4, 5)):    # пряди водорослей
        sway = math.sin(p["i"] * 1.1 + x) * 0.8
        b.limb([m.at(x, y, z), m.at(x + 1.4 + sway * 0.4, y - q * 0.55, z * 1.15), m.at(x + 0.6 + sway, y - q, z * 1.1)], [1.7, 1.5, 0.7], "weed", 0.8)
    b.limb([m.at(-3, 25, 7), m.at(-7.2, 18, 4), m.at(-6.4, 11.5, -5)], [1.2, 1.2, 1.0], "weed", 0.6)
    swing = m.dx[1] * 0.5
    near, far = (-5 + swing, 13.5, 11.0), (-5 - swing, 13.5, -11.0)
    en, ef = (1, 17, 11.2), (1, 17, -11.2)
    if row == 0:                                                                          # сеть: занёс и хлестнул
        near = mix(mix(near, (6, 35, 9), c), (-16, 16, 6), h)
        en = mix(en, (4, 27, 11), max(c, h * 0.4))
    elif row == 1:                                                                        # тянется обеими руками к ноге
        near, far = (mix(mix(v, (-6, 20, s * 9), c), (-20, 7, s * 5), h) for v, s in ((near, 1), (far, -1)))
        en, ef = mix(en, (-7, 17, 10), h), mix(ef, (-7, 17, -10), h)
    else:                                                                                 # ладони у рта
        near, far = (mix(v, (-10.5, 25.5, s * 5.4), max(c, h)) for v, s in ((near, 1), (far, -1)))
        en, ef = mix(en, (-4, 19, 11), max(c, h)), mix(ef, (-4, 19, -11), max(c, h))
    m.arm(1, en, near, "coat", 3.2)
    m.arm(-1, ef, far, "coat", 3.2)
    if row == 0:
        tip = mix(mix((near[0] - 1, 3.5, 12), (17, 28, 8), c), (-27, 6, 3), h)
        b.limb([m.at(*near), m.at(*mix(near, tip, 0.4))], [1.5, 2.6], "net", 1.0)
        for s in (-1, -0.5, 0, 0.5, 1):                                                    # полотно раскрывается веером, по краю грузила
            e = (tip[0] + 5 * s * s * h, tip[1] + s * (1.2 + 9 * h + 2 * c), tip[2] - s * 9 * h)
            b.limb([m.at(*mix(near, tip, 0.35)), m.at(*mix(near, e, 0.7)), m.at(*e)], [2.0, 2.6, 2.6], "net", 3.4)
            b.ell(m.at(e[0] - 1.8 * h, e[1] - 2.4 * (1 - h), e[2]), (1.6, 1.6, 1.6), "brass", 0.2)
    else:
        b.limb([m.at(2, 25.5, 6), m.at(-6.6, 18.5, 8.4), m.at(-2, 10, 9)], [1.6, 2.2, 2.6], "net", 0.8)
    d.a[:] = b.shade(MATS, spots, {"coat": 0.02})
    put = pen(d, b)
    for y, x in np.argwhere(b.names == "net"):                                            # ячейки сети
        if (x + y) % 4 == 0 or (x - y) % 4 == 0:
            put(MATS["net"][4], (x, y))
    shut = p["blink"] or p["fall"] > 0.4 or p["hurt"] == 1
    for side in (-1, 1):                                                                  # белёсые глаза без зрачков
        u, v, _ = b.spot(m.at(-8.0, 32.2, side * 3.1))
        put(INK, (u - 1, v), (u, v), (u + 1, v), *(() if shut else ((u - 1, v - 1), (u + 1, v - 1), (u, v - 2), (u, v + 1))))
        if not shut:
            put((226, 250, 214), (u, v), (u, v - 1))
    u, v, _ = b.spot(m.at(-9.0, 27.4, 0.2))
    if row == 2 and (c > 0.5 or h > 0.3):
        put(INK, (u, v), (u - 1, v), (u, v + 1), (u - 1, v + 1))
    else:
        put(INK, (u - 2, v + 1), (u - 1, v), (u, v), (u + 1, v), (u + 2, v + 1))
    for k, y in enumerate((20, 16.5, 13)):                                                 # медные пуговицы
        u, v, _ = b.spot(m.at(-7.6 - 0.6 * k, y, 2.6))
        put(MATS["brass"][1], (u, v), need=("vest", "coat"))


def spots(name, q, n, w):
    """Ил на ткани и тёмные пятна на коже."""
    name = name.copy()
    k = noise(w * 0.8, 6.0)
    name[(name == "coat") & (k > 0.52)] = "weed"
    name[(name == "skin") & (noise(q * 1.2, 3.0) > 0.58)] = "pale"
    return name


# ---------- медуза, 44 на 52: прозрачный купол, внутри огонёк, шесть нитей
def jelly(d, p):
    row, c, h, w = p["row"], p["coil"], p["hit"], p["walk"]
    b = Body(44, 52, 50, 22, yaw=40, pitch=17)
    b.base = 3
    k = p["fall"]
    beat = math.sin(w * math.tau) if w is not None else (0.5 if p["breath"] else -0.2)
    beat = -c if c else h if h else beat
    b.lift = (7 + beat * 1.6) * (1 - k)
    b.squash = 1 - 0.55 * k
    b.shift = 3 * p["hurt"] + (4 * c - 6 * h if row == 0 else -1.5 if w is not None else 0)
    wide, tall = 12.6 - beat * 1.5, 10.6 + beat * 1.3
    low = 23.0
    b.ell((0, low + 1, 0), (wide, tall + 1, wide), "dome", 1.0)
    for n in range(10):                                                                   # фестоны по краю
        a = n / 10 * math.tau
        b.ell((math.cos(a) * wide * 0.92, low - 2.6, math.sin(a) * wide * 0.92), (3.0, 2.3, 3.0), "rim", 1.4)
    for n in range(3):                                                                    # пышные лопасти в середине
        a = n / 3 * math.tau + 0.6
        x, z = math.cos(a) * 3.4, math.sin(a) * 3.4
        s = math.sin(p["i"] * 0.9 + n * 2) * 1.6
        b.limb([(x, low - 6, z), (x * 1.3 + s, low - 11, z * 1.3), (x * 0.9 - s, low - 17 - beat, z)], [3.4, 2.8, 1.2], "rim", 1.6)
    for n in range(6):
        a = n / 6 * math.tau + 0.25
        x, z = math.cos(a) * wide * 0.76, math.sin(a) * wide * 0.76
        s = lambda v: math.sin(p["i"] * 0.8 + n * 1.7 + v) * 1.9
        end = (x * 1.05 + s(2.4), 3.5 + (n % 3) * 1.6, z * 1.05)
        if row == 0:                                                                      # нити хлещут вперёд
            end = mix(mix(end, (x + 7, 7, z), c), (-15 - (n % 3) * 1.5, 13 + n * 1.3, z * 0.6), h)
        elif row == 1:                                                                    # разряд: все нити в стороны
            end = mix(mix(end, (x * 0.3, 8, z * 0.3), c), (x * 2.0, 10, z * 2.0), h)
        elif row == 2:
            end = mix(end, (x * 1.7, 24, z * 1.7), max(c, h))
        midp = mix((x, low - 1, z), end, 0.5)
        b.limb([(x, low - 3, z), (midp[0] + s(0), midp[1], midp[2]), end], [1.5, 1.2, 0.8], "frill", 0.5)
    a = b.shade(MATS, veins)
    see = np.isin(b.names, ("dome",))
    lit = 0.35 + 0.65 * max(c, h) if row in (1, 2) else 0.35
    cx, cy, _ = b.spot((0, low + 3.4, 0))
    yy, xx = np.mgrid[0:52, 0:44]
    r = np.hypot((xx - cx) / 6.4, (yy - cy) / 5.0)
    if k < 0.8:                                                                           # огонёк просвечивает сквозь купол
        for lim, tone in ((1.0 + 0.25 * lit, 3), (0.72 + 0.2 * lit, 2), (0.46 + 0.2 * lit, 1), (0.2 + 0.25 * lit, 0)):
            a[see & (r < lim)] = (*MATS["core"][tone], 255)
    a[see & (r >= 1.0), 3] = 214
    d.a[:] = a
    put = pen(d, b)
    u, v, _ = b.spot((-6.5, low + 8.4, 4.0))
    put(WHITE, (u, v), (u + 1, v - 1), (u - 1, v + 1), (u - 1, v + 2), (u + 2, v - 1))
    if row in (1, 2) and max(c, h) > 0.7:                                                 # искры
        rnd = np.random.default_rng(int(p["i"]) * 7 + row)
        for _ in range(7):
            t, q = rnd.random() * math.tau, 15 + rnd.random() * 5
            x, y = cx + math.cos(t) * q, cy + 6 + math.sin(t) * q * 0.8
            put(HOT, (x, y), (x + 1, y + 1), (x, y + 2))
            put((150, 220, 255), (x - 1, y), (x + 1, y + 2))


def veins(name, q, n, w):
    """Лучи на куполе."""
    name = name.copy()
    a = np.arctan2(q[..., 2], q[..., 0])
    name[(name == "dome") & (q[..., 1] < -4.5)] = "frill"
    name[(name == "dome") & (np.abs(np.sin(a * 4)) < 0.17) & (q[..., 1] < 7.5)] = "frill"
    return name


# ---------- Хор утопленных, 136 на 108: семь певцов, сросшихся подолами
W, H = 136, 108
# место по ширине, вперёд, рост, кого ведёт половина (-1 левая, 1 правая, 0 середина)
CHOIR = [(-44, 3, 40, -1), (-30, -7, 51, -1), (-15, 6, 45, -1), (0, -9, 60, 0), (15, 6, 46, 1), (30, -7, 53, 1), (44, 3, 41, 1)]


def choir(d, p):
    row, c, h, roar = p["row"], p["coil"], p["hit"], 1.0 if p["special"] else 0.0
    b = Body(W, H, 104, 68, yaw=82, pitch=18)
    b.base = 7
    k = p["fall"]
    b.shift = p["hurt"] * 3
    pull = max(c, h)
    walk = p["walk"]
    X = lambda x, y, z: (-x, y, z)
    marks = []
    b.ell(X(0, 3.0, 0), (17, 4.6, 52), "hem", 3.0)                                         # общий мокрый подол лежит на полу
    b.ell(X(7, 2.6, -24), (12, 3.6, 20), "hem", 3.0)
    b.ell(X(7, 2.6, 25), (12, 3.6, 20), "hem", 3.0)
    for n, (z, f, tall, half) in enumerate(CHOIR):
        t = math.sin(p["i"] * 0.8 + n * 1.9)
        drop = k * (0.5 + 0.5 * ((n * 3) % 7) / 6)
        up, sing = 0.0, 0.32 + 0.25 * (p["breath"] if (n + p["i"]) % 2 else 0)
        lean = 0.0
        if row == 0:                                                                       # волна: вдохнули и выдохнули вперёд
            lean, sing = -3 * c + 8 * h, 0.15 * c + 1.0 * h
        elif row == 1:                                                                     # поют половины, середина молчит
            up = 7 * pull if half else -4 * pull
            sing = pull if half else 0.05
        elif row == 2:                                                                     # высокая нота: тянутся вверх
            up, sing = 6 * c + 9 * h, max(0.4 * c, h)
        elif row == 3:                                                                     # низкая: осели
            up, sing = -7 * c - 11 * h, max(0.5 * c, h)
        if roar:
            up, sing = 5 + t * 2, 1.0
        if p["hurt"]:
            lean, sing = -5 * p["hurt"], 0.8
        y = (tall + up + 0.8 * t * (1 - k) + (abs(math.sin(walk * math.tau + n)) * 1.6 if walk is not None else 0)) * (1 - 0.72 * drop)
        x = f + lean
        side = z + (t * 0.8 if walk is None else math.sin(walk * math.tau + n) * 1.8) + drop * 5 * (1 if n % 2 else -1)
        cloth = "robe" if n % 2 else "robe2"
        b.limb([X(f, 4, z * 0.98), X(f + lean * 0.3, y * 0.45, mix((z,), (side,), 0.4)[0]), X(x, y - 13, side)], [10.6, 8.0, 5.4], cloth, 4.0)
        b.ell(X(x, y - 13.5, side), (4.6, 4.4, 7.2), cloth, 2.0)                             # плечи
        b.ell(X(x + 0.6, y - 9.6, side), (4.2, 2.0, 4.9), "pale", 0.8)                       # ворот
        if n == 3:                                                                          # ключ-камертон на среднем певце
            b.limb([X(x + 6.0, y - 21, 0), X(x + 7.0, y - 27, 0)], [0.9, 0.9], "brass", 0.4)
            key = X(x + 7.4, y - 21, 0)
        b.ell(X(x + 1.0, y - 3.0, side), (5.9, 6.8, 5.7), "skin", 0.8)
        b.ell(X(x - 1.0, y + 0.4, side), (6.2, 5.2, 6.3), "hair", 0.8)
        for s in (-1, 1):                                                                   # мокрые волосы до плеч
            b.limb([X(x + 0.4, y - 0.6, side + s * 5.4), X(x + 1.4, y - 8, side + s * 6.0), X(x + 2.0, y - 14 - (n * s) % 3, side + s * 5.4)], [2.2, 2.0, 0.9], "hair", 1.0)
        hold = max(7.0, y - 19 - (3 * pull if row == 2 else 0))
        hx, hz = x + 9.0, side + (3.4 if n % 2 else -3.4)
        for s in (-1, 1):
            b.limb([X(x + 1.5, y - 15, side + s * 6.6), X(x + 5.5, hold - 2.5, side + s * 5.6), X(hx, hold, hz)], [3.1, 2.8, 2.1], cloth, 1.4)
        b.ell(X(hx, hold + 0.4, hz), (2.5, 2.3, 2.7), "skin", 0.8)
        b.limb([X(hx + 0.4, hold + 1.5, hz), X(hx + 0.4, hold + 7.0, hz)], [1.5, 1.4], "wax", 0.4)
        marks.append((n, X(x + 6.8, y - 3.0, side), X(hx + 0.4, hold + 8.6, hz), min(1.0, sing), drop))
    d.a[:] = b.shade(MATS, damp, {"robe2": 0.05})
    put = pen(d, b)
    for n, face, wick, sing, drop in marks:
        u, v, _ = b.spot(face)
        if drop < 0.75:
            for s in (-1, 1):                                                               # закрытые веки
                put(INK, (u + s * 3 - 1, v - 1), (u + s * 3, v), (u + s * 3 + 1, v - 1))
                put(MATS["skin"][3], (u + s * 3, v + 1))
            tall = round(1 + 3.6 * sing)
            for y in range(tall):
                half = 1 if 0 < y < tall - 1 or tall < 3 else 0
                put(MATS["mouth"][3 if y else 4], *[(u + q, v + 2 + y) for q in range(-half - (sing > 0.7 and 0 < y < tall - 1), half + 1 + (sing > 0.7 and 0 < y < tall - 1))])
        if p["fall"] < 0.12 * n + 0.15:                                                       # свечи гаснут по одной
            u, v, _ = b.spot(wick)
            f = (p["i"] + n) % 3
            put(GLOW, (u - 1, v), (u + 1, v), (u, v + 1), (u - 1, v - 1), (u + 1, v - 1), (u + (f == 1) - (f == 2), v - 4))
            put(FIRE, (u, v), (u, v - 2), (u, v - 3), (u - 1, v - 1 - (f == 0)), (u + 1, v - 1 - (f == 1)))
            put(HOT, (u, v - 1), (u, v))
    u, v, _ = b.spot(key)
    if k < 0.5:
        put(MATS["brass"][0], (u - 1, v), (u - 1, v - 1), (u + 1, v), (u + 1, v - 1), (u, v + 1), (u, v + 2))


def damp(name, q, n, w):
    """Снизу одежда тёмная от воды, кое-где тина."""
    name = name.copy()
    robe = np.isin(name, ("robe", "robe2"))
    k = noise(w * 0.55, 9.0)
    name[robe & (w[..., 1] < 11 + k * 5)] = "hem"
    name[np.isin(name, ("hem",)) & (k > 0.55)] = "weed"
    return name


JOBS = {"drowned": (drowned, 64, 52, NEW), "jellyfish": (jelly, 44, 52, NEW), "boss_choir": (choir, W, H, boss_rows())}


def one(name):
    draw, w, h, rows = JOBS[name]
    sheet(draw, w, h, rows).save(OUT / (name + ".png"))


if __name__ == "__main__":
    import sys
    with ProcessPoolExecutor(3) as pool:
        list(pool.map(one, sys.argv[1:] or list(JOBS)))
