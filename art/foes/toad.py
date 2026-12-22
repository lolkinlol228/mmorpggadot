"""Болотная Матка: туша без шеи, пасть во всю морду, глаза под веками, яйца вросли в спину. Лепка - sculpt.py.

    python art/foes/toad.py      # пишет лист в assets/custom/actors
"""
import math
from pathlib import Path

import numpy as np

from kit import ATTACK, FALL, IDLE, P, WALK, px, sheet
from sculpt import Body, hexes, noise

OUT = Path(__file__).resolve().parents[2] / "assets/custom/actors"
W, H, G = 112, 80, 76
MATS = {
    "skin": hexes("a6a65a 7c8646 586b3c 3d5138 29393a 151e20"),
    "dark": hexes("6f7a42 50623b 3a4d36 2a3c35 1e2c2e 12191b"),
    "pale": hexes("e6cf9e c6a980 9c7f66 745a54 4d3c44 241c26"),
    "egg": hexes("eef0ac c2cf78 8fa657 638048 41593f 1a2723"),
    "mouth": hexes("8c3a4c 6c2a40 4c1c32 341428 220f20 160b18"),
    "tongue": hexes("f0988e cc6a68 a04658 703048 48203a 1e0f1e"),
    "weed": hexes("a4bc58 749444 4c7038 345434 243c2e 141f1c")}
INK, GOLD, EMBER, WHITE = (18, 18, 24), (255, 206, 88), (208, 104, 38), (250, 246, 222)
EGGS = [(2, 40, 2, 6), (13, 42, -8, 7), (15, 41, 8, 6.5), (26, 38, 0, 7), (27, 36, 14, 5.5), (5, 38, 15, 5), (36, 31, 7, 5.5), (17, 34, 21, 4.5), (4, 39, -12, 5), (36, 29, -10, 5)]
WARTS = [(-9, 37, 6, 2.2), (-6, 34, 17, 2.4), (-14, 36, -4, 2), (-2, 27, 27, 2.4), (6, 32, 25, 2), (-30, 32, 2, 1.8), (-18, 35, 3, 1.7), (-36, 28, 9, 1.6), (12, 26, 28, 2), (40, 24, 12, 2.2), (-3, 20, 29, 1.8), (-34, 30, -6, 1.6)]


def tint(name, q, n, p):
    """Тёмный узор на спине, светлое брюхо, ряска там, где ложится сверху."""
    name = name.copy()
    skin = name == "skin"
    name[skin & (n[:, 1] > 0.05) & (noise(p * 0.62, 4.0) + n[:, 1] * 0.3 > 0.36)] = "dark"
    name[skin & (n[:, 1] < -0.2) & (p[:, 0] < 4) & (p[:, 1] < 16)] = "pale"
    name[(name != "egg") & (name != "mouth") & (n[:, 1] > 0.55) & (p[:, 1] > 26) & (p[:, 0] > -8) & (noise(p, 11.0) > 0.4)] = "weed"
    return name


def paw(b, at, side, toes, size, r, lift=0.0):
    x, y, z = at
    for k in range(toes):
        a = math.radians(-44 + 88 * k / (toes - 1))
        tip = (x - math.cos(a) * size, 1.5 + lift, z + math.sin(a) * size * 0.8 * side)
        b.limb([(x, y, z), tip], [r, r * 0.75], "skin", 1.6)


