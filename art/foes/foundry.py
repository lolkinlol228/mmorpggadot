"""Литейная: литейщик с ковшом, машина Северина и сам Северин. Лепка одним телом (sculpt.py), смотрят влево.

    python art/foes/foundry.py [имя ...]      # пишет листы в assets/custom/actors
"""
import math
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

from bandit import INK, MATS as MAN, WHITE, Man, fall, mix
from bog import pen
from kit import NEW, sheet
from sculpt import Body, hexes, noise
from toad import boss_rows

OUT = Path(__file__).resolve().parents[2] / "assets/custom/actors"
MATS = dict(MAN)
MATS.update({
    "apron": hexes("c08a58 96643f 6e4632 4b3229 32242a 1a1218"), "shirt": hexes("8d8a8c 67646c 4b4853 35323f 252331 13111b"),
    "mask": hexes("b4bcc4 838c98 5c6472 3f4555 2b2f3e 141722"), "hot": hexes("fff6c0 ffd85c ffa038 ee6424 a83420 3a1418"),
    "boiler": hexes("a2664c 7c4a3e 5a3636 3f2830 2b1e29 150f18"), "soot": hexes("77717a 56515d 3e3a48 2c2936 201d29 100e17"),
    "brass": hexes("ffe49a e2b25a b07f3c 7a5634 503828 24180f"), "copper": hexes("a8dcc0 72b096 4a8272 325a56 243f42 101e24"),
    "grey": hexes("eceae6 c2c2c6 95969f 6c6e7c 4a4c5c 1e1f2c"), "coatb": hexes("6f7f98 4f5d78 394560 2a3249 1f2436 0f111c"),
    "leather": hexes("d29a62 a87246 7c5136 57392c 3a2829 1a1117"), "plat": hexes("ffffff dfe8ec aebcc6 7d8b9a 566273 222a38"),
    "bell": hexes("dcae70 aa7844 7e5434 583a2c 3a2728 1b1217")})
FIRE = [MATS["hot"][k] for k in range(5)]


