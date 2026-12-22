"""Звери и насекомые."""
import math

import numpy as np

from kit import BLACK, GLOW, HOT, WHITE, feet

LYING = lambda p: p["fall"] >= 0.7


def paws(d, p, G, near, far, front, hind, top, thick, reach, lift, foot=1):
    """Четыре лапы с суставом. front и hind - x ближних лап; дальние сдвинуты на 3."""
    f = feet(p, reach, lift)
    k, hit, coil = p["fall"], p["hit"], p["coil"]
    for i in (3, 2, 1, 0):
        x, role = ((front, near), (hind, near), (front + 3, far), (hind - 3, far))[i]
        fore = i in (0, 2)
        dx, dy = f[i]
        if hit:                                                        # передние тянутся вперёд, задние толкают
            dx, dy = (-7 * hit, -4 * hit if hit > 0.6 else 0) if fore else (4 * hit, 0)
        if coil:
            dx = (1 if fore else -1) * 2 * coil
        fx, fy = x + dx, G + dy
        hx, hy = x + (0 if fore else 1), top + coil * 2 + k * 6
        if k:
            fx, fy = x + (-5 if fore else 5) * k, G
            hy = min(hy, G - 1)
        knee = ((hx + fx) / 2 + (0 if fore else 1.4) * (1 - k), (hy + fy) / 2)
        d.part(role, ("l", [(hx, hy), knee, (fx, fy)], thick), ("r", [fx - foot - (thick > 2), fy - 1 + (thick < 3), fx + thick // 2, fy]))


def shift(p, back=2, fore=3, up=0):
    """Сдвиг тела: присел назад, прыгнул вперёд, вздрогнул, осел."""
    x = p["coil"] * back - p["hit"] * fore + p["hurt"] * 2
    y = p["coil"] * 2 - p["breath"] - p["hit"] * up + (0 if p["walk"] is None else round(-abs(math.sin(p["walk"] * math.tau * 2)) * 0.9))
    return x, y


def eye(d, p, x, y, color=GLOW):
    if p["blink"] or p["fall"] > 0.6 or p["hurt"] == 1:
        d.dots(BLACK, (x, y), (x + 1, y))
    else:
        d.dots(BLACK, (x + 1, y), (x, y - 1), (x + 1, y - 1))
        d.dots(color, (x, y))


def canine(d, p, G, coat, dark, light, ember=False):
    x, y = shift(p, 2, 1, 2)
    x += 1
    k = p["fall"]
    y += k * 6
    tail = (2 * math.sin(p["walk"] * math.tau) if p["walk"] is not None else p["breath"]) - 3 * p["hit"] + 5 * k
    tx, ty = 31 + x, 11 + y
    if not ember:
        d.part(coat, ("p", [(tx, ty - 1), (tx + 4, ty - 1 + tail * 0.4), (tx + 7, ty + 3 + tail), (tx + 5, ty + 5 + tail), (tx + 1, ty + 3)]))
        d.dots(light, (tx + 6, ty + 3 + tail), (tx + 5, ty + 4 + tail), tone=1)
    paws(d, p, G, coat, dark, 14 + x * 0.5, 29 + x * 0.5, 14 + y, 2, 4, 3)
    # тело: глубокая грудь, поджарый живот
    d.part(coat, ("e", [10 + x, 8 + y, 20 + x, 17 + y]), ("e", [24 + x, 8 + y, 32 + x, 16 + y]),
           ("p", [(14 + x, 8 + y), (28 + x, 8 + y), (28 + x, 13 + y), (16 + x, 15 + y)]), lit=2, dark=2)
    if not ember:                                                      # светлая грудь и загривок клочьями
        d.dots(light, *[(11 + x + i, 15 + y + i // 3) for i in range(5)], tone=1, over=True)
        d.part(dark, ("p", [(13 + x, 8 + y), (15 + x, 6 + y), (17 + x, 8 + y), (19 + x, 6 + y), (21 + x, 8 + y), (24 + x, 8 + y), (20 + x, 11 + y), (17 + x, 13 + y), (15 + x, 11 + y)]), line=False)
    # голова
    hx = 9 + x - p["hit"] + p["coil"]
    hy = 9 + y + (2 if p["coil"] else 0) * p["coil"] + 3 * k - 2 * p["hurt"]
    jaw = 3 if p["hit"] > 0.4 or p["hurt"] == 1 else (1 if p["coil"] > 0.5 else 0)
    d.part(dark, ("p", [(hx + 2, hy - 4), (hx + 4, hy - 8 + 3 * k), (hx + 5, hy - 3)]))
    if jaw:
        d.part(light, ("p", [(hx - 1, hy + 2), (hx - 6, hy + 2 + jaw), (hx - 5, hy + 3 + jaw), (hx, hy + 4)]))
    d.part(coat, ("e", [hx - 3, hy - 4, hx + 5, hy + 4]), ("p", [(hx - 2, hy - 1), (hx - 7, hy + 1), (hx - 7, hy + 2), (hx - 2, hy + 3)]))
    d.part(coat, ("p", [(hx - 1, hy - 4), (hx, hy - 8 + 3 * k), (hx + 3, hy - 4)]))
    d.dots(light, *[(hx - i, hy + 2) for i in range(1, 7)], (hx, hy + 3), (hx + 1, hy + 3), tone=1)
    d.dots(BLACK, (hx - 8, hy + 1), (hx - 7, hy + 1))
    if jaw > 1:
        d.dots(WHITE, (hx - 6, hy + 3), (hx - 3, hy + 3), (hx - 4, hy + 2 + jaw))
        d.dots((150, 58, 62), (hx - 2, hy + 3), (hx - 1, hy + 3), (hx - 2, hy + 4))
    eye(d, p, hx - 2, hy - 1, (255, 176, 80) if ember else GLOW)
    return x, y, hx, hy


def wolf(d, p):
    canine(d, p, 22, "wolf", "wolf2", "pale")


def ember_dog(d, p):
    G = 25
    boom = p["row"] == 2 and p["special"] is None and (p["coil"] or p["hit"])
    q = p
    if p["row"] == 2:                                                  # угли накаляются в лежащем псе и разлетаются
        q = dict(p, coil=0, hit=0, back=0, fall=1.0)
    elif p["row"] == 1 and p["hit"]:                                   # рывок с огненным следом
        q = dict(p, hit=min(1.0, p["hit"] * 1.1))
    x, y, hx, hy = canine(d, dict(q, i=p["i"]), G, "coal", "coal2", "coal", True) if p["row"] != 2 or p["i"] < 4 else (0, 9, 8, 21)
    heat = 1 if p["coil"] > 0.7 or p["hit"] > 0.4 else 0
    a, b = (GLOW, HOT) if heat or p["i"] % 2 else (HOT, (196, 74, 44))
    if p["row"] != 2 or p["i"] < 4:
        d.dots(b, (14 + x, 10 + y), (15 + x, 11 + y), (15 + x, 12 + y), (16 + x, 13 + y), (21 + x, 9 + y), (21 + x, 10 + y), (22 + x, 11 + y), (27 + x, 10 + y), (28 + x, 11 + y),
               (28 + x, 12 + y), (hx + 2, hy), (hx + 3, hy + 1), over=True)
        d.dots(a, (15 + x, 10 + y), (16 + x, 12 + y), (22 + x, 10 + y), (27 + x, 11 + y), over=True)
        if not q["fall"]:                                              # дымок вместо хвоста
            w = p["i"] % 4
            for i in range(7):
                sx = 33 + x + i * 0.9
                sy = 10 + y - i * 1.1 + math.sin((i + w) * 1.4) * 1.2
                d.dots((110 - i * 6, 102 - i * 6, 118 - i * 6), (sx, sy), *([(sx, sy + 1)] if i < 5 else []))
            d.dots(HOT, (33 + x, 10 + y))
    if p["row"] == 1 and p["hit"] > 0.4:
        for i in range(5):
            d.dots(HOT if i % 2 else GLOW, (27 + i * 2.5, G - 1 - i % 2), (28 + i * 2.5, G - i % 2), (28 + i * 2.5, G - 2 - i % 3))
    if p["row"] == 2:
        s = p["i"]
        r = (0, 1, 2, 4, 7, 9)[s]
        if s < 4:
            d.part("rust", ("e", [15 - r, 21 - r, 27 + r, 24]), line=False, tone=1)
            d.part("fire", ("e", [17 - r, 22 - r, 25 + r, 24]), line=False, tone=0 if s > 1 else 1)
        else:
            for name, rad, tone in (("fire", r + 9, 2), ("fire", r + 5, 1), ("fire", r + 1, 0)):
                pts = [(20 + math.cos(math.pi * i / 16) * rad * (1.15 if i % 2 else 0.7) * 1.05, 24 - math.sin(math.pi * i / 16) * rad * (1.2 if i % 2 else 0.75)) for i in range(17)]
                d.part(name, ("p", pts), line=False, tone=tone)
            if s == 5:                                                 # к концу огонь рвётся и гаснет
                d.a[(np.add.outer(np.arange(d.h) * 3, np.arange(d.w) * 5) % 7) < 3] = 0
            d.part("coal", ("p", [(12, 24), (17, 22), (24, 22), (30, 24)]))


def boar(d, p):
    G = 24
    x, y = shift(p, 2, 1, 1)
    x += 1
    k = p["fall"]
    y += k * 5
    tx = 36 + x
    d.dots("boar2", (tx, 12 + y), (tx + 1, 13 + y), (tx + 1, 14 + y), (tx + 2, 15 + y), tone=3)
    paws(d, p, G, "boar", "boar2", 15 + x * 0.5, 31 + x * 0.5, 17 + y, 3, 3, 2, 0)
    d.part("boar", ("e", [9 + x, 5 + y, 26 + x, 19 + y]), ("e", [22 + x, 7 + y, 36 + x, 18 + y]), lit=3, dark=3)
    crest = [(9 + i * 3 + x, 6 + y - (2 if i % 2 else 0) + abs(i - 3) * 0.4 + (2 if i > 5 else 0) + (p["coil"] < 0.5)) for i in range(8)]
    d.part("boar2", ("p", [(8 + x, 9 + y), *crest, (28 + x, 8 + y), (24 + x, 10 + y), (19 + x, 12 + y), (14 + x, 11 + y)]))
    d.dots("boar2", (20 + x, 13 + y), (21 + x, 14 + y), (26 + x, 12 + y), (27 + x, 13 + y), (24 + x, 16 + y), (30 + x, 14 + y), tone=1)
    hx = 9 + x + p["coil"] - p["hit"]
    hy = 14 + y + 2 * p["coil"] - 3 * p["hit"] + 1.5 * k - 2 * p["hurt"]
    d.part("boar", ("e", [hx - 4, hy - 5, hx + 6, hy + 5]), ("p", [(hx - 2, hy - 2), (hx - 6, hy), (hx - 6, hy + 4), (hx, hy + 4)]))
    d.part("boar2", ("p", [(hx + 2, hy - 4), (hx + 4, hy - 8), (hx + 6, hy - 3)]))
    d.part("blush", ("r", [hx - 7, hy, hx - 6, hy + 3]))
    d.dots(BLACK, (hx - 7, hy + 1))
    d.part("bone", ("p", [(hx - 3, hy + 3), (hx - 5, hy - 2), (hx - 2, hy + 2)]), tone=0)
    eye(d, p, hx - 2, hy - 2, (238, 116, 74))


def bear(d, p):
    G = 36
    rear = max(p["coil"] * 0.7, p["hit"]) if not p["back"] else p["hit"]
    x, y = shift(p, 1, 0)
    x += 2
    k = p["fall"]
    y += k * 7
    lift = rear * 3.5
    f = feet(p, 4, 3)
    for i in (3, 2, 1, 0):
        hx = (18, 41, 23, 36)[i] + x * 0.4
        role = "bear" if i < 2 else "bear2"
        fx, fy = hx + f[i][0], G + f[i][1]
        if i == 0 and rear > 0.2:
            continue
        if i == 2 and rear > 0.2:
            fx, fy = hx - 3, G
        if k:
            fx, fy = hx + (-5 if i in (0, 2) else 4) * k, G
        d.part(role, ("p", [(hx - 4, 22 + y), (hx + 4, 22 + y), (fx + 3, fy - 2), (fx + 3, fy), (fx - 4, fy), (fx - 4, fy - 2)]), dark=2)
        d.dots("pale", *[(fx - 4 + j * 2, fy) for j in range(3)], tone=1)
    d.part("bear", ("e", [10 + x, 9 + y - lift, 29 + x, 28 + y - lift * 0.4]), ("e", [27 + x, 11 + y, 44 + x, 27 + y]),
           ("p", [(14 + x, 9 + y - lift), (19 + x, 5 + y - lift), (24 + x, 5 + y - lift), (29 + x, 9 + y - lift * 0.6), (37 + x, 11 + y), (36 + x, 25 + y), (24 + x, 26 + y), (16 + x, 24 + y - lift * 0.5)]),
           ("p", [(12 + x, 24 + y - lift * 0.4), (15 + x, 30 + y - lift * 0.4), (18 + x, 26 + y), (21 + x, 29 + y), (24 + x, 25 + y)]), lit=2, dark=3)
    for i, a in ((1, 34), (0, 13)):                                    # бедро и плечо поверх туловища
        if i or rear <= 0.2:
            d.part("bear", ("e", [a + x, 15 + y, a + 10 + x, 28 + y]), ("p", [(a + 1 + x, 22 + y), (a + 9 + x, 22 + y), (a + 8 + x + f[i][0] * 0.5, 30 + y * 0.5), (a + 2 + x + f[i][0] * 0.5, 30 + y * 0.5)]), line=False, lit=1, dark=2)
    d.dots("bear2", *[(20 + x + i * 5 + j, 17 + y + (i % 2) * 4 + j - lift * 0.5) for i in range(5) for j in range(2)], tone=1)
    d.part("bear2", ("e", [42 + x, 13 + y, 45 + x, 16 + y]))
    hx, hy = 11 + x - p["hit"] + p["coil"] * 5, 15 + y - lift * 1.1 + k * 4 - p["hurt"] * 2 + (0 if p["walk"] is None else math.sin(p["walk"] * math.tau * 2))
    jaw = 4 if p["hit"] > 0.4 or p["hurt"] == 1 else (2 if p["coil"] > 0.5 else 0)
    d.part("bear2", ("e", [hx + 3, hy - 9, hx + 8, hy - 4]))
    d.part("bear", ("e", [hx - 4, hy - 9, hx + 1, hy - 4]))
    if jaw:
        d.part("belly", ("p", [(hx - 2, hy + 4), (hx - 8, hy + 4 + jaw), (hx - 4, hy + 6 + jaw), (hx + 3, hy + 6)]))
        d.dots((132, 48, 54), *[(hx - 3 - i, hy + 5) for i in range(4)], *[(hx - 2 - i, hy + 6) for i in range(3)])
    d.part("bear", ("e", [hx - 5, hy - 6, hx + 8, hy + 7]), ("p", [(hx + 1, hy + 5), (hx + 4, hy + 10), (hx + 7, hy + 6), (hx + 10, hy + 8), (hx + 9, hy)]), lit=2, dark=2)
    d.part("belly", ("p", [(hx - 1, hy - 1), (hx - 8, hy), (hx - 9, hy + 2), (hx - 9, hy + 4), (hx - 6, hy + 5), (hx, hy + 5)]), dark=2)
    d.dots(BLACK, *[(hx - 9 + i, hy - 1 + j) for i in range(3) for j in range(2)], (hx - 8, hy + 1), (hx - 7, hy + 3), (hx - 6, hy + 4), (hx - 5, hy + 4))
    if jaw:
        d.dots(WHITE, (hx - 8, hy + 5), (hx - 8, hy + 6), (hx - 4, hy + 5), (hx - 6, hy + 3 + jaw))
    eye(d, p, hx - 4, hy - 2)
    d.dots("bear2", (hx - 6, hy - 3), (hx - 5, hy - 3), (hx - 4, hy - 4), (hx - 3, hy - 4), (hx - 2, hy - 5), tone=3)
    if rear > 0.2:                                                     # лапа: занесена и бьёт
        a = (12 + x, 24 + y - lift)
        b = (5, 10 - 3 * p["coil"]) if p["coil"] else (6 + x, 22 + y + 8 * (p["i"] == 5) + 9 * (p["back"] > 0))
        if p["hit"] and p["i"] == 7:
            b = (13 + x, G - 2)
        d.part("bear", ("l", [a, ((a[0] + b[0]) / 2 - 1, (a[1] + b[1]) / 2), b], 7), dark=2)
        d.dots(WHITE, *[(b[0] - 4, b[1] - 2 + j * 2) for j in range(3)], *[(b[0] - 5, b[1] - 1 + j * 2) for j in range(3)])


def spider(d, p):
    G = 24
    x, y = shift(p, 2, 4)
    k = p["fall"]
    y += k * 6
    w = p["walk"]
    for side in (1, 0):
        for i in range(4):
            q = 0 if w is None else (w + (i + side) * 0.5) * math.tau
            step, up = (0, 0) if w is None else (math.sin(q) * 2.5, max(0, math.cos(q)) * 3)
            root = (14 + x + i * 2, 14 + y)
            tip, fy = (1, 12, 26, 38)[i] + (side * 5 if i < 2 else -side * 4) + step + x * 0.3, G - up - side
            kx, ky = (3, 12, 26, 36)[i] + x * 0.6 + (side * 5 if i < 2 else -side * 3), (6, 8, 7, 6)[i] + y - side * 2
            if i == 0 and p["coil"] > 0.3:                             # передние лапы подняты к удару
                tip, fy, kx, ky = 3 + x + side * 3, 1 + y, 8 + x + side * 2, 7 + y
            if i == 0 and p["hit"] > 0.4:
                tip, fy, kx, ky = 1 + side, 20 - side * 4, 5, 6 + y + side
            if k:                                                      # поджал лапы
                kx, ky = root[0] + (-8, -5, 7, 13)[i], G - 8 + 3 * k
                tip, fy = root[0] + (-4, -2, 4, 8)[i], G
            d.part("chitin2" if side else "chitin", ("l", [root, (kx, ky), (tip, fy)], 1), tone=1)
            d.dots("rust", (kx, ky), tone=1 + side)
    d.part("chitin", ("e", [20 + x, 4 + y - 2 * p["coil"], 35 + x, 17 + y - p["coil"]]), lit=3, dark=3)
    ax, ay = 28 + x, 9 + y - 2 * p["coil"]
    d.dots("rust", (ax, ay), (ax + 1, ay), (ax - 1, ay - 1), (ax + 2, ay - 1), (ax, ay + 1), (ax + 1, ay + 1), (ax - 1, ay + 3), (ax + 2, ay + 3), (ax, ay + 2), (ax + 1, ay + 2), tone=0)
    d.dots("rust", (ax - 2, ay - 2), (ax + 3, ay - 2), (ax - 2, ay + 4), (ax + 3, ay + 4), tone=1)
    d.part("chitin", ("e", [9 + x, 10 + y, 20 + x, 18 + y]), lit=2)
    bite = 2 if p["hit"] > 0.4 else 0
    d.part("rust", ("l", [(10 + x, 17 + y), (9 + x - bite, 20 + y)], 1), ("l", [(13 + x, 18 + y), (12 + x - bite, 20 + y)], 1), tone=0)
    if k < 0.7 and not p["blink"]:
        d.dots((240, 104, 78), (10 + x, 13 + y), (12 + x, 12 + y), (13 + x, 14 + y))
        d.dots(GLOW, (11 + x, 14 + y))


def wasp(d, p):
    x, y = shift(p, 2, 4)
    k = p["fall"]
    y += -1 + k * 9
    up = p["i"] % 2 == 0 or p["coil"] > 0.8
    sting = p["coil"] * 1.0 + p["hit"]
    if k >= 0.7:
        wings = [[(14, 14), (24, 12), (27, 15), (16, 17)]]
    elif up:
        wings = [[(14, 11), (17, 1), (21, 0), (22, 4), (16, 11)], [(12, 11), (11, 2), (14, 0), (17, 3), (15, 11)]]
    else:
        wings = [[(14, 11), (22, 6), (26, 7), (25, 10), (16, 12)], [(13, 11), (19, 4), (23, 4), (22, 8), (15, 12)]]
    for q in wings:
        d.part("wing", ("p", [(a + x, b + y) for a, b in q]))
    # брюшко подгибается жалом вперёд
    c = [(17, 12), (20, 14 + sting * 0.5), (22 - 3 * sting, 17 + sting * 0.5), (23 - 9 * sting, 20)]
    if k >= 0.7:
        c = [(16, 13), (19, 13), (22, 14), (24, 14)]
    for i, (a, b) in enumerate(c):
        r = (2, 2.6, 2.1, 1.2)[i]
        d.part("bee" if i % 2 == 0 else "coal", ("e", [a + x - r, b + y - r, a + x + r, b + y + r]))
    a, b = c[-1]
    d.dots("coal", (a + x - 2 * (sting > 0.5), b + y + 2), (a + x - 3 * (sting > 0.5), b + y + 3), tone=3)
    d.dots(BLACK, *[(12 + x + i * 2, 16 + y + j) for i in range(2) for j in range(2 + (k < 0.5))])
    d.part("coal", ("e", [9 + x, 9 + y, 14 + x, 14 + y]))
    d.dots("bee", (11 + x, 10 + y), (12 + x, 10 + y), (13 + x, 11 + y), tone=1)
    d.part("bee", ("e", [4 + x, 9 + y, 9 + x, 15 + y]))
    d.dots(BLACK, (5 + x, 11 + y), (6 + x, 11 + y), (5 + x, 12 + y), (6 + x, 12 + y))
    d.dots((238, 116, 74) if not p["blink"] else BLACK, (5 + x, 12 + y))
    d.dots("coal", (5 + x, 7 + y), (4 + x, 6 + y), (3 + x, 6 + y), (7 + x, 7 + y), (6 + x, 5 + y), (5 + x, 4 + y), (5 + x, 16 + y), tone=3)


def bat(d, p):
    """Лицом к зрителю."""
    k = p["fall"]
    flap = [0, 1, 2, 1, 0, -1, -2, -1][p["i"]] if p["walk"] is not None else (2 if p["coil"] else (-2 if p["hit"] > 0.4 else p["i"] % 2))
    c, y = 17.5, (-p["coil"] * 1.5 + p["hit"] * 2 - p["hurt"] + k * 9)
    for s in (-1, 1):
        X = lambda v: c + s * v
        t = flap * 2.5
        if k > 0.4:
            w = [(3, 12), (9, 10), (16, 13), (13, 14), (9, 13), (4, 14)]
        else:
            w = [(3, 10), (8, 6 - t * 0.7), (16, 7 - t * 1.2), (15, 13 - t), (12, 11 - t * 0.6), (10, 15 - t * 0.5), (7, 13), (4, 16)]
        d.part("membrane", ("p", [(X(a), b + y) for a, b in w]), lit=1, dark=2)
        d.part("batfur", ("l", [(X(3), 10 + y), (X(w[1][0]), w[1][1] + y), (X(w[2][0]), w[2][1] + y)], 1), line=False, tone=2)
        if k <= 0.4:
            d.dots("batfur", *[(X(8 + j * 0.5), 6 - t * 0.8 + j * 1.5 + y) for j in range(5)], tone=2, over=True)
    d.part("batfur", ("e", [c - 4, 8 + y, c + 4, 18 + y]), lit=2, dark=2)
    for s in (-1, 1):
        d.part("batfur", ("p", [(c + s * 1.5, 7 + y), (c + s * 5, 1 + y + k * 3), (c + s * 5, 8 + y)]))
        d.dots("membrane", (c + s * 3.9, 5 + y), (c + s * 3.9, 6 + y), tone=0)
    d.part("batfur", ("e", [c - 4.5, 5 + y, c + 4.5, 13 + y]))
    if p["blink"] or k > 0.6 or p["hurt"] == 1:
        d.dots(BLACK, (15, 9 + y), (16, 9 + y), (19, 9 + y), (20, 9 + y))
    else:
        d.dots(GLOW, (15, 9 + y), (20, 9 + y))
        d.dots((226, 92, 66), (16, 9 + y), (19, 9 + y))
        d.dots(BLACK, (15, 8 + y), (16, 8 + y), (19, 8 + y), (20, 8 + y))
    if p["hit"] > 0.4 or p["coil"] > 0.7:
        d.part("rust", ("r", [16, 11 + y, 19, 13 + y]), tone=2)
        d.dots(WHITE, (16, 11 + y), (19, 11 + y), (16, 12 + y), (19, 12 + y))
    else:
        d.dots(WHITE, (16, 12 + y), (19, 12 + y))
        d.dots(BLACK, (17, 11 + y), (18, 11 + y))


def slime(d, p):
    """Лицом к зрителю. Прыжок: сел, вытянулся, оторвался, шлёпнулся."""
    G, k = 22, p["fall"]
    if p["walk"] is not None:
        w, h, up = [(12, 13, 0), (13, 11, 0), (12, 13, 0), (10, 16, 1), (10, 16, 3), (11, 15, 1), (13, 11, 0), (13, 12, 0)][p["i"]]
    elif p["coil"] or p["hit"]:
        w, h, up = [(13, 11, 0), (14, 9, 0), (9, 17, 1), (11, 15, 3), (14, 9, 0), (14, 8, 0), (13, 11, 0), (12, 13, 0)][p["i"]]
    else:
        w, h, up = 12 + p["hurt"] * 1.5 + k * 2, 13 - p["hurt"] * 3 + p["breath"] - k * 9.5, 0
    c = 14.5
    top = G - up - h
    d.part("jelly", ("p", [(c - w, G - up), (c - w - 0.4, G - up - h * 0.35), (c - w * 0.8, top + h * 0.22), (c - w * 0.4, top),
           (c + w * 0.4, top), (c + w * 0.8, top + h * 0.22), (c + w + 0.4, G - up - h * 0.35), (c + w, G - up)]), lit=2, dark=2)
    if h > 6:
        d.part("jelly2", ("e", [c - w * 0.65, top + 1.5, c - w * 0.05, top + h * 0.36]), line=False, tone=0)
        d.dots(WHITE, (c - w * 0.5, top + h * 0.2), (c - w * 0.5 + 1, top + h * 0.2 - 1))
        d.dots("jelly2", (c + w * 0.5, top + h * 0.3), (c + w * 0.5 + 1, top + h * 0.3), (c + w * 0.65, top + h * 0.6), (c - w * 0.7, G - up - 2), tone=1)
        ey = top + h * 0.52
        for s in (-1, 1):
            ex = round(c + s * 4 - 0.5 * s)
            if p["blink"] or p["hurt"] == 1:
                d.dots(BLACK, (ex - 1, ey + 1), (ex, ey + 1))
            else:
                d.dots(BLACK, (ex, ey), (ex, ey + 1), (ex - 1, ey), (ex - 1, ey + 1), (ex - (s < 0), ey - 1))
                d.dots(WHITE, (ex - 1, ey))
        m = ey + 3
        if p["hit"] > 0.4 or p["coil"] > 0.7:
            d.dots("jelly", *[(c + i - 0.5, m + j) for i in range(-1, 3) for j in (0, 1)], tone=3)
        else:
            d.dots("jelly", (c - 1.5, m + 1), (c - 0.5, m), (c + 0.5, m), (c + 1.5, m + 1), tone=3)
    else:
        d.dots("jelly2", (c - 5, G - 2), (c - 4, G - 2), tone=0)


def crab(d, p):
    G = 25
    k = p["fall"]
    guard = p["row"] == 2 and (p["coil"] or p["hit"])
    side = p["row"] == 1
    x = -p["hit"] * (4 if side else 1) + p["coil"] * (3 if side else 1) + p["hurt"]
    y = 5 + p["coil"] - p["breath"] + k * 6 + p["hurt"]
    w = p["walk"]
    c = 18 + x
    for s in (-1, 1):
        for i in range(3):
            a = 0 if w is None else math.sin((w + i / 3 + (s > 0) * 0.5) * math.tau)
            up = 0 if w is None else max(0, math.cos((w + i / 3 + (s > 0) * 0.5) * math.tau)) * 2
            r = (c + s * (6 + i), 12 + y * 0.8)
            t = (c + s * (9 + i * 2.6) + a * 1.3, G - up - (0 if k < 0.5 else i))
            d.part("crab2", ("l", [r, ((r[0] + t[0]) / 2 + s * 2, r[1] + 1), t], 1), tone=0)
    if k < 0.6:
        for s in (-1, 1):
            d.part("crab2", ("l", [(c + s * 3, 6 + y), (c + s * 4, 2 + y)], 1), tone=0)
            d.part("belly", ("r", [c + s * 4 - (s < 0), 0 + y, c + s * 4 + (s > 0), 1 + y]), tone=0)
            d.dots(BLACK, (c + s * 4 - (s < 0), (1 if not p["blink"] else 0) + y))
    d.part("crab", ("e", [c - 11, 4 + y, c + 11, 17 + y]), lit=3, dark=3)
    d.part("belly", ("p", [(c - 8, 13 + y), (c + 8, 13 + y), (c + 5, 16 + y), (c - 5, 16 + y)]), line=False)
    d.dots("crab2", (c - 6, 8 + y), (c - 5, 9 + y), (c + 5, 7 + y), (c + 6, 8 + y), (c, 6 + y), (c + 1, 7 + y), (c + 2, 10 + y), tone=1)
    d.dots("bone", (c + 7, 9 + y), (c + 8, 9 + y), (c + 7, 10 + y), (c - 2, 6 + y), (c - 3, 7 + y), tone=1)
    d.dots(BLACK, (c - 1, 13 + y), (c, 13 + y), (c + 1, 13 + y))
    # левая клешня вдвое больше правой
    if guard:
        a, r, gap = (c - 3, 12 + y), 6, 0
        if p["hit"] > 0.4:
            a, r, gap = (c - 8, 11 + y), 6, 3
    elif p["hit"] > 0.4:
        a, r, gap = (c - 12, 12 + y), 5, 0
    elif p["coil"]:
        a, r, gap = (c - 10, 7 + y - 3 * p["coil"]), 5, 3
    else:
        a, r, gap = (c - 12, 12 + y + 3 * k), 5, 1
    d.part("rust", ("l", [(c - 8, 11 + y), a], 3))
    d.part("rust", ("e", [a[0] - r, a[1] - r + 1, a[0] + r - 1, a[1] + r - 1]), lit=2, dark=2)
    for i in range(r):
        d.dots(BLACK if gap else "rust", *[(a[0] - r + i, a[1] - 1 + j) for j in range(1 + (gap > 1 and i < 4) + (gap > 2 and i < 2))], tone=3)
    b = (c + 12, 12 + y - 3 * p["coil"] + 3 * k)
    d.part("rust", ("l", [(c + 8, 11 + y), b], 2))
    d.part("rust", ("e", [b[0] - 2, b[1] - 3, b[0] + 3, b[1] + 2]))
    d.dots("rust", (b[0] + 2, b[1] - 1), (b[0] + 3, b[1] - 1), tone=3)
