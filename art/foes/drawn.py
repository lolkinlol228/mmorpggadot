"""Кого в мелкой основе не узнать, тот нарисован с нуля: краб, летучая мышь, оса, Панцирник, Звонарь.
Правило: одна ясная примета на силуэт (клешни, крылья, полосы, панцирь, колокол) и разный цвет у разных частей."""
import math

import numpy as np

from kit import BLACK, GLOW, HOT, WHITE, R, ramp, feet

R.update({k: ramp(v, 200) for k, v in {
    "shellred": "f09a5c d0593c 8f3540 3a1c2c", "clawred": "ffb878 e87a48 a8443c 3a1c2c", "crabbelly": "f6dfae d8b07c a07858 4a2c30",
    "bathide": "a48ec4 6f5a96 463a68 1f1a30", "batwing": "e0787a b04858 70304c 2a1830",
    "gold2": "ffe27a f2b838 b87428 3a2420", "stripe": "5c4a58 3a2e3e 281f2c 17121c", "glass": "f4fcfc c4dce4 8cb0c4 40586c",
    "plate": "c8d8c4 86a698 527468 20343a", "plate2": "a6bcb0 688c84 42605c 20343a", "hide": "c89a70 94684c 644238 2e2028",
    "habit": "86a4b8 4e6c86 344a64 1a2234", "bronze": "ffe08a e0a040 9c6430 3c2418", "mask": "f4ecd4 d0c0a0 948070 3a3038"}.items()})


def stamp(d, x, y, rows, role, flip=False, extra=None):
    """Пиксельная карта: h свет, m основной, d тень, o контур."""
    inks = {"h": R[role][0], "m": R[role][1], "d": R[role][2], "o": R[role][3], "k": BLACK, "w": WHITE, **(extra or {})}
    for j, row in enumerate(rows):
        for i, c in enumerate(row[::-1] if flip else row):
            if c != ".":
                d.dots(inks[c], (x + i, y + j))


turn = lambda rows: ["".join(r[i] for r in rows) for i in range(len(rows[0]) - 1, -1, -1)]   # против часовой: кончик вверх становится кончиком влево

# ---------- краб, 36 на 26, лицом к зрителю
CLAW = {"open": [".oo...oo.", "ohmo.omdo", "ohmo.omdo", "ohmmo.odo", "ohmmmomdo", "ohmmmmmdo", ".ohmmmddo", "..ommddo.", "...oooo.."],
        "shut": ["...ooo...", "..ohmoo..", ".ohmmomo.", "ohmmmomdo", "ohmmmomdo", "ohmmmmmdo", ".ohmmmddo", "..ommddo.", "...oooo.."],
        "mini": [".o..oo.", "oho.omo", "ohmoomo", "ohmmmdo", ".ommdo.", "..ooo.."]}