def mother(d, p):
    k, row, i, roar = p["fall"], p["row"], p["i"], p["special"]
    air = p["hit"] if row == 1 and not p["back"] else 0.0
    puff = (p["coil"] if row == 3 else 0.35 * p["coil"] if row == 2 else 0) * (1 - 0.6 * p["hit"]) + (0.4 if roar else 0) + 0.14 * p["breath"]
    gape = {0: 0.2 * p["coil"] + p["hit"], 1: 0.4 * p["hit"], 2: 0.12 * p["coil"] + p["hit"], 3: 0.8 * p["hit"]}[row]
    gape = 1.0 if roar else min(1.0, gape + 0.4 * p["hurt"] + 0.25 * (k > 0.6))
    walk = p["walk"]
    b = Body(W, H, G, 56, yaw=30, pitch=17)
    b.base, b.scale = 12, 1.13
    b.squash = 1 - p["coil"] * (0.12 if row == 1 else 0.04) + 0.012 * p["breath"] - 0.42 * k - 0.05 * p["hurt"] + 0.05 * air
    b.shift = p["coil"] * 2 - p["hit"] * (4 if row != 3 else 1) + p["hurt"] * 3
    b.lift = air * 7 + (0 if walk is None else abs(math.sin(walk * math.tau)) * 1.4)
    leg = [0.0] * 4 if walk is None else [(walk + o) * math.tau for o in (0, 0.5, 0.5, 0)]
    dx = [0.0 if walk is None else -math.cos(a) * 5 for a in leg]
    dy = [0.0 if walk is None else max(0.0, math.sin(a)) * 5 for a in leg]

    s = puff * 3
    b.ell((8, 22, 0), (33 + s, 20 + s, 27 + s), "skin")
    b.ell((26, 18, 0), (20 + s, 16 + s, 23 + s), "skin", 8)
    up = gape * 5
    b.ell((-25, 26 + up, 0), (20, 10.5, 24), "skin", 7, turn=-10 * gape)      # верх головы
    b.ell((-12, 31 + up * 0.5, 0), (18, 9, 20), "skin", 8)
    g = puff * 6
    b.ell((-22 - g * 0.3, 14 - gape * 2.5, 0), (19 + g * 0.6, 9.5 + g * 0.5, 22 + g), "pale", 4)   # челюсть и горловой мешок
    b.ell((-12, 9, 0), (17 + g * 0.3, 8, 21 + g * 0.5), "pale", 6)
    for z in (-1, 1):
        b.ell((-7, 33, z * 17), (9, 4, 5), "skin", 3)                         # железы за глазами
        b.ell((-25, 35 + up * 1.1, z * 13), (7, 6.5, 7), "skin", 3)          # надглазья
    # лапы: бёдра-комья, ступни вперёд
    for n, z in ((1, 1), (3, -1)):
        kick = air * 8
        b.ell((22 + kick * 0.3, 14, z * 25), (17, 13, 10), "skin", 3.5, turn=14)
        ankle = (27 + dx[n] * 0.6 + kick, 4 + dy[n] - air * 5, z * 31)
        b.limb([(8 + kick * 0.5, 13 - air * 3, z * 32), ankle], [6, 4.5], "skin", 3)
        toe = (12 + dx[n] + kick * 1.2, 3 + dy[n] - air * 7, z * 34)
        b.limb([ankle, toe], [4.2, 3.6], "skin", 2)
        paw(b, toe, z, 4, 10, 1.9, dy[n] - air * 7)
    for n, z in ((0, 1), (2, -1)):
        elbow = (-6 + dx[n] * 0.5, 9 + dy[n] * 0.5, z * 31)
        wrist = (-20 + dx[n] - air * 9, 3.5 + dy[n], z * 30)
        b.limb([(-12, 19, z * 21), elbow], [9, 6.5], "skin", 5)
        b.limb([elbow, wrist], [6.2, 4], "skin", 3)
        paw(b, wrist, z, 4, 9, 1.9, dy[n])
    for x, y, z, r in WARTS:
        b.ell((x, y + s + (up if x < -20 else 0), z + s * (z > 9)), (r, r, r), "skin", 2.2)
    full = [e for n, e in enumerate(EGGS) if k < 0.3 + n * 0.05]
    beat = [0.5 if (i + n) % 4 == 0 else 0 for n in range(len(EGGS))]
    for n, (x, y, z, r) in enumerate(full):
        b.ell((x, y + s, z), (r + beat[n], r + beat[n], r + beat[n]), "egg", 1.8)
    for x, y, z, r in EGGS[len(full):]:                                       # лопнувшие яйца - ямки
        b.carve((x, y + 2, z), (r - 1, r, r - 1), "mouth")
    b.carve((-38, 19.5 + up * 0.3, 0), (31, 0.9 + gape * 8, 34), "mouth", turn=-6)
    if gape > 0.15:
        out = 20 if row == 0 and p["hit"] > 0.6 and not p["back"] else 0
        b.limb([(-16, 13, 0), (-34 - out * 0.4, 14.5 - gape * 2, 0), (-41 - out, 14 - out * 0.12, 2)], [6, 5, 3.6], "tongue", 1.0)
    tongue = [q for q in b.parts if q[3] == "tongue"]
    a = b.shade(MATS, tint, {"egg": 0.12})
    if tongue:                                                                # язык лежит в вырезанной пасти
        t = Body(W, H, G, 56, yaw=30, pitch=17)
        t.base, t.squash, t.shift, t.lift, t.scale = b.base, b.squash, b.shift, b.lift, b.scale
        t.parts = tongue
        ta = t.shade(MATS)
        free = (t.depth > -900) & ((b.names == "mouth") | (b.names == "") & (t.depth > -900))
        rim = (ta[..., 3] > 0) & (b.names == "")
        a[free | rim] = ta[free | rim]
    d.a[:] = a

    def put(c, *pts, need=None):
        for x, y in pts:
            x, y = px(x), px(y)
            if 0 <= x < W and 0 <= y < H and (need is None or b.names[y, x] in need):
                d.a[y, x] = (*c, 255)

    for n, (x, y, z, r) in enumerate(full):                                   # зародыш просвечивает
        ex, ey, dep = b.spot((x, y + s, z))
        f = -1 if (i + n) % 4 == 0 else 1
        dots = [(-1, 2), (0, 2), (1, 1), (1, 0), (1, -1), (0, -2 if r > 5 else -1)] if r > 5 else [(-1, 1), (0, 1), (1, 0), (0, -1)]
        for u, v in dots:
            yy, xx = px(ey + v), px(ex + u * f)
            if 0 <= yy < H and 0 <= xx < W and b.names[yy, xx] == "egg" and abs(b.depth[yy, xx] - dep - r) < r * 0.8:
                d.a[yy, xx] = (*MATS["tongue"][3], 255)
        put(WHITE, (ex - r * 0.45, ey - r * 0.5), (ex - r * 0.45 + 1, ey - r * 0.5), need=("egg",))
    if gape > 0.35:                                                           # зубы по краю верхней губы
        for x in range(2, W - 1):
            col = np.where(b.names[:, x] == "mouth")[0]
            col = col[col > b.spot((-25, 26, 0))[1] - 6]
            if len(col) > 3 and x % 4 == 0:
                put(MATS["pale"][0], (x, col[0]), (x, col[0] + 1))
                put(MATS["pale"][1], (x + 1, col[0]))
    elif k == 0:                                                              # два кривых клыка торчат и из закрытой пасти
        for z in (-8, 6, 15):
            x = px(b.spot((-40 + abs(z) * 0.35, 19, z))[0])
            col = np.where(b.names[:, x] == "mouth")[0]
            if len(col):
                put(MATS["pale"][0], (x, col[0]), (x, col[0] - 1), (x + 1, col[0]))
                put(WHITE, (x, col[0] - 2))
    eyes(b, put, up, p, k)