# ---------- литейщик, 60 на 54: широкий, в фартуке, железная маска с прорезью, длинный ковш
def founder(d, p):
    row, c, h = p["row"], p["coil"], p["hit"]
    b = Body(60, 54, 50, 32, yaw=42, pitch=15)
    b.base = 2
    m = Man(b, p, 1.06)
    fall(b, p)
    m.legs("shirt", "boot", 4.6)
    b.ell(m.at(0.8, 14, 0), (7.6, 5.4, 9.0), "shirt", 2)
    b.ell(m.at(0.4, 20.4, 0), (8.0, 7.2, 10.6), "shirt", 3)
    b.ell(m.at(-3.2, 17.4, 0.4), (5.8, 8.6, 7.6), "apron", 0.8)                      # фартук от груди до колен
    b.ell(m.at(-3.4, 8.6, 0.4), (5.2, 5.8, 7.6), "apron", 2)
    b.ell(m.at(0.2, 14.4, 0), (8.4, 1.3, 9.4), "hide", 0.5)
    b.ell(m.at(0.2, 26.4, 0), (5.6, 2.8, 6.4), "red", 1.4)                            # платок от жара
    b.ell(m.at(0.2, 31.6, 0), (6.4, 6.8, 6.6), "hide", 1)                              # кожаный капюшон
    b.ell(m.at(-3.6, 31.0, 0.2), (4.4, 6.2, 5.6), "mask", 0.6)
    b.ell(m.at(-6.4, 27.8, 0.3), (2.0, 2.6, 3.0), "mask", 1.4)
    # ковш двумя руками: чаша с расплавом на длинном черене
    sw = m.dx[1] * 0.3
    near, far, cup, butt = (-7 + sw, 15.5, 11), (0.5 + sw, 13.5, -9), (-19 + sw, 12.5, 7), (9 + sw, 14.5, -13)
    k, q = max(c, 0), h
    if row == 0:                                                                       # с плеча вниз
        near, cup, butt = mix(mix(near, (-1, 27, 11), k), (-13, 15, 7), q), mix(mix(cup, (12, 41, 9), k), (-29, 4.5, 3), q), mix(mix(butt, (-9, 19, 2), k), (5, 25, 4), q)
    elif row == 1:                                                                     # черпнул и плеснул
        near, cup, butt = mix(mix(near, (-4, 13, 11), k), (-12, 23, 7), q), mix(mix(cup, (-8, 5, 13), k), (-26, 28, 3), q), mix(mix(butt, (8, 23, -9), k), (6, 13, -6), q)
    elif row == 2:                                                                     # поднял над головой: закаляет соседа
        v = max(k, q)
        near, cup, butt = mix(near, (-8, 29, 9), v), mix(cup, (-12, 43, 7), v), mix(butt, (1, 14, 8), v)
    far = mix(near, butt, 0.55)
    m.arm(-1, mix((4, 18, -11), (1, 24, -11), max(k, q)), far, "shirt", 3.2)
    b.limb([m.at(*butt), m.at(*cup)], [1.1, 1.1], "door", 0.4)
    b.ell(m.at(*cup), (4.4, 3.6, 4.4), "mask", 0.8)
    if not (row in (0, 1) and q > 0.4):
        b.ell(m.at(cup[0], cup[1] + 2.4, cup[2]), (3.6, 1.6, 3.6), "hot", 0.3)
    m.arm(1, mix((-1, 17.5, 12.5), (0, 24, 13), k), near, "shirt", 3.4)
    b.ell(m.at(*near), (3.1, 3.1, 3.1), "hide", 0.6)                                    # рукавица
    d.a[:] = b.shade(MATS)
    put = pen(d, b)
    if p["fall"] < 0.6:                                                                # прорезь, за ней отсвет
        for z in range(-3, 5):
            u, v, _ = b.spot(m.at(-7.6 + abs(z - 0.4) * 0.16, 32.0, z))
            put(INK, (u, v - 1), (u, v + 1), (u, v))
            if z not in (0, 1) and not p["blink"]:
                put(FIRE[1] if z % 2 else FIRE[2], (u, v))
        for z in (-2, 0, 2):
            u, v, _ = b.spot(m.at(-8.2, 27.6, z + 0.4))
            put(INK, (u, v), (u, v + 1))
    if row == 1 and h > 0.4:                                                            # капли летят из ковша
        u, v, _ = b.spot(m.at(*cup))
        for i, (x, y) in enumerate(((-4, -2), (-7, -5), (-6, 2), (-10, -2), (-3, -7), (-11, -7))):
            put(FIRE[i % 3], (u + x, v + y), (u + x + 1, v + y))
    for x in range(3):                                                                 # прожжённые дырки на фартуке
        u, v, _ = b.spot(m.at(-8.2, 7 + x * 4, -3 + x * 3))
        put(MATS["apron"][4], (u, v), (u + 1, v), need=("apron",))