def crab(d, p):
    G, k = 25, p["fall"]
    guard, side = p["row"] == 2 and (p["coil"] or p["hit"]), p["row"] == 1
    x = -p["hit"] * (3 if side else 1) + p["coil"] * (2 if side else 1) + p["hurt"]
    y = round(1 + p["coil"] - p["breath"] + k * 4 + p["hurt"])
    c, w = 19 + round(x), p["walk"]
    for s in (-1, 1):                                                  # острые лапы с высоким коленом
        for i in range(3):
            a = 0 if w is None else (w + i / 3 + (s > 0) * 0.5) * math.tau
            up = 0 if w is None else max(0, math.cos(a)) * 2
            tip = (c + s * (7 + i * 4) + (0 if w is None else math.sin(a) * 1.5), G - up - (i == 2))
            knee = (c + s * (8 + i * 3), 19 + y * 0.5 - i + 2 * k)
            d.part("shellred", ("l", [(c + s * (5 + i), 18 + y * 0.8), knee, tip], 1), tone=1 if i else 0)
    if k < 0.6:
        for s in (-1, 1):
            d.part("shellred", ("l", [(c + s * 3, 9 + y), (c + s * 4, 6 + y)], 1), tone=1)
    # щит шире спереди, зубцы по краю
    d.part("shellred", ("p", [(c - 5, 8 + y), (c + 5, 8 + y), (c + 8, 10 + y), (c + 11, 10 + y), (c + 9, 15 + y), (c + 5, 19 + y), (c - 5, 19 + y), (c - 9, 15 + y), (c - 11, 10 + y), (c - 8, 10 + y)]), lit=2, dark=2)
    d.dots("shellred", (c - 4, 10 + y), (c - 3, 10 + y), (c + 3, 11 + y), (c, 12 + y), (c - 6, 12 + y), (c + 6, 13 + y), tone=0)
    d.dots("shellred", (c - 1, 9 + y), (c + 5, 10 + y), (c + 8, 12 + y), (c - 8, 13 + y), tone=2)
    d.part("crabbelly", ("p", [(c - 6, 16 + y), (c + 6, 16 + y), (c + 5, 19 + y), (c - 5, 19 + y)]), line=False)
    d.dots(BLACK, *[(c + i, 16 + y) for i in range(-3, 4)], (c - 2, 17 + y), (c + 2, 17 + y))
    if k < 0.6:                                                        # глаза на стебельках, верхнее веко хмурое
        for s in (-1, 1):
            e = c + s * 4
            d.part("crabbelly", ("r", [e - 1, 4 + y, e + 1, 6 + y]), tone=0)
            if p["blink"]:
                d.dots(BLACK, (e - 1, 5 + y), (e, 5 + y), (e + 1, 5 + y))
            else:
                d.dots(BLACK, (e, 5 + y), (e, 6 + y), (e - s, 4 + y), (e, 4 + y), (e - s, 5 + y), (e + s, 3 + y))
    lift = -4 * p["coil"] + 4 * k + (1 if w is not None and math.sin(w * math.tau) > 0 else 0)
    # правая клешня меньше
    rx, ry = c + 10, round(7 + y + lift * 0.6)
    d.part("clawred", ("l", [(c + 9, 14 + y), (c + 13, ry + 5)], 2), dark=1)
    stamp(d, rx, ry, CLAW["mini"], "clawred", True)
    # левая бьёт
    if guard:
        shape, lx, ly = CLAW["shut"], c - 8 - 2 * (p["hit"] > 0.4), 9 + y
    elif p["hit"] > 0.4:
        shape, lx, ly = turn(CLAW["shut" if p["i"] > 3 else "open"]), c - 18, 12 + y
    else:
        shape, lx, ly = CLAW["open"], c - 18, round(6 + y + lift)
    lx = max(1, lx)
    d.part("clawred", ("l", [(c - 8, 14 + y), (lx + 5, ly + 7)], 3), dark=1)
    stamp(d, lx, ly, shape, "clawred")


