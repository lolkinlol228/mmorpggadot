"""Литейная: литейщик с ковшом, машина Северина и сам Северин. Лепка одним телом (sculpt.py), смотрят влево.

    python art/foes/foundry.py [имя ...]      # пишет листы в assets/custom/actors
"""
import math
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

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
def severin(d, p):
    row, c, h, back, roar = p["row"], p["coil"], p["hit"], p["back"], p["special"]
    b = Body(SW, SH, 110, 62, yaw=50, pitch=14)
    b.base = 3
    g = 1.86
    m = Man(b, p, g, -0.4)
    fall(b, p)
    b.shift += p["hurt"] * 2
    v = max(c, h)
    m.lean = -0.6 - p["hurt"] * 6 + ((h * 9 - c * 5) if row in (0, 3) else (h * 5 - c * 3) if row == 1 else -2 * v)
    m.legs("coatb", "boot", 3.8)
    sway = 0.0 if p["walk"] is None else math.sin(p["walk"] * math.tau) * 1.4
    # колокол из осколков за спиной, на ремнях
    top, low = (12.0, 36.5, 1.5), (15.5, 13.5, 1.5)
    for t, r in ((0.06, 5.6), (0.22, 7.2), (0.42, 7.9), (0.64, 8.8), (0.84, 10.6)):
        q = mix(top, low, t)
        b.ell(m.at(*q), (r * g, 5.2 * g, r * g), "bell", 7.0)
    b.ell(m.at(*mix(top, low, 0.97)), (12.8 * g, 1.9 * g, 12.8 * g), "bell", 5.0)
    b.ell(m.at(*mix(top, low, 0.90)), (12.0 * g, 0.7 * g, 12.0 * g), "brass", 0.4)
    b.ell(m.at(*mix(top, low, 0.24)), (7.9 * g, 0.7 * g, 7.9 * g), "brass", 0.4)
    b.limb([m.at(11.4, 41, -1), m.at(11.2, 43.6, 1.5), m.at(11.4, 41, 4)], [1.1 * g] * 3, "brass", 0.6)
    # рубаха, долгополый фартук мастера
    b.ell(m.at(0.6, 13.5, 0), (5.6 * g, 6.0 * g, 6.8 * g), "coatb", 4)
    b.ell(m.at(0.2, 20.6, 0), (5.8 * g, 7.4 * g, 7.8 * g), "coatb", 4)
    b.ell(m.at(-2.8, 18.0, 0.3), (4.2 * g, 8.4 * g, 5.6 * g), "leather", 1.0)
    b.ell(m.at(-2.9 + sway * 0.2, 8.6, 0.3), (4.6 * g, 7.0 * g, 6.6 * g), "leather", 3)
    b.ell(m.at(-0.2, 14.6, 0.1), (6.2 * g, 1.2 * g, 7.3 * g), "hide", 0.6)
    b.ell(m.at(-6.6, 14.6, 0.6), (1.0 * g, 1.6 * g, 1.6 * g), "brass", 0.4)
    for z in (-3.4, 4.0):
        b.limb([m.at(-5.4, 20, z * 0.8), m.at(-2.4, 26.6, z * 1.2), m.at(4.4, 26.0, z * 1.2)], [0.95 * g] * 3, "hide", 0.5)
    b.ell(m.at(0, 26.4, 0), (4.4 * g, 2.2 * g, 4.9 * g), "shirt", 1.4)
    # голова: сухое лицо, седые волосы назад, короткая борода, уши залиты платиной
    b.ell(m.at(-1.6, 32.4, 0), (4.6 * g, 5.7 * g, 4.6 * g), "skin", 1)
    b.ell(m.at(-6.2, 31.6, 0.2), (1.5 * g, 1.7 * g, 1.1 * g), "skin", 1.0)
    b.ell(m.at(0.9, 34.6, 0), (5.0 * g, 4.6 * g, 5.0 * g), "grey", 1)
    b.ell(m.at(-1.8, 37.4, 0), (4.0 * g, 1.7 * g, 4.2 * g), "grey", 1.6)
    b.ell(m.at(4.0, 31.0, 0), (2.6 * g, 4.4 * g, 4.0 * g), "grey", 2)
    b.ell(m.at(-4.4, 28.0, 0), (2.4 * g, 2.0 * g, 3.0 * g), "grey", 1.2)
    b.limb([m.at(-4.8, 27.4, 0), m.at(-5.6, 24.4, 0)], [1.7 * g, 0.7 * g], "grey", 1.2)
    b.ell(m.at(-0.9, 32.0, 4.5), (1.3 * g, 1.7 * g, 1.0 * g), "plat", 0.4)
    b.ell(m.at(-0.9, 32.0, -4.5), (1.3 * g, 1.7 * g, 1.0 * g), "plat", 0.4)
    # железная рука с литейным молотом: ближняя
    s = m.dx[1] * 0.3
    elbow, hand, head = (0, 16.5, 11.5), (-4.5 + s, 11.5, 12.5), (-9.5 + s, 4.6, 13.5)
    if row in (0, 3):
        elbow = mix(elbow, (1.5, 27, 11), max(c, 0.4 * h))
        hand = mix(mix(hand, (4, 35, 9), c), (-14, 13, 8), h)
        head = mix(mix(head, (13, 42, 9), c), (-24, 4.5, 6), h)
    if row == 1:                                                                         # рука вылетает на цепи
        elbow = mix(elbow, (-3, 21, 11), v)
        hand = mix(mix(hand, (3, 19, 13), c), (-24, 19, 7), h)
        head = mix(head, (4, 4.6, 14), v)
    if row == 2:                                                                         # поднял молот вверх: команда цеху
        elbow, hand, head = mix(elbow, (-1, 25, 11.5), v), mix(hand, (-5, 35, 10), v), mix(head, (-7, 45, 10), v)
    b.ell(m.at(0.6, 23.6, 7.8), (3.7 * g, 3.4 * g, 3.4 * g), "mask", 1)
    b.limb([m.at(0.5, 22.5, 8.4), m.at(*elbow)], [2.5 * g, 2.2 * g], "mask", 0.8)
    b.ell(m.at(*elbow), (2.8 * g,) * 3, "brass", 0.6)
    b.limb([m.at(*elbow), m.at(*hand)], [2.3 * g, 2.1 * g], "mask", 0.8)
    b.ell(m.at(*hand), (2.9 * g, 2.7 * g, 2.9 * g), "mask", 0.6)
    grip = hand if row != 1 or v < 0.3 else (4, 13, 13.5)
    b.limb([m.at(*grip), m.at(*head)], [1.0 * g, 1.0 * g], "door", 0.4)
    b.limb([m.at(head[0] - 4.0, head[1], head[2] + 0.6), m.at(head[0] + 4.0, head[1], head[2] - 0.6)], [3.2 * g, 3.2 * g], "soot", 0.5)
    for q in (-1, 1):
        b.ell(m.at(head[0] + q * 4.4, head[1], head[2] - q * 0.6), (1.0 * g, 3.4 * g, 3.4 * g), "mask", 0.3)
    # живая рука: дальняя, держит мел
    e2, h2 = (2.5, 17.5, -10), (-3 - s, 12.5, -10.5)
    if row == 2:
        e2, h2 = mix(e2, (-2, 20, -11), v), mix(h2, (-11, 23 - 6 * h, -8), v)
    if row in (0, 3):
        h2 = mix(h2, (-5, 21, -9), v)
    m.arm(-1, e2, h2, "coatb", 2.8)

    d.a[:] = b.shade(MATS, bell_tint)
    put = pen(d, b)
    for a, e in SEAMS:                                                                    # платиновые швы между осколками
        n = 26
        for i in range(n + 1):
            q = mix(a, e, i / n)
            u, w, dep = b.spot(m.at(*q))
            put(MATS["plat"][1 if i % 5 else 0], (u, w), need=("bell",))
    shut = p["blink"] or p["fall"] > 0.4 or p["hurt"] == 1
    for side in (-1, 1):
        u, w, _ = b.spot(m.at(-6.0, 33.0, side * 2.3 + 0.1))
        o = 1 if side > 0 else -1
        if shut:
            put(INK, (u - 1, w), (u, w), (u + 1, w))
        else:
            put(WHITE, (u - 1, w), (u, w), (u + 1, w), (u, w + 1), need=FACE)
            put((70, 112, 150), (u, w + 1), (u, w), need=FACE)
            put(INK, (u - 1, w - 1), (u, w - 1), (u + 1, w - 1), (u, w), need=FACE)
            put(MATS["skin"][3], (u - 1, w + 2), (u, w + 2), (u + 1, w + 2))                  # усталые мешки под глазами
        for k in range(-1, 4):
            put(MATS["grey"][2], (u + k * o, w - 3 - (k > 1)), (u + k * o, w - 4 - (k > 1)), need=FACE)
    u, w, _ = b.spot(m.at(-6.6, 28.8, 0.2))
    if roar or (h > 0.6 and row in (0, 3)):
        put((96, 44, 46), *[(u + x, w + y) for x in range(-1, 3) for y in range(0, 3)])
        put(WHITE, (u, w), (u + 1, w))
    else:
        put(MATS["skin"][4], (u - 1, w), (u, w), (u + 1, w))
    if row == 1 and h > 0.3:                                                              # цепь от локтя до кулака
        a, e = b.spot(m.at(*elbow)), b.spot(m.at(*hand))
        for i in range(0, 30):
            q = mix(a[:2], e[:2], i / 29)
            put(MATS["mask"][0 if i % 4 < 2 else 4], q, (q[0], q[1] + 1))


FACE = ("skin", "grey")
SEAMS = [((13, 33, 9), (15.5, 26, 9)), ((15.5, 26, 9), (13, 14, 14)), ((15.5, 26, 9), (21, 22, 7.6)), ((21, 22, 7.6), (24, 14, 9)), ((15.5, 26, 9), (18, 34, 6.6))]


def bell_tint(name, q, n, w):
    """Осколки разного цвета: старая бронза, медь с зеленью, свежая латунь."""
    name = name.copy()
    f = noise(w * 0.42, 5.0)
    here = name == "bell"
    name[here & (f > 0.5)] = "copper"
    name[here & (f < -0.62)] = "brass"
    return name


JOBS = {"founder": (founder, 60, 54, NEW), "furnace_machine": (machine, 72, 64, NEW), "boss_severin": (severin, SW, SH, boss_rows())}


def one(name):
    draw, w, h, rows = JOBS[name]
    sheet(draw, w, h, rows).save(OUT / (name + ".png"))


if __name__ == "__main__":
    import sys
    with ProcessPoolExecutor(3) as pool:
        list(pool.map(one, sys.argv[1:] or list(JOBS)))