# ---------- машина Северина, 72 на 64: котёл на четырёх ногах, в дверце огонь, сбоку поршень
def machine(d, p):
    row, c, h, i = p["row"], p["coil"], p["hit"], p["i"]
    turn = 54
    if row == 2 and (c or h):
        turn = 54 + 60 * (i + 1) if not p["back"] else 54                                # вертится на месте
    b = Body(72, 64, 59, 38, yaw=turn % 360, pitch=17)
    b.base = 2
    k = p["fall"]
    b.squash = 1 - 0.4 * k
    b.shift = 3 * p["hurt"] + 3 * k
    w = p["walk"]
    bob = 0 if w is None else abs(math.sin(w * math.tau)) * 1.4
    up = bob + 0.7 * p["breath"] - (4 * c if row == 0 else 0) * 0.6 - 9 * k - (5 if row == 2 and p["back"] else 0)
    lean = 5 * h * (row == 0)
    at = lambda x, y, z: (x - lean, max(1.5, y + up), z)
    for n, (x, z) in enumerate(((-10, 11), (10, 11), (-10, -11), (10, -11))):
        a = 0 if w is None else (w + (0.5 if n in (1, 2) else 0)) * math.tau
        dx, dy = (0, 0) if w is None else (-math.cos(a) * 4, max(0, math.sin(a)) * 4)
        out = 1.35 + 0.35 * k
        knee, foot = at(x * out + dx * 0.4, 15 + dy * 0.5, z * out), (x * out * 1.12 + dx, 2 + dy, z * out * 1.12)
        b.limb([at(x * 0.7, 17, z * 0.7), knee], [3.2, 2.6], "mask", 1)
        b.limb([knee, foot], [2.8, 2.2], "mask", 0.8)
        b.ell(knee, (3.0, 3.0, 3.0), "brass", 0.5)
        b.ell((foot[0] - 1, foot[1] - 0.2, foot[2]), (4.4, 1.9, 3.8), "soot", 0.8)
    b.ell(at(0, 22, 0), (15.0, 12.0, 15.0), "boiler", 1)
    b.ell(at(0, 14.6, 0), (12.5, 6.0, 12.5), "soot", 2)
    b.ell(at(0, 22.4, 0), (15.7, 1.5, 15.7), "brass", 0.4)
    b.ell(at(0, 33.0, 0), (8.6, 3.0, 8.6), "soot", 1.5)
    b.limb([at(5, 33, -4), at(6, 42, -4)], [2.8, 2.8], "copper", 0.8)
    b.ell(at(6, 43, -4), (4.0, 1.5, 4.0), "copper", 0.5)
    b.ell(at(-3, 36, 4), (2.6, 2.8, 2.6), "brass", 0.6)                                   # клапан
    b.ell(at(-13.4, 21, 0), (3.4, 7.6, 7.6), "soot", 0.6)                                # рама дверцы
    b.ell(at(-15.9, 21, 0), (1.8, 5.8, 5.8), "hot", 0.3)
    r = (-6 * c + 16 * h) if row == 0 else 0
    b.limb([at(6, 23, 16.5), at(-7, 22, 17.5)], [4.0, 4.0], "copper", 1)                    # цилиндр поршня
    b.limb([at(-6, 22, 17.5), at(-13 - r, 20, 17)], [1.7, 1.7], "plat", 0.4)
    b.limb([at(-14 - r, 20, 17), at(-18 - r, 19.6, 17)], [4.8, 4.8], "mask", 0.6)

    d.a[:] = b.shade(MATS, None, {"hot": -0.12 if k < 0.7 else 0.5})
    put = pen(d, b)
    if b.right[2] > 0.3 and k < 0.7:                             # прутья и глаза-угли в топке
        for z in (-3.4, 0, 3.4):
            for y in range(-6, 7):
                u, v, _ = b.spot(at(-17.8, 21 + y, z))
                put(MATS["soot"][4], (u, v), need=("hot",))
        for z in (-1.7, 1.7):                                                               # два угля смотрят как глаза
            u, v, _ = b.spot(at(-18, 23, z))
            put((255, 255, 236), (u, v), (u, v + 1), (u + 1, v), (u + 1, v + 1), need=("hot",))
    for a in range(12):                                                                     # заклёпки по обручу
        t = a * math.tau / 12
        u, v, dep = b.spot(at(math.cos(t) * 14.6, 26.6, math.sin(t) * 14.6))
        if dep > 2:
            put(MATS["boiler"][0], (u, v), need=("boiler",))
    if (row == 1 and h > 0.3) or (row == 2 and h > 0.3):
        for j in range(7):
            u, v, _ = b.spot(at(6, 47 + j * 2, -4))
            put(MATS["plat"][j % 3], (u + math.sin(j + i) * 3, v), (u + 1 + math.sin(j + i) * 3, v))


# ---------- Северин, 132 на 116
SW, SH = 132, 116
FACE = ("skin", "grey")
SHARDS = [(math.tau * (i + 0.5 * (r % 2) + 0.24 * math.sin(i * 7.1 + r * 3.3)) / 7, 0.02 + 0.27 * r + 0.07 * math.sin(i * 4.7 + r * 1.9)) for r in range(4) for i in range(7)]
METAL = ["bell", "bell", "copper", "bell", "brass", "bell", "bell", "copper", "bell", "soot", "bell"]        # из чего отлит осколок