# ---------- летучая мышь, 36 на 26, лицом к зрителю
def bat(d, p):
    k = p["fall"]
    flap = [0, 1, 2, 1, 0, -1, -2, -1][p["i"]] if p["walk"] is not None else (2 if p["coil"] else (-2 if p["hit"] > 0.4 else p["i"] % 2))
    c, y = 17.5, round(-p["coil"] * 1.5 + p["hit"] * 2 - p["hurt"] + k * 8)
    t = flap * 1.7
    for s in (-1, 1):
        q = lambda a, b: (c + s * a, b + y)
        if k > 0.4:
            wing = [q(3, 13), q(8, 11), q(16, 14), q(13, 15), q(9, 14), q(5, 16)]
            fan = []
        else:                                                          # локоть вверху, край вырезан дугами
            wrist, tipp = (8, 5 - t * 0.9), (16.2, 8 - t * 1.1)
            wing = [q(3, 11), q(*wrist), q(*tipp), q(15.5, 15 - t), q(13, 12.5 - t * 0.8), q(11, 17 - t * 0.6), q(8.5, 14 - t * 0.4), q(6, 18 - t * 0.2), q(3, 16)]
            fan = [(15.5, 14 - t), (11, 16 - t * 0.6), (6, 17 - t * 0.2)]
        d.part("batwing", ("p", wing), lit=1, dark=1)
        for f in fan:
            d.part("bathide", ("l", [q(*wrist), q(*f)], 1), line=False, tone=2)
        if fan:
            d.part("bathide", ("l", [q(3, 11), q(*wrist), q(*tipp)], 1), line=False, tone=1)
            d.dots(WHITE, q(8, 4 - t * 0.9))
    d.part("bathide", ("e", [c - 3.5, 11 + y, c + 3.5, 20 + y]), lit=1, dark=2)
    for s in (-1, 1):
        d.dots("bathide", (c + s * 1.5, 21 + y), (c + s * 1.5, 22 + y * (k < 0.5) + 0), tone=3)
        d.part("bathide", ("p", [(c + s * 1.5, 7 + y), (c + s * 4.5, 1 + y + k * 3), (c + s * 5, 8 + y)]))
        d.dots("batwing", (c + s * 3.5, 5 + y), (c + s * 3.5, 6 + y), tone=0)
    d.part("bathide", ("e", [c - 4.5, 5 + y, c + 4.5, 14 + y]), lit=2, dark=1)
    if p["blink"] or k > 0.6 or p["hurt"] == 1:
        d.dots(BLACK, *[(v, 9 + y) for v in (14, 15, 16, 19, 20, 21)])
    else:                                                              # раскосые жёлтые глаза
        d.dots(BLACK, (14, 8 + y), (15, 8 + y), (16, 9 + y), (21, 8 + y), (20, 8 + y), (19, 9 + y), (16, 10 + y), (19, 10 + y))
        d.dots(GLOW, (14, 9 + y), (15, 9 + y), (20, 9 + y), (21, 9 + y), (15, 10 + y), (20, 10 + y))
    if p["hit"] > 0.4 or p["coil"] > 0.7:
        d.dots((96, 30, 44), *[(v, u + y) for v in range(16, 20) for u in (12, 13)])
        d.dots(WHITE, (16, 12 + y), (19, 12 + y), (16, 13 + y), (19, 13 + y))
    else:
        d.dots(BLACK, *[(v, 12 + y) for v in range(15, 21)])
        d.dots(WHITE, (16, 13 + y), (19, 13 + y))


# ---------- оса, 28 на 26, боком
def wasp(d, p):
    k = p["fall"]
    x = p["coil"] * 2 - p["hit"] * 3 + p["hurt"] * 2
    y = p["coil"] * 1 - p["breath"] + k * 8 - 1 + (0 if p["walk"] is None else math.sin(p["walk"] * math.tau) * 0.9)
    x, y = round(x), round(y)
    sting = p["coil"] + p["hit"]
    up = p["i"] % 2 == 0 or p["coil"] > 0.8
    q = lambda pts: [(a + x, b + y) for a, b in pts]
    if k >= 0.7:
        wings = [[(13, 14), (22, 11), (26, 13), (24, 15), (14, 16)]]
    elif up:
        wings = [[(13, 11), (15, 2), (19, 0), (22, 2), (21, 6), (15, 12)], [(11, 11), (8, 3), (11, 0), (14, 3), (14, 11)]]
    else:
        wings = [[(13, 11), (21, 5), (26, 5), (26, 9), (22, 11), (15, 12)], [(12, 11), (17, 3), (21, 2), (22, 5), (15, 11)]]
    for w in wings:
        d.part("glass", ("p", q(w)), lit=1, dark=1)
        d.part("glass", ("l", q([w[0], w[2]]), 1), line=False, tone=2)
    # брюшко каплей: полосы поперёк, жало уходит вперёд при ударе
    ax, ay, a = 17, 13, math.radians(38 + 74 * min(1, sting)) if k < 0.7 else math.radians(4)
    c, s = math.cos(a), math.sin(a)
    at = lambda u, v: (ax + u * c - v * s + x, ay + u * s + v * c + y)
    d.part("gold2", ("p", [at(-1, -1), at(2, -3), at(5, -3), at(8, -1.6), at(10, 0), at(8, 1.6), at(5, 3), at(2, 3), at(-1, 1)]), lit=1, dark=1)
    for u, v in ((2.4, 3), (5.2, 3), (7.8, 1.7)):
        d.part("stripe", ("l", [at(u, -v), at(u + 0.4, 0), at(u, v)], 1), line=False, tone=1)
    d.part("stripe", ("l", [at(10, 0), at(12.5, 0)], 1), line=False, tone=3)
    for i in range(3):                                                 # лапки
        d.dots("stripe", (11 + i * 2 + x, 16 + y), (11 + i * 2 + x - (k < 0.5), 17 + y), (10 + i * 2 + x, 18 + y), tone=2)
    d.part("stripe", ("e", [9 + x, 9 + y, 16 + x, 15 + y]), lit=2)
    d.dots("gold2", (11 + x, 10 + y), (12 + x, 10 + y), (13 + x, 10 + y), (14 + x, 11 + y), (12 + x, 11 + y), (13 + x, 11 + y), tone=1)
    d.part("gold2", ("e", [3 + x, 9 + y, 9 + x, 15 + y]), lit=1, dark=1)
    if p["blink"] or k > 0.6:
        d.dots(BLACK, (4 + x, 12 + y), (5 + x, 12 + y), (6 + x, 12 + y))
    else:
        d.dots(BLACK, *[(v + x, u + y) for v in (4, 5, 6) for u in (11, 12)], (5 + x, 13 + y), (6 + x, 10 + y))
        d.dots((255, 120, 80), (4 + x, 11 + y))
    d.dots("stripe", (5 + x, 8 + y), (4 + x, 7 + y), (3 + x, 6 + y), (2 + x, 6 + y), (7 + x, 8 + y), (7 + x, 7 + y), (6 + x, 6 + y), (5 + x, 5 + y), (3 + x, 15 + y), (4 + x, 16 + y), tone=3)