EYE = {13: ["........bbb", ".....bbbkkk", "..bbbkkkkkk", "bbkkkkkkggk", "kkkgkkkgggk", "kggkkkkkggk", ".keeekkeeek", "..keeeeeek.", "...kkkkkk.."],
       -13: ["bbb......", "kkkbbb...", "kkkkkkbb.", "kggkkkkkk", "kwgkkkgkk", "kegkkkegk", ".keeeeek.", "..kkkkk.."]}


def eyes(b, put, up, p, k):
    """Глаза поставлены точками: надбровье косит к носу, зрачок лежит щелью."""
    shut = p["blink"] or k > 0.5 or p["hurt"] == 1
    tone = {"k": INK, "g": GOLD, "e": EMBER, "w": WHITE, "b": MATS["dark"][2]}
    for z, art in EYE.items():
        x, y, _ = b.spot((-29.5, 35 + up * 1.1, z * 1.12))
        x, y = px(x) - len(art[0]) // 2 + 1, px(y) - 5
        if shut:
            put(INK, *[(x + v, y + 5 + (1 if 1 < v < len(art[0]) - 2 else 0)) for v in range(len(art[0]))])
            continue
        for v, line in enumerate(art):
            for u, c in enumerate(line):
                if c in tone:
                    put(tone[c], (x + u, y + v))
    for z in (-3.5, 3.5):
        x, y, _ = b.spot((-44.5, 27 + up, z))
        put(INK, (x, y), (x + 1, y))


def boss_rows():
    rows = [IDLE, WALK] + [[dict(q, row=r) for q in ATTACK] for r in range(4)]
    rows.append([P(hurt=1.0), P(hurt=0.5, i=1)] + FALL)
    rows.append([P(special="roar" if 0 < v < 5 else None, i=v, breath=v % 2) for v in range(6)])
    return rows


if __name__ == "__main__":
    sheet(mother, W, H, boss_rows()).save(OUT / "boss_bog_mother.png")