def severin(d, p):
    row, c, h, back, roar = p["row"], p["coil"], p["hit"], p["back"], p["special"]
    b = Body(SW, SH, 110, 60, yaw=50, pitch=17)
    b.base = 3
    g = 1.86
    m = Man(b, p, g, -0.4)
    fall(b, p)
    b.shift += p["hurt"] * 2
    v = max(c, h)
    m.lean = -1.6 - p["hurt"] * 6 + ((h * 9 - c * 5) if row in (0, 3) else (h * 5 - c * 3) if row == 1 else -2 * v)
    m.legs("coatb", "boot", 3.8)
    sway = 0.0 if p["walk"] is None else math.sin(p["walk"] * math.tau) * 1.4
    # колокол за спиной: купол, плечо, талия, раструб с толстой губой
    top, low = (11.5, 38.5, 2.5), (16.5, 13.0, 4.0)
    for t, r, k in ((0.10, 5.2, 3), (0.24, 6.9, 4), (0.44, 7.5, 6), (0.64, 8.3, 6), (0.80, 9.6, 5), (0.91, 11.2, 3)):
        b.ell(m.at(*mix(top, low, t)), (r * g, 4.2 * g, r * g), "bell", k)
    b.ell(m.at(*mix(top, low, 0.985)), (12.6 * g, 1.7 * g, 12.6 * g), "brass", 0.5)
    b.ell(m.at(*mix(top, low, 0.27)), (7.9 * g, 0.8 * g, 7.9 * g), "brass", 0.4)
    b.limb([m.at(9.6, 40.6, 1), m.at(9.4, 45.4, 2.5), m.at(13.2, 45.4, 2.5), m.at(12.8, 40.6, 4)], [1.2 * g] * 4, "brass", 0.4)
    # широкие плечи, рубаха; фартук двумя полотнищами, с карманом, поясом и подпалённым краем
    b.ell(m.at(0.8, 13.0, 0), (5.4 * g, 5.6 * g, 6.6 * g), "coatb", 3)
    b.ell(m.at(0.6, 21.0, 0), (5.6 * g, 6.6 * g, 8.4 * g), "coatb", 3)
    b.slab(m.at(-4.4, 20.4, 0.2), (1.5 * g, 5.0 * g, 4.6 * g), "leather", 1.2, lean=-6)
    b.slab(m.at(-3.4 + sway * 0.3, 8.4, -3.3), (2.6 * g, 4.6 * g, 3.4 * g), "leather", 3.0, yaw=10, lean=5)
    b.slab(m.at(-3.8 - sway * 0.3, 8.2, 3.7), (2.6 * g, 4.9 * g, 3.8 * g), "leather", 3.0, yaw=-10, lean=6)
    b.ell(m.at(-2.6, 10.6, 0.3), (4.8 * g, 5.4 * g, 6.8 * g), "leather", 4)
    b.slab(m.at(-6.3 - sway * 0.3, 9.4, 4.6), (1.5 * g, 1.7 * g, 1.8 * g), "hide", 0.4, yaw=-14, lean=6)
    b.ell(m.at(-0.6, 14.4, 0.1), (6.3 * g, 1.3 * g, 7.4 * g), "hide", 0.4)
    b.slab(m.at(-7.0, 14.5, 0.8), (0.8 * g, 1.7 * g, 1.6 * g), "brass", 0.3)
    for z in (-3.6, 4.2):                                                                 # ремни держат колокол
        b.limb([m.at(-6.0, 17.5, z * 0.8), m.at(-4.6, 24.6, z * 1.1), m.at(0.5, 28.0, z * 1.25), m.at(6.0, 26.5, z * 1.2)], [1.05 * g] * 4, "hide", 0.3)
    b.limb([m.at(-3.6, 25.4, -3), m.at(-4.6, 24.6, 0), m.at(-3.6, 25.4, 3)], [1.5 * g] * 3, "shirt", 0.6)
    b.ell(m.at(0.4, 26.6, 0), (4.6 * g, 2.0 * g, 5.4 * g), "shirt", 1.0)
    # голова: скулы, нос с горбинкой, глубокие глазницы, волосы прядями назад, борода клином
    b.ell(m.at(-1.8, 32.6, 0), (4.4 * g, 5.4 * g, 4.3 * g), "skin", 1)
    b.ell(m.at(-4.6, 34.9, 0), (1.5 * g, 1.0 * g, 3.4 * g), "skin", 0.8)
    for z in (-2.7, 2.7):
        b.ell(m.at(-4.2, 31.3, z), (1.6 * g, 1.3 * g, 1.4 * g), "skin", 0.8)
    b.limb([m.at(-5.7, 34.0, 0.1), m.at(-7.6, 31.4, 0.1)], [0.8 * g, 1.15 * g], "skin", 0.8)
    b.ell(m.at(1.2, 35.0, 0), (4.8 * g, 4.4 * g, 4.8 * g), "grey", 0.6)
    for z, y in ((-3.6, 36.4), (-1.2, 37.8), (1.4, 37.8), (3.8, 36.4)):
        b.limb([m.at(-4.2, y - 0.4, z), m.at(-0.6, y + 1.4, z * 1.1), m.at(4.4, y - 1.8, z * 1.15), m.at(6.6, y - 7.0, z * 0.9)], [0.9 * g, 1.5 * g, 1.6 * g, 0.8 * g], "grey", 0.5)
    b.limb([m.at(-1.8, 34.4, 4.3), m.at(-2.6, 29.0, 3.8), m.at(-4.4, 27.2, 2.0)], [1.0 * g, 1.3 * g, 1.4 * g], "grey", 0.8)
    b.limb([m.at(-1.8, 34.4, -4.3), m.at(-2.6, 29.0, -3.8), m.at(-4.4, 27.2, -2.0)], [1.0 * g, 1.3 * g, 1.4 * g], "grey", 0.8)
    b.limb([m.at(-5.0, 27.8, 0), m.at(-6.4, 22.8, 0.2)], [2.3 * g, 0.7 * g], "grey", 0.8)
    b.limb([m.at(-6.4, 30.2, 0.1), m.at(-5.2, 29.0, 2.8)], [0.9 * g, 0.7 * g], "grey", 0.5)
    b.limb([m.at(-6.4, 30.2, 0.1), m.at(-5.2, 29.0, -2.6)], [0.9 * g, 0.7 * g], "grey", 0.5)
    b.ell(m.at(-0.6, 32.0, 4.9), (1.3 * g, 1.8 * g, 0.9 * g), "plat", 0.3)
    b.limb([m.at(-0.8, 30.6, 5.0), m.at(-1.0, 27.6, 4.8)], [0.7 * g, 0.4 * g], "plat", 0.3)        # потёк
    b.ell(m.at(-0.6, 32.0, -4.9), (1.3 * g, 1.8 * g, 0.9 * g), "plat", 0.3)
    # железная рука с литейным молотом: наплечник в три пластины, поршень вдоль предплечья, гранёный боёк
    s = m.dx[1] * 0.3
    elbow, hand, head = (0.6, 16.5, 12.5), (-4.5 + s, 11.0, 13.2), (-8.5 + s, 7.6, 12.2)
    if row in (0, 3):
        elbow = mix(elbow, (1.5, 27, 11), max(c, 0.4 * h))
        hand = mix(mix(hand, (4, 35, 9), c), (-14, 13, 8), h)
        head = mix(mix(head, (13, 42, 9), c), (-22, 9.0, 6), h)
    if row == 1:                                                                         # рука вылетает на цепи
        elbow = mix(elbow, (-3, 21, 11), v)
        hand = mix(mix(hand, (3, 19, 13), c), (-24, 19, 7), h)
        head = mix(head, (4, 4.8, 14), v)
    if row == 2:                                                                         # поднял молот вверх: команда цеху
        elbow, hand, head = mix(elbow, (-1, 25, 11.5), v), mix(hand, (-5, 35, 10), v), mix(head, (-7, 45, 10), v)
    b.ell(m.at(0.8, 25.4, 7.6), (4.3 * g, 2.6 * g, 4.0 * g), "mask", 0.3)
    b.ell(m.at(0.7, 23.2, 9.0), (4.0 * g, 2.3 * g, 3.6 * g), "mask", 0.3)
    b.ell(m.at(0.6, 21.2, 9.8), (3.5 * g, 2.1 * g, 3.1 * g), "mask", 0.3)
    b.ell(m.at(-0.6, 26.6, 9.0), (1.0 * g,) * 3, "brass", 0.2)
    b.limb([m.at(0.5, 21.5, 9.8), m.at(*elbow)], [2.0 * g, 1.9 * g], "soot", 0.3)
    b.ell(m.at(*elbow), (2.7 * g,) * 3, "brass", 0.3)
    b.limb([m.at(*mix(elbow, hand, 0.2)), m.at(*mix(elbow, hand, 0.8))], [2.7 * g, 2.2 * g], "mask", 0.3)
    b.limb([m.at(elbow[0] - 1, elbow[1] + 1, elbow[2] + 2.4), m.at(hand[0] - 0.4, hand[1] + 1, hand[2] + 1.9)], [0.8 * g, 0.8 * g], "copper", 0.2)
    b.ell(m.at(*mix(elbow, hand, 0.84)), (2.6 * g, 2.0 * g, 2.6 * g), "brass", 0.3)
    b.ell(m.at(*hand), (2.6 * g, 2.4 * g, 2.7 * g), "soot", 0.4)
    for z in (-1.5, 0.2, 1.8):                                                            # пальцы
        b.ell(m.at(hand[0] - 2.0, hand[1] - 0.5, hand[2] + z), (1.3 * g, 1.5 * g, 0.9 * g), "mask", 0.3)
    grip = hand if row != 1 or v < 0.3 else (4, 13, 13.5)
    b.limb([m.at(*grip), m.at(*head)], [1.0 * g, 1.0 * g], "door", 0.4)
    b.slab(m.at(*head), (4.6 * g, 2.5 * g, 2.5 * g), "soot", 0.8, yaw=24)
    for q in (-1, 1):
        b.slab(m.at(head[0] + q * 4.4, head[1], head[2] - q * 1.9), (1.3 * g, 3.1 * g, 3.1 * g), "mask", 0.3, yaw=24)
    b.slab(m.at(*head), (0.9 * g, 2.9 * g, 2.9 * g), "brass", 0.2, yaw=24)
    # живая рука: дальняя, рукав закатан, держит мел
    e2, h2 = (2.0, 17.5, -11), (-4 - s, 12.5, -11.5)
    if row == 2:
        e2, h2 = mix(e2, (-2, 20, -11), v), mix(h2, (-11, 23 - 6 * h, -8), v)
    if row in (0, 3):
        h2 = mix(h2, (-5, 21, -9), v)
    m.arm(-1, e2, h2, "coatb", 3.0)
    b.ell(m.at(*mix(e2, h2, 0.45)), (2.5 * g, 2.2 * g, 2.5 * g), "shirt", 0.4)

    # место на колоколе: угол вокруг оси и доля высоты, поэтому осколки едут вместе с ним
    hi, lo = np.array(m.at(*top)), np.array(m.at(*low))
    tall = np.linalg.norm(hi - lo)
    axis = (lo - hi) / tall
    side = np.cross(axis, [0.0, 0.0, 1.0])
    side /= np.linalg.norm(side)
    other = np.cross(axis, side)

    def plates(w):
        q = w - hi
        t, a = q @ axis / tall, np.arctan2(q @ other, q @ side)
        far = []
        for sa, st in SHARDS:
            da = (a - sa + math.pi) % math.tau - math.pi
            far.append(np.hypot(da * (4.5 + 5.5 * np.clip(t, 0, 1)) * g, (t - st) * tall))
        far = np.array(far)
        order = np.sort(far, 0)
        return far.argmin(0), order[1] - order[0]

    def tint(name, q, n, w):
        name = name.copy()
        on = name == "bell"
        if on.any():
            who, gap = plates(w[on])
            got = np.array(METAL, object)[who * 5 % len(METAL)]
            got[(gap < 1.1) & (who % 3 == 0)] = "plat"
            name[on] = got
        return name

    def relief(name, q, n, w):
        out = np.zeros(len(name))
        # ткань: косые складки, кожа: тяжёлые заломы и потёртая грудь
        x, y, z = q[:, 0], q[:, 1], q[:, 2]
        cloth = name == "coatb"
        out[cloth] = 0.22 * np.sin(y * 0.85 + z * 0.5 + 1.4 * np.sin(z * 0.45))[cloth] - 0.06
        hide = name == "leather"
        out[hide] = (0.11 * np.sin(z * 0.55 + 1.1 * np.sin(y * 0.22)) + 0.10 * noise(q * 0.8, 3.0) + 0.012 * y)[hide]
        for k in ("mask", "soot"):                                                       # железо: резкий блик и чёрный провал
            on = name == k
            out[on] = 0.30 * np.clip(n[on] @ np.array([-0.42, 0.80, 0.43]), 0, 1) ** 6 - 0.12
        hair = name == "grey"
        out[hair] = 0.14 * np.sin(z * 1.5 + x * 0.3)[hair] - 0.04
        near = np.linalg.norm(w - hi - ((w - hi) @ axis)[:, None] * axis, axis=1) < 13.5 * g
        ring = near & np.isin(name, ["bell", "copper", "soot", "brass", "plat"]) & ((w - hi) @ axis > -1) & (n @ np.array([1.0, 0, 0]) > -2)
        ring &= np.isin(name, ["bell", "copper", "plat"])
        if ring.any():
            who, gap = plates(w[ring])
            step = np.array([0.10, -0.12, 0.02, 0.14, -0.05])[who % 5]                   # каждый осколок стоит под своим углом
            out[ring] = step + np.where(gap < 1.9, -0.5, np.where(gap < 3.4, 0.12, 0.0)) + np.where(name[ring] == "plat", 0.55, 0.0)
        return out

    d.a[:] = b.shade(MATS, tint, relief=relief, deep=1.0)
    put = pen(d, b)
    shut = p["blink"] or p["fall"] > 0.4 or p["hurt"] == 1
    for side in (-1, 1):
        u, w, _ = b.spot(m.at(-6.0, 33.0, side * 2.3 + 0.1))
        o = 1 if side > 0 else -1
        if shut:
            put(INK, (u - 1, w), (u, w), (u + 1, w))
        else:
            put(WHITE, (u - 1, w), (u, w), (u + 1, w), need=FACE)
            put((70, 112, 150), (u, w), (u, w + 1), need=FACE)
            put(INK, (u - 1, w - 1), (u, w - 1), (u + 1, w - 1), need=FACE)
            put(MATS["skin"][3], (u - 1, w + 2), (u, w + 2), (u + 1, w + 2), need=FACE)       # усталые мешки под глазами
        for k in range(-1, 4):
            put(MATS["grey"][1 if k < 2 else 2], (u + k * o, w - 2 - (k > 1)), (u + k * o, w - 3 - (k > 1)), need=FACE)
    if roar or (h > 0.6 and row in (0, 3)):
        u, w, _ = b.spot(m.at(-6.6, 28.6, 0.2))
        put((96, 44, 46), *[(u + x, w + y) for x in range(-1, 3) for y in range(0, 3)])
        put(WHITE, (u, w), (u + 1, w))
    if row == 1 and h > 0.3:                                                              # цепь от локтя до кулака
        a, e = b.spot(m.at(*elbow)), b.spot(m.at(*hand))
        for i in range(0, 30):
            q = mix(a[:2], e[:2], i / 29)
            put(MATS["mask"][0 if i % 4 < 2 else 4], q, (q[0], q[1] + 1))


JOBS = {"founder": (founder, 60, 54, NEW), "furnace_machine": (machine, 72, 64, NEW), "boss_severin": (severin, SW, SH, boss_rows())}


def one(name):
    draw, w, h, rows = JOBS[name]
    sheet(draw, w, h, rows).save(OUT / (name + ".png"))


if __name__ == "__main__":
    import sys
    with ProcessPoolExecutor(3) as pool:
        list(pool.map(one, sys.argv[1:] or list(JOBS)))