# ---------- Панцирник, 42 на 32: шипастая черепаха, панцирь приподнимается и открывает мягкое
def shell(d, p):
    G, k = 28, p["fall"]
    opened = p["special"] == "ring"
    gap = [0, 1, 3, 5, 5, 4, 2, 0][p["i"]] if opened else 0
    x = round(p["coil"] * 2 - p["hit"] * 2 + p["hurt"] * 2)
    y = round((0 if p["walk"] is None else -abs(math.sin(p["walk"] * math.tau))) - p["breath"] + p["coil"] + k * 5)
    f = feet(p, 3, 2)
    d.part("hide", ("p", [(33 + x, 21 + y), (40 + x, 24 + y), (39 + x, 25 + y), (33 + x, 25 + y)]))
    for i in (3, 2, 1, 0):
        lx = (12, 28, 17, 33)[i] + x * 0.5 + f[i][0] + (0 if not k else (-3 if i in (0, 2) else 3) * k)
        ly = G + f[i][1]
        d.part("hide", ("p", [(lx - 3, min(G - 3, 20 + y)), (lx + 2, min(G - 3, 20 + y)), (lx + 2, ly), (lx - 4, ly), (lx - 4, ly - 2)]), tone=2 if i > 1 else None, dark=1)
        if i < 2:
            d.dots(WHITE, (lx - 4, ly), (lx - 2, ly), (lx, ly))
    # голова с клювом, вытянута вперёд
    hx = 6 + x + (3 if p["coil"] > 0.5 else 0) - (1 if p["hit"] > 0.4 else 0) + round(3 * k)
    hy = 19 + y + (2 if p["hit"] > 0.4 else 0) - round(p["hurt"] * 2) + round(k)
    d.part("hide", ("l", [(hx + 3, hy + 1), (14 + x, 20 + y)], 5))
    d.part("hide", ("p", [(hx - 5, hy + 1), (hx - 3, hy - 3), (hx + 2, hy - 4), (hx + 5, hy - 1), (hx + 4, hy + 4), (hx - 2, hy + 4), (hx - 5, hy + 3)]), lit=2, dark=1)
    d.part("bone", ("p", [(hx - 4, hy - 2), (hx - 6, hy - 6), (hx - 2, hy - 3)]), tone=0)
    d.dots("hide", (hx + 1, hy - 3), (hx + 3, hy - 2), (hx + 2, hy + 1), tone=2)
    if p["blink"] or k > 0.6 or p["hurt"] == 1:
        d.dots(BLACK, (hx - 2, hy), (hx - 1, hy))
    else:
        d.dots(BLACK, (hx - 3, hy - 1), (hx - 2, hy - 1), (hx - 1, hy - 1), (hx - 1, hy))
        d.dots(GLOW, (hx - 2, hy))
    d.dots(BLACK, *[(hx - 5 + i, hy + 2) for i in range(6)])
    if p["hit"] > 0.4:
        d.dots((132, 48, 54), *[(hx - 4 + i, hy + 3) for i in range(4)])
        d.dots(WHITE, (hx - 4, hy + 3))
    if gap:                                                            # мягкая спина светится в щели
        d.part("soft", ("p", [(11 + x, 21 + y), (13 + x, 14 + y - gap), (22 + x, 11 + y - gap), (32 + x, 14 + y - gap), (35 + x, 21 + y)]), lit=2, dark=1, tone=0 if gap > 3 else None)
        d.dots(WHITE, *[(15 + x + i * 4, 19 + y) for i in range(5)])
        d.dots("soft", *[(13 + x + i * 4, 20 + y) for i in range(6)], tone=2)
    u = y - gap
    sh = lambda a, b: (a + x, max(1, b + u))
    for a, b, r in ((14, 9, 4), (20, 6, 4), (27, 8, 4), (33, 13, 4)):               # шипы гребнем
        d.part("plate", ("p", [sh(a - 2, b + 3), sh(a + 1, b - r), sh(a + 3, b + 3)]), tone=None)
    d.part("plate", ("p", [sh(11, 21), sh(10, 16), sh(13, 10), sh(18, 7), sh(24, 8), sh(30, 11), sh(35, 17), sh(37, 22), sh(24, 22)]), lit=2, dark=2)
    for pts in (((13, 10), (16, 15), (14, 20)), ((16, 15), (24, 14)), ((24, 8), (24, 14), (29, 20)), ((24, 14), (31, 13)), ((20, 15), (21, 20))):
        d.part("plate", ("l", [sh(*v) for v in pts], 1), line=False, tone=2)
    d.part("plate2", ("p", [sh(10, 19), sh(14, 21), sh(19, 20), sh(24, 22), sh(29, 20), sh(34, 22), sh(38, 21), sh(37, 24), sh(24, 24), sh(11, 23)]), lit=1, dark=1)
    d.dots("moss", sh(20, 9), sh(21, 9), sh(22, 10), sh(31, 12), sh(32, 13), sh(13, 14), tone=1, over=True)


# ---------- Звонарь, 34 на 38: горбун в рясе с большим колоколом
def bell(d, x, y, r, tilt=0.0):
    c, s = math.cos(tilt), math.sin(tilt)
    q = lambda a, b: (x + a * c - b * s, y + a * s + b * c)
    e = q(-math.sin(tilt) * r * 0.6, 2.2 * r)
    d.part("iron", ("e", [e[0] - 1, e[1] - 1, e[0] + 1, e[1] + 1]), tone=0)
    d.part("bronze", ("p", [q(-0.5 * r, 0), q(0.5 * r, 0), q(0.75 * r, 1.1 * r), q(1.2 * r, 1.9 * r), q(-1.2 * r, 1.9 * r), q(-0.75 * r, 1.1 * r)]), lit=1, dark=2)
    d.dots("bronze", *[q(i * 0.5, 1.45 * r) for i in range(int(-1.7 * r), int(1.7 * r) + 1)], tone=2, over=True)
    d.dots(WHITE, q(-0.35 * r, 0.6 * r), q(-0.4 * r, 0.9 * r))


def ringer(d, p):
    G, k = 34, p["fall"]
    ring = p["special"] == "ring"
    sway = math.sin(p["i"] / 8 * math.tau) if ring else 0
    x = round(18 + p["coil"] * 2 - p["hit"] * 2 + p["hurt"] * 2)
    bob = -abs(math.sin(p["walk"] * math.tau)) if p["walk"] is not None else -p["breath"]
    y = round(15 + bob + p["coil"] + p["hit"] * 2 + k * 11)
    a = (p["walk"] or 0) * math.tau
    step = [(-math.cos(a + o) * 4, -max(0, math.sin(a + o)) * 2) for o in (0, math.pi)] if p["walk"] is not None else [(-2 - 2 * p["hit"], 0), (2 + 2 * p["hit"], 0)]
    for i, (dx, dy) in enumerate(step[::-1]):
        d.part("leather", ("r", [x - 2 + dx - 2, G - 2 + dy, x - 2 + dx + 2, G + dy]), tone=2 - i)
    hem = round(k * 4)
    # ряса: горб сзади, книзу шире, подол рваный
    d.part("habit", ("p", [(x - 4, y + 1), (x + 2, y - 2), (x + 7, y + 1), (x + 9, y + 7), (x + 8, G - 3), (x + 6 + hem, G - 1), (x + 3, G - 3), (x, G - 1), (x - 3, G - 3), (x - 6 - hem, G - 1), (x - 5, y + 10)]), lit=1, dark=3)
    d.dots("habit", *[(x + 3, v) for v in range(y + 9, G - 3)], *[(x - 2, v) for v in range(y + 12, G - 3)], tone=2)
    if k < 0.5:
        d.part("bronze", ("l", [(x - 5, y + 9), (x + 8, y + 8)], 1), line=False, tone=2)
        d.dots("bronze", (x - 3, y + 10), (x - 3, y + 11), (x - 3, y + 12), tone=1)
    # рука с колоколом
    if k >= 0.6:
        hand, tilt = (5, G - 8), 0.5
    elif ring:
        hand, tilt = (x - 11, y - 2 - round(abs(sway) * 2)), sway * 0.8
    elif p["coil"]:
        hand, tilt = (x - 9 - round(2 * p["coil"]), y + 3 - round(9 * p["coil"])), 0.6 * p["coil"]
    elif p["hit"]:
        hand, tilt = [((x - 11, y + 2), 0.9), ((x - 11, y + 5), 0.4), ((x - 10, y + 6), -0.3), ((x - 9, y + 7), 0.1)][p["i"] - 4]
    else:
        hand, tilt = (x - 9, y + 7), 0.3 * math.sin(a)
    hand = (max(5, hand[0]), max(2, min(G - 9, hand[1])))
    if k < 0.6:
        d.part("habit", ("l", [(x - 2, y + 4), (hand[0] + 1, hand[1])], 3), lit=1, dark=1)
    # капюшон клювом вперёд, в тени только горящие глаза
    hx, hy = x - 4, y - 3 + round(p["hurt"] - k * 2)
    d.part("habit", ("p", [(hx - 6, hy + 2), (hx - 5, hy - 4), (hx - 1, hy - 8), (hx + 4, hy - 7), (hx + 8, hy - 1), (hx + 7, hy + 5), (hx + 2, hy + 7), (hx - 3, hy + 6)]), lit=2, dark=2)
    d.part("stripe", ("p", [(hx - 6, hy + 3), (hx - 5, hy - 2), (hx - 1, hy - 4), (hx + 2, hy - 1), (hx + 2, hy + 4), (hx - 2, hy + 6)]), line=False, tone=2)
    d.dots("bronze", (hx - 5, hy - 3), (hx - 4, hy - 4), (hx - 3, hy - 5), (hx - 2, hy - 5), (hx - 1, hy - 5), (hx, hy - 4), (hx + 1, hy - 3), (hx + 2, hy - 2), (hx + 3, hy), (hx + 3, hy + 2), (hx + 3, hy + 4), tone=1)
    if not p["blink"] and k < 0.7:
        d.dots(GLOW, (hx - 4, hy), (hx - 4, hy + 1), (hx - 1, hy), (hx - 1, hy + 1))
        d.dots(HOT, (hx - 3, hy + 1), (hx, hy + 1))
    else:
        d.dots(HOT, (hx - 4, hy + 1), (hx - 1, hy + 1))
    d.part("mask", ("r", [hand[0] - 1, hand[1] - 1, hand[0] + 1, hand[1] + 1]), tone=0)
    bell(d, hand[0], hand[1] + 2, 3.6, tilt)
    if ring or (p["hit"] and p["i"] in (4, 5)):                        # дуги звона
        for j in range(2):
            r = 5 + ((p["i"] + j * 2) % 4) * 2
            d.dots("bronze", *[(hand[0] + s * math.cos(t / 8) * r, hand[1] + 6 + math.sin(t / 8) * r) for t in range(-5, 6) for s in (-1,) if hand[0] - r > 0], tone=0)
